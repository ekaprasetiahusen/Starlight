r"""
polish_nature_and_biomes.py — Smooths all 54 env_nature/ (26) + env_biomes/ (28) models
for cozy Chibi Starlight Tales aesthetics (weld doubles + smooth shading + weighted normals
+ subtle subsurf on mushrooms/bushes/rocks/cacti + gentle sunlit pastel palette lift),
AND colors env_ruins/animated_chest.glb (preserving its animation clip!).
"""
import bpy
import bmesh
import colorsys
import math
import os
import shutil

MODELS_ROOT = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\assets\models"
BACKUP_ROOT = r"C:\Users\ADMIN\.gemini\antigravity\brain\c8ebae8f-a587-4490-8603-fb2dfc257ab9\scratch\env_nature_biomes_before"

TARGET_DIRS = [
    "env_nature",
    os.path.join("env_biomes", "autumn"),
    os.path.join("env_biomes", "desert"),
    os.path.join("env_biomes", "snow"),
]

# Organic props & tree canopies that get clean 1-level Subsurf for buttery silhouettes!
SUBSURF_PREFIXES = ("mushroom_", "bush", "cactus_", "rock_", "commontree_", "birchtree_", "pinetree_", "willow_")


def ensure_backup():
    if os.path.exists(BACKUP_ROOT) and len(os.listdir(BACKUP_ROOT)) > 0:
        return
    os.makedirs(BACKUP_ROOT, exist_ok=True)
    for rel_dir in TARGET_DIRS:
        src_d = os.path.join(MODELS_ROOT, rel_dir)
        dst_d = os.path.join(BACKUP_ROOT, rel_dir)
        os.makedirs(dst_d, exist_ok=True)
        for fn in os.listdir(src_d):
            if fn.endswith(".glb"):
                shutil.copy2(os.path.join(src_d, fn), os.path.join(dst_d, fn))
    chest_src = os.path.join(MODELS_ROOT, "env_ruins", "animated_chest.glb")
    if os.path.exists(chest_src):
        os.makedirs(os.path.join(BACKUP_ROOT, "env_ruins"), exist_ok=True)
        shutil.copy2(chest_src, os.path.join(BACKUP_ROOT, "env_ruins", "animated_chest.glb"))
    print("Backed up 54 nature/biome models + animated_chest.glb")


def lift_pastel_materials():
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if not bsdf:
            continue
        # Only adjust direct solid Base Color materials (never break image textures if any)
        if bsdf.inputs["Base Color"].is_linked:
            bsdf.inputs["Roughness"].default_value = 0.72
            continue
        c = bsdf.inputs["Base Color"].default_value
        r, g, b = float(c[0]), float(c[1]), float(c[2])
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        # Keep pure snow/white crisp; gently lift dark greens, browns, rocks & autumn foliage!
        if v < 0.78:
            v = min(0.88, v * 1.28 + 0.08)
        if s > 0.08 and s < 0.85:
            s = min(0.88, s * 1.12)
        nr, ng, nb = colorsys.hsv_to_rgb(h, s, v)
        bsdf.inputs["Base Color"].default_value = (nr, ng, nb, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.74
        bsdf.inputs["Metallic"].default_value = 0.0


def polish_nature_file(rel_dir, fn):
    src = os.path.join(BACKUP_ROOT, rel_dir, fn)
    dst = os.path.join(MODELS_ROOT, rel_dir, fn)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)

    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    if not meshes:
        return

    do_subsurf = fn.lower().startswith(SUBSURF_PREFIXES)
    polys_b = sum(len(o.data.polygons) for o in meshes)

    for o in meshes:
        me = o.data
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if do_subsurf:
            cl = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
            for e in bm.edges:
                if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(55):
                    e[cl] = 0.45
        bm.to_mesh(me)
        bm.free()
        me.update()

        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active = o

        if fn.lower().startswith("grass"):
            for v in o.data.vertices:
                v.co.x *= 1.38
                v.co.y *= 1.38
                v.co.z *= 0.62
            o.data.update()

        if do_subsurf and len(o.data.polygons) < 3400:
            sub = o.modifiers.new("SmoothOrg", 'SUBSURF')
            sub.levels = 1
            sub.render_levels = 1
            bpy.ops.object.modifier_apply(modifier=sub.name)

        for p in o.data.polygons:
            p.use_smooth = True

        wn = o.modifiers.new("WNSmooth", 'WEIGHTED_NORMAL')
        wn.weight = 65
        wn.keep_sharp = False
        bpy.ops.object.modifier_apply(modifier=wn.name)

    lift_pastel_materials()

    bpy.ops.export_scene.gltf(
        filepath=dst,
        export_format='GLB',
        export_yup=True,
        export_materials='EXPORT',
        export_normals=True,
    )
    polys_a = sum(len(o.data.polygons) for o in meshes)
    print(f"SMOOTHED | {rel_dir}/{fn:28s} | Polys: {polys_b:4d} -> {polys_a:5d}")


def color_animated_chest():
    src = os.path.join(BACKUP_ROOT, "env_ruins", "animated_chest.glb")
    dst = os.path.join(MODELS_ROOT, "env_ruins", "animated_chest.glb")
    if not os.path.exists(src):
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)

    # Rich warm fantasy chest wood + gleaming gold trim (preserving existing animation clip!)
    m_wood = bpy.data.materials.new("Chest_WarmWood")
    b_w = m_wood.node_tree.nodes.get("Principled BSDF")
    b_w.inputs["Base Color"].default_value = (0.46, 0.25, 0.11, 1.0)
    b_w.inputs["Roughness"].default_value = 0.56

    m_gold = bpy.data.materials.new("Chest_GoldTrim")
    b_g = m_gold.node_tree.nodes.get("Principled BSDF")
    b_g.inputs["Base Color"].default_value = (1.00, 0.80, 0.24, 1.0)
    b_g.inputs["Metallic"].default_value = 0.82
    b_g.inputs["Roughness"].default_value = 0.24

    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    for idx, o in enumerate(meshes):
        for p in o.data.polygons:
            p.use_smooth = True
        o.data.materials.clear()
        # Assign gold to smaller lock/trim parts, warm wood to main chest body/lid
        if len(o.data.vertices) < 60 or idx == 2:
            o.data.materials.append(m_gold)
        else:
            o.data.materials.append(m_wood)

    bpy.ops.export_scene.gltf(
        filepath=dst,
        export_format='GLB',
        export_yup=True,
        export_materials='EXPORT',
        export_animations=True,
        export_normals=True,
    )
    print(f"FIXED COLOR | env_ruins/animated_chest.glb | Actions preserved: {len(bpy.data.actions)}")


ensure_backup()
total = 0
for rel_dir in TARGET_DIRS:
    dpath = os.path.join(BACKUP_ROOT, rel_dir)
    for fn in sorted(os.listdir(dpath)):
        if fn.endswith(".glb"):
            polish_nature_file(rel_dir, fn)
            total += 1
color_animated_chest()
print(f"\nDONE: {total} nature/biome models smoothed + animated_chest colored!")
