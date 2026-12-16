r"""
style_vrm_anime_hero.py — Transform existing VRoid AvatarSample_C.vrm into a sharp shonen anime hero
matching the user's reference (NO glasses, sharp V-line masculine jaw, sleek almond luminous crystal-blue Six-Eyes,
snow-white lashes & sharp brows with cool lavender-blue contour, spiky snow-white hair with pale periwinkle shadows,
fair anime skin with bare 5-finger hands, high-collar midnight-navy uniform + gold chest pin, crisp anime ink outline).
Preserves 135 bones, 3 continuous skinned meshes (Body, Face, Hair), and all 58 Facial Shape Keys.
Exports Godot-ready GLB to assets/models/characters/player_starlight_styled.glb and renders a 7-panel Character Sheet.
"""
import bpy
import math
import os
import shutil
import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector

IDE_GAME_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_GAME_DIR, "Starlight Tales")
OUT_GLB = os.path.join(ST_DIR, "assets", "models", "characters", "player_starlight_styled.glb")
SCRATCH = r"C:\Users\ADMIN\.gemini\antigravity\brain\c8ebae8f-a587-4490-8603-fb2dfc257ab9\scratch"
os.makedirs(SCRATCH, exist_ok=True)


def clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


def smoothstep(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def import_vrm_clean(vrm_path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    tmp = vrm_path + ".tmp_style.glb"
    shutil.copy2(vrm_path, tmp)
    try:
        bpy.ops.import_scene.gltf(filepath=tmp)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o.name.startswith("Icosphere") and len(o.data.vertices) <= 60:
            bpy.data.objects.remove(o, do_unlink=True)
    return next(o for o in bpy.data.objects if o.type == 'ARMATURE')


def warp_to_sharp_shonen_anime(arm, target_height=1.74, target_head_ratio=5.75):
    """Two-stage continuous smooth diffeomorphism applied identically to Basis + all 58 Facial Shape Keys + Body/Hair + edit_bones:
    Stage 1: Stretch chibi proportions to sleek anime (~5.75 heads, 1.74m) cleanly at z_neck.
    Stage 2: Sculpt final-scale head smoothly into a sharp shonen V-line jaw, defined anime nose, and sleek almond eyes
    (guaranteed C1-smooth, never crossing z_neck!)."""
    neck = arm.data.bones.get("J_Bip_C_Neck")
    z_neck = neck.head_local.z if neck else 1.011
    y_neck = neck.head_local.y if neck else 0.029

    max_z = 0.0
    for o in bpy.data.objects:
        if o.type == 'MESH' and o.name in ('Face', 'Body'):
            for v in o.data.vertices:
                if v.co.z > max_z:
                    max_z = v.co.z
    head_h = max(0.20, max_z - z_neck)
    target_head_h = target_height / target_head_ratio      # ~0.303m
    target_body_h = target_height - target_head_h          # ~1.437m

    bzs = target_body_h / z_neck
    hs = target_head_h / head_h
    bxys = 1.00

    # Stage 1: Base proportion scaling — blend XY scale strictly INSIDE the neck column (z_neck - 0.045 .. z_neck + 0.004)
    # so 100% of the Face & chin (z >= 1.024) receives uniform head XY scale (hs) with ZERO chin jutting!
    # Add a subtle +6mm vertical neck lift above z_neck so neck is cleanly visible above the high collar!
    z_blend_lo = z_neck - 0.045
    z_blend_hi = z_neck + 0.004

    def scale_prop(co):
        x, y, z = co.x, co.y, co.z
        t_xy = smoothstep(z_blend_lo, z_blend_hi, z)
        xys = bxys * (1.0 - t_xy) + hs * t_xy
        neck_lift = 0.0065 * smoothstep(z_neck - 0.012, z_neck + 0.012, z)
        if z <= z_neck:
            z_out = z * bzs + neck_lift
        else:
            z_out = z_neck * bzs + (z - z_neck) * hs + neck_lift
        return Vector((x * xys, y_neck + (y - y_neck) * xys, z_out))

    # Measure scaled landmarks analytically from pre-warp Face measurements
    z_neck_s = z_neck * bzs + 0.003                        # ~1.440
    z_chin_s = scale_prop(Vector((0, -0.15, 1.024))).z     # ~1.450
    z_mouth_s = scale_prop(Vector((0, -0.17, 1.108))).z    # ~1.496
    z_nose_s = scale_prop(Vector((0, -0.18, 1.175))).z     # ~1.533
    z_eye_s = scale_prop(Vector((0, -0.17, 1.236))).z      # ~1.566
    z_brow_s = scale_prop(Vector((0, -0.17, 1.312))).z     # ~1.608
    y_face_front = scale_prop(Vector((0, -0.17, 1.236))).y

    # Stage 2: Smooth millimeter-accurate Shonen Face Sculpt in final world meters!
    def wpt(co, is_hair=False):
        p = scale_prop(co)
        x, y, z = p.x, p.y, p.z
        if z <= z_neck_s + 0.004:
            return p

        w_head = smoothstep(z_neck_s + 0.004, z_neck_s + 0.024, z)
        w_front = smoothstep(y_neck + 0.01, y_face_front + 0.025, y)

        # 1. Very light head slimming (-4.5%) so face stays balanced & masculine (not skinny/stretched!)
        x_new = x * (1.0 - 0.045 * w_head)
        y_new = y
        z_new = z

        # 2. Structured Shonen Jawline with Gonial Angle (Jaw Corner) + Blunt-Natural Masculine Chin!
        # Upper cheek -> jaw corner (down to mouth level): keep side jaw firm (-5% gentle taper only)
        w_upper_jaw = smoothstep(z_eye_s + 0.004, z_mouth_s - 0.006, z)
        # Below mouth -> chin: moderate taper (-10% only, NOT 22%!) so jawline bends cleanly from jaw corner to chin
        w_lower_jaw = smoothstep(z_mouth_s - 0.006, z_chin_s, z)
        jaw_taper = 1.0 - (0.05 * w_upper_jaw + 0.10 * w_lower_jaw) * w_head * (0.40 + 0.60 * w_front)
        x_new *= jaw_taper

        if not is_hair:
            # Subtle gonial jaw-corner definition just below ear/cheek level so male jawline reads crisp in front & 3/4 view!
            g_gonial = math.exp(-(((z - (z_mouth_s - 0.004)) / 0.018) ** 2)) * smoothstep(0.025, 0.050, abs(x)) * smoothstep(y_face_front, y_neck - 0.01, y)
            x_new *= (1.0 + 0.04 * g_gonial)

            # Flatten & softly lift the very bottom chin tip (+4.2mm Z lift + gentle width) so chin ends blunt-firm, ZERO cone/spike!
            w_chin_tip = math.exp(-((x / 0.032) ** 2)) * smoothstep(z_mouth_s - 0.012, z_chin_s, z) * smoothstep(y_neck - 0.01, y_face_front, y)
            z_new += 0.0042 * w_chin_tip
            x_new *= (1.0 + 0.09 * w_chin_tip)

            # Balanced masculine mouth: slightly wider (+12%) & 2.5mm lower so nose-mouth-chin spacing matches reference!
            g_mouth = math.exp(-((x / 0.038) ** 2)) * math.exp(-(((z - z_mouth_s) / 0.014) ** 2)) * smoothstep(y_face_front + 0.045, y_face_front - 0.005, y)
            x_new *= (1.0 + 0.12 * g_mouth)
            z_new -= 0.0025 * g_mouth

            # 3. Sleek sharp almond shonen eyes (compress vertical eye height 26% + subtle upward outer corner tilt!)
            dz_eye = z - z_eye_s
            g_eye = math.exp(-((dz_eye / 0.032) ** 2)) * w_front
            z_new -= 0.26 * dz_eye * g_eye

            # Fierce subtle upward outer-eye slant (+7mm at outer corners)
            slant_t = clamp((abs(x) - 0.026) / 0.055, 0.0, 1.0)
            z_new += 0.0085 * slant_t * g_eye

            # Lower brows slightly closer to eyes & angle sharply inward-down / outward-up like reference!
            g_brow = math.exp(-(((z - z_brow_s) / 0.018) ** 2)) * w_front
            z_new -= 0.007 * g_brow
            z_new += (0.0065 * slant_t - 0.0045 * (1.0 - slant_t)) * g_brow

            # 4. Crisp sculpted anime nose bridge & tip (+7mm forward)
            g_nose = math.exp(-((x / 0.012) ** 2)) * math.exp(-(((z - z_nose_s) / 0.018) ** 2)) * smoothstep(y_face_front + 0.03, y_face_front - 0.01, y)
            y_new -= 0.007 * g_nose
            z_new += 0.0015 * g_nose
        else:
            # Hair: let front spiky bangs drop gracefully slightly lower between the eyes
            w_bangs = smoothstep(y_face_front + 0.04, y_face_front - 0.02, y) * smoothstep(z_brow_s + 0.04, z_eye_s, z) * smoothstep(z_mouth_s, z_eye_s - 0.01, z)
            z_new -= 0.006 * w_bangs

        return Vector((x_new, y_new, z_new))

    for obj in bpy.data.objects:
        if obj.type != 'MESH':
            continue
        mesh = obj.data
        is_hair = (obj.name.lower().startswith("hair"))
        if mesh.shape_keys and len(mesh.shape_keys.key_blocks) > 0:
            for kb in mesh.shape_keys.key_blocks:
                for p in kb.data:
                    p.co = wpt(p.co, is_hair=is_hair)
            basis = mesh.shape_keys.key_blocks[0]
            for i, v in enumerate(mesh.vertices):
                v.co = basis.data[i].co
        else:
            for v in mesh.vertices:
                v.co = wpt(v.co, is_hair=is_hair)
        mesh.update()

    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for eb in arm.data.edit_bones:
        nh = wpt(eb.head.copy(), is_hair=False)
        nt = wpt(eb.tail.copy(), is_hair=False)
        if (nt - nh).length < 0.004:
            nt = nh + Vector((0, 0, 0.015))
        eb.head = nh
        eb.tail = nt
    bpy.ops.object.mode_set(mode='OBJECT')


def recolor_material_texture(mat, mode):
    """Directly recolor packed VRM textures using numpy so colors export 100% identically to GLB & Godot 4.7.2!"""
    if not mat.node_tree:
        return
    for n in mat.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image:
            img = n.image.copy()
            img.name = f"{mat.name}_{mode}_tex"
            n.image = img
            px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
            rgb = px[:, :3]
            lum = 0.299 * rgb[:, 0] + 0.587 * rgb[:, 1] + 0.114 * rgb[:, 2]

            if mode == "snow_white_hair":
                # Percentile-normalized PURE SNOW-WHITE hair (#FFFFFF) with delicate cool lavender-blue inner shadows (#CFD9FA)!
                alpha = px[:, 3]
                vis_lum = lum[alpha > 0.05]
                lo = float(np.percentile(vis_lum, 10)) if len(vis_lum) else 0.0
                hi = float(np.percentile(vis_lum, 92)) if len(vis_lum) else 1.0
                span = max(0.02, hi - lo)
                t = np.clip((lum - lo) / span, 0.0, 1.0)
                t = np.power(t, 0.55)  # Keep outer 75% crisp bright snow-white, deepest grooves pale lavender-blue!
                px[:, 0] = np.clip(0.76 + 0.235 * t, 0.72, 1.0)
                px[:, 1] = np.clip(0.81 + 0.185 * t, 0.78, 1.0)
                px[:, 2] = np.clip(0.97 + 0.030 * t, 0.94, 1.0)

            elif mode == "crystal_six_eyes":
                # Percentile-normalized radiant luminous crystal cyan-blue Six-Eyes (#45D8FF -> #D8FAFF + focused deep pupil)!
                alpha = px[:, 3]
                vis = alpha > 0.05
                vis_lum = lum[vis]
                lo = float(np.percentile(vis_lum, 4)) if len(vis_lum) else 0.0
                hi = float(np.percentile(vis_lum, 96)) if len(vis_lum) else 1.0
                span = max(0.02, hi - lo)
                nl = np.clip((lum - lo) / span, 0.0, 1.0)

                p_r = np.zeros_like(nl)
                p_g = np.zeros_like(nl)
                p_b = np.zeros_like(nl)

                # Small focused deep-sapphire pupil center (darkest 14%)
                m0 = nl < 0.14
                p_r[m0] = 0.02; p_g[m0] = 0.22; p_b[m0] = 0.58

                # Crisp electric cerulean outer ring (14%..32%)
                m1 = (nl >= 0.14) & (nl < 0.32)
                t1 = (nl[m1] - 0.14) / 0.18
                p_r[m1] = 0.04 + 0.18 * t1
                p_g[m1] = 0.50 + 0.34 * t1
                p_b[m1] = 0.92 + 0.08 * t1

                # Radiant glowing icy sky-cyan crystal core (32%..78%)
                m2 = (nl >= 0.32) & (nl < 0.78)
                t2 = (nl[m2] - 0.32) / 0.46
                p_r[m2] = 0.22 + 0.62 * t2
                p_g[m2] = 0.84 + 0.14 * t2
                p_b[m2] = 1.00

                # Dazzling pure white crystal sparkle highlights (top 22%)
                m3 = nl >= 0.78
                t3 = (nl[m3] - 0.78) / 0.22
                p_r[m3] = 0.84 + 0.16 * t3
                p_g[m3] = 0.98 + 0.02 * t3
                p_b[m3] = 1.00

                px[:, 0] = p_r
                px[:, 1] = p_g
                px[:, 2] = p_b

            elif mode == "white_lash_brow":
                # Snow-white brows & eyelashes with cool pale periwinkle-lavender tint (#95A2DB -> #F8FAFF)!
                px[:, 0] = 0.78
                px[:, 1] = 0.81
                px[:, 2] = 0.96

            elif mode == "lavender_eyeline":
                # Upper & lower lash line: crisp cool lavender-blue anime ink contour (#6876B8) around white lashes!
                px[:, 0] = 0.48
                px[:, 1] = 0.54
                px[:, 2] = 0.82

            elif mode == "bare_anime_skin":
                # Clean fair anime peach skin on hands (5 fingers!) & neck — remove painted dark gloves
                dark_mask = lum < 0.72
                shade = np.clip(0.90 + lum * 0.18, 0.86, 1.0)
                px[dark_mask, 0] = np.clip(0.99 * shade[dark_mask], 0.0, 1.0)
                px[dark_mask, 1] = np.clip(0.87 * shade[dark_mask], 0.0, 1.0)
                px[dark_mask, 2] = np.clip(0.80 * shade[dark_mask], 0.0, 1.0)

            elif mode == "clean_face_skin":
                # Keep warm fair anime skin bright & clean; convert any dark low-saturation base-hair scalp pixels to snow-white!
                sat = np.max(rgb, axis=1) - np.min(rgb, axis=1)
                scalp_mask = (lum < 0.34) & (sat < 0.20)
                px[scalp_mask, 0] = 0.95
                px[scalp_mask, 1] = 0.96
                px[scalp_mask, 2] = 1.00
                # Slightly brighten fair anime skin tone to match the crisp clean anime complexion in reference
                skin_mask = ~scalp_mask & (lum >= 0.34)
                px[skin_mask, 0] = np.clip(px[skin_mask, 0] * 1.03 + 0.02, 0.0, 1.0)
                px[skin_mask, 1] = np.clip(px[skin_mask, 1] * 1.02 + 0.015, 0.0, 1.0)
                px[skin_mask, 2] = np.clip(px[skin_mask, 2] * 1.02 + 0.015, 0.0, 1.0)

            elif mode == "navy_uniform":
                # Sleek midnight-navy high-collar uniform (#161B2E) preserving crisp cel fold shading!
                f = 0.55 + lum * 0.55
                px[:, 0] = np.clip(0.075 * f, 0.035, 0.15)
                px[:, 1] = np.clip(0.090 * f, 0.045, 0.17)
                px[:, 2] = np.clip(0.165 * f, 0.075, 0.27)

            elif mode == "dark_shoes":
                f = 0.55 + lum * 0.50
                px[:, 0] = np.clip(0.10 * f, 0.045, 0.17)
                px[:, 1] = np.clip(0.10 * f, 0.045, 0.17)
                px[:, 2] = np.clip(0.12 * f, 0.055, 0.21)

            img.pixels.foreach_set(px.ravel())
            img.update()
            img.pack()


def apply_shonen_hero_materials(arm):
    hair_mat = None
    for mat in bpy.data.materials:
        ln = mat.name.lower()
        if "hair" in ln:
            recolor_material_texture(mat, "snow_white_hair")
            hair_mat = mat
        elif "eyeiris" in ln:
            recolor_material_texture(mat, "crystal_six_eyes")
        elif "eyelash" in ln or "facebrow" in ln:
            recolor_material_texture(mat, "white_lash_brow")
        elif "eyeline" in ln:
            recolor_material_texture(mat, "lavender_eyeline")
        elif "body_00_skin" in ln:
            recolor_material_texture(mat, "bare_anime_skin")
        elif "face_00_skin" in ln:
            recolor_material_texture(mat, "clean_face_skin")
        elif "tops" in ln or "bottoms" in ln:
            recolor_material_texture(mat, "navy_uniform")
        elif "shoes" in ln:
            recolor_material_texture(mat, "dark_shoes")

    # Assign scalp crown polygons on Body mesh (above eye height) to snow-white hair_mat so zero black scalp ever peeks through!
    body = bpy.data.objects.get("Body")
    eye_b = arm.data.bones.get("J_Adj_L_FaceEye")
    if body and hair_mat and eye_b:
        z_cut = eye_b.head_local.z + 0.040
        if hair_mat.name not in [s.material.name for s in body.material_slots if s.material]:
            body.data.materials.append(hair_mat)
        h_idx = [i for i, s in enumerate(body.material_slots) if s.material == hair_mat][0]
        for p in body.data.polygons:
            if all(body.data.vertices[vi].co.z > z_cut for vi in p.vertices):
                p.material_index = h_idx


def make_pbr_mat(name, rgba, metallic=0.0, roughness=0.25):
    mat = bpy.data.materials.new(name=name)
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def add_collar_gold_pin(arm):
    """Add ONLY the golden uniform chest pin on left upper chest (NO sunglasses!)."""
    chest_b = arm.data.bones.get("J_Bip_C_UpperChest") or arm.data.bones.get("J_Bip_C_Chest")
    if not chest_b:
        return
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=16, radius=0.011, depth=0.006,
        location=(0.062, -0.098, chest_b.head_local.z + 0.038), rotation=(math.radians(90), 0, 0)
    )
    pin = bpy.context.active_object
    pin.name = "UniformGoldPin"
    pin.data.materials.append(make_pbr_mat("Uniform_GoldPin", (0.98, 0.78, 0.22, 1.0), metallic=0.85, roughness=0.22))
    pin.parent = arm
    pin.parent_type = 'BONE'
    pin.parent_bone = chest_b.name
    pin.matrix_parent_inverse = (arm.matrix_world @ chest_b.matrix_local @ Matrix.Translation((0, chest_b.length, 0))).inverted()


def sculpt_cool_chibi_face(arm):
    """Applies a subtle cool-shonen facial accent (slightly sleeker almond crystal eyes & confident brows)
    tailored specifically for the 2.85-head Chibi head — preserves cute chibi silhouette & all 57 Facial Shape Keys!"""
    eye_l = arm.data.bones.get("J_Adj_L_FaceEye")
    head_b = arm.data.bones.get("J_Bip_C_Head")
    if not eye_l or not head_b:
        return
    z_eye = eye_l.head_local.z
    y_eye = eye_l.head_local.y
    z_brow = z_eye + 0.068
    z_head = head_b.head_local.z

    def sculpt_pt(co):
        x, y, z = co.x, co.y, co.z
        if z <= z_head:
            return co
        w_front = smoothstep(y_eye + 0.06, y_eye - 0.02, y)
        if w_front <= 0.0:
            return co
        z_new = z
        # Gentle almond sleekness on chibi eyes (-14% vertical height + cool subtle outer lift)
        dz_eye = z - z_eye
        g_eye = math.exp(-((dz_eye / 0.048) ** 2)) * w_front
        z_new -= 0.14 * dz_eye * g_eye
        slant_t = clamp((abs(x) - 0.035) / 0.075, 0.0, 1.0)
        z_new += 0.009 * slant_t * g_eye
        # Confident subtly angled brows
        g_brow = math.exp(-(((z - z_brow) / 0.026) ** 2)) * w_front
        z_new += (0.007 * slant_t - 0.005 * (1.0 - slant_t)) * g_brow
        return Vector((x, y, z_new))

    for obj in bpy.data.objects:
        if obj.type != 'MESH' or obj.name.lower().startswith("hair"):
            continue
        mesh = obj.data
        if mesh.shape_keys and len(mesh.shape_keys.key_blocks) > 0:
            for kb in mesh.shape_keys.key_blocks:
                for p in kb.data:
                    p.co = sculpt_pt(p.co)
            basis = mesh.shape_keys.key_blocks[0]
            for i, v in enumerate(mesh.vertices):
                v.co = basis.data[i].co
        else:
            for v in mesh.vertices:
                v.co = sculpt_pt(v.co)
        mesh.update()


def add_anime_ink_outline(arm):
    """Crisp thin black anime ink outline (Inverted-Hull Solidify with correct Backfacing direction!)."""
    out_mat = bpy.data.materials.new("Anime_Outline")
    nodes = out_mat.node_tree.nodes
    links = out_mat.node_tree.links
    nodes.clear()
    out_n = nodes.new('ShaderNodeOutputMaterial')
    em = nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (0.04, 0.04, 0.07, 1.0)
    em.inputs['Strength'].default_value = 1.0
    trans = nodes.new('ShaderNodeBsdfTransparent')
    geom = nodes.new('ShaderNodeNewGeometry')
    mix = nodes.new('ShaderNodeMixShader')
    # With use_flip_normals=True: camera-facing outer shell is Backfacing (1.0 -> Transparent),
    # far-side silhouette rim is Frontfacing (0.0 -> crisp dark anime ink line)!
    links.new(geom.outputs['Backfacing'], mix.inputs['Fac'])
    links.new(em.outputs['Emission'], mix.inputs[1])
    links.new(trans.outputs['BSDF'], mix.inputs[2])
    links.new(mix.outputs['Shader'], out_n.inputs['Surface'])
    out_mat.use_backface_culling = True

    eye_b = arm.data.bones.get("J_Adj_L_FaceEye")
    z_scalp = (eye_b.head_local.z + 0.025) if eye_b else 1.54

    # Body outline ONLY (excluding scalp dome so snow-white hair crown stays 100% spotless;
    # NEVER apply Solidify to Face because Face eye sockets sit <0.5mm behind eyeballs and would Z-fight!)
    body = bpy.data.objects.get("Body")
    if body and body.type == 'MESH':
        vg = body.vertex_groups.new(name="OutlineMask")
        below_scalp = [v.index for v in body.data.vertices if v.co.z < z_scalp]
        vg.add(below_scalp, 1.0, 'REPLACE')
        body.data.materials.append(out_mat)
        mat_idx = len(body.data.materials) - 1
        mod = body.modifiers.new(name="AnimeOutline", type='SOLIDIFY')
        mod.thickness = 0.0019
        mod.offset = 1.0
        mod.use_flip_normals = True
        mod.material_offset = mat_idx
        mod.material_offset_rim = mat_idx
        mod.vertex_group = "OutlineMask"


def rotate_bone_world(arm, pb, degs):
    w_rot = Euler((math.radians(degs[0]), math.radians(degs[1]), math.radians(degs[2])), 'XYZ').to_matrix().to_4x4()
    b_rot = pb.bone.matrix_local.to_3x3().to_4x4()
    pb.rotation_mode = 'QUATERNION'
    pb.rotation_quaternion = (b_rot.inverted() @ w_rot @ b_rot).to_quaternion()


def reset_pose_and_sk(arm):
    for pb in arm.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_mode = 'QUATERNION'
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
        pb.scale = (1, 1, 1)
    face = bpy.data.objects.get("Face")
    if face and face.data.shape_keys:
        for kb in face.data.shape_keys.key_blocks:
            kb.value = 0.0


def set_sk(sk_dict):
    face = bpy.data.objects.get("Face")
    if not (face and face.data.shape_keys):
        return
    for name, val in sk_dict.items():
        kb = face.data.shape_keys.key_blocks.get(name)
        if kb:
            kb.value = val


def apply_pose(arm, plist, sk_dict=None):
    reset_pose_and_sk(arm)
    for bn, degs in plist:
        pb = arm.pose.bones.get(bn)
        if pb:
            rotate_bone_world(arm, pb, degs)
    if sk_dict:
        set_sk(sk_dict)


def setup_render_env(res_x, res_y):
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.exposure = -0.05

    world = bpy.data.worlds.new("SheetWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.54, 0.64, 0.70, 1.0)
    bg.inputs["Strength"].default_value = 1.0

    bpy.ops.object.light_add(type='SUN', location=(3, -5, 8))
    sun = bpy.context.active_object
    sun.data.energy = 2.0
    sun.rotation_euler = (math.radians(38), 0, math.radians(18))

    bpy.ops.object.camera_add(location=(0, -3.5, 1.0))
    cam = bpy.context.active_object
    scene.camera = cam
    return cam


def render_panel(cam, cam_loc, look_at, lens, out_path, res_x, res_y):
    scene = bpy.context.scene
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    cam.location = cam_loc
    cam.data.lens = lens
    cam.rotation_euler = (Vector(look_at) - Vector(cam_loc)).to_track_quat('-Z', 'Y').to_euler()
    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    import sys
    sys.path.insert(0, os.path.join(ST_DIR, "tools"))
    from chibify_vroid_to_glb import apply_continuous_chibi_warp, add_animations_and_sockets, audit_character_metrics

    src = os.path.join(IDE_GAME_DIR, "AvatarSample_C.vrm")
    arm = import_vrm_clean(src)
    # Match EXACT 2.85-head Celestia Luna Chibi proportions (1.48m, HipsZ ~34%, ArmLen 0.35m, 0.000m symmetry)
    apply_continuous_chibi_warp(arm)
    sculpt_cool_chibi_face(arm)
    apply_shonen_hero_materials(arm)
    add_collar_gold_pin(arm)

    # Standardized 4 calibrated chibi sockets + full 12 animations (matching player_fighter/rogue/mage_m/f!)
    add_animations_and_sockets(arm, "fighter")
    audit_character_metrics(arm, "player_starlight_styled.glb")

    # Export clean GLB BEFORE adding Cycles-only backface outline modifiers (Godot uses toon/outline shader directly)
    os.makedirs(os.path.dirname(OUT_GLB), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format='GLB',
        export_yup=True,
        export_animations=True,
        export_animation_mode='NLA_TRACKS',
        export_nla_strips=True,
        export_morph=True,
        export_materials='EXPORT',
    )
    print(f"EXPORTED STYLED CHIBI HERO: {OUT_GLB} | Bones:{len(arm.data.bones)} | Anims:{len(bpy.data.actions)}")
    if "--skip-sheet" in sys.argv:
        sys.exit(0)
    face_obj = bpy.data.objects.get("Face")
    sk_count = len(face_obj.data.shape_keys.key_blocks) if (face_obj and face_obj.data.shape_keys) else 0
    print(f"EXPORTED STYLED GLB: {OUT_GLB} | Bones:{len(arm.data.bones)} | ShapeKeys:{sk_count} | Anims:{len(bpy.data.actions)}")
    if "--export-only" in sys.argv:
        raise SystemExit(0)

    # Add crisp anime ink outline for Character Sheet renders
    add_anime_ink_outline(arm)
    cam = setup_render_env(420, 720)

    eye_l = arm.data.bones.get("J_Adj_L_FaceEye")
    ez = eye_l.head_local.z if eye_l else 1.56
    ex = eye_l.head_local.x if eye_l else 0.028

    # Panel 1: Front Full Body (Confident shonen stance, NO glasses, bare 5-finger hands!)
    apply_pose(arm, [
        ("J_Bip_R_UpperArm", (0, -72, -5)), ("J_Bip_R_LowerArm", (0, -4, -6)),
        ("J_Bip_L_UpperArm", (0, 72, 5)),   ("J_Bip_L_LowerArm", (0, 4, 6)),
        ("J_Bip_L_UpperLeg", (0, 3, 0)),    ("J_Bip_R_UpperLeg", (0, -3, 0)),
    ], {"Fcl_BRW_Angry": 0.25, "Fcl_MTH_Up": 0.20})
    render_panel(cam, (0.0, -3.58, 0.93), (0.0, 0.0, 0.89), 52.0, os.path.join(SCRATCH, "p1_front.png"), 310, 720)

    # Panel 2: Back Full Body pointing right
    apply_pose(arm, [
        ("J_Bip_C_Spine", (0, 0, -10)),
        ("J_Bip_R_UpperArm", (0, -74, 0)),
        ("J_Bip_L_UpperArm", (0, 12, -8)), ("J_Bip_L_LowerArm", (0, 6, 0)),
        ("J_Bip_L_UpperLeg", (0, 3, 0)),   ("J_Bip_R_UpperLeg", (0, -3, 0)),
    ], None)
    render_panel(cam, (0.18, 3.58, 0.93), (0.18, 0.0, 0.89), 52.0, os.path.join(SCRATCH, "p2_back.png"), 310, 720)

    # Panel 3: Top-Mid — Fierce Intense Stare (matching user's reference expression!)
    apply_pose(arm, [
        ("J_Bip_C_Head", (5, 0, -6)),
        ("J_Bip_R_UpperArm", (0, -74, 0)),
        ("J_Bip_L_UpperArm", (0, 74, 0)),
    ], {"Fcl_BRW_Angry": 0.90, "Fcl_EYE_Angry": 0.45, "Fcl_MTH_Angry": 0.55})
    render_panel(cam, (0.0, -0.86, ez - 0.015), (0.0, 0.0, ez - 0.02), 68.0, os.path.join(SCRATCH, "p3_grin.png"), 320, 240)

    # Panel 4: Mid-Mid — Cool 3/4 Sharp Profile showing V-Line Jaw & Sculpted Nose!
    apply_pose(arm, [
        ("J_Bip_C_Head", (3, 0, 26)),
        ("J_Bip_R_UpperArm", (0, -74, 0)),
        ("J_Bip_L_UpperArm", (0, 74, 0)),
    ], {"Fcl_BRW_Angry": 0.35, "Fcl_MTH_Up": 0.45})
    render_panel(cam, (-0.36, -0.80, ez - 0.015), (0.0, 0.0, ez - 0.02), 70.0, os.path.join(SCRATCH, "p4_smirk.png"), 320, 240)

    # Panel 5: Bot-Mid — Confident Playful Grin
    apply_pose(arm, [
        ("J_Bip_C_Head", (-12, 0, 8)),
        ("J_Bip_R_UpperArm", (0, -74, 0)),
        ("J_Bip_L_UpperArm", (0, 74, 0)),
    ], {"Fcl_ALL_Fun": 0.70, "Fcl_MTH_Joy": 0.50})
    render_panel(cam, (0.0, -0.90, ez - 0.04), (0.0, 0.0, ez - 0.01), 66.0, os.path.join(SCRATCH, "p5_laugh.png"), 320, 240)

    # Panel 6: Top-Right — Macro Close-Up of Luminous Crystal Six-Eyes + White-Lavender Lashes & Sharp Brow (ZERO glasses!)
    apply_pose(arm, [
        ("J_Bip_C_Head", (3, 0, 0)),
        ("J_Bip_R_UpperArm", (0, -74, 0)),
        ("J_Bip_L_UpperArm", (0, 74, 0)),
    ], {"Fcl_BRW_Angry": 0.75, "Fcl_EYE_Angry": 0.25})
    render_panel(cam, (ex * 0.9, -0.34, ez + 0.002), (ex * 0.9, -0.05, ez - 0.002), 82.0, os.path.join(SCRATCH, "p6_eye_macro.png"), 340, 280)

    # Panel 7: Bottom-Right — Heroic Reference-Matching Intense Portrait Close-Up (Sharp Gaze, Spiky White Bangs, High Collar!)
    apply_pose(arm, [
        ("J_Bip_C_Head", (6, 0, -10)),
        ("J_Bip_R_UpperArm", (0, -74, 0)),
        ("J_Bip_L_UpperArm", (0, 74, 0)),
    ], {"Fcl_BRW_Angry": 0.95, "Fcl_EYE_Angry": 0.45, "Fcl_MTH_Angry": 0.60, "Fcl_MTH_E": 0.22})
    render_panel(cam, (0.05, -0.74, ez - 0.018), (0.0, 0.0, ez - 0.024), 72.0, os.path.join(SCRATCH, "p7_salute.png"), 340, 440)

    print("ALL 7 SHEET PANELS RENDERED!")
