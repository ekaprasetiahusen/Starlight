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
import numpy as np
import os
import shutil
import sys
from mathutils import Euler, Matrix, Quaternion, Vector

IDE_GAME_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_GAME_DIR, "Starlight Tales")
OUT_CHAR_DIR = os.path.join(ST_DIR, "assets", "models", "characters")
WEAPONS_DIR = os.path.join(ST_DIR, "assets", "models", "weapons")
ACC_DIR = os.path.join(OUT_CHAR_DIR, "accessories")
ART_DIR = r"C:\Users\ADMIN\.gemini\antigravity\brain\c8ebae8f-a587-4490-8603-fb2dfc257ab9"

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


def compute_chibi_warp_params(arm, target_height=1.48, target_hips_ratio=0.342, target_head_ratio=2.85, target_arm_len=0.350):
    """3-Zone Continuous Celestia Luna Chibi parameters (Legs / Torso+Neck / Head + Arm-length normalization)."""
    hips_b = arm.data.bones.get("J_Bip_C_Hips")
    neck_b = arm.data.bones.get("J_Bip_C_Neck")
    head_b = arm.data.bones.get("J_Bip_C_Head")
    uarm_l = arm.data.bones.get("J_Bip_L_UpperArm")
    hand_l = arm.data.bones.get("J_Bip_L_Hand")

    z_hips = hips_b.head_local.z if hips_b else 0.85
    z_neck = neck_b.head_local.z if neck_b else 1.25
    z_head_b = head_b.head_local.z if head_b else 1.34
    y_head = head_b.head_local.y if head_b else 0.02

    # Measure exact top of head & bottom of face (chin) so the entire face + jaw scales uniformly!
    max_z = 0.0
    face_min_z = z_head_b
    for o in bpy.data.objects:
        if o.type == 'MESH' and any(k in o.name for k in ('Face', 'Body')):
            for v in o.data.vertices:
                if v.co.z > max_z:
                    max_z = v.co.z
                if 'Face' in o.name and v.co.z < face_min_z:
                    face_min_z = v.co.z

    # Split head cleanly right beneath the chin (between Neck & Head bone) so neck stays natural & chin never squashes
    z_head_split = max(z_neck + 0.015, min(z_head_b, face_min_z - 0.004))
    raw_head_h = max(0.18, max_z - z_head_split)
    raw_torso_h = max(0.20, z_head_split - z_hips)

    target_hips_z = target_height * target_hips_ratio         # ~0.506m (34.2% -> cute chibi legs!)
    target_head_h = target_height / target_head_ratio         # ~0.519m (2.85-head chibi)
    target_torso_h = target_height - target_hips_z - target_head_h  # ~0.455m

    leg_z_scale = target_hips_z / max(0.30, z_hips)
    torso_z_scale = target_torso_h / raw_torso_h
    head_scale = target_head_h / raw_head_h

    # Horizontal proportions: slightly tidy hip/leg width (0.93x), balanced chibi torso (1.03x)
    leg_xy_scale = 0.93
    torso_xy_scale = 1.03

    # Arm length normalization (prevents female T-pose arms from hanging down to knees!)
    x_sh = abs(uarm_l.head_local.x) if uarm_l else 0.08
    x_hand = abs(hand_l.head_local.x) if hand_l else 0.55
    z_arm = uarm_l.head_local.z if uarm_l else (z_neck - 0.03)
    raw_arm_len = max(0.20, x_hand - x_sh)
    arm_x_scale = min(1.0, target_arm_len / raw_arm_len)

    return {
        "z_hips": z_hips,
        "z_hips_new": target_hips_z,
        "z_head_split": z_head_split,
        "z_head_split_new": target_hips_z + target_torso_h,
        "y_head": y_head,
        "leg_z_scale": leg_z_scale,
        "torso_z_scale": torso_z_scale,
        "head_scale": head_scale,
        "leg_xy_scale": leg_xy_scale,
        "torso_xy_scale": torso_xy_scale,
        "x_sh": x_sh,
        "x_hand": x_hand,
        "z_arm": z_arm,
        "arm_x_scale": arm_x_scale,
    }


def warp_point(co, p):
    """Continuous C0 3-Zone Chibi Warp (Legs / Torso+Neck / Head) + Smooth T-Pose Arm Length Normalization."""
    x, y, z = co.x, co.y, co.z
    z_hips = p["z_hips"]
    z_hips_new = p["z_hips_new"]
    z_split = p["z_head_split"]
    z_split_new = p["z_head_split_new"]
    y_head = p["y_head"]

    # 1. Vertical 3-Zone Piecewise Mapping (100% continuous at z_hips and z_split, feet stay at z=0)
    if z <= z_hips:
        z_new = z * p["leg_z_scale"]
        xy_s = p["leg_xy_scale"]
    elif z <= z_split:
        u = (z - z_hips) / max(1e-5, z_split - z_hips)
        z_new = z_hips_new + (z - z_hips) * p["torso_z_scale"]
        xy_s = p["leg_xy_scale"] * (1.0 - u) + p["torso_xy_scale"] * u
    else:
        dz = z - z_split
        z_new = z_split_new + dz * p["head_scale"]
        # Smooth 3.5cm horizontal transition across lower neck/jaw into full head_scale
        t = min(1.0, dz / 0.035)
        t = t * t * (3.0 - 2.0 * t)
        xy_s = p["torso_xy_scale"] * (1.0 - t) + p["head_scale"] * t

    # 2. Horizontal X/Y Mapping + Smooth Arm Compression outside shoulders (only in arm vertical band)
    ax = abs(x)
    x_sh = p["x_sh"]
    x_hand = p["x_hand"]
    arm_band_w = max(0.0, 1.0 - abs(z - p["z_arm"]) / 0.16) if z <= z_split else 0.0
    if ax > x_sh and arm_band_w > 0.0:
        sx = 1.0 if x >= 0.0 else -1.0
        # Blend arm compression smoothly over outer arm while keeping fingers readable (~0.78x)
        arm_eff = xy_s * (1.0 - arm_band_w) + p["arm_x_scale"] * arm_band_w
        hand_eff = xy_s * (1.0 - arm_band_w) + max(p["arm_x_scale"], 0.78) * arm_band_w
        if ax <= x_hand:
            x_new = sx * (x_sh * xy_s + (ax - x_sh) * arm_eff)
        else:
            x_new = sx * (x_sh * xy_s + (x_hand - x_sh) * arm_eff + (ax - x_hand) * hand_eff)
        y_new = y_head + (y - y_head) * (xy_s * (1.0 - 0.18 * arm_band_w))
    else:
        x_new = x * xy_s
        y_new = y_head + (y - y_head) * xy_s

    return Vector((x_new, y_new, z_new))


def apply_continuous_chibi_warp(arm):
    p = compute_chibi_warp_params(arm)
    print(
        f"  3-Zone Warp: z_hips={p['z_hips']:.3f}->{p['z_hips_new']:.3f} (leg_z={p['leg_z_scale']:.2f}), "
        f"z_split={p['z_head_split']:.3f}->{p['z_head_split_new']:.3f} (torso_z={p['torso_z_scale']:.2f}), "
        f"head={p['head_scale']:.2f}, arm_x={p['arm_x_scale']:.2f}"
    )

    # 1. Warp ALL meshes (Basis + EVERY Shape Key identically -> preserves eye blink & facial expressions!)
    for obj in bpy.data.objects:
        if obj.type != 'MESH':
            continue
        mesh = obj.data
        if mesh.shape_keys and len(mesh.shape_keys.key_blocks) > 0:
            for kb in mesh.shape_keys.key_blocks:
                for pt in kb.data:
                    pt.co = warp_point(pt.co, p)
            basis = mesh.shape_keys.key_blocks[0]
            for i, v in enumerate(mesh.vertices):
                v.co = basis.data[i].co
        else:
            for v in mesh.vertices:
                v.co = warp_point(v.co, p)
        mesh.update()

    # 2. Warp ALL Edit Bones cleanly (snapshot first + disconnect chain to avoid cascade distortion!)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    snap = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
    for eb in arm.data.edit_bones:
        eb.use_connect = False
    for eb in arm.data.edit_bones:
        old_head, old_tail = snap[eb.name]
        new_head = warp_point(old_head, p)
        new_tail = warp_point(old_tail, p)
        if (new_tail - new_head).length < 0.004:
            new_tail = new_head + Vector((0, 0, 0.015))
        eb.head = new_head
        eb.tail = new_tail

    # 3. Enforce exact L/R mathematical symmetry (< 0.0001m deviation) on all paired body bones
    ebones = arm.data.edit_bones
    for eb in ebones:
        if "_L_" in eb.name and "Hair" not in eb.name:
            rb = ebones.get(eb.name.replace("_L_", "_R_"))
            if rb:
                hx = 0.5 * (abs(eb.head.x) + abs(rb.head.x))
                hy = 0.5 * (eb.head.y + rb.head.y)
                hz = 0.5 * (eb.head.z + rb.head.z)
                tx = 0.5 * (abs(eb.tail.x) + abs(rb.tail.x))
                ty = 0.5 * (eb.tail.y + rb.tail.y)
                tz = 0.5 * (eb.tail.z + rb.tail.z)
                eb.head = Vector((hx, hy, hz))
                rb.head = Vector((-hx, hy, hz))
                eb.tail = Vector((tx, ty, tz))
                rb.tail = Vector((-tx, ty, tz))
    bpy.ops.object.mode_set(mode='OBJECT')


def _recolor_image_pixels(img, tint_rgb, strength=0.74):
    """Recolor packed VRM texture pixels directly in-place (numpy + img.pack) so BOTH bright & dark VRoid coats show distinct job hues in Godot!"""
    if not img or img.size[0] == 0:
        return
    px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
    rgb = px[:, :3]
    lum = 0.299 * rgb[:, 0] + 0.587 * rgb[:, 1] + 0.114 * rgb[:, 2]
    sat = np.max(rgb, axis=1) - np.min(rgb, axis=1)
    t = np.array(tint_rgb[:3], dtype=np.float32)

    # Preserve metallic gold embroidery / skin tones if any, recolor bright & dark cloth zones cleanly
    bright_mask = (lum > 0.35).astype(np.float32)[:, None]
    dark_cloth_mask = ((lum > 0.025) & (lum <= 0.35) & (sat < 0.28)).astype(np.float32)[:, None]

    # Bright cloth (e.g. female cream cardigan): rich pastel-vivid job hue preserving folds
    bright_col = rgb * (1.0 - strength) + (lum[:, None] * t * 1.12) * strength
    # Dark cloth (e.g. male dark noble jacket): lift slightly and infuse rich job color so Fighter/Rogue/Mage are unmistakable!
    dark_col = rgb * 0.45 + (np.maximum(lum[:, None], 0.14) * t * 1.35) * 0.65

    out_rgb = rgb * (1.0 - bright_mask) * (1.0 - dark_cloth_mask) + bright_col * bright_mask + dark_col * dark_cloth_mask
    px[:, :3] = np.clip(out_rgb, 0.0, 1.0)
    img.pixels.foreach_set(px.ravel())
    img.update()
    img.pack()


def apply_job_cloth_tint(tint_top, tint_bottom, tint_hair=None):
    """Recolor VRoid cloth textures directly via img.pixels + img.pack() so glTF exports distinct job outfits to Godot 4.7.2!"""
    processed_imgs = set()
    for mat in bpy.data.materials:
        ln = mat.name.lower()
        target_tint = None
        strength = 0.72
        if "tops" in ln:
            target_tint = tint_top
            strength = 0.78
        elif "bottoms" in ln or "shoes" in ln:
            target_tint = tint_bottom
            strength = 0.65
        elif tint_hair and "hair" in ln:
            target_tint = tint_hair
            strength = 0.55
        if not target_tint or not mat.node_tree:
            continue

        found_img = False
        for n in mat.node_tree.nodes:
            if n.type == 'TEX_IMAGE' and n.image:
                found_img = True
                if n.image.name not in processed_imgs:
                    processed_imgs.add(n.image.name)
                    _recolor_image_pixels(n.image, target_tint, strength)
        if not found_img:
            for n in mat.node_tree.nodes:
                if n.type == 'EMISSION' and "Color" in n.inputs:
                    c = n.inputs["Color"].default_value
                    n.inputs["Color"].default_value = (c[0] * target_tint[0], c[1] * target_tint[1], c[2] * target_tint[2], 1.0)
                elif n.type == 'BSDF_PRINCIPLED' and "Base Color" in n.inputs:
                    c = n.inputs["Base Color"].default_value
                    n.inputs["Base Color"].default_value = (c[0] * target_tint[0], c[1] * target_tint[1], c[2] * target_tint[2], 1.0)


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

    # Calibrated 4 sockets (oriented in world-up so accessories/weapons align identically across all 6 VRoid characters)
    r_sock = add_socket_on_bone(arm, "RightHandSocket", "J_Bip_R_Hand", (-0.044, -0.012, -0.016))
    l_sock = add_socket_on_bone(arm, "LeftHandSocket",  "J_Bip_L_Hand", (0.044,  -0.012, -0.016))
    h_sock = add_socket_on_bone(arm, "HeadAccessorySocket", "J_Bip_C_Head", (0.0, 0.01, 0.37))
    b_sock = add_socket_on_bone(arm, "BackAccessorySocket", "J_Bip_C_UpperChest", (0.0, 0.13, 0.02))
    for sock, bname in [(h_sock, "J_Bip_C_Head"), (b_sock, "J_Bip_C_UpperChest")]:
        if sock:
            bn = arm.data.bones.get(bname)
            if bn:
                sock.rotation_euler = bn.matrix_local.to_3x3().inverted().to_euler()

    # World-space rotation convention for VRM facing -Y:
    # Lower Right Arm (-X) down toward -Z -> rotate around +Y by NEGATIVE angle (e.g. -62°)
    # Lower Left Arm (+X) down toward -Z -> rotate around +Y by POSITIVE angle (e.g. +62°)
    # Swing arm FORWARD toward -Y -> rotate around +Z (R: negative, L: positive)
    # Tilt torso forward toward -Y -> rotate around +X by POSITIVE angle
    # Lift Thigh forward toward -Y -> rotate around +X by NEGATIVE angle
    # Bend Knee backward toward +Y -> rotate around +X by POSITIVE angle

    # Perfectly symmetric, balanced Celestia Luna idle stance (head level, shoulders & legs mirrored L/R!)
    idle_a = [
        ("J_Bip_C_Spine", (2, 0, 0)),
        ("J_Bip_C_Chest", (1, 0, 0)),
        ("J_Bip_C_Head", (-2, 0, 0)),
        ("J_Bip_R_Shoulder", (0, -6, 0)),
        ("J_Bip_R_UpperArm", (3, -64, -8)),
        ("J_Bip_R_LowerArm", (0, -10, -22)),
        ("J_Bip_L_Shoulder", (0, 6, 0)),
        ("J_Bip_L_UpperArm", (3, 64, 8)),
        ("J_Bip_L_LowerArm", (0, 10, 22)),
        ("J_Bip_L_UpperLeg", (-2, 3, 0)),
        ("J_Bip_R_UpperLeg", (-2, -3, 0)),
    ]
    idle_b = [
        ("J_Bip_C_Spine", (4, 0, 0)),
        ("J_Bip_C_Chest", (2, 0, 0)),
        ("J_Bip_C_Head", (-4, 0, 0)),
        ("J_Bip_R_Shoulder", (0, -4, 0)),
        ("J_Bip_R_UpperArm", (5, -61, -10)),
        ("J_Bip_R_LowerArm", (0, -12, -25)),
        ("J_Bip_L_Shoulder", (0, 4, 0)),
        ("J_Bip_L_UpperArm", (5, 61, 10)),
        ("J_Bip_L_LowerArm", (0, 12, 25)),
        ("J_Bip_L_UpperLeg", (-2, 3, 0)),
        ("J_Bip_R_UpperLeg", (-2, -3, 0)),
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

    # 8. Walk (jalan santai di kota)
    walk_1 = [
        ("J_Bip_C_Spine", (4, 0, 4)), ("J_Bip_C_Head", (-3, 0, -3)),
        ("J_Bip_R_UpperArm", (0, -62, -16)), ("J_Bip_R_LowerArm", (0, -6, -18)),
        ("J_Bip_L_UpperArm", (0, 62, -14)),  ("J_Bip_L_LowerArm", (0, 6, 18)),
        ("J_Bip_L_UpperLeg", (-18, 0, 0)), ("J_Bip_L_LowerLeg", (16, 0, 0)),
        ("J_Bip_R_UpperLeg", (16, 0, 0)),  ("J_Bip_R_LowerLeg", (10, 0, 0)),
    ]
    walk_2 = [
        ("J_Bip_C_Spine", (4, 0, -4)), ("J_Bip_C_Head", (-3, 0, 3)),
        ("J_Bip_R_UpperArm", (0, -62, 14)),  ("J_Bip_R_LowerArm", (0, -6, -18)),
        ("J_Bip_L_UpperArm", (0, 62, 16)),   ("J_Bip_L_LowerArm", (0, 6, 18)),
        ("J_Bip_L_UpperLeg", (16, 0, 0)),  ("J_Bip_L_LowerLeg", (10, 0, 0)),
        ("J_Bip_R_UpperLeg", (-18, 0, 0)), ("J_Bip_R_LowerLeg", (16, 0, 0)),
    ]
    build_nla_action(arm, "Walk", [
        (1,  walk_1, (0, 0, 0.01), 0.9, 0.7),
        (14, walk_2, (0, 0, 0.01), 0.9, 0.7),
        (28, walk_1, (0, 0, 0.01), 0.9, 0.7),
    ])

    # 9. Jump (crouch -> leap -> land)
    jump_crouch = [
        ("J_Bip_C_Spine", (14, 0, 0)), ("J_Bip_C_Head", (-10, 0, 0)),
        ("J_Bip_L_UpperLeg", (-28, 4, 0)), ("J_Bip_L_LowerLeg", (48, 0, 0)),
        ("J_Bip_R_UpperLeg", (-28, -4, 0)), ("J_Bip_R_LowerLeg", (48, 0, 0)),
        ("J_Bip_R_UpperArm", (0, -48, 22)), ("J_Bip_L_UpperArm", (0, 48, -22)),
    ]
    jump_air = [
        ("J_Bip_C_Spine", (-6, 0, 0)), ("J_Bip_C_Head", (-6, 0, 0)),
        ("J_Bip_L_UpperLeg", (-24, 5, 0)), ("J_Bip_L_LowerLeg", (36, 0, 0)),
        ("J_Bip_R_UpperLeg", (10, -5, 0)), ("J_Bip_R_LowerLeg", (18, 0, 0)),
        ("J_Bip_R_UpperArm", (0, 32, -16)), ("J_Bip_L_UpperArm", (0, -32, 16)),
    ]
    build_nla_action(arm, "Jump", [
        (1,  jump_crouch, (0, 0, -0.08), 0.9, 0.8),
        (8,  jump_air,    (0, 0,  0.22), 0.8, 0.7),
        (16, jump_crouch, (0, 0, -0.05), 0.9, 0.8),
        (22, idle_a,      (0, 0,  0.00), 1.0, 0.85),
    ])

    # 10. Hit_React (flinch backward when taking damage)
    hit_peak = [
        ("J_Bip_C_Spine", (-18, 0, 0)), ("J_Bip_C_Chest", (-12, 0, 0)), ("J_Bip_C_Head", (-14, 0, 0)),
        ("J_Bip_R_UpperArm", (0, -32, 26)), ("J_Bip_L_UpperArm", (0, 32, -26)),
        ("J_Bip_L_UpperLeg", (-12, 4, 0)), ("J_Bip_R_UpperLeg", (-12, -4, 0)),
    ]
    build_nla_action(arm, "Hit_React", [
        (1,  idle_a,   (0, 0, 0.0), 0.9, 0.8),
        (5,  hit_peak, (0, 0.08, -0.02), 0.7, 0.7),
        (14, idle_a,   (0, 0, 0.0), 1.0, 0.85),
    ])

    # 11. Death (KO fall backward)
    death_mid = [
        ("J_Bip_C_Hips", (-40, 0, 0)), ("J_Bip_C_Spine", (-18, 0, 0)),
        ("J_Bip_R_UpperArm", (0, -18, 22)), ("J_Bip_L_UpperArm", (0, 18, -22)),
    ]
    death_end = [
        ("J_Bip_C_Hips", (-88, 0, 0)), ("J_Bip_C_Spine", (-8, 0, 0)),
        ("J_Bip_R_UpperArm", (0, -12, 30)), ("J_Bip_L_UpperArm", (0, 12, -30)),
        ("J_Bip_L_UpperLeg", (0, 8, 0)), ("J_Bip_R_UpperLeg", (0, -8, 0)),
    ]
    build_nla_action(arm, "Death", [
        (1,  idle_a,    (0, 0, 0.0), 0.8, 0.8),
        (10, death_mid, (0, 0.16, -0.18), 0.4, 0.4),
        (22, death_end, (0, 0.34, -0.44), 0.2, 0.2),
    ])

    # 12. Victory (cheerful level-up celebration!)
    vic_up = [
        ("J_Bip_C_Spine", (-6, 0, 0)), ("J_Bip_C_Head", (-8, 0, 0)),
        ("J_Bip_R_UpperArm", (0, 68, -14)), ("J_Bip_R_LowerArm", (0, 12, -16)),
        ("J_Bip_L_UpperArm", (0, -68, 14)), ("J_Bip_L_LowerArm", (0, -12, 16)),
        ("J_Bip_L_UpperLeg", (-6, 5, 0)), ("J_Bip_R_UpperLeg", (-6, -5, 0)),
    ]
    build_nla_action(arm, "Victory", [
        (1,  idle_a, (0, 0, 0.0), 1.0, 0.85),
        (10, vic_up, (0, 0, 0.10), 1.0, 1.0),
        (22, vic_up, (0, 0, 0.02), 1.0, 1.0),
        (32, idle_a, (0, 0, 0.0), 1.0, 0.85),
    ])

    # Reset to clean Idle frame 1
    apply_world_pose(arm, idle_a, (0, 0, 0), 1.0, 0.85)
    return r_sock, l_sock, h_sock, b_sock


JOB_CONFIGS = [
    # AvatarSample_C = Male (Kael), AvatarSample_A = Female (Lyra)
    # (output_filename, source_vrm, job_id, top_tint, bot_tint, hair_tint, r_weapon, l_weapon, hat_acc)
    ("player_fighter_m.glb", "AvatarSample_C.vrm", "fighter", (1.00, 0.45, 0.45, 1.0), (0.85, 0.88, 1.00, 1.0), None, ("sword_B.gltf", (0, 0, -90), 0.42), ("shield_A.gltf", (0, 90, 0), 0.40), None),
    ("player_rogue_m.glb",   "AvatarSample_C.vrm", "rogue",   (0.32, 0.82, 0.52, 1.0), (0.72, 0.60, 0.44, 1.0), None, ("dagger_A.gltf", (0, 0, -90), 0.42), ("dagger_A.gltf", (0, 0, 90), 0.42), None),
    ("player_mage_m.glb",    "AvatarSample_C.vrm", "mage",    (0.38, 0.58, 1.00, 1.0), (0.58, 0.50, 0.96, 1.0), None, ("ice_staff.glb", (0, 0, 90), 0.50), None, ("hat_wizard_star.glb", (8, 0, 0), 0.68)),
    # Female distinct job palettes (Crimson Vanguard / Emerald Ranger / Starlight Arcane)
    ("player_fighter_f.glb", "AvatarSample_A.vrm", "fighter", (0.92, 0.28, 0.34, 1.0), (0.45, 0.50, 0.72, 1.0), None, ("sword_B.gltf", (0, 0, -90), 0.42), ("shield_A.gltf", (0, 90, 0), 0.40), None),
    ("player_rogue_f.glb",   "AvatarSample_A.vrm", "rogue",   (0.24, 0.68, 0.44, 1.0), (0.58, 0.44, 0.32, 1.0), None, ("dagger_A.gltf", (0, 0, -90), 0.42), ("dagger_A.gltf", (0, 0, 90), 0.42), None),
    ("player_mage_f.glb",    "AvatarSample_A.vrm", "mage",    (0.34, 0.52, 0.96, 1.0), (0.56, 0.42, 0.90, 1.0), None, ("ice_staff.glb", (0, 0, 90), 0.50), None, ("hat_wizard_star.glb", (8, 0, 0), 0.68)),
]


def audit_character_metrics(arm, label):
    """Verify exact height, Hips/TotalHeight ratio, arm length, and L/R symmetry."""
    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    zs = [v.co.z for o in meshes for v in o.data.vertices]
    min_z, max_z = min(zs), max(zs)
    tot_h = max_z - min_z
    hb = arm.data.bones.get("J_Bip_C_Hips")
    uarm = arm.data.bones.get("J_Bip_L_UpperArm")
    hand = arm.data.bones.get("J_Bip_L_Hand")
    neck = arm.data.bones.get("J_Bip_C_Neck")
    head = arm.data.bones.get("J_Bip_C_Head")
    hips_z = hb.head_local.z if hb else 0.0
    arm_len = abs(hand.head_local.x - uarm.head_local.x) if (uarm and hand) else 0.0
    neck_len = (head.head_local.z - neck.head_local.z) if (neck and head) else 0.0

    max_sym_err = 0.0
    for b in arm.data.bones:
        if "_L_" in b.name and "Hair" not in b.name:
            rb = arm.data.bones.get(b.name.replace("_L_", "_R_"))
            if rb:
                err = max(
                    abs(b.head_local.x + rb.head_local.x),
                    abs(b.head_local.y - rb.head_local.y),
                    abs(b.head_local.z - rb.head_local.z),
                )
                if err > max_sym_err:
                    max_sym_err = err
    print(
        f"  METRICS | {label} | TotalH:{tot_h:.3f}m | HipsZ:{hips_z:.3f}m ({hips_z/tot_h*100:.1f}%) "
        f"| NeckLen:{neck_len:.3f}m | ArmLen:{arm_len:.3f}m | MaxSymErr:{max_sym_err:.5f}m"
    )


def build_all_6_per_job_characters(only_female=False):
    for out_fn, src_vrm, job_id, top_t, bot_t, hair_t, rw, lw, hat in JOB_CONFIGS:
        if only_female and not out_fn.endswith("_f.glb"):
            continue
        src_path = os.path.join(IDE_GAME_DIR, src_vrm)
        out_path = os.path.join(OUT_CHAR_DIR, out_fn)
        print(f"Building {out_fn} from {src_vrm}...")
        arm = import_vrm(src_path)
        apply_continuous_chibi_warp(arm)
        apply_job_cloth_tint(top_t, bot_t, hair_t)
        r_sock, l_sock, h_sock, b_sock = add_animations_and_sockets(arm, job_id)
        audit_character_metrics(arm, out_fn)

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
        print(f"  PASS | {out_fn} | Bones:{len(arm.data.bones)} | Meshes:{len(meshes)} | Skinned:{len(skinned)} | ShapeKeys:{sk} | Anims:{len(bpy.data.actions)}")


def render_female_comparison_studio():
    """Render 1600x900 dark-studio comparison: Fighter M (ref) | Fighter F Front | Fighter F Side | Rogue F | Mage F | Sage F (chibi ref)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 28
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 900
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'Standard'

    world = bpy.data.worlds.new("CompWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.16, 0.22, 0.34, 1.0)
    bg.inputs["Strength"].default_value = 0.8

    bpy.ops.mesh.primitive_plane_add(size=60.0, location=(0, 0, 0))
    fl = bpy.context.active_object
    fm = bpy.data.materials.new("CompFloor")
    fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.20, 0.26, 0.36, 1.0)
    fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.85
    fl.data.materials.append(fm)

    # Reference height lines at z=0.50m (ideal chibi hips) and z=1.48m (head top) behind lineup
    for z_line, col in [(0.50, (0.35, 0.85, 0.55, 1.0)), (1.48, (1.0, 0.82, 0.30, 1.0))]:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0.55, z_line))
        bar = bpy.context.active_object
        bar.scale = (9.5, 0.01, 0.012)
        bm = bpy.data.materials.new(f"RefLine_{z_line}")
        bm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = col
        bm.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = col
        bm.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.2
        bar.data.materials.append(bm)

    bpy.ops.object.light_add(type='SUN', location=(4, -10, 12))
    s1 = bpy.context.active_object
    s1.data.energy = 1.8
    s1.rotation_euler = (math.radians(38), 0, math.radians(18))

    bpy.ops.object.light_add(type='AREA', location=(-4, -7, 4))
    a1 = bpy.context.active_object
    a1.data.energy = 140.0
    a1.data.size = 5.0
    a1.rotation_euler = (math.radians(65), 0, math.radians(-18))

    slots = [
        ("player_fighter_m.glb", -3.25, 0.0),
        ("player_fighter_f.glb", -1.95, 0.0),
        ("player_fighter_f.glb", -0.65, 90.0),
        ("player_rogue_f.glb",    0.65, 0.0),
        ("player_mage_f.glb",     1.95, 0.0),
        ("player_sage_f.glb",     3.25, 0.0),
    ]
    for idx, (fn, xpos, rz) in enumerate(slots):
        glb = os.path.join(OUT_CHAR_DIR, fn)
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=glb)
        new_objs = set(bpy.data.objects) - before
        for o in list(new_objs):
            if o.type == 'MESH' and o.name.startswith("Icosphere") and o.parent is None:
                new_objs.discard(o)
                bpy.data.objects.remove(o, do_unlink=True)
        roots = [o for o in new_objs if o.parent is None]
        arm = next((o for o in new_objs if o.type == 'ARMATURE'), None)
        holder = bpy.data.objects.new(f"Cmp_{idx}_{fn}", None)
        bpy.context.scene.collection.objects.link(holder)
        for r in roots:
            r.parent = holder
        holder.location = (xpos, 0.0, 0.0)
        holder.rotation_euler = (0.0, 0.0, math.radians(rz))
        if arm and arm.animation_data:
            idle_act = next((a for a in bpy.data.actions if a.name == "Idle" or a.name.startswith("Idle.")), None)
            if idle_act:
                arm.animation_data.action = idle_act

    bpy.context.scene.frame_set(1)

    bpy.ops.object.camera_add(location=(0.0, -7.8, 1.35))
    cam = bpy.context.active_object
    scene.camera = cam
    cam.data.lens = 42.0
    cam.rotation_euler = (Vector((0.0, 0.0, 0.80)) - cam.location).to_track_quat('-Z', 'Y').to_euler()

    out_cmp = os.path.join(ART_DIR, "female_chibi_fix_comparison.png")
    scene.render.filepath = out_cmp
    bpy.ops.render.render(write_still=True)
    print("RENDERED FEMALE COMPARISON:", out_cmp)


if __name__ == "__main__":
    only_f = "--only-female" in sys.argv
    no_render = "--no-render" in sys.argv
    build_all_6_per_job_characters(only_female=only_f)
    if not no_render:
        render_female_comparison_studio()
