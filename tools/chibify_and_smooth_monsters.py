r"""
chibify_and_smooth_monsters.py — Upgrades all 12 monsters in assets/models/monsters/ for Starlight Tales:
1. Chibifies proportions & normalizes heights cleanly to match 1.48m VRoid Chibi players (0.65m-1.95m).
2. Applies smooth shading + 1-level Catmull-Clark Subdivision Surface (on low-poly Quaternius mobs)
   for silky-smooth, rounded, cute Celestia Luna 3D visuals WITHOUT breaking armature skin weights or animations!
3. Updates green slime.glb -> bright glossy Aqua Water Blue (#4ED8FF) crystal-water jelly look!
4. Preserves all combat animations (scales translation F-curves cleanly by uniform height factor) and re-renders a 1280x720 showcase!
"""
import bmesh
import bpy
import math
import os
import shutil
from mathutils import Vector

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
MOB_DIR = os.path.join(IDE_DIR, "Starlight Tales", "assets", "models", "monsters")
BACKUP_DIR = os.path.join(IDE_DIR, "Starlight Tales", "tools", "_mob_raw_backup")
SHOWCASE_PNG = r"C:\Users\ADMIN\.gemini\antigravity\brain\f1836dfd-7f3d-4570-bc1d-fee5e704b983\starlight_tales_monsters_12_chibi_smooth.png"

os.makedirs(BACKUP_DIR, exist_ok=True)

# Spec: (filename, target_height_m, subsurf_levels, head_bone_keywords, head_boost, plump_xy)
MONSTER_SPECS = [
    ("slime.glb",      0.72, 2, [],                            1.00, 1.04),
    ("frog.glb",       0.62, 1, ["head", "jaw"],               1.24, 1.05),
    ("rat.glb",        0.54, 1, ["head", "ear", "nose"],       1.28, 1.06),
    ("snake.glb",      0.92, 1, ["head", "jaw"],               1.26, 1.10),
    ("snake_boss.glb", 1.48, 1, ["head", "jaw"],               1.24, 1.10),
    ("spider.glb",     0.48, 1, ["head", "abdomen"],           1.14, 1.00),
    ("wasp.glb",       0.86, 1, ["head"],                      1.22, 1.05),
    ("bat.glb",        0.82, 1, ["head", "ear"],               1.28, 1.04),
    ("skeleton.glb",   1.28, 1, ["head", "skull"],             1.32, 1.06),
    ("dragon.glb",     1.90, 1, ["head", "jaw"],               1.24, 1.05),
    ("puglin.glb",     0.98, 0, ["head", "neck"],              1.35, 1.06),
    ("imp.glb",        1.12, 0, ["head", "neck"],              1.32, 1.05),
]


def clean_icospheres():
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o.name.startswith("Icosphere") and o.parent is None:
            bpy.data.objects.remove(o, do_unlink=True)


def set_mesh_smooth(obj):
    me = obj.data
    if hasattr(me, "polygons"):
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.update()


def weld_vertices_for_smooth(obj, dist=0.0015):
    """Welds glTF flat-shaded split triangle vertices cleanly (preserving vertex groups/weights & materials!) so Subsurf & smooth normals are 100% seamless!"""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=dist)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()


def apply_subsurf_preserving_armature(obj, levels):
    if levels <= 0:
        return
    # CRITICAL: Weld glTF split vertices first so Catmull-Clark produces a 100% seamless organic surface!
    weld_vertices_for_smooth(obj, dist=0.002)
    # Insert SUBSURF *before* ARMATURE modifier so weights interpolate smoothly, then apply ONLY SUBSURF!
    arm_mods = [m for m in obj.modifiers if m.type == 'ARMATURE']
    arm_targets = [(m.name, m.object) for m in arm_mods]
    for m in arm_mods:
        obj.modifiers.remove(m)

    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    sub = obj.modifiers.new(name="ChibiSmooth", type='SUBSURF')
    sub.subdivision_type = 'CATMULL_CLARK'
    sub.levels = levels
    sub.render_levels = levels
    sub.boundary_smooth = 'PRESERVE_CORNERS'
    try:
        bpy.ops.object.modifier_apply(modifier=sub.name)
    except Exception as e:
        print(f"  WARN subsurf apply on {obj.name}: {e}")
    obj.select_set(False)

    # Restore Armature modifiers cleanly
    for mname, aobj in arm_targets:
        am = obj.modifiers.new(name=mname, type='ARMATURE')
        am.object = aobj


def polish_materials(fn):
    for mat in bpy.data.materials:
        if not mat.node_tree:
            continue
        bsdf = next((n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if not bsdf:
            continue

        if fn == "slime.glb":
            # Detect green body material vs dark eyes!
            bc = bsdf.inputs["Base Color"].default_value
            is_eye = ("eye" in mat.name.lower()) or (bc[0] < 0.15 and bc[1] < 0.15 and bc[2] < 0.15)
            if is_eye:
                bsdf.inputs["Base Color"].default_value = (0.04, 0.08, 0.16, 1.0)
                bsdf.inputs["Roughness"].default_value = 0.08
                if "Coat Weight" in bsdf.inputs:
                    bsdf.inputs["Coat Weight"].default_value = 0.9
            else:
                # Bright Crystal Water Blue (Biru Muda Air / Aqua Jelly!)
                bsdf.inputs["Base Color"].default_value = (0.28, 0.84, 1.0, 1.0)
                bsdf.inputs["Roughness"].default_value = 0.12
                if "Metallic" in bsdf.inputs:
                    bsdf.inputs["Metallic"].default_value = 0.02
                if "Coat Weight" in bsdf.inputs:
                    bsdf.inputs["Coat Weight"].default_value = 0.85
                if "Coat Roughness" in bsdf.inputs:
                    bsdf.inputs["Coat Roughness"].default_value = 0.06
                if "Emission Color" in bsdf.inputs:
                    bsdf.inputs["Emission Color"].default_value = (0.22, 0.78, 1.0, 1.0)
                if "Emission Strength" in bsdf.inputs:
                    bsdf.inputs["Emission Strength"].default_value = 0.22
        else:
            # Smooth stylized toy/anime-RPG surface finish
            if "Roughness" in bsdf.inputs and not bsdf.inputs["Roughness"].is_linked:
                bsdf.inputs["Roughness"].default_value = min(0.58, max(0.28, bsdf.inputs["Roughness"].default_value))
            if fn in ("frog.glb", "wasp.glb", "snake.glb", "snake_boss.glb"):
                if "Coat Weight" in bsdf.inputs:
                    bsdf.inputs["Coat Weight"].default_value = 0.30
                if "Coat Roughness" in bsdf.inputs:
                    bsdf.inputs["Coat Roughness"].default_value = 0.22


def scale_translation_fcurves(sf, plump_xy=1.0):
    """Scale animation location keyframes cleanly so animations match the new chibi scale without sliding/popping."""
    for act in bpy.data.actions:
        fcurves = []
        if hasattr(act, "fcurves") and act.fcurves:
            fcurves = list(act.fcurves)
        elif hasattr(act, "layers"):
            for layer in act.layers:
                for strip in layer.strips:
                    for cb in getattr(strip, "channelbags", []):
                        fcurves.extend(list(cb.fcurves))
        for fc in fcurves:
            if fc.data_path.endswith(".location"):
                mult = sf * (plump_xy if fc.array_index in (0, 1) else 1.0)
                for kp in fc.keyframe_points:
                    kp.co.y *= mult
                    kp.handle_left.y *= mult
                    kp.handle_right.y *= mult


def chibify_head_bones_and_mesh(arm, meshes, head_kw, head_boost, fn):
    """Applies a smooth localized chibi head enlargement for humanoids/creatures with a clear head bone."""
    if not head_kw or head_boost <= 1.01 or not arm:
        return

    # Find primary head bone
    head_bone = None
    for b in arm.data.bones:
        ln = b.name.lower()
        if "head" in ln and "end" not in ln:
            head_bone = b
            break
    if not head_bone:
        return

    # For UE4 humanoid mobs (imp, puglin), do a clean 2-zone chibi warp above Neck/Head!
    if fn in ("puglin.glb", "imp.glb"):
        neck_b = arm.data.bones.get("neck_01") or head_bone
        z_split = neck_b.head_local.z
        y_pivot = head_bone.head_local.y
        zs = [v.co.z for o in meshes for v in o.data.vertices]
        min_z, max_z = min(zs), max(zs)
        raw_body = max(0.2, z_split - min_z)
        raw_head = max(0.1, max_z - z_split)
        total_h = max_z - min_z
        # Make head ~40% of total chibi height (~2.5-head cute chibi!)
        t_head = total_h * 0.40
        t_body = total_h - t_head
        bzs = t_body / raw_body
        hs = t_head / raw_head
        bxy = 1.06

        def w_pt(co):
            dz = co.z - min_z
            if co.z <= z_split:
                return Vector((co.x * bxy, co.y * bxy, dz * bzs))
            else:
                dh = co.z - z_split
                t = min(1.0, dh / max(0.02, raw_head * 0.22))
                t = t * t * (3.0 - 2.0 * t)
                xy = bxy * (1.0 - t) + hs * t
                return Vector((co.x * xy, y_pivot * bxy + (co.y - y_pivot) * xy, t_body + dh * hs))

        for o in meshes:
            for v in o.data.vertices:
                v.co = w_pt(v.co)
            o.data.update()

        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode='EDIT')
        snap = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
        for eb in arm.data.edit_bones:
            eb.use_connect = False
        for eb in arm.data.edit_bones:
            oh, ot = snap[eb.name]
            nh, nt = w_pt(oh), w_pt(ot)
            if (nt - nh).length < 0.004:
                nt = nh + Vector((0, 0, 0.015))
            eb.head, eb.tail = nh, nt
        bpy.ops.object.mode_set(mode='OBJECT')
        return

    # For Quaternius creatures (skeleton, dragon, bat, frog, rat, snake, wasp, spider):
    # Smoothly inflate vertices weighted to head/skull/jaw/ear bones around head bone pivot!
    pivot = head_bone.head_local.copy()
    head_vgroups = set()
    for b in arm.data.bones:
        ln = b.name.lower()
        if any(k in ln for k in head_kw):
            head_vgroups.add(b.name)
            # Also include children of head_bone
        cur = b.parent
        while cur:
            if cur == head_bone:
                head_vgroups.add(b.name)
                break
            cur = cur.parent

    for o in meshes:
        vg_idxs = {vg.index for vg in o.vertex_groups if vg.name in head_vgroups}
        if not vg_idxs:
            continue
        for v in o.data.vertices:
            w = sum(g.weight for g in v.groups if g.group in vg_idxs)
            w = min(1.0, w)
            if w > 0.05:
                # Smooth boost centered on head pivot
                s = 1.0 + (head_boost - 1.0) * w
                v.co = pivot + (v.co - pivot) * s
        o.data.update()

    # Match head child edit-bones to inflated head
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    snap = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
    for eb in arm.data.edit_bones:
        if eb.name in head_vgroups:
            eb.use_connect = False
    for eb in arm.data.edit_bones:
        if eb.name in head_vgroups:
            oh, ot = snap[eb.name]
            eb.head = pivot + (oh - pivot) * head_boost
            eb.tail = pivot + (ot - pivot) * head_boost
            if (eb.tail - eb.head).length < 0.005:
                eb.tail = eb.head + Vector((0, 0, 0.02))
    bpy.ops.object.mode_set(mode='OBJECT')


def process_all_monsters():
    for fn, target_h, subsurf_lv, head_kw, head_boost, plump_xy in MONSTER_SPECS:
        path = os.path.join(MOB_DIR, fn)
        if not os.path.exists(path):
            print("MISSING:", fn)
            continue
        # Keep raw backup before first modification so script is 100% idempotent!
        bak = os.path.join(BACKUP_DIR, fn)
        if not os.path.exists(bak):
            shutil.copy2(path, bak)
        src = bak

        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30
        bpy.ops.import_scene.gltf(filepath=src)
        clean_icospheres()

        arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        meshes = [o for o in bpy.data.objects if o.type == 'MESH']
        if not meshes:
            continue

        # Bake world transforms cleanly into mesh vertices & edit bones
        bpy.context.view_layer.update()
        if arm:
            arm_mw = arm.matrix_world.copy()
            for o in meshes:
                mw = o.matrix_world.copy()
                o.parent = None
                o.matrix_parent_inverse.identity()
                for v in o.data.vertices:
                    v.co = mw @ v.co
                o.data.update()
                o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0); o.scale = (1, 1, 1)
            arm.location = (0, 0, 0); arm.rotation_euler = (0, 0, 0); arm.scale = (1, 1, 1)
            bpy.context.view_layer.objects.active = arm
            bpy.ops.object.mode_set(mode='EDIT')
            snap0 = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
            for eb in arm.data.edit_bones:
                eb.use_connect = False
            for eb in arm.data.edit_bones:
                oh, ot = snap0[eb.name]
                eb.head = arm_mw @ oh
                eb.tail = arm_mw @ ot
            bpy.ops.object.mode_set(mode='OBJECT')
            for o in meshes:
                o.parent = arm
                o.matrix_parent_inverse.identity()

        # 1. Uniform height normalization + subtle plump chibi proportion (feet sit cleanly on z=0)
        zs = [v.co.z for o in meshes for v in o.data.vertices]
        min_z, max_z = min(zs), max(zs)
        cur_h = max(0.05, max_z - min_z)
        sf = target_h / cur_h
        for o in meshes:
            for v in o.data.vertices:
                v.co = Vector((v.co.x * sf * plump_xy, v.co.y * sf * plump_xy, (v.co.z - min_z) * sf))
            o.data.update()

        if arm:
            bpy.context.view_layer.objects.active = arm
            bpy.ops.object.mode_set(mode='EDIT')
            snap1 = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
            for eb in arm.data.edit_bones:
                eb.use_connect = False
            for eb in arm.data.edit_bones:
                oh, ot = snap1[eb.name]
                nh = Vector((oh.x * sf * plump_xy, oh.y * sf * plump_xy, (oh.z - min_z) * sf))
                nt = Vector((ot.x * sf * plump_xy, ot.y * sf * plump_xy, (ot.z - min_z) * sf))
                if (nt - nh).length < 0.004:
                    nt = nh + Vector((0, 0, 0.015))
                eb.head, eb.tail = nh, nt
            bpy.ops.object.mode_set(mode='OBJECT')

            # Scale translation F-curves proportionally so animations remain 100% glitch-free!
            scale_translation_fcurves(sf, plump_xy)

        # 2. Chibi head enlargement (cute big-head proportion!)
        chibify_head_bones_and_mesh(arm, meshes, head_kw, head_boost, fn)

        # 3. Smooth shading + Catmull-Clark Subdivision Surface (silky smooth visuals!)
        for o in meshes:
            apply_subsurf_preserving_armature(o, subsurf_lv)
            set_mesh_smooth(o)

        # 4. Polish materials (including Aqua Water Blue crystal Slime!)
        polish_materials(fn)

        # Reset pose to Frame 1 cleanly
        if arm:
            for pb in arm.pose.bones:
                pb.location = (0, 0, 0)
                pb.rotation_quaternion = (1, 0, 0, 0)
                pb.rotation_euler = (0, 0, 0)
                pb.scale = (1, 1, 1)

        total_polys = sum(len(o.data.polygons) for o in meshes)
        bpy.ops.export_scene.gltf(
            filepath=path, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_materials='EXPORT'
        )
        print(f"CHIBIFIED & SMOOTHED: {fn:16s} | TargetH:{target_h:.2f}m | Subsurf:{subsurf_lv} | Polys:{total_polys:5d} | Anims:{len(bpy.data.actions)}")


def render_chibi_monsters_showcase():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 28
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'Standard'

    world = bpy.data.worlds.new("ChibiMobWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.56, 0.80, 0.96, 1.0)
    bg.inputs["Strength"].default_value = 0.95

    bpy.ops.mesh.primitive_plane_add(size=50.0, location=(0, 0, 0))
    gmat = bpy.data.materials.new("MeadowFloor")
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.52, 0.78, 0.50, 1.0)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.86
    bpy.context.active_object.data.materials.append(gmat)

    bpy.ops.object.light_add(type='SUN', location=(5, -8, 14))
    sun = bpy.context.active_object
    sun.data.energy = 2.5
    sun.rotation_euler = (math.radians(44), 0, math.radians(24))

    # True 1:1 gameplay scale comparison! (Zero fake scaling — what you see is exact real game scale!)
    placements = [
        # Back row (tall bosses & mid-size)
        ("dragon.glb",     -3.3,  2.2,  16.0),
        ("skeleton.glb",   -1.1,  2.0,   6.0),
        ("snake_boss.glb",  1.1,  2.0,  -6.0),
        ("imp.glb",         3.1,  2.0, -14.0),
        # Middle row
        ("puglin.glb",     -2.9,  0.1,  12.0),
        ("spider.glb",     -1.0,  0.1,   4.0),
        ("wasp.glb",        1.0,  0.1,  -4.0),
        ("bat.glb",         2.9,  0.1, -12.0),
        # Front row (cute starter mobs — Aqua Water Slime front-left!)
        ("slime.glb",      -2.4, -1.7,   8.0),
        ("frog.glb",       -0.8, -1.7,   3.0),
        ("rat.glb",         0.8, -1.7,  -3.0),
        ("snake.glb",       2.4, -1.7,  -8.0),
    ]
    for fn, xpos, ypos, rot_deg in placements:
        full = os.path.join(MOB_DIR, fn)
        if not os.path.exists(full):
            continue
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=full)
        new_objs = set(bpy.data.objects) - before
        removed = {o for o in new_objs if o.type == 'MESH' and o.name.startswith("Icosphere") and o.parent is None}
        for o in removed:
            new_objs.discard(o)
            bpy.data.objects.remove(o, do_unlink=True)
        roots = [o for o in new_objs if o.parent is None]
        holder = bpy.data.objects.new(f"Show_{fn}", None)
        bpy.context.scene.collection.objects.link(holder)
        for r in roots:
            r.parent = holder
        z_off = 0.28 if fn in ("bat.glb", "wasp.glb") else 0.0
        holder.location = (xpos, ypos, z_off)
        holder.rotation_euler = (0.0, 0.0, math.radians(rot_deg))

        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.55, depth=0.04, location=(xpos, ypos, 0.02))
        ped = bpy.context.active_object
        pmat = bpy.data.materials.new(f"Ped_{fn}")
        pmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.94, 0.89, 0.78, 1.0)
        pmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6
        ped.data.materials.append(pmat)

    bpy.ops.object.camera_add(location=(0.0, -7.8, 3.6))
    cam = bpy.context.active_object
    scene.camera = cam
    cam.data.lens = 38.0
    cam.rotation_euler = (Vector((0.0, 0.25, 0.55)) - cam.location).to_track_quat('-Z', 'Y').to_euler()

    scene.render.filepath = SHOWCASE_PNG
    bpy.ops.render.render(write_still=True)
    print("RENDERED CHIBI SMOOTH MONSTERS SHOWCASE:", SHOWCASE_PNG)


if __name__ == "__main__":
    process_all_monsters()
    render_chibi_monsters_showcase()
    print("ALL 12 MONSTERS CHIBIFIED, SMOOTHED & AQUA SLIME UPDATED!")
