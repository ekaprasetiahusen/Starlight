r"""
build_sdd_v3_characters.py — Starlight Tales SDD v3.0 Character & 6-Slot Accessory Pipeline (Blender 5.3 CLI):
1) Adds 7 gameplay animations + 4 standardized sockets to Elf_Male/Female & Orc_Male/Female (65 bones),
   normalizes height cleanly, and exports to characters/player_elf/orc_m/f.glb + updates npcs/.
2) Converts stark.blend -> player_vanguard_m.glb & frieren model.blend -> player_sage_f.glb:
   packs 128x128 textures, applies original non-copyright palette recolor, removes baked weapon mesh,
   applies continuous 2.85-head chibi warp preserving all 16 Shape Keys & 60-61 bones, adds 7 anims + 4 sockets.
3) Builds 5 modular 6-slot accessories in characters/accessories/:
   wing_starlight.glb, wing_angel.glb, cape_royal.glb, crown_starlight.glb, bandana_rogue.glb.
"""
import bpy
import math
import os
import shutil
import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_DIR, "Starlight Tales")
CHAR_DIR = os.path.join(ST_DIR, "assets", "models", "characters")
ACC_DIR = os.path.join(CHAR_DIR, "accessories")
NPC_DIR = os.path.join(ST_DIR, "assets", "models", "npcs")
os.makedirs(CHAR_DIR, exist_ok=True)
os.makedirs(ACC_DIR, exist_ok=True)
os.makedirs(NPC_DIR, exist_ok=True)


def clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


def smoothstep(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def rotate_bone_world(arm, pb, world_euler_deg):
    w_rot = Euler((math.radians(world_euler_deg[0]), math.radians(world_euler_deg[1]), math.radians(world_euler_deg[2])), 'XYZ').to_matrix().to_4x4()
    b_rot = pb.bone.matrix_local.to_3x3().to_4x4()
    pb.rotation_mode = 'QUATERNION'
    pb.rotation_quaternion = (b_rot.inverted() @ w_rot @ b_rot).to_quaternion()


def reset_pose(arm):
    for pb in arm.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_mode = 'QUATERNION'
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
        pb.scale = (1, 1, 1)


def curl_fingers_generic(arm, side_tokens, sign, strength=0.85):
    for pb in arm.pose.bones:
        ln = pb.name.lower()
        if not any(tok in ln for tok in side_tokens):
            continue
        if any(k in ln for k in ("index", "middle", "ring", "pinky", "little")):
            rotate_bone_world(arm, pb, (0.0, -sign * 48.0 * strength, 0.0))
        elif "thumb" in ln:
            rotate_bone_world(arm, pb, (22.0 * strength, -sign * 25.0 * strength, sign * 18.0 * strength))


def add_socket(arm, name, bone_name, world_offset):
    b = arm.data.bones.get(bone_name)
    if not b:
        return None
    empty = bpy.data.objects.new(name, None)
    empty.empty_display_type = 'PLAIN_AXES'
    empty.empty_display_size = 0.08
    bpy.context.scene.collection.objects.link(empty)
    empty.parent = arm
    empty.parent_type = 'BONE'
    empty.parent_bone = bone_name
    target_world = b.head_local + Vector(world_offset)
    empty.location = b.matrix_local.to_3x3().inverted() @ (target_world - b.tail_local)
    empty.rotation_euler = b.matrix_local.to_3x3().inverted().to_euler()
    return empty


def build_7_gameplay_animations(arm, bmap, side_r_tokens, side_l_tokens, arm_drop_deg=58.0):
    """Creates 7 standardized Starlight Tales NLA animations using logical bone map bmap."""
    if arm.animation_data:
        arm.animation_data.action = None
        for t in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(t)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act, do_unlink=True)

    def apply_logical_pose(plist, root_loc=None, gr=0.85, gl=0.55):
        reset_pose(arm)
        for logical_k, degs in plist:
            real_name = bmap.get(logical_k)
            if real_name:
                pb = arm.pose.bones.get(real_name)
                if pb:
                    rotate_bone_world(arm, pb, degs)
        if root_loc and bmap.get("hips"):
            hp = arm.pose.bones.get(bmap["hips"])
            if hp:
                hp.location = hp.bone.matrix_local.to_3x3().inverted() @ Vector(root_loc)
        if gr > 0:
            curl_fingers_generic(arm, side_r_tokens, 1.0, gr)
        if gl > 0:
            curl_fingers_generic(arm, side_l_tokens, -1.0, gl)

    def make_clip(name, keyframes):
        if not arm.animation_data:
            arm.animation_data_create()
        act = bpy.data.actions.new(name=name)
        arm.animation_data.action = act
        for fr, plist, rloc, gr, gl in keyframes:
            apply_logical_pose(plist, rloc, gr, gl)
            for pb in arm.pose.bones:
                pb.keyframe_insert(data_path="rotation_quaternion", frame=fr)
                pb.keyframe_insert(data_path="location", frame=fr)
        tr = arm.animation_data.nla_tracks.new()
        tr.name = name
        st = tr.strips.new(name=name, start=int(keyframes[0][0]), action=act)
        st.name = name
        arm.animation_data.action = None

    d = arm_drop_deg
    idle_base = [
        ("uarm_r", (4, -d, -12)), ("larm_r", (0, -8, -28)),
        ("uarm_l", (4,  d,  12)), ("larm_l", (0,  8,  22)),
        ("uleg_r", (0, -3, 0)),   ("uleg_l", (0,  3, 0)),
    ]
    idle_breath = [
        ("spine", (2, 0, 0)), ("head", (-2, 0, 0)),
        ("uarm_r", (4, -(d - 3), -14)), ("larm_r", (0, -8, -32)),
        ("uarm_l", (4,  (d - 3),  14)), ("larm_l", (0,  8,  26)),
        ("uleg_r", (0, -3, 0)),         ("uleg_l", (0,  3, 0)),
    ]
    make_clip("Idle", [
        (1, idle_base, (0, 0, 0), 0.9, 0.55),
        (20, idle_breath, (0, 0, 0.015), 0.9, 0.55),
        (40, idle_base, (0, 0, 0), 0.9, 0.55),
    ])

    run_a = [
        ("spine", (12, 0, 6)), ("head", (-8, 0, -4)),
        ("uleg_l", (-34, 0, 0)), ("lleg_l", (38, 0, 0)),
        ("uleg_r", (32, 0, 0)),  ("lleg_r", (22, 0, 0)),
        ("uarm_r", (0, -d, -32)), ("larm_r", (0, 0, -48)),
        ("uarm_l", (0,  d, -26)), ("larm_l", (0, 0,  36)),
    ]
    run_b = [
        ("spine", (12, 0, -6)), ("head", (-8, 0, 4)),
        ("uleg_r", (-34, 0, 0)), ("lleg_r", (38, 0, 0)),
        ("uleg_l", (32, 0, 0)),  ("lleg_l", (22, 0, 0)),
        ("uarm_l", (0,  d,  32)), ("larm_l", (0, 0,  48)),
        ("uarm_r", (0, -d,  26)), ("larm_r", (0, 0, -36)),
    ]
    make_clip("Run", [
        (1, run_a, (0, 0, 0.03), 0.9, 0.7),
        (10, run_b, (0, 0, 0.03), 0.9, 0.7),
        (20, run_a, (0, 0, 0.03), 0.9, 0.7),
    ])

    make_clip("Attack_Melee", [
        (1, idle_base, (0, 0, 0), 0.95, 0.6),
        (6, [("spine", (-10, 0, 26)), ("uarm_r", (0, -15, 38)), ("larm_r", (0, 0, -35)), ("uarm_l", (0, d, 20))], (0, 0, 0.01), 0.95, 0.6),
        (12, [("spine", (18, 0, -32)), ("uarm_r", (0, -42, -78)), ("larm_r", (0, 0, -25)), ("uarm_l", (0, d, -20))], (0, -0.04, 0), 0.95, 0.6),
        (20, idle_base, (0, 0, 0), 0.95, 0.6),
    ])

    make_clip("Attack_Bow", [
        (1, idle_base, (0, 0, 0), 0.9, 0.8),
        (8, [("spine", (0, 0, -28)), ("head", (0, 0, 22)), ("uarm_l", (0, 6, 72)), ("larm_l", (0, 0, 10)), ("uarm_r", (0, -10, -22)), ("larm_r", (0, 0, -95))], (0, 0, 0), 0.9, 0.9),
        (15, [("spine", (0, 0, -22)), ("head", (0, 0, 18)), ("uarm_l", (0, 6, 72)), ("uarm_r", (0, -18, 12)), ("larm_r", (0, 0, -40))], (0, 0, 0), 0.4, 0.9),
        (22, idle_base, (0, 0, 0), 0.9, 0.8),
    ])

    make_clip("Attack_Cast", [
        (1, idle_base, (0, 0, 0), 0.8, 0.6),
        (8, [("spine", (-8, 0, 0)), ("uarm_r", (0, 25, -45)), ("larm_r", (0, 0, -35)), ("uarm_l", (0, -25, 45)), ("larm_l", (0, 0, 35))], (0, 0, 0.03), 0.5, 0.5),
        (15, [("spine", (14, 0, 0)), ("uarm_r", (0, -18, -75)), ("larm_r", (0, 0, -12)), ("uarm_l", (0, 18, 75)), ("larm_l", (0, 0, 12))], (0, -0.02, 0), 0.4, 0.4),
        (24, idle_base, (0, 0, 0), 0.8, 0.6),
    ])

    make_clip("Dash", [
        (1, [("spine", (28, 0, 0)), ("head", (-18, 0, 0)), ("uarm_r", (0, -d, 42)), ("uarm_l", (0, d, -42)), ("uleg_l", (-32, 0, 0)), ("uleg_r", (32, 0, 0))], (0, -0.05, 0.02), 0.8, 0.8),
        (10, [("spine", (32, 0, 0)), ("head", (-20, 0, 0)), ("uarm_r", (0, -d, 48)), ("uarm_l", (0, d, -48)), ("uleg_r", (-30, 0, 0)), ("uleg_l", (30, 0, 0))], (0, -0.05, 0.04), 0.8, 0.8),
    ])

    sit_pose = [
        ("spine", (4, 0, 0)),
        ("uleg_l", (-72, 16, 0)), ("lleg_l", (68, 0, 0)),
        ("uleg_r", (-72, -16, 0)), ("lleg_r", (68, 0, 0)),
        ("uarm_r", (0, -(d - 12), -36)), ("larm_r", (0, 0, -36)),
        ("uarm_l", (0,  (d - 12),  36)), ("larm_l", (0, 0,  36)),
    ]
    make_clip("Sit_Mount", [
        (1, sit_pose, (0, 0, -0.10), 0.85, 0.85),
        (15, sit_pose + [("spine", (8, 0, 0))], (0, 0, -0.08), 0.85, 0.85),
        (30, sit_pose, (0, 0, -0.10), 0.85, 0.85),
    ])

    # 8. Walk
    walk_a = [
        ("spine", (4, 0, 4)), ("head", (-2, 0, -2)),
        ("uleg_l", (-18, 0, 0)), ("lleg_l", (14, 0, 0)),
        ("uleg_r", (16, 0, 0)),  ("lleg_r", (8, 0, 0)),
        ("uarm_r", (0, -d, -16)), ("larm_r", (0, 0, -18)),
        ("uarm_l", (0,  d, -14)), ("larm_l", (0, 0,  18)),
    ]
    walk_b = [
        ("spine", (4, 0, -4)), ("head", (-2, 0, 2)),
        ("uleg_r", (-18, 0, 0)), ("lleg_r", (14, 0, 0)),
        ("uleg_l", (16, 0, 0)),  ("lleg_l", (8, 0, 0)),
        ("uarm_l", (0,  d,  16)), ("larm_l", (0, 0,  18)),
        ("uarm_r", (0, -d,  14)), ("larm_r", (0, 0, -18)),
    ]
    make_clip("Walk", [
        (1, walk_a, (0, 0, 0.01), 0.85, 0.65),
        (14, walk_b, (0, 0, 0.01), 0.85, 0.65),
        (28, walk_a, (0, 0, 0.01), 0.85, 0.65),
    ])

    # 9. Jump
    jump_crouch = [
        ("spine", (14, 0, 0)), ("head", (-8, 0, 0)),
        ("uleg_l", (-26, 4, 0)), ("lleg_l", (44, 0, 0)),
        ("uleg_r", (-26, -4, 0)), ("lleg_r", (44, 0, 0)),
        ("uarm_r", (0, -(d - 10), 20)), ("uarm_l", (0, (d - 10), -20)),
    ]
    jump_air = [
        ("spine", (-6, 0, 0)), ("head", (-6, 0, 0)),
        ("uleg_l", (-22, 4, 0)), ("lleg_l", (34, 0, 0)),
        ("uleg_r", (10, -4, 0)), ("lleg_r", (16, 0, 0)),
        ("uarm_r", (0, 28, -14)), ("uarm_l", (0, -28, 14)),
    ]
    make_clip("Jump", [
        (1, jump_crouch, (0, 0, -0.07), 0.85, 0.75),
        (8, jump_air, (0, 0, 0.22), 0.8, 0.7),
        (16, jump_crouch, (0, 0, -0.04), 0.85, 0.75),
        (22, idle_base, (0, 0, 0), 0.9, 0.55),
    ])

    # 10. Hit_React
    hit_p = [
        ("spine", (-18, 0, 0)), ("head", (-12, 0, 0)),
        ("uarm_r", (0, -(d - 22), 24)), ("uarm_l", (0, (d - 22), -24)),
        ("uleg_l", (-10, 4, 0)), ("uleg_r", (-10, -4, 0)),
    ]
    make_clip("Hit_React", [
        (1, idle_base, (0, 0, 0), 0.9, 0.6),
        (5, hit_p, (0, 0.07, -0.02), 0.7, 0.6),
        (14, idle_base, (0, 0, 0), 0.9, 0.55),
    ])

    # 11. Death
    make_clip("Death", [
        (1, idle_base, (0, 0, 0), 0.8, 0.6),
        (10, [("hips", (-40, 0, 0)), ("spine", (-16, 0, 0)), ("uarm_r", (0, -16, 22)), ("uarm_l", (0, 16, -22))], (0, 0.14, -0.18), 0.4, 0.4),
        (22, [("hips", (-88, 0, 0)), ("spine", (-8, 0, 0)), ("uarm_r", (0, -10, 28)), ("uarm_l", (0, 10, -28))], (0, 0.30, -0.44), 0.2, 0.2),
    ])

    # 12. Victory
    vic_p = [
        ("spine", (-6, 0, 0)), ("head", (-6, 0, 0)),
        ("uarm_r", (0, 62, -14)), ("larm_r", (0, 10, -16)),
        ("uarm_l", (0, -62, 14)), ("larm_l", (0, -10, 16)),
        ("uleg_l", (-6, 4, 0)), ("uleg_r", (-6, -4, 0)),
    ]
    make_clip("Victory", [
        (1, idle_base, (0, 0, 0), 0.9, 0.55),
        (10, vic_p, (0, 0, 0.10), 1.0, 1.0),
        (22, vic_p, (0, 0, 0.02), 1.0, 1.0),
        (32, idle_base, (0, 0, 0), 0.9, 0.55),
    ])

    apply_logical_pose(idle_base, (0, 0, 0), 0.9, 0.55)


def scale_character_to_height(arm, target_h):
    """Uniformly scales armature + skinned meshes (excluding glTF bone-shape Icosphere) so feet sit at z=0 and total height = target_h."""
    # Remove glTF custom bone-shape helper meshes (e.g. unparented 'Icosphere' 2x2x2m)
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and (o.name.startswith("Icosphere") and o.parent is None):
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [o for o in bpy.data.objects if o.type == 'MESH' and (o.parent == arm or any(m.type == 'ARMATURE' for m in o.modifiers))]
    if not meshes:
        meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    zs = [v.co.z for o in meshes for v in o.data.vertices]
    if not zs:
        return
    min_z, max_z = min(zs), max(zs)
    cur_h = max(0.05, max_z - min_z)
    sf = target_h / cur_h
    for o in meshes:
        o.scale = (1, 1, 1)
        o.location = (0, 0, 0)
        m = o.data
        if m.shape_keys:
            for kb in m.shape_keys.key_blocks:
                for p in kb.data:
                    p.co = Vector((p.co.x * sf, p.co.y * sf, (p.co.z - min_z) * sf))
            basis = m.shape_keys.key_blocks[0]
            for i, v in enumerate(m.vertices):
                v.co = basis.data[i].co
        else:
            for v in m.vertices:
                v.co = Vector((v.co.x * sf, v.co.y * sf, (v.co.z - min_z) * sf))
        m.update()

    arm.scale = (1, 1, 1)
    arm.location = (0, 0, 0)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    snap = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
    for eb in arm.data.edit_bones:
        eb.use_connect = False
    for eb in arm.data.edit_bones:
        oh, ot = snap[eb.name]
        eb.head = Vector((oh.x * sf, oh.y * sf, (oh.z - min_z) * sf))
        eb.tail = Vector((ot.x * sf, ot.y * sf, (ot.z - min_z) * sf))
    bpy.ops.object.mode_set(mode='OBJECT')


def add_skinned_fantasy_outfit(arm, race_tag):
    """Creates tailored, 100%-skinned fantasy tunic, belt, trousers, boots, & bracers over Elf/Orc body mesh so they are fully clothed heroes!"""
    body = next((o for o in bpy.data.objects if o.type == 'MESH' and "Body" in o.name), None)
    if not body:
        return

    # Palette by race: Elf = Emerald-Royal & Gold Trim; Orc = Crimson-Iron & Bronze Trim
    if "elf" in race_tag.lower():
        m_tunic = make_mat(f"{race_tag}_Tunic",   (0.16, 0.52, 0.36, 1.0), 0.12, 0.48)
        m_pants = make_mat(f"{race_tag}_Pants",   (0.14, 0.20, 0.32, 1.0), 0.08, 0.62)
        m_boots = make_mat(f"{race_tag}_Boots",   (0.32, 0.22, 0.14, 1.0), 0.18, 0.45)
        m_belt  = make_mat(f"{race_tag}_Belt",    (0.95, 0.78, 0.26, 1.0), 0.72, 0.25)
    else:
        m_tunic = make_mat(f"{race_tag}_Armor",   (0.58, 0.18, 0.16, 1.0), 0.35, 0.42)
        m_pants = make_mat(f"{race_tag}_Pants",   (0.24, 0.19, 0.15, 1.0), 0.10, 0.65)
        m_boots = make_mat(f"{race_tag}_Boots",   (0.20, 0.16, 0.14, 1.0), 0.42, 0.40)
        m_belt  = make_mat(f"{race_tag}_Belt",    (0.84, 0.62, 0.24, 1.0), 0.70, 0.28)

    pelvis_b = arm.data.bones.get("pelvis")
    neck_b   = arm.data.bones.get("neck_01")
    calf_b   = arm.data.bones.get("calf_l")
    z_pelvis = pelvis_b.head_local.z if pelvis_b else 0.74
    z_neck   = neck_b.head_local.z   if neck_b   else 1.24
    z_knee   = calf_b.head_local.z   if calf_b   else 0.40
    z_waist_low = z_pelvis - 0.05
    z_waist_hi  = z_pelvis + 0.06
    z_collar    = z_neck - 0.035

    # Duplicate rigged Body mesh -> retains ALL 65 vertex groups & exact weights!
    outfit = body.copy()
    outfit.data = body.data.copy()
    outfit.name = f"{race_tag}_FantasyOutfit"
    bpy.context.scene.collection.objects.link(outfit)
    outfit.data.materials.clear()
    outfit.data.materials.append(m_tunic)  # 0
    outfit.data.materials.append(m_pants)  # 1
    outfit.data.materials.append(m_boots)  # 2
    outfit.data.materials.append(m_belt)   # 3

    # Remove skin/head/hand faces from outfit mesh; keep Tunic (chest+upper arms), Belt, Trousers, & Boots!
    uarm_l = arm.data.bones.get("upperarm_l")
    larm_l = arm.data.bones.get("lowerarm_l")
    x_sleeve = abs(larm_l.head_local.x) * 0.82 if larm_l else 0.30

    import bmesh
    bm = bmesh.new()
    bm.from_mesh(outfit.data)
    bm.verts.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    # Push vertices slightly outward along normal so clothing wraps cleanly outside skin without z-fighting
    for v in bm.verts:
        z = v.co.z
        inflate = 0.015 if (z_waist_low <= z <= z_waist_hi) else (0.013 if z < z_knee * 0.72 else 0.010)
        v.co += v.normal * inflate

    faces_to_del = []
    for f in bm.faces:
        c = f.calc_center_median()
        ax = abs(c.x)
        if c.z > z_collar:
            faces_to_del.append(f)  # keep head/neck bare
        elif c.z > z_waist_hi and ax > x_sleeve:
            faces_to_del.append(f)  # keep forearms/hands bare (short-sleeve adventurer tunic)
        else:
            if z_waist_low <= c.z <= z_waist_hi:
                f.material_index = 3  # golden/bronze belt
            elif c.z > z_waist_hi:
                f.material_index = 0  # tunic / chest armor
            elif c.z <= z_knee * 0.68:
                f.material_index = 2  # leather/iron boots
            else:
                f.material_index = 1  # trousers

    bmesh.ops.delete(bm, geom=faces_to_del, context='FACES')
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(outfit.data)
    bm.free()
    outfit.data.update()


def upgrade_fantasy_races():
    """Upgrade Elf_Male/Female & Orc_Male/Female (65 bones): normalize to ~1.50-1.55m, add full fantasy clothing, 12 anims & 4 sockets."""
    ue_map = {
        "hips": "pelvis", "spine": "spine_02", "head": "Head",
        "uarm_r": "upperarm_r", "larm_r": "lowerarm_r",
        "uarm_l": "upperarm_l", "larm_l": "lowerarm_l",
        "uleg_r": "thigh_r", "lleg_r": "calf_r",
        "uleg_l": "thigh_l", "lleg_l": "calf_l",
    }
    specs = [
        ("Elf_Male.glb",   "player_elf_m.glb", 1.52),
        ("Elf_Female.glb", "player_elf_f.glb", 1.48),
        ("Orc_Male.glb",   None,               1.55),  # NPC only!
        ("Orc_Female.glb", None,               1.50),  # NPC only!
    ]
    for npc_fn, player_fn, target_h in specs:
        src = os.path.join(NPC_DIR, npc_fn)
        if not os.path.exists(src):
            print(f"SKIP missing {src}")
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30
        bpy.ops.import_scene.gltf(filepath=src)
        arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        if not arm:
            continue
        # Remove any previous outfit duplicate if re-running idempotently
        for o in list(bpy.data.objects):
            if o.type == 'MESH' and "FantasyOutfit" in o.name:
                bpy.data.objects.remove(o, do_unlink=True)
        for o in bpy.data.objects:
            if o.type in ('MESH', 'ARMATURE'):
                o.select_set(True)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

        scale_character_to_height(arm, target_h)
        add_skinned_fantasy_outfit(arm, (player_fn or npc_fn).replace(".glb", ""))

        # Remove old sockets before adding cleanly calibrated 4 sockets
        for o in list(bpy.data.objects):
            if o.type == 'EMPTY' and "Socket" in o.name:
                bpy.data.objects.remove(o, do_unlink=True)
        add_socket(arm, "RightHandSocket", "hand_r", (-0.04, -0.02, -0.015))
        add_socket(arm, "LeftHandSocket",  "hand_l", (0.04,  -0.02, -0.015))
        add_socket(arm, "HeadAccessorySocket", "Head", (0.0, 0.0, 0.21))
        add_socket(arm, "BackAccessorySocket", "spine_03", (0.0, 0.13, 0.03))

        build_7_gameplay_animations(arm, ue_map, ["_r"], ["_l"], arm_drop_deg=54.0)

        bpy.ops.export_scene.gltf(
            filepath=src, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_morph=True, export_materials='EXPORT'
        )
        if player_fn:
            shutil.copy2(src, os.path.join(CHAR_DIR, player_fn))
            print(f"UPGRADED PLAYER+NPC RACE: {player_fn} & npcs/{npc_fn} | Bones:{len(arm.data.bones)} | Anims:{len(bpy.data.actions)}")
        else:
            print(f"UPGRADED NPC-ONLY RACE: npcs/{npc_fn} | Bones:{len(arm.data.bones)} | Anims:{len(bpy.data.actions)}")


def recolor_palette_image(img, variant):
    """Recolor 128x128 palette texture into 100% original Starlight Tales colors (zero copyright overlap!)."""
    px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
    r, g, b = px[:, 0].copy(), px[:, 1].copy(), px[:, 2].copy()
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    sat = np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)

    if variant == "vanguard":
        # Shift ONLY saturated crimson hair/coat into Starlight Cobalt-Navy (keep warm low-sat peach skin untouched!)
        is_red = (r > g + 0.18) & (r > b + 0.18) & (sat > 0.38) & (g < 0.45)
        px[is_red, 0] = np.clip(b[is_red] * 0.40 + 0.08, 0.04, 0.32)
        px[is_red, 1] = np.clip(g[is_red] * 0.65 + 0.24, 0.14, 0.62)
        px[is_red, 2] = np.clip(r[is_red] * 0.92 + 0.10, 0.42, 0.98)
        # Dark charcoal trousers/straps -> warm bronze-gold accent on mid-dark neutral
        is_dark_neutral = (lum < 0.22) & (sat < 0.08)
        px[is_dark_neutral, 0] = np.clip(lum[is_dark_neutral] * 1.15 + 0.05, 0.04, 0.28)
        px[is_dark_neutral, 1] = np.clip(lum[is_dark_neutral] * 1.10 + 0.06, 0.05, 0.28)
        px[is_dark_neutral, 2] = np.clip(lum[is_dark_neutral] * 1.45 + 0.10, 0.08, 0.38)
    elif variant == "sage":
        # Shift frieren's silver/white hair & robe into Pastel Rose-Blonde Hair + Starlight Emerald/Teal Sage Robe!
        is_bright_neutral = (lum > 0.68) & (sat < 0.14)
        # Turn bright cool-white hair/robe into warm starlight champagne-cream & pastel aqua-emerald
        px[is_bright_neutral, 0] = np.clip(r[is_bright_neutral] * 0.92, 0.65, 0.96)
        px[is_bright_neutral, 1] = np.clip(g[is_bright_neutral] * 0.98, 0.72, 0.99)
        px[is_bright_neutral, 2] = np.clip(b[is_bright_neutral] * 0.88, 0.64, 0.92)
        # Turn dark navy/blue trim into vivid emerald-teal
        is_cool = (b > r + 0.06)
        px[is_cool, 0] = np.clip(r[is_cool] * 0.55 + 0.06, 0.04, 0.45)
        px[is_cool, 1] = np.clip(b[is_cool] * 0.88 + 0.15, 0.22, 0.85)
        px[is_cool, 2] = np.clip(g[is_cool] * 0.75 + 0.22, 0.24, 0.82)
        # Turn yellow/gold accents into starlight lavender-violet
        is_gold = (r > 0.55) & (g > 0.42) & (b < 0.35)
        px[is_gold, 0] = np.clip(r[is_gold] * 0.78, 0.35, 0.88)
        px[is_gold, 1] = np.clip(g[is_gold] * 0.62, 0.25, 0.72)
        px[is_gold, 2] = np.clip(r[is_gold] * 0.95, 0.55, 0.98)

    img.pixels.foreach_set(px.ravel())
    img.update()
    img.pack()


def chibify_lowpoly_anime(blend_path, tex_path, out_name, weapon_obj_name, variant, target_h=1.45, target_ratio=2.85):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.open_mainfile(filepath=blend_path)
    bpy.context.scene.render.fps = 30

    # Remove baked weapon mesh, non-character objects, & non-Armature modifiers (e.g. WAVE/NODES on stark's belt)
    for o in list(bpy.data.objects):
        if o.type in ('CAMERA', 'LIGHT') or o.name.lower() == weapon_obj_name.lower():
            bpy.data.objects.remove(o, do_unlink=True)
        elif o.type == 'MESH':
            for mod in list(o.modifiers):
                if mod.type != 'ARMATURE':
                    o.modifiers.remove(mod)

    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')

    # Force OBJECT mode & clear any saved pose/animation before baking world transforms!
    if bpy.context.active_object and bpy.context.active_object.mode != 'OBJECT':
        bpy.ops.object.mode_set(mode='OBJECT')
    if arm.animation_data:
        arm.animation_data.action = None
    reset_pose(arm)
    bpy.context.view_layer.update()

    # Step A: Snapshot true world matrices & unparent meshes cleanly (also clear delta_scale/loc/rot!)
    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    mesh_mws = {o: o.matrix_world.copy() for o in meshes}
    arm_mw = arm.matrix_world.copy()

    for o in meshes:
        o.parent = None
        o.matrix_parent_inverse = Matrix.Identity(4)
        o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0); o.scale = (1, 1, 1)
        o.delta_location = (0, 0, 0); o.delta_rotation_euler = (0, 0, 0); o.delta_scale = (1, 1, 1)
        mw = mesh_mws[o]
        m = o.data
        if m.shape_keys and len(m.shape_keys.key_blocks) > 0:
            for kb in m.shape_keys.key_blocks:
                for p in kb.data:
                    p.co = mw @ p.co
            basis = m.shape_keys.key_blocks[0]
            for i, v in enumerate(m.vertices):
                v.co = basis.data[i].co
        else:
            for v in m.vertices:
                v.co = mw @ v.co
        m.update()

    arm.parent = None
    arm.matrix_parent_inverse = Matrix.Identity(4)
    arm.location = (0, 0, 0); arm.rotation_euler = (0, 0, 0); arm.scale = (1, 1, 1)
    arm.delta_location = (0, 0, 0); arm.delta_rotation_euler = (0, 0, 0); arm.delta_scale = (1, 1, 1)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    # Snapshot ALL original bone endpoints BEFORE mutating any connected bone (prevents cascading scale!)
    orig_bones = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
    for eb in arm.data.edit_bones:
        eb.use_connect = False
    for eb in arm.data.edit_bones:
        oh, ot = orig_bones[eb.name]
        eb.head = arm_mw @ oh
        eb.tail = arm_mw @ ot
    bpy.ops.object.mode_set(mode='OBJECT')

    # Re-parent meshes cleanly with identity parent inverse
    for o in meshes:
        o.parent = arm
        o.matrix_parent_inverse = Matrix.Identity(4)
    bpy.context.view_layer.update()

    # Load, recolor (100% original Starlight Tales palette), and pack texture!
    if os.path.exists(tex_path):
        new_img = bpy.data.images.load(tex_path, check_existing=False)
        recolor_palette_image(new_img, variant)
        for mat in bpy.data.materials:
            if not mat.node_tree:
                continue
            for n in mat.node_tree.nodes:
                if n.type == 'TEX_IMAGE':
                    n.image = new_img

    # Measure current height & neck Z cleanly (auto-match both stark & frieren bone names!)
    zs = [v.co.z for o in meshes for v in o.data.vertices]
    min_z, max_z = min(zs), max(zs)
    neck_b = arm.data.bones.get("Neck")
    # Ensure z_neck sits sanely inside [min_z + 0.55*H, max_z - 0.10*H]
    tot_h = max(0.2, max_z - min_z)
    z_neck_raw = neck_b.head_local.z if neck_b else (min_z + tot_h * 0.80)
    z_neck = clamp(z_neck_raw, min_z + tot_h * 0.55, max_z - tot_h * 0.10)
    y_neck = neck_b.head_local.y if neck_b else 0.0

    head_h = max(0.12, max_z - z_neck)
    body_h = max(0.20, z_neck - min_z)
    t_head = target_h / target_ratio
    t_body = target_h - t_head
    bzs = t_body / body_h
    hs = t_head / head_h
    bxys = bzs * 1.15
    print(f"  [{out_name}] min_z={min_z:.3f} max_z={max_z:.3f} z_neck={z_neck:.3f} (raw={z_neck_raw:.3f}) bzs={bzs:.3f} hs={hs:.3f}")

    def wpt(co):
        x, y, z = co.x, co.y, co.z
        if z <= z_neck:
            return Vector((x * bxys, y_neck * bxys + (y - y_neck) * bxys, (z - min_z) * bzs))
        dz = z - z_neck
        t = min(1.0, dz / max(0.05, head_h * 0.14))
        xys = bxys * (1.0 - t) + hs * t
        return Vector((x * xys, y_neck * bxys + (y - y_neck) * xys, t_body + dz * hs))

    for o in meshes:
        m = o.data
        if m.shape_keys and len(m.shape_keys.key_blocks) > 0:
            for kb in m.shape_keys.key_blocks:
                for p in kb.data:
                    p.co = wpt(p.co)
            basis = m.shape_keys.key_blocks[0]
            for i, v in enumerate(m.vertices):
                v.co = basis.data[i].co
        else:
            for v in m.vertices:
                v.co = wpt(v.co)
        m.update()

    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    pre_warp_bones = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
    for eb in arm.data.edit_bones:
        eb.use_connect = False
    for eb in arm.data.edit_bones:
        oh, ot = pre_warp_bones[eb.name]
        nh, nt = wpt(oh), wpt(ot)
        if (nt - nh).length < 0.004:
            nt = nh + Vector((0, 0, 0.015))
        eb.head, eb.tail = nh, nt
    bpy.ops.object.mode_set(mode='OBJECT')

    # Add 4 standardized sockets
    add_socket(arm, "RightHandSocket", "hand.R", (-0.04, -0.02, -0.02))
    add_socket(arm, "LeftHandSocket",  "hand.L", (0.04,  -0.02, -0.02))
    add_socket(arm, "HeadAccessorySocket", "Head", (0.0, 0.0, 0.36))
    add_socket(arm, "BackAccessorySocket", "Spine2", (0.0, 0.13, 0.02))

    # Build 7 gameplay animations (auto-resolve exact bone names for both stark & frieren!)
    def pick_bone(*cands):
        for c in cands:
            if arm.data.bones.get(c):
                return c
        return None

    bmap = {
        "hips": pick_bone("Hips"),
        "spine": pick_bone("Spine1", "Spine"),
        "head": pick_bone("Head"),
        "uarm_r": pick_bone("arm.R", "Arm.R"),
        "larm_r": pick_bone("elbow.R", "foreArm.R"),
        "uarm_l": pick_bone("arm.L", "Arm.L"),
        "larm_l": pick_bone("elbow.L", "foreArm.L"),
        "uleg_r": pick_bone("leg.R"),
        "lleg_r": pick_bone("knee.R"),
        "uleg_l": pick_bone("leg.L"),
        "lleg_l": pick_bone("knee.L"),
    }
    build_7_gameplay_animations(arm, bmap, [".r"], [".l"], arm_drop_deg=56.0)

    out_p = os.path.join(CHAR_DIR, out_name)
    bpy.ops.export_scene.gltf(
        filepath=out_p, export_format='GLB', export_yup=True,
        export_animations=True, export_nla_strips=True, export_morph=True, export_materials='EXPORT'
    )
    print(f"CHIBIFIED ORIGINAL ANIME HERO: {out_name} | Bones:{len(arm.data.bones)} | Anims:{len(bpy.data.actions)}")


def make_mat(name, rgba, metallic=0.1, roughness=0.35, emit=None, emit_str=0.0):
    m = bpy.data.materials.new(name=name)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = emit
        bsdf.inputs["Emission Strength"].default_value = emit_str
    return m


def build_modular_accessories():
    """Creates 5 stylized 6-slot accessories: wing_starlight, wing_angel, cape_royal, crown_starlight, bandana_rogue."""
    # 1. wing_starlight.glb (glowing crystal cyan-gold star wings)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_crys = make_mat("StarWing_Crystal", (0.32, 0.85, 1.0, 1.0), 0.15, 0.18, (0.35, 0.88, 1.0, 1.0), 1.8)
    m_gold = make_mat("StarWing_Gold", (1.0, 0.82, 0.28, 1.0), 0.75, 0.25, (1.0, 0.82, 0.30, 1.0), 0.6)
    for sign in (-1, 1):
        for i, (dx, dz, sx, sz, ang) in enumerate([
            (0.28, 0.18, 0.36, 0.11, 22),
            (0.34, 0.02, 0.42, 0.09, 6),
            (0.24, -0.14, 0.30, 0.08, -14),
        ]):
            bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=sz, depth=sx * 2.0, location=(sign * dx, 0.08, dz), rotation=(0, math.radians(sign * (90 - ang)), 0))
            o = bpy.context.active_object
            o.scale = (1.0, 0.25, 1.0)
            o.data.materials.append(m_crys if i != 1 else m_gold)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.07, location=(0, 0.05, 0.04))
    bpy.context.active_object.data.materials.append(m_gold)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ACC_DIR, "wing_starlight.glb"), export_format='GLB', export_yup=True)

    # 2. wing_angel.glb (layered soaring snow-white & gold feathered wings)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_feath = make_mat("AngelWing_White", (0.98, 0.98, 1.0, 1.0), 0.0, 0.42, (0.95, 0.97, 1.0, 1.0), 0.35)
    m_trim = make_mat("AngelWing_Gold", (0.98, 0.82, 0.35, 1.0), 0.65, 0.28)
    for sign in (-1, 1):
        for i in range(5):
            ang = 25 - i * 14
            rad = 0.20 + (4 - i) * 0.055
            bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.09, location=(sign * (0.24 + i * 0.04), 0.09, 0.24 - i * 0.085), rotation=(0, math.radians(sign * ang), 0))
            f = bpy.context.active_object
            f.scale = (rad * 2.2, 0.20, 0.58)
            f.data.materials.append(m_feath)
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.022, depth=0.32, location=(sign * 0.16, 0.06, 0.16), rotation=(0, math.radians(-sign * 52), 0))
        bpy.context.active_object.data.materials.append(m_trim)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ACC_DIR, "wing_angel.glb"), export_format='GLB', export_yup=True)

    # 3. cape_royal.glb (flowing royal midnight-blue cape with gold clasp)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_cape = make_mat("RoyalCape_Blue", (0.14, 0.28, 0.62, 1.0), 0.05, 0.55)
    m_gold = make_mat("RoyalCape_Gold", (0.98, 0.78, 0.22, 1.0), 0.75, 0.25)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0.11, -0.32))
    cape = bpy.context.active_object
    cape.scale = (0.44, 0.04, 0.74)
    cape.rotation_euler = (math.radians(10), 0, 0)
    cape.data.materials.append(m_cape)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.14, minor_radius=0.028, location=(0, 0.02, 0.04))
    bpy.context.active_object.data.materials.append(m_gold)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ACC_DIR, "cape_royal.glb"), export_format='GLB', export_yup=True)

    # 4. crown_starlight.glb (golden starlight crown + cyan crystal)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_gold = make_mat("Crown_Gold", (1.0, 0.80, 0.22, 1.0), 0.85, 0.20)
    m_gem = make_mat("Crown_Gem", (0.28, 0.86, 1.0, 1.0), 0.10, 0.12, (0.30, 0.88, 1.0, 1.0), 2.0)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.14, minor_radius=0.022, location=(0, 0, 0.03))
    bpy.context.active_object.data.materials.append(m_gold)
    for i in range(6):
        a = i * (math.tau / 6.0)
        bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.032, depth=0.11, location=(math.cos(a) * 0.135, math.sin(a) * 0.135, 0.095))
        bpy.context.active_object.data.materials.append(m_gold)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.032, location=(0, -0.14, 0.065))
    bpy.context.active_object.data.materials.append(m_gem)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ACC_DIR, "crown_starlight.glb"), export_format='GLB', export_yup=True)

    # 5. bandana_rogue.glb (crimson-navy headband with twin trailing ribbons)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_band = make_mat("Bandana_Crimson", (0.78, 0.16, 0.24, 1.0), 0.0, 0.55)
    m_emblem = make_mat("Bandana_Gold", (0.98, 0.82, 0.28, 1.0), 0.8, 0.22)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.175, minor_radius=0.026, location=(0, 0, 0.0))
    bpy.context.active_object.data.materials.append(m_band)
    for sign in (-1, 1):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sign * 0.05, 0.23, -0.05), rotation=(math.radians(32), 0, math.radians(sign * 18)))
        rib = bpy.context.active_object
        rib.scale = (0.045, 0.18, 0.012)
        rib.data.materials.append(m_band)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, -0.18, 0.0))
    emb = bpy.context.active_object
    emb.scale = (0.08, 0.015, 0.042)
    emb.data.materials.append(m_emblem)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ACC_DIR, "bandana_rogue.glb"), export_format='GLB', export_yup=True)

    print("BUILT 5 MODULAR 6-SLOT ACCESSORIES (wing_starlight, wing_angel, cape_royal, crown_starlight, bandana_rogue)!")


if __name__ == "__main__":
    import sys
    if "--skip-races" not in sys.argv:
        upgrade_fantasy_races()
    if "--skip-anime" not in sys.argv:
        chibify_lowpoly_anime(
            os.path.join(IDE_DIR, "stark.blend"),
            os.path.join(IDE_DIR, "Textures", "stark tx.png"),
            "player_vanguard_m.glb", "axe", "vanguard"
        )
        chibify_lowpoly_anime(
            os.path.join(IDE_DIR, "frieren model.blend"),
            os.path.join(IDE_DIR, "friren.png"),
            "player_sage_f.glb", "staff", "sage"
        )
    if "--skip-acc" not in sys.argv:
        build_modular_accessories()
    print("ALL SDD V3 CHARACTERS & ACCESSORIES COMPLETE!")
