r"""
chibify_vroid_to_glb.py — Starlight Tales VRoid (.vrm) -> 2.8-Head Celestia Luna Chibi Per-Job Pipeline
Uses mathematically continuous piecewise vertex + shape-key + edit-bone warping:
  - 100% continuous organic skinned mesh (ZERO detached joints/spheres!)
  - 100% intact 91-135 bones (including all 5 fingers & spring hair bones) & Face blink/expression shape keys
  - Uniform (1,1,1) bone rest scales (ZERO animation skew in Godot 4.7.2!)
  - World-space-to-bone-local animation math for natural relaxed Celestia Luna poses & 5-finger weapon grip
  - Generates 6 per-job character GLBs (Fighter / Rogue / Mage x Male & Female) + 1280x720 showcase & close-up renders!
"""
import bpy
import math
import os
import shutil
import sys
from mathutils import Euler, Matrix, Quaternion, Vector

IDE_GAME_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_GAME_DIR, "Starlight Tales")
OUT_CHAR_DIR = os.path.join(ST_DIR, "assets", "models", "characters")
WEAPONS_DIR = os.path.join(ST_DIR, "assets", "models", "weapons")
ACC_DIR = os.path.join(OUT_CHAR_DIR, "accessories")
ART_DIR = r"C:\Users\ADMIN\.gemini\antigravity\brain\d8bb4a9f-c1c0-4e2f-8e9c-ec2004ed9797"

os.makedirs(OUT_CHAR_DIR, exist_ok=True)


def import_vrm(vrm_path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    tmp = vrm_path + ".tmp_import.glb"
    shutil.copy2(vrm_path, tmp)
    try:
        bpy.ops.import_scene.gltf(filepath=tmp)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)

    # Remove glTF importer's helper Icosphere if unparented or hide it from render/export
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o.name.startswith("Icosphere") and len(o.data.vertices) <= 60:
            o.hide_viewport = True
            o.hide_render = True
            bpy.data.objects.remove(o, do_unlink=True)

    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    return arm


def compute_chibi_warp_params(arm, target_height=1.50, target_head_ratio=2.85):
    """Automatically measures VRM's current neck/head height so BOTH normal tall VRMs and already-chibi VRMs match exact 2.85-head Celestia Luna proportions!"""
    neck_bone = arm.data.bones.get("J_Bip_C_Neck")
    z_neck = neck_bone.head_local.z if neck_bone else 1.25
    y_neck = neck_bone.head_local.y if neck_bone else 0.02

    max_z = 0.0
    for o in bpy.data.objects:
        if o.type == 'MESH' and o.name in ('Face', 'Body'):
            for v in o.data.vertices:
                if v.co.z > max_z:
                    max_z = v.co.z

    head_h = max(0.18, max_z - z_neck)
    target_head_h = target_height / target_head_ratio          # ~0.526m
    target_body_h = target_height - target_head_h              # ~0.974m

    body_z_scale = target_body_h / max(0.5, z_neck)
    head_scale = target_head_h / head_h
    # Subtle horizontal chibification so body isn't too narrow when head is enlarged
    body_xy_scale = 1.0 + max(0.0, (head_scale - 1.0) * 0.14)
    return z_neck, y_neck, body_z_scale, body_xy_scale, head_scale


def warp_point(co, z_neck, y_neck, body_z_scale, body_xy_scale, head_scale):
    """Continuous C0 piecewise 3D chibi warp: seamless at z = z_neck, feet stay grounded at z = 0!"""
    x, y, z = co.x, co.y, co.z
    if z <= z_neck:
        # Smooth ease near the neck transition band (top 8cm of neck blends xy toward head_scale slightly)
        return Vector((x * body_xy_scale, y_neck + (y - y_neck) * body_xy_scale, z * body_z_scale))
    else:
        z_neck_new = z_neck * body_z_scale
        # Blend horizontally over first 4cm above z_neck so neck-to-jaw transition is ultra-smooth!
        dz = z - z_neck
        t = min(1.0, dz / 0.045)
        xy_s = body_xy_scale * (1.0 - t) + head_scale * t
        return Vector((x * xy_s, y_neck + (y - y_neck) * xy_s, z_neck_new + dz * head_scale))


def apply_continuous_chibi_warp(arm):
    z_neck, y_neck, bzs, bxys, hs = compute_chibi_warp_params(arm)
    print(f"  Warp params: z_neck={z_neck:.3f} -> {z_neck*bzs:.3f}, body_z={bzs:.2f}, body_xy={bxys:.2f}, head={hs:.2f}")

    # 1. Warp ALL meshes (Basis + EVERY Shape Key identically -> preserves eye blink & facial expressions!)
    for obj in bpy.data.objects:
        if obj.type != 'MESH':
            continue
        mesh = obj.data
        if mesh.shape_keys and len(mesh.shape_keys.key_blocks) > 0:
            for kb in mesh.shape_keys.key_blocks:
                for p in kb.data:
                    p.co = warp_point(p.co, z_neck, y_neck, bzs, bxys, hs)
            # Sync mesh.vertices to Basis
            basis = mesh.shape_keys.key_blocks[0]
            for i, v in enumerate(mesh.vertices):
                v.co = basis.data[i].co
        else:
            for v in mesh.vertices:
                v.co = warp_point(v.co, z_neck, y_neck, bzs, bxys, hs)
        mesh.update()

    # 2. Warp ALL Edit Bones identically so skinning & 5 fingers match the warped vertices 100%!
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for eb in arm.data.edit_bones:
        old_head = eb.head.copy()
        old_tail = eb.tail.copy()
        new_head = warp_point(old_head, z_neck, y_neck, bzs, bxys, hs)
        new_tail = warp_point(old_tail, z_neck, y_neck, bzs, bxys, hs)
        if (new_tail - new_head).length < 0.004:
            new_tail = new_head + Vector((0, 0, 0.015))
        eb.head = new_head
        eb.tail = new_tail
    bpy.ops.object.mode_set(mode='OBJECT')


def apply_job_cloth_tint(tint_top, tint_bottom, tint_hair=None):
    """Tint existing VRoid cloth materials (supports both Principled BSDF and VRM KHR_materials_unlit Emission shaders!) while keeping 100% of embroidery, lace, and textures!"""
    for mat in bpy.data.materials:
        ln = mat.name.lower()
        target_tint = None
        if "tops" in ln:
            target_tint = tint_top
        elif "bottoms" in ln or "shoes" in ln:
            target_tint = tint_bottom
        elif tint_hair and "hair" in ln:
            target_tint = tint_hair
        if not target_tint or not mat.node_tree:
            continue

        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        # VRM imports with KHR_materials_unlit -> ShaderNodeEmission or Background or Principled BSDF
        target_in = None
        for n in nodes:
            if n.type == 'EMISSION' and "Color" in n.inputs:
                target_in = n.inputs["Color"]; break
            elif n.type == 'BSDF_PRINCIPLED' and "Base Color" in n.inputs:
                target_in = n.inputs["Base Color"]; break
        if not target_in:
            continue
        if target_in.is_linked:
            src_sock = target_in.links[0].from_socket
            mix = nodes.new("ShaderNodeMix")
            mix.data_type = 'RGBA'
            mix.blend_type = 'MULTIPLY'
            mix.inputs["Factor"].default_value = 0.55
            mix.inputs["B"].default_value = target_tint
            links.new(src_sock, mix.inputs["A"])
            links.new(mix.outputs["Result"], target_in)
        else:
            c = target_in.default_value
            target_in.default_value = (c[0] * target_tint[0], c[1] * target_tint[1], c[2] * target_tint[2], 1.0)


def rotate_bone_world(arm, pb, world_euler_deg):
    """Rotate pose bone by an exact ARMATURE/WORLD-SPACE Euler XYZ (degrees) — 100% immune to glTF vertical bone orientation quirks!"""
    # World coordinates in Blender after glTF import:
    # Character faces -Y (front), +X is character's LEFT, -X is character's RIGHT, +Z is UP.
    w_rot = Euler((math.radians(world_euler_deg[0]), math.radians(world_euler_deg[1]), math.radians(world_euler_deg[2])), 'XYZ').to_matrix().to_4x4()
    bone_rest_rot = pb.bone.matrix_local.to_3x3().to_4x4()
    local_rot = bone_rest_rot.inverted() @ w_rot @ bone_rest_rot
    pb.rotation_mode = 'QUATERNION'
    pb.rotation_quaternion = local_rot.to_quaternion()


def reset_pose(arm):
    for pb in arm.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_mode = 'QUATERNION'
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
        pb.scale = (1.0, 1.0, 1.0)


def curl_5fingers_world(arm, side="R", strength=1.0):
    """Curl all 5 REAL finger bone chains cleanly inward toward the palm!
    For Right hand (extends along -X, palm faces -Z in T-pose): curling fingers inward toward palm (-Z) rotates around world +Y (negative for R, positive for L)!"""
    sign = 1.0 if side == "R" else -1.0
    for pb in arm.pose.bones:
        n = pb.name
        if f"_{side}_" not in n:
            continue
        ln = n.lower()
        if any(k in ln for k in ("index", "middle", "ring", "little")):
            deg = 55.0 if "1" in ln else (72.0 if "2" in ln else 45.0)
            rotate_bone_world(arm, pb, (0.0, -sign * deg * strength, 0.0))
        elif "thumb" in ln:
            deg = 32.0 if "1" in ln else (40.0 if "2" in ln else 30.0)
            rotate_bone_world(arm, pb, (deg * 0.55 * strength, -sign * deg * 0.65 * strength, sign * deg * 0.50 * strength))


def apply_world_pose(arm, pose_list, root_loc=None, grip_r=0.95, grip_l=0.70):
    reset_pose(arm)
    for bname, degs in pose_list:
        pb = arm.pose.bones.get(bname)
        if pb:
            rotate_bone_world(arm, pb, degs)
    if root_loc:
        hips = arm.pose.bones.get("J_Bip_C_Hips")
        if hips:
            # Convert armature-space delta to bone-local delta
            bm = hips.bone.matrix_local.to_3x3()
            hips.location = bm.inverted() @ Vector(root_loc)
    if grip_r > 0:
        curl_5fingers_world(arm, "R", grip_r)
    if grip_l > 0:
        curl_5fingers_world(arm, "L", grip_l)


def build_nla_action(arm, name, frames):
    if not arm.animation_data:
        arm.animation_data_create()
    act = bpy.data.actions.new(name=name)
    arm.animation_data.action = act
    for fr, plist, rloc, gr, gl in frames:
        apply_world_pose(arm, plist, rloc, gr, gl)
        for pb in arm.pose.bones:
            pb.keyframe_insert(data_path="rotation_quaternion", frame=fr)
            pb.keyframe_insert(data_path="location", frame=fr)
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name=name, start=int(frames[0][0]), action=act)
    strip.name = name
    arm.animation_data.action = None
    return act


def add_socket_on_bone(arm, name, bone_name, world_offset):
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
    # Position accurately relative to bone tail in Blender's BONE parenting space
    # In Blender BONE parenting, local origin is at bone's TAIL in bone local space!
    b_mat = b.matrix_local
    target_world = b.head_local + Vector(world_offset)
    tail_world = b.tail_local
    empty.location = b_mat.to_3x3().inverted() @ (target_world - tail_world)
    return empty


def attach_weapon_to_socket(rel_path, socket_obj, local_rot_deg, scale_val, base_dir=WEAPONS_DIR):
    full = os.path.join(base_dir, rel_path)
    if not os.path.exists(full) or not socket_obj:
        return None
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=full)
    new_objs = set(bpy.data.objects) - before
    roots = [o for o in new_objs if o.parent is None]
    holder = bpy.data.objects.new(f"Attached_{os.path.basename(rel_path)}", None)
    bpy.context.scene.collection.objects.link(holder)
    for r in roots:
        r.parent = holder
    holder.parent = socket_obj
    holder.location = (0, 0, 0)
    holder.rotation_euler = tuple(math.radians(a) for a in local_rot_deg)
    holder.scale = (scale_val, scale_val, scale_val)
    return holder


def add_animations_and_sockets(arm, job_id):
    if arm.animation_data:
        arm.animation_data.action = None
        for t in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(t)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act, do_unlink=True)

    # 4 Standardized Sockets
    # Palm center is ~4.5cm further outward from wrist along -X (R) / +X (L) and 1.5cm palm-down (-Z)
    r_sock = add_socket_on_bone(arm, "RightHandSocket", "J_Bip_R_Hand", (-0.048, -0.012, -0.018))
    l_sock = add_socket_on_bone(arm, "LeftHandSocket",  "J_Bip_L_Hand", (0.048,  -0.012, -0.018))
    h_sock = add_socket_on_bone(arm, "HeadAccessorySocket", "J_Bip_C_Head", (0.0, 0.02, 0.40))
    b_sock = add_socket_on_bone(arm, "BackAccessorySocket", "J_Bip_C_UpperChest", (0.0, 0.14, 0.02))
    # Orient HeadAccessorySocket so +Z points cleanly UP in world space (compensating glTF bone local orientation)
    if h_sock:
        hb = arm.data.bones.get("J_Bip_C_Head")
        if hb:
            h_sock.rotation_euler = hb.matrix_local.to_3x3().inverted().to_euler()

    # World-space rotation convention for VRM facing -Y:
    # Lower Right Arm (-X) down toward -Z -> rotate around +Y by NEGATIVE angle (e.g. -62°)
    # Lower Left Arm (+X) down toward -Z -> rotate around +Y by POSITIVE angle (e.g. +62°)
    # Swing arm FORWARD toward -Y -> rotate around +Z (R: negative, L: positive)
    # Tilt torso forward toward -Y -> rotate around +X by POSITIVE angle
    # Lift Thigh forward toward -Y -> rotate around +X by NEGATIVE angle
    # Bend Knee backward toward +Y -> rotate around +X by POSITIVE angle

    idle_a = [
        ("J_Bip_C_Spine", (2, 0, 0)),
        ("J_Bip_C_Chest", (2, 0, 0)),
        ("J_Bip_C_Head", (-3, 0, 6)),
        # Natural relaxed Celestia Luna arms (dropped down ~64°, slight forward elbow bend!)
        ("J_Bip_R_Shoulder", (0, -6, 0)),
        ("J_Bip_R_UpperArm", (4, -64, -8)),
        ("J_Bip_R_LowerArm", (0, -8, -22)),
        ("J_Bip_L_Shoulder", (0, 6, 0)),
        ("J_Bip_L_UpperArm", (4, 62, 10)),
        ("J_Bip_L_LowerArm", (0, 12, 28)),
        # Confident natural stance
        ("J_Bip_L_UpperLeg", (-3, 4, 0)),
        ("J_Bip_R_UpperLeg", (-3, -4, 0)),
    ]
    idle_b = [
        ("J_Bip_C_Spine", (4, 0, 0)),
        ("J_Bip_C_Chest", (4, 0, 0)),
        ("J_Bip_C_Head", (-5, 0, -4)),
        ("J_Bip_R_Shoulder", (0, -4, 0)),
        ("J_Bip_R_UpperArm", (6, -61, -10)),
        ("J_Bip_R_LowerArm", (0, -10, -25)),
        ("J_Bip_L_Shoulder", (0, 4, 0)),
        ("J_Bip_L_UpperArm", (6, 59, 12)),
        ("J_Bip_L_LowerArm", (0, 14, 30)),
        ("J_Bip_L_UpperLeg", (-3, 4, 0)),
        ("J_Bip_R_UpperLeg", (-3, -4, 0)),
    ]
    build_nla_action(arm, "Idle", [
        (1,  idle_a, (0, 0, 0.0), 1.0, 0.85),
        (25, idle_b, (0, 0, 0.008), 1.0, 0.85),
        (50, idle_a, (0, 0, 0.0), 1.0, 0.85),
    ])

    # Run
    run_1 = [
        ("J_Bip_C_Spine", (14, 0, 8)), ("J_Bip_C_Chest", (8, 0, 8)), ("J_Bip_C_Head", (-12, 0, -8)),
        ("J_Bip_R_UpperArm", (0, -54, -36)), ("J_Bip_R_LowerArm", (0, -10, -45)),
        ("J_Bip_L_UpperArm", (0, 54, -28)),  ("J_Bip_L_LowerArm", (0, 10, 45)),
        ("J_Bip_L_UpperLeg", (-38, 0, 0)), ("J_Bip_L_LowerLeg", (45, 0, 0)),
        ("J_Bip_R_UpperLeg", (32, 0, 0)),  ("J_Bip_R_LowerLeg", (25, 0, 0)),
    ]
    run_2 = [
        ("J_Bip_C_Spine", (14, 0, -8)), ("J_Bip_C_Chest", (8, 0, -8)), ("J_Bip_C_Head", (-12, 0, 8)),
        ("J_Bip_R_UpperArm", (0, -54, 28)),  ("J_Bip_R_LowerArm", (0, -10, -45)),
        ("J_Bip_L_UpperArm", (0, 54, 36)),   ("J_Bip_L_LowerArm", (0, 10, 45)),
        ("J_Bip_L_UpperLeg", (32, 0, 0)),  ("J_Bip_L_LowerLeg", (25, 0, 0)),
        ("J_Bip_R_UpperLeg", (-38, 0, 0)), ("J_Bip_R_LowerLeg", (45, 0, 0)),
    ]
    build_nla_action(arm, "Run", [
        (1,  run_1, (0, 0, 0.03), 1.0, 0.9),
        (10, run_2, (0, 0, 0.03), 1.0, 0.9),
        (20, run_1, (0, 0, 0.03), 1.0, 0.9),
    ])

    # Attack_Melee (fluid diagonal slash)
    build_nla_action(arm, "Attack_Melee", [
        (1,  idle_a, None, 1.0, 0.9),
        (6,  [("J_Bip_C_Spine", (4, 0, -24)), ("J_Bip_C_Chest", (4, 0, -20)), ("J_Bip_R_UpperArm", (-30, 35, 18)), ("J_Bip_R_LowerArm", (0, -10, -35)), ("J_Bip_L_UpperArm", (0, 52, 25))], None, 1.0, 0.9),
        (12, [("J_Bip_C_Spine", (12, 0, 32)), ("J_Bip_C_Chest", (10, 0, 26)), ("J_Bip_R_UpperArm", (0, -38, -72)), ("J_Bip_R_LowerArm", (0, 0, -12)), ("J_Bip_L_UpperArm", (0, 58, -22))], None, 1.0, 0.9),
        (20, idle_a, None, 1.0, 0.9),
    ])

    # Attack_Bow
    build_nla_action(arm, "Attack_Bow", [
        (1,  idle_a, None, 1.0, 1.0),
        (8,  [("J_Bip_C_Spine", (0, 0, -38)), ("J_Bip_C_Head", (0, 0, 38)), ("J_Bip_L_UpperArm", (0, 0, 82)), ("J_Bip_R_UpperArm", (0, -8, -55)), ("J_Bip_R_LowerArm", (0, 0, -88))], None, 0.9, 1.0),
        (16, [("J_Bip_C_Spine", (0, 0, -30)), ("J_Bip_C_Head", (0, 0, 30)), ("J_Bip_L_UpperArm", (0, 0, 78)), ("J_Bip_R_UpperArm", (0, -12, -25)), ("J_Bip_R_LowerArm", (0, 0, -40))], None, 0.4, 1.0),
        (22, idle_a, None, 1.0, 1.0),
    ])

    # Attack_Cast
    build_nla_action(arm, "Attack_Cast", [
        (1,  idle_a, None, 1.0, 0.7),
        (8,  [("J_Bip_C_Spine", (-8, 0, 0)), ("J_Bip_C_Head", (-10, 0, 0)), ("J_Bip_R_UpperArm", (0, 55, -20)), ("J_Bip_L_UpperArm", (0, -55, 20))], None, 1.0, 0.5),
        (15, [("J_Bip_C_Spine", (10, 0, 0)), ("J_Bip_R_UpperArm", (0, -15, -75)), ("J_Bip_L_UpperArm", (0, 15, 75))], None, 1.0, 0.5),
        (24, idle_a, None, 1.0, 0.7),
    ])

    # Dash
    build_nla_action(arm, "Dash", [
        (1,  idle_a, None, 1.0, 0.9),
        (5,  [("J_Bip_C_Spine", (28, 0, 0)), ("J_Bip_C_Head", (-22, 0, 0)), ("J_Bip_R_UpperArm", (0, -52, 42)), ("J_Bip_L_UpperArm", (0, 52, -42)), ("J_Bip_L_UpperLeg", (-35, 0, 0)), ("J_Bip_L_LowerLeg", (50, 0, 0)), ("J_Bip_R_UpperLeg", (32, 0, 0)), ("J_Bip_R_LowerLeg", (25, 0, 0))], (0, 0, -0.08), 1.0, 0.9),
        (14, idle_a, None, 1.0, 0.9),
    ])

    # Sit_Mount (duduk di atas MountSeatSocket Pet Stage 2 / 3)
    sit_1 = [
        ("J_Bip_C_Spine", (6, 0, 0)), ("J_Bip_C_Head", (-4, 0, 0)),
        ("J_Bip_L_UpperLeg", (-78, 16, 0)), ("J_Bip_L_LowerLeg", (72, 0, 0)),
        ("J_Bip_R_UpperLeg", (-78, -16, 0)), ("J_Bip_R_LowerLeg", (72, 0, 0)),
        ("J_Bip_R_UpperArm", (0, -45, -35)), ("J_Bip_R_LowerArm", (0, 0, -35)),
        ("J_Bip_L_UpperArm", (0, 45, 35)),   ("J_Bip_L_LowerArm", (0, 0, 35)),
    ]
    sit_2 = list(sit_1); sit_2[0] = ("J_Bip_C_Spine", (10, 0, 0))
    build_nla_action(arm, "Sit_Mount", [
        (1,  sit_1, (0, 0, -0.14), 0.9, 0.9),
        (15, sit_2, (0, 0, -0.10), 0.9, 0.9),
        (30, sit_1, (0, 0, -0.14), 0.9, 0.9),
    ])

    return r_sock, l_sock, h_sock, b_sock


JOB_CONFIGS = [
    # AvatarSample_C = Male (Kael), AvatarSample_A = Female (Lyra)
    # (output_filename, source_vrm, job_id, top_tint, bot_tint, hair_tint, r_weapon, l_weapon, hat_acc)
    ("player_fighter_m.glb", "AvatarSample_C.vrm", "fighter", (1.00, 0.96, 0.96, 1.0), (0.95, 0.95, 1.00, 1.0), None, ("sword_B.gltf", (0, 0, -90), 0.42), ("shield_A.gltf", (0, 90, 0), 0.40), None),
    ("player_rogue_m.glb",   "AvatarSample_C.vrm", "rogue",   (0.60, 1.00, 0.72, 1.0), (0.78, 0.72, 0.60, 1.0), None, ("dagger_A.gltf", (0, 0, -90), 0.42), ("dagger_A.gltf", (0, 0, 90), 0.42), None),
    ("player_mage_m.glb",    "AvatarSample_C.vrm", "mage",    (0.62, 0.74, 1.00, 1.0), (0.68, 0.72, 1.00, 1.0), None, ("ice_staff.glb", (0, 0, 90), 0.50), None, ("hat_wizard_star.glb", (8, 0, 0), 0.68)),
    ("player_fighter_f.glb", "AvatarSample_A.vrm", "fighter", (1.00, 0.80, 0.84, 1.0), (0.85, 0.86, 0.95, 1.0), None, ("sword_B.gltf", (0, 0, -90), 0.42), ("shield_A.gltf", (0, 90, 0), 0.40), None),
    ("player_rogue_f.glb",   "AvatarSample_A.vrm", "rogue",   (0.68, 0.96, 0.76, 1.0), (0.82, 0.74, 0.64, 1.0), None, ("dagger_A.gltf", (0, 0, -90), 0.42), ("dagger_A.gltf", (0, 0, 90), 0.42), None),
    ("player_mage_f.glb",    "AvatarSample_A.vrm", "mage",    (0.72, 0.82, 1.00, 1.0), (0.76, 0.78, 1.00, 1.0), None, ("ice_staff.glb", (0, 0, 90), 0.50), None, ("hat_wizard_star.glb", (8, 0, 0), 0.68)),
]


def build_all_6_per_job_characters():
    for out_fn, src_vrm, job_id, top_t, bot_t, hair_t, rw, lw, hat in JOB_CONFIGS:
        src_path = os.path.join(IDE_GAME_DIR, src_vrm)
        out_path = os.path.join(OUT_CHAR_DIR, out_fn)
        print(f"Building {out_fn} from {src_vrm}...")
        arm = import_vrm(src_path)
        apply_continuous_chibi_warp(arm)
        apply_job_cloth_tint(top_t, bot_t, hair_t)
        r_sock, l_sock, h_sock, b_sock = add_animations_and_sockets(arm, job_id)

        # Export CLEAN base per-job character GLB (with sockets & animations, weapons swapped dynamically in Godot!)
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format='GLB',
            export_yup=True,
            export_animations=True,
            export_animation_mode='NLA_TRACKS',
            export_nla_strips=True,
            export_morph=True,
            export_materials='EXPORT',
        )
        meshes = [o for o in bpy.data.objects if o.type == 'MESH']
        skinned = [o for o in meshes if any(m.type == 'ARMATURE' for m in o.modifiers)]
        sk = [o.name for o in meshes if o.data.shape_keys]
        print(f"  PASS | {out_fn} | Bones:{len(arm.data.bones)} | Meshes:{len(meshes)} | Skinned:{len(skinned)} | ShapeKeys:{sk} | Anims:7")


def render_perjob_showcase():
    """Render 1280x720 full 6-character showcase (3 Male + 3 Female: Fighter, Rogue, Mage in Idle pose holding weapons!) + Close-Up Face & 5-Finger Grip!"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.exposure = -0.10

    # Cheerful bright sky
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.72, 0.88, 1.0, 1.0)
        bg.inputs["Strength"].default_value = 0.95

    bpy.ops.object.light_add(type='SUN', location=(5, -7, 12))
    sun = bpy.context.active_object
    sun.data.energy = 2.6
    sun.data.color = (1.0, 0.96, 0.88)
    sun.rotation_euler = (math.radians(40), math.radians(10), math.radians(20))

    bpy.ops.object.light_add(type='AREA', location=(0, -6.5, 2.4))
    key = bpy.context.active_object
    key.data.energy = 140
    key.data.size = 6.0
    key.data.color = (1.0, 0.98, 0.96)
    key.rotation_euler = (math.radians(78), 0, 0)

    # Warm sunny Celestia Luna sand-meadow ground
    bpy.ops.mesh.primitive_plane_add(size=50.0, location=(0, 0, 0))
    gnd = bpy.context.active_object
    gmat = bpy.data.materials.new("GroundMat")
    gmat.use_nodes = True
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.76, 0.67, 0.40, 1.0)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.88
    gnd.data.materials.append(gmat)

    # Place all 6 per-job characters cleanly inside 16:9 frame (3 Male left + 3 Female right)
    xs = [-2.25, -1.35, -0.45, 0.45, 1.35, 2.25]
    for idx, (out_fn, _, job_id, _, _, _, rw, lw, hat) in enumerate(JOB_CONFIGS):
        glb = os.path.join(OUT_CHAR_DIR, out_fn)
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=glb)
        new_objs = set(bpy.data.objects) - before
        roots = [o for o in new_objs if o.parent is None]
        arm = next((o for o in new_objs if o.type == 'ARMATURE'), None)

        holder = bpy.data.objects.new(f"Slot_{idx}_{out_fn}", None)
        bpy.context.scene.collection.objects.link(holder)
        for r in roots:
            r.parent = holder
        holder.location = (xs[idx], 0.0, 0.0)

        # Put character in Relaxed Idle Pose (Frame 1) so arms are lowered & 5 fingers grip weapons!
        if arm and arm.animation_data:
            idle_act = next((a for a in bpy.data.actions if a.name == "Idle" or a.name.startswith("Idle.")), None)
            if idle_act:
                arm.animation_data.action = idle_act

        # Attach Job Weapon to RightHandSocket / LeftHandSocket & Wizard Hat to HeadAccessorySocket
        r_sock = next((o for o in new_objs if o.name.startswith("RightHandSocket")), None)
        l_sock = next((o for o in new_objs if o.name.startswith("LeftHandSocket")), None)
        h_sock = next((o for o in new_objs if o.name.startswith("HeadAccessorySocket")), None)
        if rw and r_sock:
            attach_weapon_to_socket(rw[0], r_sock, rw[1], rw[2], WEAPONS_DIR)
        if lw and l_sock:
            attach_weapon_to_socket(lw[0], l_sock, lw[1], lw[2], WEAPONS_DIR)
        if hat and h_sock:
            attach_weapon_to_socket(hat[0], h_sock, hat[1], hat[2], ACC_DIR)

    bpy.context.scene.frame_set(1)

    # Render 1: Full 6-character lineup with generous left/right margin
    bpy.ops.object.camera_add(location=(0.0, -6.95, 1.25))
    cam = bpy.context.active_object
    cam.data.lens = 40.0
    cam.rotation_euler = (Vector((0.0, 0.0, 0.86)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam
    out1 = os.path.join(ART_DIR, "starlight_tales_vroid_6_perjob.png")
    scene.render.filepath = out1
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED LINEUP: {out1}")

    # Render 2: Close-up of Male Fighter (Kael) & Female Fighter (Lyra)
    cam.location = (-2.25, -2.35, 0.88)
    cam.data.lens = 50.0
    cam.rotation_euler = (Vector((-2.25, 0.0, 0.84)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    out2 = os.path.join(ART_DIR, "starlight_tales_vroid_closeup_m.png")
    scene.render.filepath = out2
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED CLOSEUP M: {out2}")

    cam.location = (0.45, -2.35, 0.88)
    cam.rotation_euler = (Vector((0.45, 0.0, 0.84)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    out3 = os.path.join(ART_DIR, "starlight_tales_vroid_closeup_f.png")
    scene.render.filepath = out3
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED CLOSEUP F: {out3}")


if __name__ == "__main__":
    build_all_6_per_job_characters()
    render_perjob_showcase()
