r"""
build_dragon_weapons.py — Builds 7 sculpted Mythic Dragon-themed 3D weapons (1 per Job weapon class + Dragon Shield)
AND normalizes the 8 oversized Quaternius .glb weapons to uniform KayKit scale (~1.2m-2.4m, grip pivot at origin).
  1) weapon_dragon_sword.glb      (Fighter / Crusader)
  2) weapon_dragon_shield.glb     (Crusader / Saint Off-Hand)
  3) weapon_dragon_greataxe.glb   (Warrior / Destroyer)
  4) weapon_dragon_bow.glb        (Ranger / Hawkeye)
  5) weapon_dragon_dagger.glb     (Assassin / Phantom)
  6) weapon_dragon_staff.glb      (Wizard / Starweaver)
  7) weapon_dragon_holy_staff.glb (Cleric / Saint)
"""
import bpy
import bmesh
import math
import os
from mathutils import Euler, Vector

ST_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales"
WEAP_DIR = os.path.join(ST_DIR, "assets", "models", "weapons")
os.makedirs(WEAP_DIR, exist_ok=True)


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgba, metal=0.6, rough=0.28, emit=None, emit_str=0.0):
    m = bpy.data.materials.new(name=name)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough
    if emit and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = emit
        bsdf.inputs["Emission Strength"].default_value = emit_str
    return m


def add_curved_blade(name, pts_xyz, widths, thicks, material, mirror_x=False):
    """Lofts a sleek diamond-section blade / dragon horn / dragon wing-rib along an arbitrary 3D polyline."""
    bm = bmesh.new()
    rings = []
    n = len(pts_xyz)
    for i, (pt, w, th) in enumerate(zip(pts_xyz, widths, thicks)):
        p = Vector(pt)
        if i < n - 1:
            tan = (Vector(pts_xyz[i + 1]) - p).normalized()
        else:
            tan = (p - Vector(pts_xyz[i - 1])).normalized()
        # Local frame perpendicular to tangent
        ref = Vector((0, 1, 0)) if abs(tan.y) < 0.9 else Vector((1, 0, 0))
        side = tan.cross(ref).normalized()
        up = side.cross(tan).normalized()
        v0 = bm.verts.new(p - side * (w * 0.5))
        v1 = bm.verts.new(p + up * (th * 0.5))
        v2 = bm.verts.new(p + side * (w * 0.5))
        v3 = bm.verts.new(p - up * (th * 0.5))
        rings.append((v0, v1, v2, v3))
    for i in range(n - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(4):
            k2 = (k + 1) % 4
            bm.faces.new((a[k], b[k], b[k2], a[k2]))
    # Cap ends
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    if mirror_x:
        for v in bm.verts:
            v.co.x = -v.co.x
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.data.materials.append(material)
    return o


def add_dragon_head_emblem(loc, scale_f, m_scale, m_gold, m_eye, rot_deg=(0, 0, 0)):
    """Sculpts a fierce stylized Dragon Head (angular brow, roaring jaw, fangs, swept ribbed horns, glowing eyes)."""
    parent = bpy.data.objects.new("DragonHeadEmblem", None)
    bpy.context.scene.collection.objects.link(parent)
    parent.location = loc
    parent.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    parent.scale = (scale_f, scale_f, scale_f)

    # Angular dragon cranium + brow ridge
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.125, location=(0, 0.01, 0.02))
    skull = bpy.context.active_object
    skull.name = "DragonSkull"
    skull.scale = (1.05, 1.25, 0.88)
    skull.data.materials.append(m_scale)
    skull.parent = parent

    # Upper snout ridge (sleek hexagonal tapered dragon muzzle pointing -Y)
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.105, radius2=0.042, depth=0.28, location=(0, -0.17, 0.01), rotation=(math.radians(92), 0, 0))
    snout = bpy.context.active_object
    snout.name = "DragonSnout"
    snout.scale = (0.92, 1.0, 0.68)
    snout.data.materials.append(m_scale)
    snout.parent = parent

    # Gold nasal crest & dorsal spike along snout
    crest = add_curved_blade(
        "DragonSnoutCrest",
        [(0, -0.27, 0.05), (0, -0.14, 0.095), (0, 0.02, 0.13), (0, 0.14, 0.18)],
        [0.028, 0.042, 0.052, 0.010],
        [0.030, 0.048, 0.062, 0.010],
        m_gold
    )
    crest.parent = parent

    # Roaring open lower jaw
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.075, radius2=0.026, depth=0.22, location=(0, -0.14, -0.095), rotation=(math.radians(118), 0, 0))
    jaw = bpy.context.active_object
    jaw.name = "DragonJaw"
    jaw.scale = (0.85, 1.0, 0.62)
    jaw.data.materials.append(m_gold)
    jaw.parent = parent

    # Twin swept ribbed dragon horns, cheek spikes, gleaming fangs & fierce glowing eyes
    for mir in (False, True):
        sx = -1 if mir else 1
        # Primary swept-back dragon horn
        horn = add_curved_blade(
            f"DragonHorn_{int(mir)}",
            [(0.065, 0.02, 0.07), (0.16, 0.14, 0.20), (0.24, 0.28, 0.34), (0.27, 0.40, 0.46)],
            [0.068, 0.052, 0.030, 0.006],
            [0.068, 0.052, 0.030, 0.006],
            m_gold, mirror_x=mir
        )
        horn.parent = parent
        # Secondary cheek horn
        cheek = add_curved_blade(
            f"DragonCheekHorn_{int(mir)}",
            [(0.085, -0.01, -0.02), (0.18, 0.09, -0.03), (0.25, 0.20, 0.02)],
            [0.042, 0.030, 0.006],
            [0.038, 0.026, 0.006],
            m_gold, mirror_x=mir
        )
        cheek.parent = parent
        # Gleaming upper fang
        bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.018, radius2=0.002, depth=0.075, location=(sx * 0.048, -0.23, -0.035), rotation=(math.radians(180), 0, 0))
        fang = bpy.context.active_object
        fang.name = f"DragonFang_{int(mir)}"
        fang.data.materials.append(m_gold)
        fang.parent = parent
        # Fierce slanted glowing dragon eye
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.026, location=(sx * 0.078, -0.105, 0.036))
        eye = bpy.context.active_object
        eye.name = f"DragonEye_{int(mir)}"
        eye.scale = (0.75, 1.35, 0.58)
        eye.rotation_euler = (0.0, math.radians(-18 * sx), math.radians(16 * sx))
        eye.data.materials.append(m_eye)
        eye.parent = parent
    return parent


def add_dragon_wings_motif(loc_z, span, m_gold, m_mem, y_off=0.0, pitch_up=0.30, thick=0.024):
    """Builds fierce scalloped webbed bat/dragon wings with bony leading edge, elbow talon, and 4 rib-supported membranes."""
    for mir in (False, True):
        # Leading bone arm (sweeps up to elbow then arches outward to sharp wingtip)
        arm_pts = [
            (0.05,        y_off, loc_z),
            (span * 0.42, y_off, loc_z + pitch_up * span * 1.05),
            (span * 0.80, y_off, loc_z + pitch_up * span * 0.96),
            (span * 1.06, y_off, loc_z + pitch_up * span * 0.42),
        ]
        add_curved_blade(
            f"DragonWingArm_{int(mir)}",
            arm_pts,
            [0.068, 0.054, 0.038, 0.009],
            [0.046, 0.038, 0.026, 0.008],
            m_gold, mirror_x=mir
        )
        # Sharp curved dragon thumb-claw spike at wing elbow
        ex, _, ez = arm_pts[1]
        add_curved_blade(
            f"DragonWingClaw_{int(mir)}",
            [(ex, y_off, ez), (ex + span * 0.08, y_off - 0.02, ez + span * 0.22), (ex + span * 0.14, y_off - 0.03, ez + span * 0.34)],
            [0.036, 0.022, 0.005],
            [0.032, 0.018, 0.005],
            m_gold, mirror_x=mir
        )

        # 3 wing-finger ribs fanning downward & outward from elbow/mid-arm
        ribs_tips = [
            (arm_pts[1], (span * 0.36, y_off, loc_z - span * 0.36)),
            (arm_pts[1], (span * 0.68, y_off, loc_z - span * 0.28)),
            (arm_pts[2], (span * 0.96, y_off, loc_z - span * 0.12)),
        ]
        for i, (p0, p1) in enumerate(ribs_tips):
            mid = ((p0[0] + p1[0]) * 0.52, y_off, (p0[2] + p1[2]) * 0.50 + 0.03)
            add_curved_blade(
                f"DragonWingRib_{int(mir)}_{i}",
                [p0, mid, p1],
                [0.032, 0.022, 0.006],
                [0.028, 0.018, 0.006],
                m_gold, mirror_x=mir
            )

        # Continuous scalloped dragon-wing membrane polygon (extruded solid for crisp double-sided shading!)
        root_bot = (0.06, y_off, loc_z - span * 0.16)
        t0 = ribs_tips[0][1]
        t1 = ribs_tips[1][1]
        t2 = ribs_tips[2][1]
        tip = arm_pts[3]
        # Scalloped inward notches between finger tips for unmistakable dragon-wing silhouette
        n0 = ((root_bot[0] + t0[0]) * 0.50, y_off, min(root_bot[2], t0[2]) + span * 0.14)
        n1 = ((t0[0] + t1[0]) * 0.50, y_off, (t0[2] + t1[2]) * 0.50 + span * 0.13)
        n2 = ((t1[0] + t2[0]) * 0.50, y_off, (t1[2] + t2[2]) * 0.50 + span * 0.12)
        n3 = ((t2[0] + tip[0]) * 0.50, y_off, (t2[2] + tip[2]) * 0.50 + span * 0.09)

        poly_pts = [arm_pts[0], arm_pts[1], arm_pts[2], tip, n3, t2, n2, t1, n1, t0, n0, root_bot]
        bm = bmesh.new()
        front_verts = [bm.verts.new(Vector(((-p[0] if mir else p[0]), p[1] - thick * 0.5, p[2]))) for p in poly_pts]
        back_verts  = [bm.verts.new(Vector(((-p[0] if mir else p[0]), p[1] + thick * 0.5, p[2]))) for p in poly_pts]
        bm.faces.new(front_verts)
        bm.faces.new(list(reversed(back_verts)))
        n_v = len(poly_pts)
        for k in range(n_v):
            k2 = (k + 1) % n_v
            bm.faces.new((front_verts[k], front_verts[k2], back_verts[k2], back_verts[k]))
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        me = bpy.data.meshes.new(f"DragonWingMembrane_{int(mir)}")
        bm.to_mesh(me); bm.free()
        mo = bpy.data.objects.new(f"DragonWingMembrane_{int(mir)}", me)
        bpy.context.scene.collection.objects.link(mo)
        mo.data.materials.append(m_mem)


def finish_and_export(filename, target_max_d=None):
    for o in bpy.data.objects:
        if o.type == 'MESH':
            for p in o.data.polygons:
                p.use_smooth = True
    bpy.context.view_layer.update()
    # Unparent while preserving world transform, apply transforms, export cleanly!
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o.parent is not None:
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
    for o in list(bpy.data.objects):
        if o.type == 'EMPTY':
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    for o in meshes:
        o.select_set(True)
    if meshes:
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    if target_max_d:
        pts = [v.co for o in meshes for v in o.data.vertices]
        dx = max(p.x for p in pts) - min(p.x for p in pts)
        dy = max(p.y for p in pts) - min(p.y for p in pts)
        dz = max(p.z for p in pts) - min(p.z for p in pts)
        cur = max(0.05, dx, dy, dz)
        sf = target_max_d / cur
        for o in meshes:
            for v in o.data.vertices:
                v.co *= sf
            o.data.update()

    out_p = os.path.join(WEAP_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=out_p, export_format='GLB', export_yup=True, export_materials='EXPORT')
    pts = [v.co for o in meshes for v in o.data.vertices]
    dx = max(p.x for p in pts) - min(p.x for p in pts)
    dy = max(p.y for p in pts) - min(p.y for p in pts)
    dz = max(p.z for p in pts) - min(p.z for p in pts)
    print(f"DRAGON WEAPON OK | {filename:28s} | Size: {dx:.2f} x {dy:.2f} x {dz:.2f} m")


# 1. Celestial Dragonblade (Sword — Fighter / Crusader)
def build_dragon_sword():
    clear()
    m_obs  = mat("DSword_Obsidian", (0.14, 0.14, 0.22, 1.0), 0.78, 0.24)
    m_crim = mat("DSword_Crimson",  (0.86, 0.14, 0.22, 1.0), 0.45, 0.24, (0.95, 0.20, 0.28, 1.0), 0.85)
    m_gold = mat("DSword_Gold",     (1.00, 0.78, 0.22, 1.0), 0.88, 0.18)
    m_glow = mat("DSword_Glow",     (0.32, 0.88, 1.00, 1.0), 0.10, 0.12, (0.35, 0.90, 1.00, 1.0), 2.4)

    # Grip centered at (0, 0, 0) + dragon claw pommel
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.044, depth=0.44, location=(0, 0, -0.04))
    g = bpy.context.active_object; g.name = "SwordGrip"; g.data.materials.append(m_obs)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.075, location=(0, 0, -0.28))
    pm = bpy.context.active_object; pm.name = "DragonPommel"; pm.data.materials.append(m_gold)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.048, location=(0, -0.04, -0.28))
    pg = bpy.context.active_object; pg.name = "DragonPommelGem"; pg.data.materials.append(m_glow)

    # Fierce dragon head & webbed dragon wings crossguard at z = 0.22
    add_dragon_head_emblem((0, -0.03, 0.26), 0.82, m_obs, m_gold, m_glow, rot_deg=(0, 0, 0))
    add_dragon_wings_motif(0.24, 0.48, m_gold, m_crim, pitch_up=0.34)

    # Tapered crystalline dragon blade + serrated side fangs + glowing crimson fuller spine
    add_curved_blade(
        "DragonBlade",
        [(0, 0, 0.24), (0, 0, 0.56), (0, 0, 1.18), (0, 0, 1.66), (0, 0, 1.94)],
        [0.26, 0.30, 0.25, 0.16, 0.012],
        [0.085, 0.072, 0.060, 0.042, 0.008],
        m_obs
    )
    add_curved_blade(
        "DragonBladeGlow",
        [(0, 0, 0.32), (0, 0, 0.96), (0, 0, 1.56), (0, 0, 1.86)],
        [0.095, 0.082, 0.052, 0.008],
        [0.100, 0.086, 0.056, 0.010],
        m_crim
    )
    # Twin golden blade-guard talons framing lower blade
    for mir in (False, True):
        add_curved_blade(
            f"SwordBladeTalon_{int(mir)}",
            [(0.11, 0, 0.36), (0.21, 0, 0.62), (0.16, 0, 0.82)],
            [0.055, 0.042, 0.008],
            [0.042, 0.030, 0.008],
            m_gold, mirror_x=mir
        )
    finish_and_export("weapon_dragon_sword.glb", target_max_d=2.08)


# 2. Aegis of the Starlight Dragon (Shield — Crusader / Saint Off-Hand)
def build_dragon_shield():
    clear()
    m_obs  = mat("DShield_Obsidian", (0.14, 0.16, 0.26, 1.0), 0.72, 0.28)
    m_gold = mat("DShield_Gold",     (1.00, 0.80, 0.22, 1.0), 0.88, 0.18)
    m_crim = mat("DShield_Crimson",  (0.84, 0.14, 0.22, 1.0), 0.42, 0.26, (0.92, 0.18, 0.26, 1.0), 0.65)
    m_glow = mat("DShield_Gem",      (0.32, 0.90, 1.00, 1.0), 0.10, 0.10, (0.35, 0.92, 1.00, 1.0), 2.5)

    # Hexagonal kite shield body + ornate gold rim
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.54, depth=0.10, location=(0, 0, 0), rotation=(math.radians(90), 0, 0))
    body = bpy.context.active_object; body.name = "ShieldBody"; body.scale = (0.86, 1.20, 1.0); body.data.materials.append(m_obs)
    bpy.ops.mesh.primitive_torus_add(major_segments=6, minor_segments=12, major_radius=0.54, minor_radius=0.055, location=(0, -0.02, 0), rotation=(math.radians(90), 0, 0))
    rim = bpy.context.active_object; rim.name = "ShieldRim"; rim.scale = (0.86, 1.20, 1.0); rim.data.materials.append(m_gold)

    # Bold sculpted Dragon Head + webbed dragon wings embossed on front (-Y)
    add_dragon_head_emblem((0, -0.10, 0.12), 1.08, m_gold, m_crim, m_glow, rot_deg=(0, 0, 0))
    add_dragon_wings_motif(0.10, 0.62, m_gold, m_crim, y_off=-0.06, pitch_up=0.38)
    # Radiant Starlight Dragon Core crystal below dragon head
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.115, location=(0, -0.10, -0.22))
    gem = bpy.context.active_object; gem.name = "DragonShieldGem"; gem.scale = (0.92, 0.65, 1.28); gem.data.materials.append(m_glow)
    finish_and_export("weapon_dragon_shield.glb", target_max_d=1.28)


# 3. Dragonfang Cleaver (Greataxe — Warrior / Destroyer)
def build_dragon_greataxe():
    clear()
    m_obs  = mat("DAxe_Obsidian", (0.14, 0.13, 0.20, 1.0), 0.78, 0.24)
    m_gold = mat("DAxe_Gold",     (1.00, 0.76, 0.20, 1.0), 0.88, 0.18)
    m_lava = mat("DAxe_Ember",    (1.00, 0.34, 0.10, 1.0), 0.32, 0.18, (1.00, 0.40, 0.10, 1.0), 2.1)
    m_eye  = mat("DAxe_Eye",      (1.00, 0.88, 0.22, 1.0), 0.10, 0.12, (1.00, 0.90, 0.25, 1.0), 2.5)

    # Long reinforced haft (grip at z=0) + dragon tail spike at pommel
    bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.050, depth=2.02, location=(0, 0, 0.65))
    haft = bpy.context.active_object; haft.name = "AxeHaft"; haft.data.materials.append(m_obs)
    for idx_r, rz in enumerate([-0.34, 0.18, 0.92, 1.58]):
        bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=10, major_radius=0.066, minor_radius=0.020, location=(0, 0, rz))
        rn = bpy.context.active_object; rn.name = f"AxeRing_{idx_r}"; rn.data.materials.append(m_gold)
    add_curved_blade("AxePommelSpike", [(0, 0, -0.34), (0, 0, -0.52)], [0.09, 0.008], [0.09, 0.008], m_gold)

    # Fierce dragon head roaring from the center of the axe hub
    add_dragon_head_emblem((0, -0.05, 1.38), 1.12, m_obs, m_gold, m_eye, rot_deg=(0, 0, 0))

    # Solid massive twin sweeping dragon-wing crescent axe blades (solid tapered plates, NO hollow bar!)
    for mir in (False, True):
        # Solid inner obsidian axe blade polygon (extruded with beveled sharp outer cutting edge!)
        outline = [
            (0.06, 1.54), (0.30, 1.66), (0.58, 1.84), (0.72, 1.60),
            (0.74, 1.36), (0.68, 1.10), (0.52, 0.90), (0.30, 1.06), (0.06, 1.18)
        ]
        bm = bmesh.new()
        front_v = []
        back_v = []
        for x, z in outline:
            # Thin to sharp edge at outer crescent (x > 0.50), thick near hub (x < 0.12)
            th = 0.012 if x > 0.50 else (0.042 if x > 0.25 else 0.068)
            px = -x if mir else x
            front_v.append(bm.verts.new(Vector((px, -th, z))))
            back_v.append(bm.verts.new(Vector((px, th, z))))
        bm.faces.new(front_v)
        bm.faces.new(list(reversed(back_v)))
        nv = len(outline)
        for k in range(nv):
            k2 = (k + 1) % nv
            bm.faces.new((front_v[k], front_v[k2], back_v[k2], back_v[k]))
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        me = bpy.data.meshes.new(f"DragonAxeBlade_{int(mir)}")
        bm.to_mesh(me); bm.free()
        bo = bpy.data.objects.new(f"DragonAxeBlade_{int(mir)}", me)
        bpy.context.scene.collection.objects.link(bo)
        bo.data.materials.append(m_obs)

        # Glowing fiery molten crescent cutting edge along outer arc
        add_curved_blade(
            f"DragonAxeLavaEdge_{int(mir)}",
            [(0.52, 0, 1.82), (0.73, 0, 1.60), (0.76, 0, 1.36), (0.70, 0, 1.10), (0.50, 0, 0.89)],
            [0.06, 0.095, 0.105, 0.090, 0.045],
            [0.028, 0.032, 0.034, 0.030, 0.022],
            m_lava, mirror_x=mir
        )
        # Golden dragon-wing skeletal ribs embossed across blade face
        add_curved_blade(
            f"DragonAxeRibUp_{int(mir)}",
            [(0.08, -0.05, 1.44), (0.34, -0.04, 1.60), (0.58, -0.02, 1.78)],
            [0.045, 0.036, 0.010], [0.035, 0.026, 0.010], m_gold, mirror_x=mir
        )
        add_curved_blade(
            f"DragonAxeRibLow_{int(mir)}",
            [(0.08, -0.05, 1.28), (0.34, -0.04, 1.16), (0.54, -0.02, 0.96)],
            [0.042, 0.032, 0.010], [0.032, 0.024, 0.010], m_gold, mirror_x=mir
        )

    # Top dragon horn spear spike
    add_curved_blade("AxeTopSpike", [(0, 0, 1.56), (0, 0, 1.94)], [0.13, 0.010], [0.09, 0.010], m_gold)
    finish_and_export("weapon_dragon_greataxe.glb", target_max_d=2.18)


# 4. Draconic Starbow (Bow — Ranger / Hawkeye)
def build_dragon_bow():
    clear()
    m_obs  = mat("DBow_Obsidian", (0.16, 0.14, 0.24, 1.0), 0.72, 0.26)
    m_gold = mat("DBow_Gold",     (1.00, 0.80, 0.24, 1.0), 0.86, 0.18)
    m_crim = mat("DBow_Crimson",  (0.86, 0.16, 0.28, 1.0), 0.42, 0.24, (0.92, 0.20, 0.34, 1.0), 0.85)
    m_str  = mat("DBow_String",   (0.40, 0.92, 1.00, 1.0), 0.10, 0.12, (0.42, 0.94, 1.00, 1.0), 2.5)

    # Central grip + fierce dragon crest
    bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.046, depth=0.34, location=(0, 0, 0))
    bg = bpy.context.active_object; bg.name = "BowGrip"; bg.data.materials.append(m_obs)
    add_dragon_head_emblem((0, -0.08, 0.0), 0.82, m_gold, m_crim, m_str, rot_deg=(0, 0, 0))

    # Sweeping recurve dragon-wing limbs (+Z and -Z) with webbed crimson fin blades
    for sz in (-1, 1):
        pts = [(0, 0.0, sz * 0.12), (0, -0.24, sz * 0.48), (0, -0.16, sz * 0.82), (0, 0.14, sz * 1.04)]
        add_curved_blade(f"BowLimb_{sz}", pts, [0.10, 0.13, 0.085, 0.018], [0.085, 0.095, 0.065, 0.015], m_obs)
        pts_g = [(0, -0.06, sz * 0.18), (0, -0.36, sz * 0.52), (0, -0.28, sz * 0.82)]
        add_curved_blade(f"BowRidge_{sz}", pts_g, [0.065, 0.10, 0.016], [0.045, 0.055, 0.012], m_gold)
        pts_c = [(0, -0.18, sz * 0.34), (0, -0.46, sz * 0.66)]
        add_curved_blade(f"BowHorn_{sz}", pts_c, [0.075, 0.012], [0.032, 0.010], m_crim)
        # Small webbed dragon fin on outer curve of each limb
        bm = bmesh.new()
        fp = [(0, -0.14, sz * 0.24), (0, -0.34, sz * 0.50), (0, -0.44, sz * 0.64), (0, -0.24, sz * 0.72), (0, -0.18, sz * 0.46)]
        fv = [bm.verts.new(Vector((-0.012, y, z))) for _, y, z in fp]
        bv = [bm.verts.new(Vector((0.012, y, z))) for _, y, z in fp]
        bm.faces.new(fv); bm.faces.new(list(reversed(bv)))
        for k in range(len(fp)):
            k2 = (k + 1) % len(fp)
            bm.faces.new((fv[k], fv[k2], bv[k2], bv[k]))
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        me = bpy.data.meshes.new(f"BowDragonFin_{sz}")
        bm.to_mesh(me); bm.free()
        fo = bpy.data.objects.new(f"BowDragonFin_{sz}", me)
        bpy.context.scene.collection.objects.link(fo)
        fo.data.materials.append(m_crim)

    # Glowing starlight bowstring connecting tips
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.011, depth=2.06, location=(0, 0.14, 0.0))
    st = bpy.context.active_object; st.name = "BowString"; st.data.materials.append(m_str)
    finish_and_export("weapon_dragon_bow.glb", target_max_d=2.04)


# 5. Twin Dragonclaw Fang (Dagger — Assassin / Phantom)
def build_dragon_dagger():
    clear()
    m_obs  = mat("DDag_Obsidian", (0.14, 0.12, 0.22, 1.0), 0.80, 0.22)
    m_vio  = mat("DDag_Violet",   (0.64, 0.24, 0.96, 1.0), 0.35, 0.18, (0.68, 0.28, 1.00, 1.0), 1.8)
    m_gold = mat("DDag_Gold",     (1.00, 0.80, 0.24, 1.0), 0.86, 0.18)

    bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.040, depth=0.32, location=(0, 0, -0.04))
    dg = bpy.context.active_object; dg.name = "DaggerGrip"; dg.data.materials.append(m_obs)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.060, location=(0, 0, -0.21))
    dp = bpy.context.active_object; dp.name = "DaggerPommelGem"; dp.data.materials.append(m_vio)
    add_curved_blade("DaggerPommelTail", [(0, 0, -0.22), (0, 0, -0.35)], [0.055, 0.008], [0.055, 0.008], m_gold)

    # Fierce dragon skull hilt + webbed dragon-wing claw guards
    add_dragon_head_emblem((0, -0.02, 0.17), 0.68, m_obs, m_gold, m_vio, rot_deg=(0, 0, 0))
    add_dragon_wings_motif(0.16, 0.34, m_gold, m_vio, pitch_up=0.38, thick=0.020)

    # Curved wicked dragon-fang blade!
    add_curved_blade(
        "DragonFangBlade",
        [(0, 0, 0.16), (0.04, 0, 0.45), (0.13, 0, 0.78), (0.04, 0, 1.06), (-0.06, 0, 1.26)],
        [0.19, 0.21, 0.17, 0.095, 0.010],
        [0.062, 0.052, 0.042, 0.032, 0.008],
        m_obs
    )
    add_curved_blade(
        "DragonFangEdge",
        [(0.06, 0, 0.22), (0.12, 0, 0.50), (0.19, 0, 0.80), (0.09, 0, 1.08), (-0.04, 0, 1.24)],
        [0.055, 0.065, 0.055, 0.032, 0.008],
        [0.042, 0.036, 0.030, 0.022, 0.006],
        m_vio
    )
    finish_and_export("weapon_dragon_dagger.glb", target_max_d=1.38)


# 6. Starweaver Dragon Scepter (Magic Staff — Wizard / Starweaver)
def build_dragon_staff():
    clear()
    m_obs  = mat("DStaff_Obsidian", (0.18, 0.18, 0.32, 1.0), 0.74, 0.24)
    m_gold = mat("DStaff_Gold",     (1.00, 0.80, 0.24, 1.0), 0.88, 0.18)
    m_orb  = mat("DStaff_Orb",      (0.32, 0.90, 1.00, 1.0), 0.10, 0.08, (0.35, 0.92, 1.00, 1.0), 2.8)
    m_vio  = mat("DStaff_Astral",   (0.58, 0.34, 1.00, 1.0), 0.25, 0.16, (0.62, 0.36, 1.00, 1.0), 1.6)

    # Graceful curved dragon-spine staff shaft + golden scale collars so shaft pops clearly!
    add_curved_blade(
        "StaffShaft",
        [(0, 0, -0.78), (0.03, 0, -0.15), (-0.02, 0, 0.45), (0.02, 0, 1.05), (0, 0, 1.38)],
        [0.072, 0.082, 0.085, 0.095, 0.118],
        [0.072, 0.082, 0.085, 0.095, 0.118],
        m_obs
    )
    for idx_r, rz in enumerate([-0.74, -0.20, 0.42, 1.02, 1.32]):
        bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=10, major_radius=0.068, minor_radius=0.018, location=(0, 0, rz))
        rn = bpy.context.active_object; rn.name = f"StaffRing_{idx_r}"; rn.data.materials.append(m_gold)

    # Roaring Dragon head & soaring webbed dragon wings cradling the levitating Starlight Orb!
    add_dragon_head_emblem((0, -0.04, 1.38), 1.00, m_gold, m_obs, m_orb, rot_deg=(0, 0, 0))
    add_dragon_wings_motif(1.44, 0.62, m_gold, m_vio, pitch_up=0.48)

    # Prominent floating cyan dragon crystal orb + twin nested golden astral rings
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=0.18, location=(0, 0, 1.70))
    orb = bpy.context.active_object; orb.name = "DragonAstralOrb"; orb.data.materials.append(m_orb)
    bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=12, major_radius=0.27, minor_radius=0.022, location=(0, 0, 1.70), rotation=(math.radians(72), math.radians(24), 0))
    r1 = bpy.context.active_object; r1.name = "AstralHaloOuter"; r1.data.materials.append(m_gold)
    bpy.ops.mesh.primitive_torus_add(major_segments=28, minor_segments=10, major_radius=0.22, minor_radius=0.015, location=(0, 0, 1.70), rotation=(math.radians(105), math.radians(-30), 0))
    r2 = bpy.context.active_object; r2.name = "AstralHaloInner"; r2.data.materials.append(m_vio)
    finish_and_export("weapon_dragon_staff.glb", target_max_d=2.44)


# 7. Celestial Wyrm Crosier (Holy Staff — Cleric / Saint)
def build_dragon_holy_staff():
    clear()
    m_ivory = mat("DHoly_Ivory", (0.96, 0.95, 0.92, 1.0), 0.18, 0.26)
    m_gold  = mat("DHoly_Gold",  (1.00, 0.82, 0.26, 1.0), 0.88, 0.16, (1.00, 0.82, 0.28, 1.0), 0.40)
    m_sun   = mat("DHoly_Sun",   (1.00, 0.94, 0.56, 1.0), 0.10, 0.10, (1.00, 0.92, 0.48, 1.0), 2.8)
    m_cyan  = mat("DHoly_Cyan",  (0.45, 0.92, 1.00, 1.0), 0.10, 0.12, (0.48, 0.94, 1.00, 1.0), 2.0)

    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.046, depth=2.06, location=(0, 0, 0.32))
    hs = bpy.context.active_object; hs.name = "HolyStaffShaft"; hs.data.materials.append(m_ivory)
    for idx_r, rz in enumerate([-0.68, 0.0, 0.72, 1.28]):
        bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=10, major_radius=0.066, minor_radius=0.020, location=(0, 0, rz))
        rn = bpy.context.active_object; rn.name = f"HolyRing_{idx_r}"; rn.data.materials.append(m_gold)

    # Radiant angel-dragon webbed wings + fierce golden dragon head + sunburst halo & sun crystal!
    add_dragon_head_emblem((0, -0.04, 1.34), 0.94, m_gold, m_ivory, m_cyan, rot_deg=(0, 0, 0))
    add_dragon_wings_motif(1.42, 0.60, m_gold, m_ivory, pitch_up=0.52)

    bpy.ops.mesh.primitive_torus_add(major_segments=36, minor_segments=14, major_radius=0.28, minor_radius=0.028, location=(0, 0, 1.66), rotation=(math.radians(90), 0, 0))
    hl = bpy.context.active_object; hl.name = "HolySunHalo"; hl.data.materials.append(m_gold)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=0.155, location=(0, 0, 1.66))
    sc = bpy.context.active_object; sc.name = "DragonSunCore"; sc.data.materials.append(m_sun)
    finish_and_export("weapon_dragon_holy_staff.glb", target_max_d=2.42)


# Also normalize the 8 oversized Quaternius .glb weapons so ALL 60 weapons match KayKit scale!
OVERSIZED_TARGETS = {
    "claymore.glb":             2.25,
    "axe_double.glb":           2.15,
    "sword_golden.glb":         2.05,
    "bow_evil.glb":             2.05,
    "scythe.glb":               2.55,
    "bow_golden.glb":           2.00,
    "hammer_double.glb":        1.95,
    "shield_celtic_golden.glb": 1.30,
}


def normalize_8_oversized_weapons():
    for fn, target_d in OVERSIZED_TARGETS.items():
        path = os.path.join(WEAP_DIR, fn)
        if not os.path.exists(path):
            continue
        clear()
        bpy.ops.import_scene.gltf(filepath=path)
        meshes = [o for o in bpy.data.objects if o.type == 'MESH']
        if not meshes:
            continue
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        pts = [v.co for o in meshes for v in o.data.vertices]
        dx = max(p.x for p in pts) - min(p.x for p in pts)
        dy = max(p.y for p in pts) - min(p.y for p in pts)
        dz = max(p.z for p in pts) - min(p.z for p in pts)
        cur = max(0.05, dx, dy, dz)
        sf = target_d / cur
        for o in meshes:
            for v in o.data.vertices:
                v.co *= sf
            o.data.update()
        bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True, export_materials='EXPORT')
        print(f"NORMALIZED | {fn:26s} | {cur:.2f}m -> {target_d:.2f}m")


if __name__ == "__main__":
    print("=== BUILDING 7 MYTHIC DRAGON WEAPONS ===")
    build_dragon_sword()
    build_dragon_shield()
    build_dragon_greataxe()
    build_dragon_bow()
    build_dragon_dagger()
    build_dragon_staff()
    build_dragon_holy_staff()
    print("=== NORMALIZING 8 OVERSIZED QUATERNIUS WEAPONS ===")
    normalize_8_oversized_weapons()
    print("ALL 7 DRAGON WEAPONS BUILT + 8 OVERSIZED WEAPONS NORMALIZED!")
