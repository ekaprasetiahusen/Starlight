r"""
build_elite_fierce_monsters.py — Copies each of the 12 chibi smooth base monsters in assets/models/monsters/
and creates a stronger, fiercer, recolored + horned/crowned/crystal-crested Elite variant (+12 new GLBs -> 24 total!):
  1.  slime.glb       -> slime_crimson.glb       (Crimson Magma King Slime + golden-red spiky crown)
  2.  frog.glb        -> frog_venom.glb          (Venom Emperor Frog — toxic purple/neon green + dorsal spikes)
  3.  rat.glb         -> rat_shadow.glb          (Shadow Fang Rat — obsidian-violet + crimson crystal horn)
  4.  snake.glb       -> snake_flame.glb         (Inferno Cobra — magma red & obsidian + twin flame horns)
  5.  snake_boss.glb  -> snake_boss_abyss.glb    (Abyssal Hydra Viper — void purple/magenta + dark horn crown)
  6.  spider.glb      -> spider_frost.glb        (Frostfang Widow — glacial cyan/white + dorsal ice crystals)
  7.  wasp.glb        -> wasp_crimson.glb        (Bloodstinger Hornet — blood red/black + glowing orange wings/horns)
  8.  bat.glb         -> bat_blood.glb           (Crimson Vampire Bat — blood red/black-gold + demon horns)
  9.  skeleton.glb    -> skeleton_lord.glb       (Death Knight Skeleton — dark obsidian bones + glowing blue eyes + dark helm horns)
  10. dragon.glb      -> dragon_celestial.glb    (Celestial Starlight Dragon — white-gold-cyan cosmic + golden crown & star halo)
  11. puglin.glb      -> puglin_berserker.glb    (Crimson Berserker Puglin — fierce red-bronze skin + demon horns)
  12. imp.glb         -> imp_overlord.glb        (Abyssal Imp Overlord — void purple-black skin + curved overlord horns)

Preserves 100% of animations, bones, and smooth chibi geometry, and renders a 1280x720 showcase for visual inspection!
"""
import bpy
import math
import numpy as np
import os
import sys
from mathutils import Euler, Vector

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_DIR, "Starlight Tales")
MOB_DIR = os.path.join(ST_DIR, "assets", "models", "monsters")
SHOWCASE_PNG = r"C:\Users\ADMIN\.gemini\antigravity\brain\f1836dfd-7f3d-4570-bc1d-fee5e704b983\starlight_tales_monsters_12_elite_fierce.png"

sys.path.insert(0, os.path.join(ST_DIR, "tools"))
from chibify_and_smooth_monsters import clean_icospheres, scale_translation_fcurves


def make_mat(name, base_rgba, metallic=0.15, roughness=0.28, emit_rgb=None, emit_str=0.0):
    m = bpy.data.materials.new(name=name)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = base_rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if emit_rgb and emit_str > 0:
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (emit_rgb[0], emit_rgb[1], emit_rgb[2], 1.0)
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = emit_str
    return m


def find_bone(arm, keywords):
    if not arm:
        return None
    for kw in keywords:
        for b in arm.data.bones:
            if kw in b.name.lower() and "end" not in b.name.lower():
                return b
    return arm.data.bones[0] if len(arm.data.bones) > 0 else None


def attach_to_bone_world(obj, arm, bone, world_pos, world_rot_deg=(0, 0, 0)):
    """Parents an ornament cleanly to a bone at exact world position & orientation."""
    obj.parent = arm
    obj.parent_type = 'BONE'
    obj.parent_bone = bone.name
    obj.matrix_parent_inverse.identity()
    inv_r = bone.matrix_local.to_3x3().inverted()
    obj.location = inv_r @ (Vector(world_pos) - bone.tail_local)
    obj.rotation_euler = (inv_r @ Euler(tuple(math.radians(a) for a in world_rot_deg), 'XYZ').to_matrix()).to_euler()


def recolor_textured_mob(variant):
    """Recolor packed BaseColor & Emissive textures of puglin / imp via numpy + img.pack()."""
    done = set()
    for mat in bpy.data.materials:
        if not mat.node_tree:
            continue
        for n in mat.node_tree.nodes:
            if n.type != 'TEX_IMAGE' or not n.image or n.image.name in done:
                continue
            lname = n.image.name.lower()
            if "normal" in lname or "orm" in lname:
                continue
            done.add(n.image.name)
            img = n.image
            if img.size[0] == 0:
                continue
            px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
            r, g, b = px[:, 0], px[:, 1], px[:, 2]
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            if variant == "puglin_berserker":
                if "emissive" in lname:
                    px[:, 0] = np.clip(lum * 1.8 + 0.2, 0.0, 1.0)
                    px[:, 1] = np.clip(lum * 0.7, 0.0, 1.0)
                    px[:, 2] = np.clip(lum * 0.1, 0.0, 1.0)
                else:
                    # Transform goblin green -> fierce crimson-bronze war paint!
                    px[:, 0] = np.clip(lum * 1.45 + 0.12, 0.0, 1.0)
                    px[:, 1] = np.clip(lum * 0.34 + 0.02, 0.0, 1.0)
                    px[:, 2] = np.clip(lum * 0.22 + 0.02, 0.0, 1.0)
            elif variant == "imp_overlord":
                if "emissive" in lname:
                    px[:, 0] = np.clip(lum * 0.4, 0.0, 1.0)
                    px[:, 1] = np.clip(lum * 1.4 + 0.15, 0.0, 1.0)
                    px[:, 2] = np.clip(lum * 1.8 + 0.2, 0.0, 1.0)
                else:
                    # Transform red imp -> dark abyssal obsidian-violet overlord!
                    px[:, 0] = np.clip(lum * 0.52 + 0.06, 0.0, 1.0)
                    px[:, 1] = np.clip(lum * 0.16 + 0.02, 0.0, 1.0)
                    px[:, 2] = np.clip(lum * 0.85 + 0.12, 0.0, 1.0)
            img.pixels.foreach_set(px.ravel())
            img.update()
            img.pack()


def recolor_bsdf_mob(out_fn):
    """Apply fierce distinct color palettes + glowing menacing eyes to Quaternius BSDF materials."""
    palettes = {
        "slime_crimson.glb": {
            "body": ((0.96, 0.18, 0.14, 1.0), 0.12, (1.0, 0.28, 0.10), 0.38),
            "eye":  ((1.0, 0.85, 0.12, 1.0),  0.08, (1.0, 0.82, 0.10), 2.2),
        },
        "frog_venom.glb": {
            "body":   ((0.44, 0.12, 0.62, 1.0), 0.25, (0.35, 0.05, 0.55), 0.14),
            "accent": ((0.32, 0.96, 0.28, 1.0), 0.22, (0.30, 1.0, 0.25),  0.85),
            "eye":    ((1.0, 0.14, 0.22, 1.0),  0.10, (1.0, 0.12, 0.18),  2.0),
        },
        "rat_shadow.glb": {
            "body":   ((0.14, 0.10, 0.20, 1.0), 0.38, (0.12, 0.05, 0.22), 0.12),
            "accent": ((0.48, 0.12, 0.30, 1.0), 0.32, (0.45, 0.08, 0.22), 0.35),
            "eye":    ((1.0, 0.12, 0.16, 1.0),  0.10, (1.0, 0.10, 0.14),  2.4),
        },
        "snake_flame.glb": {
            "body":   ((0.82, 0.14, 0.10, 1.0), 0.26, (0.95, 0.22, 0.05), 0.22),
            "belly":  ((0.98, 0.72, 0.16, 1.0), 0.22, (1.0, 0.65, 0.12),  0.45),
            "eye":    ((1.0, 0.86, 0.14, 1.0),  0.08, (1.0, 0.78, 0.10),  2.2),
        },
        "snake_boss_abyss.glb": {
            "body":   ((0.16, 0.08, 0.28, 1.0), 0.26, (0.28, 0.08, 0.52), 0.22),
            "belly":  ((0.78, 0.16, 0.88, 1.0), 0.22, (0.85, 0.20, 1.0),  0.65),
            "eye":    ((1.0, 0.18, 0.45, 1.0),  0.08, (1.0, 0.18, 0.45),  2.4),
        },
        "spider_frost.glb": {
            "body":   ((0.18, 0.58, 0.88, 1.0), 0.20, (0.18, 0.62, 1.0),  0.22),
            "accent": ((0.84, 0.96, 1.0, 1.0),  0.18, (0.60, 0.92, 1.0),  0.45),
            "eye":    ((0.40, 0.96, 1.0, 1.0),  0.08, (0.35, 0.95, 1.0),  2.6),
        },
        "wasp_crimson.glb": {
            "body":   ((0.76, 0.08, 0.12, 1.0), 0.24, (0.85, 0.12, 0.10), 0.25),
            "dark":   ((0.10, 0.08, 0.12, 1.0), 0.30, None,               0.0),
            "wing":   ((1.0, 0.52, 0.14, 1.0),  0.14, (1.0, 0.48, 0.12),  1.1),
        },
        "bat_blood.glb": {
            "body":   ((0.58, 0.06, 0.12, 1.0), 0.30, (0.52, 0.04, 0.08), 0.18),
            "belly":  ((0.18, 0.08, 0.12, 1.0), 0.35, None,               0.0),
            "eye":    ((1.0, 0.18, 0.14, 1.0),  0.08, (1.0, 0.15, 0.12),  2.5),
        },
        "skeleton_lord.glb": {
            "body":   ((0.18, 0.18, 0.24, 1.0), 0.42, (0.10, 0.12, 0.22), 0.10),
            "eye":    ((0.28, 0.85, 1.0, 1.0),  0.08, (0.28, 0.85, 1.0),  2.8),
        },
        "dragon_celestial.glb": {
            "body":   ((0.92, 0.95, 1.0, 1.0),  0.22, (0.45, 0.72, 1.0),  0.22),
            "belly":  ((1.0, 0.82, 0.28, 1.0),  0.20, (1.0, 0.78, 0.22),  0.55),
            "wing":   ((0.46, 0.34, 0.94, 1.0), 0.22, (0.42, 0.38, 1.0),  0.55),
        },
    }
    pal = palettes.get(out_fn)
    if not pal:
        return

    mats = [m for m in bpy.data.materials if m.node_tree]
    for idx, mat in enumerate(mats):
        bsdf = next((n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if not bsdf:
            continue
        bc = bsdf.inputs["Base Color"].default_value
        ln = mat.name.lower()
        lum = 0.299 * bc[0] + 0.587 * bc[1] + 0.114 * bc[2]

        # Classify material role cleanly by existing color/name
        role = "body"
        if "eye" in ln or (out_fn == "slime_crimson.glb" and lum < 0.20):
            role = "eye"
        elif "wing" in ln or (out_fn == "wasp_crimson.glb" and bc[2] > bc[0] + 0.15):
            role = "wing"
        elif out_fn == "wasp_crimson.glb" and lum < 0.20:
            role = "dark"
        elif out_fn in ("snake_flame.glb", "snake_boss_abyss.glb") and (bc[0] > 0.65 and bc[1] > 0.55):
            role = "eye"
        elif out_fn in ("snake_flame.glb", "snake_boss_abyss.glb") and (bc[0] > 0.55 and bc[1] < 0.35):
            role = "eye"
        elif out_fn in ("snake_flame.glb", "snake_boss_abyss.glb") and lum > 0.58:
            role = "belly"
        elif out_fn == "bat_blood.glb" and (bc[0] > 0.55 and bc[1] > 0.45):
            role = "belly"
        elif out_fn == "dragon_celestial.glb" and (bc[0] > 0.45 and bc[1] > 0.35 and bc[2] < 0.25):
            role = "belly"
        elif out_fn == "dragon_celestial.glb" and idx == 1:
            role = "wing"
        elif out_fn in ("frog_venom.glb", "rat_shadow.glb", "spider_frost.glb") and (bc[0] > bc[1] + 0.22):
            role = "eye"
        elif out_fn in ("frog_venom.glb", "rat_shadow.glb", "spider_frost.glb") and idx > 0 and "accent" in pal:
            role = "accent"

        rgba, rough, emit_rgb, emit_str = pal.get(role, pal["body"])
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = rough
        if "Coat Weight" in bsdf.inputs:
            bsdf.inputs["Coat Weight"].default_value = 0.75 if "slime" in out_fn else 0.35
        if emit_rgb and emit_str > 0:
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (emit_rgb[0], emit_rgb[1], emit_rgb[2], 1.0)
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = emit_str
        else:
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = 0.0


def add_fierce_ornaments(arm, meshes, out_fn):
    """Adds fierce bone-parented 3D horns, spiky crowns, dorsal ice crystals, or celestial star halos!"""
    if not arm or not meshes:
        return
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    max_z = max(p.z for p in pts)
    min_z = min(p.z for p in pts)
    h = max(0.3, max_z - min_z)
    cx = 0.5 * (min(p.x for p in pts) + max(p.x for p in pts))
    cy = 0.5 * (min(p.y for p in pts) + max(p.y for p in pts))

    head_b = find_bone(arm, ["head", "skull", "neck", "spine", "root", "body"])
    body_b = find_bone(arm, ["spine_02", "spine", "chest", "abdomen", "body", "root"])
    hp = head_b.tail_local if head_b else Vector((cx, cy, max_z - 0.1))

    m_gold   = make_mat("EliteGold",    (1.0, 0.80, 0.22, 1.0), 0.85, 0.18, (1.0, 0.76, 0.18), 0.8)
    m_crim   = make_mat("EliteCrimson", (0.95, 0.14, 0.16, 1.0), 0.35, 0.22, (1.0, 0.22, 0.12), 1.3)
    m_void   = make_mat("EliteVoid",    (0.75, 0.16, 1.0, 1.0),  0.40, 0.20, (0.82, 0.20, 1.0), 1.6)
    m_ice    = make_mat("EliteIce",     (0.45, 0.94, 1.0, 1.0),  0.15, 0.10, (0.38, 0.92, 1.0), 1.5)
    m_dark   = make_mat("EliteObsidian",(0.14, 0.12, 0.18, 1.0), 0.70, 0.25, (0.35, 0.08, 0.12), 0.3)
    m_neon   = make_mat("EliteVenom",   (0.32, 1.0, 0.28, 1.0),  0.20, 0.18, (0.32, 1.0, 0.25), 1.5)

    def add_twin_horns(bone, origin, spread_x, z_off, y_off, rad, length, tilt_y, tilt_x, mat):
        for sgn in (-1, 1):
            bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=rad, radius2=rad * 0.08, depth=length)
            c = bpy.context.active_object
            c.name = f"EliteHorn_{sgn}"
            c.data.materials.append(mat)
            c.data.polygons.foreach_set("use_smooth", [True] * len(c.data.polygons))
            attach_to_bone_world(
                c, arm, bone,
                (origin.x + sgn * spread_x, origin.y + y_off, origin.z + z_off),
                (tilt_x, sgn * tilt_y, 0.0)
            )

    if out_fn == "slime_crimson.glb":
        # Royal Spiky Crown sitting neatly on top of Crimson Magma King Slime!
        bpy.ops.mesh.primitive_torus_add(major_radius=0.22, minor_radius=0.04)
        band = bpy.context.active_object; band.data.materials.append(m_gold)
        attach_to_bone_world(band, arm, head_b, (cx, cy, max_z - 0.03), (0, 0, 0))
        for i in range(6):
            ang = i * (math.tau / 6.0)
            bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.055, radius2=0.008, depth=0.18)
            sp = bpy.context.active_object; sp.data.materials.append(m_crim if i % 2 else m_gold)
            attach_to_bone_world(sp, arm, head_b, (cx + math.cos(ang) * 0.21, cy + math.sin(ang) * 0.21, max_z + 0.06), (0, 0, 0))

    elif out_fn == "frog_venom.glb":
        # Glowing neon-venom dorsal crystal spikes along back!
        for i, yoff in enumerate([-0.12, 0.04, 0.20]):
            bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.06, radius2=0.01, depth=0.18 - i * 0.02)
            sp = bpy.context.active_object; sp.data.materials.append(m_neon)
            attach_to_bone_world(sp, arm, body_b, (cx, cy + yoff, max_z - 0.06), (-18, 0, 0))

    elif out_fn == "rat_shadow.glb":
        # Crimson shadow forehead crystal horn!
        bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.05, radius2=0.008, depth=0.18)
        sp = bpy.context.active_object; sp.data.materials.append(m_crim)
        attach_to_bone_world(sp, arm, head_b, (hp.x, hp.y - 0.06, max_z - 0.02), (24, 0, 0))

    elif out_fn == "snake_flame.glb":
        add_twin_horns(head_b, Vector((cx, hp.y, max_z)), 0.14, -0.02, 0.02, 0.055, 0.24, 28, -18, m_gold)

    elif out_fn == "snake_boss_abyss.glb":
        add_twin_horns(head_b, Vector((cx, hp.y, max_z)), 0.24, 0.02, 0.04, 0.085, 0.42, 34, -22, m_void)
        bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.075, radius2=0.01, depth=0.34)
        mid = bpy.context.active_object; mid.data.materials.append(m_crim)
        attach_to_bone_world(mid, arm, head_b, (cx, hp.y, max_z + 0.06), (-15, 0, 0))

    elif out_fn == "spider_frost.glb":
        # Cluster of 3 glowing glacial ice crystals on spider's back!
        for dx, dy, dp, rx, ry in [(0.0, 0.16, 0.30, -18, 0), (-0.14, 0.18, 0.24, -12, -26), (0.14, 0.18, 0.24, -12, 26)]:
            bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.065, radius2=0.012, depth=dp)
            cr = bpy.context.active_object; cr.data.materials.append(m_ice)
            attach_to_bone_world(cr, arm, body_b, (cx + dx, cy + dy, max_z - 0.04), (rx, ry, 0))

    elif out_fn == "wasp_crimson.glb":
        add_twin_horns(head_b, Vector((cx, hp.y, max_z)), 0.10, -0.04, -0.04, 0.04, 0.20, 26, 22, m_crim)

    elif out_fn == "bat_blood.glb":
        add_twin_horns(head_b, Vector((cx, hp.y, max_z)), 0.12, -0.08, 0.0, 0.045, 0.22, 25, -10, m_gold)

    elif out_fn == "skeleton_lord.glb":
        # Fierce dark-knight twin horns + glowing cyan eye orbs inside skull sockets!
        add_twin_horns(head_b, Vector((cx, hp.y, max_z)), 0.20, -0.06, 0.0, 0.065, 0.34, 38, -14, m_dark)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.22, minor_radius=0.03)
        circ = bpy.context.active_object; circ.data.materials.append(m_gold)
        attach_to_bone_world(circ, arm, head_b, (cx, hp.y, max_z - 0.08), (0, 0, 0))

    elif out_fn == "dragon_celestial.glb":
        # Grand golden starlight twin horns + radiant celestial halo behind head!
        add_twin_horns(head_b, Vector((cx, hp.y, max_z)), 0.24, -0.18, 0.02, 0.085, 0.50, 32, -22, m_gold)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.46, minor_radius=0.032)
        halo = bpy.context.active_object; halo.data.materials.append(m_gold)
        attach_to_bone_world(halo, arm, head_b, (cx, hp.y + 0.18, max_z - 0.05), (78, 0, 0))

    elif out_fn == "puglin_berserker.glb":
        add_twin_horns(head_b, Vector((cx, hp.y, max_z)), 0.16, -0.05, -0.02, 0.055, 0.26, 36, -12, m_dark)

    elif out_fn == "imp_overlord.glb":
        add_twin_horns(head_b, Vector((cx, hp.y, max_z)), 0.18, -0.04, 0.0, 0.06, 0.34, 42, -16, m_void)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.17, minor_radius=0.025)
        cr = bpy.context.active_object; cr.data.materials.append(m_gold)
        attach_to_bone_world(cr, arm, head_b, (cx, hp.y, max_z - 0.05), (0, 0, 0))


ELITE_SPECS = [
    ("slime.glb",      "slime_crimson.glb",    1.28, False),
    ("frog.glb",       "frog_venom.glb",       1.22, False),
    ("rat.glb",        "rat_shadow.glb",       1.25, False),
    ("snake.glb",      "snake_flame.glb",      1.24, False),
    ("snake_boss.glb", "snake_boss_abyss.glb", 1.20, False),
    ("spider.glb",     "spider_frost.glb",     1.22, False),
    ("wasp.glb",       "wasp_crimson.glb",     1.22, False),
    ("bat.glb",        "bat_blood.glb",        1.24, False),
    ("skeleton.glb",   "skeleton_lord.glb",    1.22, False),
    ("dragon.glb",     "dragon_celestial.glb", 1.22, False),
    ("puglin.glb",     "puglin_berserker.glb", 1.20, True),
    ("imp.glb",        "imp_overlord.glb",     1.20, True),
]


def build_all_12_elites():
    for base_fn, out_fn, sf, is_textured in ELITE_SPECS:
        src = os.path.join(MOB_DIR, base_fn)
        if not os.path.exists(src):
            print("MISSING BASE:", base_fn)
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30
        bpy.ops.import_scene.gltf(filepath=src)
        clean_icospheres()

        arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        meshes = [o for o in bpy.data.objects if o.type == 'MESH']
        if not meshes:
            continue

        # Uniformly scale up by sf (stronger & imposing fierce variant, feet anchored at z=0!)
        for o in meshes:
            for v in o.data.vertices:
                v.co = Vector((v.co.x * sf, v.co.y * sf, v.co.z * sf))
            o.data.update()

        if arm:
            bpy.context.view_layer.objects.active = arm
            bpy.ops.object.mode_set(mode='EDIT')
            snap = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
            for eb in arm.data.edit_bones:
                eb.use_connect = False
            for eb in arm.data.edit_bones:
                oh, ot = snap[eb.name]
                eb.head = oh * sf
                eb.tail = ot * sf
            bpy.ops.object.mode_set(mode='OBJECT')
            scale_translation_fcurves(sf, 1.0)

        if is_textured:
            recolor_textured_mob(out_fn.replace(".glb", ""))
        else:
            recolor_bsdf_mob(out_fn)

        add_fierce_ornaments(arm, meshes, out_fn)

        out_p = os.path.join(MOB_DIR, out_fn)
        bpy.ops.export_scene.gltf(
            filepath=out_p, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_materials='EXPORT'
        )
        print(f"BUILT ELITE MONSTER: {out_fn:22s} | Scale:{sf:.2f}x | Anims:{len(bpy.data.actions)}")


def render_elite_showcase():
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

    world = bpy.data.worlds.new("EliteMobWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    # Dramatic twilight-violet sky so glowing crimson/gold/cyan/void eyes & horns POP!
    bg.inputs["Color"].default_value = (0.18, 0.20, 0.34, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    bpy.ops.mesh.primitive_plane_add(size=60.0, location=(0, 0, 0))
    gmat = bpy.data.materials.new("ArenaFloor")
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.30, 0.34, 0.42, 1.0)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.78
    bpy.context.active_object.data.materials.append(gmat)

    bpy.ops.object.light_add(type='SUN', location=(6, -9, 14))
    sun = bpy.context.active_object
    sun.data.energy = 2.6
    sun.rotation_euler = (math.radians(42), 0, math.radians(24))

    placements = [
        # Back row (epic bosses & lords)
        ("dragon_celestial.glb", -3.9,  2.6,  16.0),
        ("skeleton_lord.glb",    -1.3,  2.4,   6.0),
        ("snake_boss_abyss.glb",  1.3,  2.4,  -6.0),
        ("imp_overlord.glb",      3.7,  2.4, -14.0),
        # Middle row
        ("puglin_berserker.glb", -3.5,  0.2,  12.0),
        ("spider_frost.glb",     -1.2,  0.2,   4.0),
        ("wasp_crimson.glb",      1.2,  0.2,  -4.0),
        ("bat_blood.glb",         3.5,  0.2, -12.0),
        # Front row
        ("slime_crimson.glb",    -2.9, -2.0,   8.0),
        ("frog_venom.glb",       -1.0, -2.0,   3.0),
        ("rat_shadow.glb",        1.0, -2.0,  -3.0),
        ("snake_flame.glb",       2.9, -2.0,  -8.0),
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
        z_off = 0.35 if fn in ("bat_blood.glb", "wasp_crimson.glb") else 0.0
        holder.location = (xpos, ypos, z_off)
        holder.rotation_euler = (0.0, 0.0, math.radians(rot_deg))

        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.68, depth=0.05, location=(xpos, ypos, 0.025))
        ped = bpy.context.active_object
        pmat = bpy.data.materials.new(f"Ped_{fn}")
        pmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.48, 0.50, 0.62, 1.0)
        pmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.5
        ped.data.materials.append(pmat)

    bpy.ops.object.camera_add(location=(0.0, -9.2, 4.3))
    cam = bpy.context.active_object
    scene.camera = cam
    cam.data.lens = 38.0
    cam.rotation_euler = (Vector((0.0, 0.3, 0.72)) - cam.location).to_track_quat('-Z', 'Y').to_euler()

    scene.render.filepath = SHOWCASE_PNG
    bpy.ops.render.render(write_still=True)
    print("RENDERED 12 ELITE MONSTERS SHOWCASE:", SHOWCASE_PNG)


if __name__ == "__main__":
    build_all_12_elites()
    render_elite_showcase()
    print("ALL 12 ELITE FIERCE MONSTER VARIANTS BUILT & RENDERED!")
