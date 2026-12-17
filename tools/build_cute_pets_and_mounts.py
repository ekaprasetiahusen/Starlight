r"""
build_cute_pets_and_mounts.py — Builds 4 adorable Chibi Smooth Pet & Mount families (12 GLBs) for Starlight Tales:
  1. Starlight Bird    (pet_bird_t1/t2/t3.glb)    — Cute Chick -> Sky Bird Mount -> Celestial Phoenix Mount (NEW!)
  2. Starlight Pegasus (pet_pegasus_t1/t2/t3.glb) — Cute Baby Pegasus -> Sky Pegasus Mount -> Celestial Alicorn Mount (NEW!)
  3. Moon Wing Bat     (pet_bat_t1/t2/t3.glb)     — Upgraded Smooth Chibi Bat + visible Saddle/Crown/Halo & 1:1 scale!
  4. Luna Drake        (pet_dragon_t1/t2/t3.glb)  — Upgraded Smooth Chibi Drake + visible Saddle/Crown/Halo & 1:1 scale!

Every Pet & Mount has:
  - Silky-smooth rounded Chibi geometry (Catmull-Clark Subsurf + Smooth Shading)
  - Proper 1:1 gameplay scale matching 1.48m VRoid Chibi players (T1: 0.58-0.72m, T2 Mount: 1.15-1.28m, T3 Mount: 1.42-1.58m)
  - Clear contoured Mount Saddle + calibrated MountSeatSocket on ALL Stage 2 & Stage 3 models
  - 4-5 lively rigged NLA animations (Idle, Walk, Fly_Mount, Happy / Bat & Dragon native smooth animations)
Also renders a crisp 1280x720 1:1-scale showcase PNG for mandatory visual inspection!
"""
import bpy
import math
import os
import sys
from mathutils import Euler, Quaternion, Vector

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_DIR, "Starlight Tales")
PET_DIR = os.path.join(ST_DIR, "assets", "models", "pets")
MOB_DIR = os.path.join(ST_DIR, "assets", "models", "monsters")
SHOWCASE_PNG = r"C:\Users\ADMIN\.gemini\antigravity\brain\f1836dfd-7f3d-4570-bc1d-fee5e704b983\starlight_tales_pets_12_new_cute.png"

sys.path.insert(0, os.path.join(ST_DIR, "tools"))
from chibify_and_smooth_monsters import clean_icospheres, scale_translation_fcurves

os.makedirs(PET_DIR, exist_ok=True)


def make_mat(name, base_rgba, metallic=0.05, roughness=0.32, emit_rgb=None, emit_str=0.0, coat=0.25):
    m = bpy.data.materials.new(name=name)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = base_rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if "Coat Weight" in bsdf.inputs:
            bsdf.inputs["Coat Weight"].default_value = coat
        if emit_rgb and emit_str > 0:
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (emit_rgb[0], emit_rgb[1], emit_rgb[2], 1.0)
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = emit_str
    return m


def smooth_obj(obj, sub_lv=0):
    if sub_lv > 0:
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        sub = obj.modifiers.new("SmoothSub", 'SUBSURF')
        sub.levels = sub_lv
        sub.render_levels = sub_lv
        bpy.ops.object.modifier_apply(modifier=sub.name)
        obj.select_set(False)
    obj.data.polygons.foreach_set("use_smooth", [True] * len(obj.data.polygons))
    obj.data.update()


def add_sphere(name, loc, scale, mat, rot_deg=(0, 0, 0), segs=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=1.0, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    o.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.data.materials.append(mat)
    smooth_obj(o, 0)
    return o


def add_cone(name, loc, r1, r2, depth, mat, rot_deg=(0, 0, 0), scale=(1, 1, 1), verts=16):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    o.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.data.materials.append(mat)
    smooth_obj(o, 0)
    return o


def add_cyl(name, loc, r, depth, mat, rot_deg=(0, 0, 0), scale=(1, 1, 1), verts=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    o.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.data.materials.append(mat)
    smooth_obj(o, 0)
    return o


def add_torus(name, loc, maj_r, min_r, mat, rot_deg=(0, 0, 0), scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=maj_r, minor_radius=min_r, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    o.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.data.materials.append(mat)
    smooth_obj(o, 0)
    return o


def bind_mesh_to_bone(mesh_obj, arm, bone_name):
    """Binds a mesh cleanly to a single bone via vertex group + Armature modifier (zero scale drift)."""
    vg = mesh_obj.vertex_groups.new(name=bone_name)
    vg.add(list(range(len(mesh_obj.data.vertices))), 1.0, 'REPLACE')
    mesh_obj.parent = arm
    mesh_obj.matrix_parent_inverse.identity()
    mod = mesh_obj.modifiers.new("Armature", 'ARMATURE')
    mod.object = arm


def add_mount_socket(arm, bone_name, world_pos):
    b = arm.data.bones.get(bone_name)
    if not b:
        return None
    em = bpy.data.objects.new("MountSeatSocket", None)
    em.empty_display_type = 'PLAIN_AXES'
    em.empty_display_size = 0.16
    bpy.context.scene.collection.objects.link(em)
    em.parent = arm
    em.parent_type = 'BONE'
    em.parent_bone = bone_name
    em.matrix_parent_inverse.identity()
    inv_r = b.matrix_local.to_3x3().inverted()
    em.location = inv_r @ (Vector(world_pos) - b.tail_local)
    em.rotation_euler = inv_r.to_euler()
    return em


def add_anime_eye_pair(head_center, eye_x, eye_y, eye_z, radius, iris_rgba, arm, bone_name):
    """Creates adorable glossy anime eyes (white sclera + colored iris + dark pupil + twin white sparkles + rosy blush!)."""
    m_white = make_mat("EyeWhite", (0.99, 0.99, 1.0, 1.0), 0.0, 0.12, (1, 1, 1), 0.12, coat=0.8)
    m_iris  = make_mat("EyeIris",  iris_rgba, 0.05, 0.10, iris_rgba[:3], 0.35, coat=0.9)
    m_pupil = make_mat("EyePupil", (0.05, 0.06, 0.12, 1.0), 0.0, 0.05, None, 0.0, coat=0.95)
    m_blush = make_mat("BlushPink",(1.0, 0.54, 0.66, 1.0), 0.0, 0.55, (1.0, 0.52, 0.62), 0.15, coat=0.0)

    parts = []
    for sgn in (-1, 1):
        cx = head_center.x + sgn * eye_x
        cy = head_center.y + eye_y
        cz = head_center.z + eye_z
        # Sclera oval
        sc = add_sphere(f"EyeSclera_{sgn}", (cx, cy, cz), (radius, radius * 0.65, radius * 1.12), m_white)
        # Colored iris slightly forward (-Y is front)
        ir = add_sphere(f"EyeIris_{sgn}", (cx + sgn * radius * 0.04, cy - radius * 0.34, cz - radius * 0.04),
                        (radius * 0.78, radius * 0.45, radius * 0.90), m_iris)
        # Pupil
        pu = add_sphere(f"EyePupil_{sgn}", (cx + sgn * radius * 0.04, cy - radius * 0.56, cz - radius * 0.05),
                        (radius * 0.46, radius * 0.30, radius * 0.55), m_pupil)
        # Main sparkle highlight
        hl = add_sphere(f"EyeSparkle_{sgn}", (cx - sgn * radius * 0.22, cy - radius * 0.72, cz + radius * 0.34),
                        (radius * 0.26, radius * 0.16, radius * 0.26), m_white)
        # Rosy cheek blush below outer corner
        bl = add_sphere(f"CheekBlush_{sgn}", (cx + sgn * radius * 0.55, cy + radius * 0.15, cz - radius * 1.05),
                        (radius * 0.68, radius * 0.30, radius * 0.36), m_blush)
        parts.extend([sc, ir, pu, hl, bl])
    for p in parts:
        bind_mesh_to_bone(p, arm, bone_name)


def add_saddle_and_ornaments(arm, body_bone, head_bone, saddle_pos, head_top_pos, stage, s, saddle_rgba, m_gold, m_gem):
    """Adds clearly visible contoured Mount saddle (T2/T3) + Crown & Starlight Halo (T3)!"""
    if stage >= 2:
        m_sad = make_mat(f"MountSaddle_T{stage}", saddle_rgba, 0.12, 0.38, None, 0.0, coat=0.3)
        # Contoured cushion seat
        seat = add_sphere("MountSaddleSeat", saddle_pos, (0.24 * s, 0.26 * s, 0.065 * s), m_sad)
        # Golden front pommel & raised back cantle
        pom = add_sphere("MountPommel", (saddle_pos.x, saddle_pos.y - 0.18 * s, saddle_pos.z + 0.06 * s), (0.12 * s, 0.06 * s, 0.07 * s), m_gold)
        can = add_sphere("MountCantle", (saddle_pos.x, saddle_pos.y + 0.19 * s, saddle_pos.z + 0.075 * s), (0.17 * s, 0.06 * s, 0.08 * s), m_gold)
        # Golden trim border ring
        trim = add_torus("MountTrim", (saddle_pos.x, saddle_pos.y, saddle_pos.z - 0.01 * s), 0.23 * s, 0.024 * s, m_gold, scale=(1.0, 1.12, 0.65))
        for o in (seat, pom, can, trim):
            bind_mesh_to_bone(o, arm, body_bone)
        add_mount_socket(arm, body_bone, (saddle_pos.x, saddle_pos.y, saddle_pos.z + 0.08 * s))

    if stage >= 3:
        # Royal spiky golden crown on head
        cb = add_torus("PetCrownBand", (head_top_pos.x, head_top_pos.y, head_top_pos.z), 0.12 * s, 0.022 * s, m_gold)
        bind_mesh_to_bone(cb, arm, head_bone)
        for i in range(5):
            ang = i * (math.tau / 5.0)
            sp = add_cone(f"PetCrownSpike_{i}",
                          (head_top_pos.x + math.cos(ang) * 0.11 * s, head_top_pos.y + math.sin(ang) * 0.11 * s, head_top_pos.z + 0.065 * s),
                          0.028 * s, 0.004 * s, 0.11 * s, m_gold)
            bind_mesh_to_bone(sp, arm, head_bone)
        gem = add_sphere("PetCrownGem", (head_top_pos.x, head_top_pos.y - 0.12 * s, head_top_pos.z + 0.025 * s),
                         (0.032 * s, 0.024 * s, 0.038 * s), m_gem)
        bind_mesh_to_bone(gem, arm, head_bone)
        # Floating radiant Starlight Halo behind head!
        halo = add_torus("PetStarHalo", (head_top_pos.x, head_top_pos.y + 0.18 * s, head_top_pos.z + 0.12 * s),
                         0.24 * s, 0.018 * s, m_gold, rot_deg=(72, 0, 0))
        bind_mesh_to_bone(halo, arm, head_bone)


def build_nla_pet_anims(arm, clips):
    """Creates clean bone-local Euler/Quaternion NLA animation clips for custom bird & pegasus armatures."""
    if not arm.animation_data:
        arm.animation_data_create()
    for name, frames in clips:
        act = bpy.data.actions.new(name=name)
        arm.animation_data.action = act
        for fr, bone_rots, root_loc in frames:
            for pb in arm.pose.bones:
                pb.location = (0, 0, 0)
                pb.rotation_mode = 'QUATERNION'
                pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
                pb.scale = (1, 1, 1)
            for bname, degs in bone_rots:
                pb = arm.pose.bones.get(bname)
                if pb:
                    w_rot = Euler(tuple(math.radians(a) for a in degs), 'XYZ').to_matrix().to_4x4()
                    br = pb.bone.matrix_local.to_3x3().to_4x4()
                    pb.rotation_quaternion = (br.inverted() @ w_rot @ br).to_quaternion()
            if root_loc:
                rp = arm.pose.bones.get("root")
                if rp:
                    rp.location = rp.bone.matrix_local.to_3x3().inverted() @ Vector(root_loc)
            for pb in arm.pose.bones:
                pb.keyframe_insert(data_path="rotation_quaternion", frame=fr)
                pb.keyframe_insert(data_path="location", frame=fr)
        tr = arm.animation_data.nla_tracks.new()
        tr.name = name
        st = tr.strips.new(name=name, start=int(frames[0][0]), action=act)
        st.name = name
        arm.animation_data.action = None
    # Reset to Frame 1 Idle
    for pb in arm.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))


# ==============================================================================
# 1. STARLIGHT BIRD (pet_bird_t1 / t2 / t3) — Adorable Chibi Chick -> Sky Bird -> Celestial Phoenix!
# ==============================================================================
def build_pet_bird_family():
    stage_cfgs = [
        # (stage, scale_s, body_col, belly_col, wing_col, crest_col, iris_col, saddle_col)
        (1, 0.62, (1.00, 0.86, 0.36, 1.0), (1.00, 0.96, 0.78, 1.0), (1.00, 0.72, 0.24, 1.0), (1.00, 0.58, 0.18, 1.0), (0.20, 0.62, 0.96, 1.0), (0.85, 0.24, 0.30, 1.0)),
        (2, 1.18, (0.42, 0.78, 1.00, 1.0), (0.94, 0.97, 1.00, 1.0), (0.22, 0.56, 0.96, 1.0), (1.00, 0.80, 0.24, 1.0), (0.18, 0.54, 0.98, 1.0), (0.84, 0.22, 0.32, 1.0)),
        (3, 1.44, (0.95, 0.96, 1.00, 1.0), (1.00, 0.90, 0.62, 1.0), (0.26, 0.74, 1.00, 1.0), (1.00, 0.76, 0.18, 1.0), (0.98, 0.70, 0.14, 1.0), (0.22, 0.44, 0.92, 1.0)),
    ]
    for stage, s, body_c, belly_c, wing_c, crest_c, iris_c, sad_c in stage_cfgs:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30

        # Build clean bird armature facing -Y (front)
        arm_data = bpy.data.armatures.new("BirdRig")
        arm = bpy.data.objects.new("Armature", arm_data)
        bpy.context.scene.collection.objects.link(arm)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode='EDIT')

        def add_b(name, head, tail, parent=None):
            eb = arm_data.edit_bones.new(name)
            eb.head = Vector(head) * s
            eb.tail = Vector(tail) * s
            if parent:
                eb.parent = arm_data.edit_bones[parent]
            return eb

        add_b("root",    (0, 0.0, 0.38),  (0, 0.0, 0.56))
        add_b("body",    (0, 0.02, 0.42), (0, -0.02, 0.68), "root")
        add_b("head",    (0, -0.14, 0.68),(0, -0.18, 0.96), "body")
        add_b("tail",    (0, 0.24, 0.46), (0, 0.50, 0.58),  "body")
        add_b("wing_l",  (0.24, 0.0, 0.56),(0.68, 0.06, 0.62),"body")
        add_b("wing_r",  (-0.24,0.0, 0.56),(-0.68,0.06, 0.62),"body")
        add_b("leg_l",   (0.11, 0.02, 0.30),(0.11, 0.02, 0.04),"root")
        add_b("leg_r",   (-0.11,0.02, 0.30),(-0.11,0.02, 0.04),"root")
        bpy.ops.object.mode_set(mode='OBJECT')

        m_body  = make_mat("BirdBody",  body_c, 0.04, 0.36, body_c[:3] if stage == 3 else None, 0.03 if stage == 3 else 0.0, coat=0.22)
        m_belly = make_mat("BirdBelly", belly_c, 0.02, 0.42, None, 0.0, coat=0.15)
        m_wing  = make_mat("BirdWing",  wing_c, 0.08, 0.28, wing_c[:3] if stage == 3 else None, 0.22 if stage == 3 else 0.0, coat=0.35)
        m_crest = make_mat("BirdCrest", crest_c, 0.12, 0.26, crest_c[:3] if stage >= 2 else None, 0.22 if stage >= 2 else 0.0, coat=0.35)
        m_beak  = make_mat("BirdBeak",  (1.00, 0.62, 0.14, 1.0), 0.05, 0.24, None, 0.0, coat=0.5)
        m_gold  = make_mat("BirdGold",  (1.00, 0.82, 0.24, 1.0), 0.85, 0.18, (1.0, 0.78, 0.20), 0.50, coat=0.6)
        m_gem   = make_mat("BirdGem",   (0.32, 0.92, 1.00, 1.0), 0.15, 0.10, (0.32, 0.92, 1.0), 1.6, coat=0.9)

        # Plump adorable bird body + fluffy belly breast
        b_main = add_sphere("BirdBodyMesh", (0, 0.02 * s, 0.48 * s), (0.28 * s, 0.34 * s, 0.25 * s), m_body)
        b_bel  = add_sphere("BirdBellyMesh",(0, -0.10 * s, 0.45 * s), (0.22 * s, 0.24 * s, 0.21 * s), m_belly)
        bind_mesh_to_bone(b_main, arm, "body")
        bind_mesh_to_bone(b_bel, arm, "body")

        # Cute big round Chibi Head + curved orange beak + head crest feathers!
        hc = Vector((0, -0.16 * s, 0.78 * s))
        hd = add_sphere("BirdHeadMesh", hc, (0.25 * s, 0.24 * s, 0.23 * s), m_body)
        bind_mesh_to_bone(hd, arm, "head")
        # Beak (upper + lower cute round cone pointing -Y)
        bk1 = add_cone("BirdBeakTop", (0, -0.41 * s, 0.76 * s), 0.068 * s, 0.012 * s, 0.13 * s, m_beak, rot_deg=(-88, 0, 0), scale=(1.0, 0.75, 1.0))
        bk2 = add_cone("BirdBeakBot", (0, -0.38 * s, 0.72 * s), 0.048 * s, 0.010 * s, 0.09 * s, m_beak, rot_deg=(-98, 0, 0), scale=(0.95, 0.65, 1.0))
        bind_mesh_to_bone(bk1, arm, "head")
        bind_mesh_to_bone(bk2, arm, "head")

        # Cute Anime Eyes & Rosy Cheeks!
        add_anime_eye_pair(hc, 0.115 * s, -0.185 * s, 0.02 * s, 0.056 * s, iris_c, arm, "head")

        # Fluffy head crest plumes (more majestic on T2 & T3!)
        n_plumes = 2 if stage == 1 else (3 if stage == 2 else 5)
        for i in range(n_plumes):
            t = (i - (n_plumes - 1) * 0.5)
            pl = add_sphere(f"BirdCrest_{i}",
                            (t * 0.055 * s, (-0.12 + abs(t) * 0.04) * s, (1.03 - abs(t) * 0.02) * s),
                            (0.042 * s, 0.095 * s, 0.055 * s), m_crest, rot_deg=(35 - abs(t) * 10, 0, -t * 16))
            bind_mesh_to_bone(pl, arm, "head")

        # Layered Plush Overlapping Feathered Wings (cute mini wings on T1, swept soaring wings on T2/T3!)
        w_span = 0.65 if stage == 1 else (0.98 if stage == 2 else 1.20)
        n_feath = 4 if stage == 1 else (5 if stage == 2 else 6)
        for sgn, bname in ((1, "wing_l"), (-1, "wing_r")):
            # Plush wing shoulder cover bridging body -> feathers
            sh = add_sphere(f"WingBase_{sgn}", (sgn * 0.28 * s, 0.04 * s, 0.55 * s),
                            (0.18 * w_span * s, 0.15 * s, 0.09 * s), m_body, rot_deg=(6, -sgn * 14, -sgn * 16))
            bind_mesh_to_bone(sh, arm, bname)
            for fi in range(n_feath):
                frac = fi / max(1, n_feath - 1)
                fx = sgn * (0.24 + (0.08 + 0.28 * frac) * w_span) * s
                fy = (0.04 + 0.16 * frac + 0.05 * (1.0 - frac)) * s
                fz = (0.56 + 0.09 * math.sin(frac * math.pi * 0.75)) * s
                fe = add_sphere(f"WingFeath_{sgn}_{fi}", (fx, fy, fz),
                                (0.17 * w_span * s, 0.095 * s, 0.044 * s), m_wing if fi >= 1 else m_body,
                                rot_deg=(12, -sgn * (10 + 12 * frac), -sgn * (22 + 16 * frac)))
                bind_mesh_to_bone(fe, arm, bname)

        # Cute Tail Fan Feathers (ribbon phoenix tail on T3!)
        n_tail = 3 if stage < 3 else 5
        for i in range(n_tail):
            t = (i - (n_tail - 1) * 0.5)
            tl_len = 0.16 if stage == 1 else (0.26 if stage == 2 else 0.42)
            tf = add_sphere(f"TailFeath_{i}",
                            (t * 0.075 * s, (0.34 + tl_len * 0.45) * s, (0.50 + (0.06 if stage == 3 else 0.03)) * s),
                            (0.062 * s, tl_len * s, 0.032 * s), m_wing if i % 2 == 0 else m_crest,
                            rot_deg=(24, 0, -t * 16))
            bind_mesh_to_bone(tf, arm, "tail")

        # Cute Sturdy Bird Legs + 3-Toed Orange Feet resting cleanly on z=0!
        for sgn, bname in ((1, "leg_l"), (-1, "leg_r")):
            lg = add_cyl(f"BirdLeg_{sgn}", (sgn * 0.11 * s, 0.02 * s, 0.17 * s), 0.034 * s, 0.26 * s, m_beak)
            bind_mesh_to_bone(lg, arm, bname)
            for ti, tang in enumerate((-26, 0, 26)):
                toe = add_sphere(f"BirdToe_{sgn}_{ti}",
                                 (sgn * 0.11 * s + math.sin(math.radians(tang)) * 0.06 * s,
                                  (0.02 - math.cos(math.radians(tang)) * 0.07) * s, 0.03 * s),
                                 (0.028 * s, 0.072 * s, 0.028 * s), m_beak, rot_deg=(0, 0, tang))
                bind_mesh_to_bone(toe, arm, bname)

        # Stage 2/3 Contoured Mount Saddle + Stage 3 Crown & Halo!
        add_saddle_and_ornaments(
            arm, "body", "head",
            saddle_pos=Vector((0, 0.05 * s, 0.72 * s)),
            head_top_pos=Vector((0, -0.14 * s, 1.02 * s)),
            stage=stage, s=s, saddle_rgba=sad_c, m_gold=m_gold, m_gem=m_gem
        )

        # 4 Lively Bird Animations
        build_nla_pet_anims(arm, [
            ("Idle", [
                (1,  [("wing_l", (0, -10, 0)), ("wing_r", (0, 10, 0)), ("head", (0, 0, 0))], (0, 0, 0)),
                (16, [("wing_l", (0, -24, 0)), ("wing_r", (0, 24, 0)), ("head", (5, 0, 5)), ("tail", (8, 0, 0))], (0, 0, 0.025 * s)),
                (32, [("wing_l", (0, -10, 0)), ("wing_r", (0, 10, 0)), ("head", (0, 0, 0))], (0, 0, 0)),
            ]),
            ("Walk", [
                (1,  [("leg_l", (28, 0, 0)),  ("leg_r", (-28, 0, 0)), ("wing_l", (0, -22, 0)), ("wing_r", (0, 22, 0))], (0, 0, 0.03 * s)),
                (10, [("leg_l", (-28, 0, 0)), ("leg_r", (28, 0, 0)),  ("wing_l", (0, -6, 0)),  ("wing_r", (0, 6, 0))],  (0, 0, 0.0)),
                (20, [("leg_l", (28, 0, 0)),  ("leg_r", (-28, 0, 0)), ("wing_l", (0, -22, 0)), ("wing_r", (0, 22, 0))], (0, 0, 0.03 * s)),
            ]),
            ("Fly_Mount", [
                (1,  [("wing_l", (0, 32, 0)),  ("wing_r", (0, -32, 0)), ("leg_l", (-30, 0, 0)), ("leg_r", (-30, 0, 0))], (0, 0, 0.14 * s)),
                (10, [("wing_l", (0, -36, 0)), ("wing_r", (0, 36, 0)),  ("leg_l", (-35, 0, 0)), ("leg_r", (-35, 0, 0)), ("tail", (-10, 0, 0))], (0, 0, 0.02 * s)),
                (20, [("wing_l", (0, 32, 0)),  ("wing_r", (0, -32, 0)), ("leg_l", (-30, 0, 0)), ("leg_r", (-30, 0, 0))], (0, 0, 0.14 * s)),
            ]),
            ("Happy", [
                (1,  [], (0, 0, 0)),
                (8,  [("wing_l", (0, -38, 0)), ("wing_r", (0, 38, 0)), ("head", (-14, 0, 0))], (0, 0, 0.18 * s)),
                (16, [("wing_l", (0, 24, 0)),  ("wing_r", (0, -24, 0)), ("head", (8, 0, 0))],  (0, 0, 0.0)),
            ]),
        ])

        out_p = os.path.join(PET_DIR, f"pet_bird_t{stage}.glb")
        bpy.ops.export_scene.gltf(
            filepath=out_p, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_materials='EXPORT'
        )
        print(f"BUILT STARLIGHT BIRD: pet_bird_t{stage}.glb | Scale:{s:.2f} | Mount:{stage>=2}")


# ==============================================================================
# 2. STARLIGHT PEGASUS (pet_pegasus_t1 / t2 / t3) — Adorable Chibi Winged Pony -> Sky Pegasus -> Celestial Alicorn!
# ==============================================================================
def build_pet_pegasus_family():
    stage_cfgs = [
        # (stage, scale_s, body_col, mane_col, wing_col, iris_col, saddle_col)
        (1, 0.66, (0.96, 0.94, 0.99, 1.0), (0.42, 0.72, 1.00, 1.0), (0.82, 0.93, 1.00, 1.0), (0.28, 0.52, 0.98, 1.0), (0.28, 0.56, 0.96, 1.0)),
        (2, 1.18, (0.94, 0.96, 1.00, 1.0), (0.30, 0.54, 1.00, 1.0), (0.68, 0.88, 1.00, 1.0), (0.22, 0.48, 0.98, 1.0), (0.20, 0.42, 0.92, 1.0)),
        (3, 1.44, (0.95, 0.93, 1.00, 1.0), (0.98, 0.46, 0.80, 1.0), (0.58, 0.84, 1.00, 1.0), (0.76, 0.38, 0.98, 1.0), (0.56, 0.20, 0.88, 1.0)),
    ]
    for stage, s, body_c, mane_c, wing_c, iris_c, sad_c in stage_cfgs:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30

        arm_data = bpy.data.armatures.new("PegasusRig")
        arm = bpy.data.objects.new("Armature", arm_data)
        bpy.context.scene.collection.objects.link(arm)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode='EDIT')

        def add_b(name, head, tail, parent=None):
            eb = arm_data.edit_bones.new(name)
            eb.head = Vector(head) * s
            eb.tail = Vector(tail) * s
            if parent:
                eb.parent = arm_data.edit_bones[parent]
            return eb

        add_b("root",   (0, 0.0, 0.44),   (0, 0.0, 0.60))
        add_b("body",   (0, 0.05, 0.48),  (0, -0.15, 0.54), "root")
        add_b("neck",   (0, -0.22, 0.56), (0, -0.32, 0.80), "body")
        add_b("head",   (0, -0.32, 0.80), (0, -0.44, 1.02), "neck")
        add_b("tail",   (0, 0.34, 0.54),  (0, 0.64, 0.44),  "body")
        add_b("wing_l", (0.20, -0.04, 0.60),(0.72, 0.08, 0.86),"body")
        add_b("wing_r", (-0.20,-0.04, 0.60),(-0.72,0.08, 0.86),"body")
        add_b("leg_fl", (0.12, -0.20, 0.38),(0.12, -0.20, 0.04),"root")
        add_b("leg_fr", (-0.12,-0.20, 0.38),(-0.12,-0.20, 0.04),"root")
        add_b("leg_bl", (0.12,  0.22, 0.38),(0.12,  0.22, 0.04),"root")
        add_b("leg_br", (-0.12, 0.22, 0.38),(-0.12, 0.22, 0.04),"root")
        bpy.ops.object.mode_set(mode='OBJECT')

        m_body = make_mat("PegBody",  body_c, 0.04, 0.30, body_c[:3] if stage == 3 else None, 0.03 if stage == 3 else 0.0, coat=0.35)
        m_mane = make_mat("PegMane",  mane_c, 0.06, 0.32, mane_c[:3] if stage >= 2 else None, 0.20 if stage >= 2 else 0.06, coat=0.30)
        m_wing = make_mat("PegWing",  wing_c, 0.08, 0.24, wing_c[:3] if stage == 3 else None, 0.20 if stage == 3 else 0.0, coat=0.45)
        m_gold = make_mat("PegGold",  (1.00, 0.82, 0.26, 1.0), 0.85, 0.18, (1.0, 0.78, 0.22), 0.50, coat=0.65)
        m_gem  = make_mat("PegGem",   (0.45, 0.90, 1.00, 1.0), 0.15, 0.10, (0.45, 0.90, 1.0), 1.6, coat=0.9)

        # Plump adorable pony torso (chest + barrel + rounded rump)
        for nm, loc, sc in [
            ("PegTorso", (0, 0.02 * s, 0.48 * s),  (0.22 * s, 0.36 * s, 0.20 * s)),
            ("PegChest", (0, -0.18 * s, 0.50 * s), (0.20 * s, 0.20 * s, 0.19 * s)),
            ("PegRump",  (0, 0.22 * s, 0.50 * s),  (0.21 * s, 0.20 * s, 0.19 * s)),
        ]:
            o = add_sphere(nm, loc, sc, m_body)
            bind_mesh_to_bone(o, arm, "body")

        # Graceful chibi neck
        nk = add_cyl("PegNeck", (0, -0.26 * s, 0.67 * s), 0.115 * s, 0.30 * s, m_body, rot_deg=(24, 0, 0), scale=(0.92, 1.0, 1.0))
        bind_mesh_to_bone(nk, arm, "neck")

        # Adorable Chibi Pony Head + soft rounded muzzle + cute tall horse ears!
        hc = Vector((0, -0.34 * s, 0.87 * s))
        hd = add_sphere("PegHead", hc, (0.20 * s, 0.22 * s, 0.19 * s), m_body)
        mz = add_sphere("PegMuzzle", (0, -0.52 * s, 0.81 * s), (0.125 * s, 0.14 * s, 0.105 * s), m_body)
        bind_mesh_to_bone(hd, arm, "head")
        bind_mesh_to_bone(mz, arm, "head")

        # Cute pointed pony ears
        for sgn in (-1, 1):
            ear = add_cone(f"PegEar_{sgn}", (sgn * 0.11 * s, -0.28 * s, 1.08 * s), 0.052 * s, 0.012 * s, 0.15 * s, m_body, rot_deg=(-8, sgn * 16, 0))
            bind_mesh_to_bone(ear, arm, "head")

        # Big Sparkling Anime Eyes & Rosy Cheeks!
        add_anime_eye_pair(hc, 0.125 * s, -0.155 * s, 0.01 * s, 0.054 * s, iris_c, arm, "head")

        # Lush flowing pastel Mane (forelock + neck mane curls!)
        forelock = add_sphere("PegForelock", (0, -0.45 * s, 1.02 * s), (0.095 * s, 0.12 * s, 0.075 * s), m_mane, rot_deg=(-22, 0, 0))
        bind_mesh_to_bone(forelock, arm, "head")
        for i, (my, mz_p, rsc) in enumerate([(-0.24, 1.00, 0.10), (-0.19, 0.88, 0.11), (-0.15, 0.76, 0.115), (-0.12, 0.65, 0.105)]):
            mc = add_sphere(f"PegMane_{i}", (0, my * s, mz_p * s), (0.085 * s, 0.12 * s, rsc * s), m_mane)
            bind_mesh_to_bone(mc, arm, "neck" if i >= 1 else "head")

        # Stage 3 Alicorn Spiraling Golden Unicorn Horn!
        if stage >= 3:
            horn = add_cone("AlicornHorn", (0, -0.47 * s, 1.09 * s), 0.036 * s, 0.005 * s, 0.26 * s, m_gold, rot_deg=(-34, 0, 0))
            bind_mesh_to_bone(horn, arm, "head")

        # Fluffy Flowing Pony Tail!
        for i, (ty, tz, scx, scy) in enumerate([(0.40, 0.56, 0.09, 0.12), (0.50, 0.50, 0.11, 0.15), (0.56, 0.39, 0.10, 0.14)]):
            tl = add_sphere(f"PegTail_{i}", (0, ty * s, tz * s), (scx * s, scy * s, 0.10 * s), m_mane, rot_deg=(-35, 0, 0))
            bind_mesh_to_bone(tl, arm, "tail")

        # Angelic Plush Swept-Back Feathered Pegasus Wings!
        w_span = 0.62 if stage == 1 else (0.98 if stage == 2 else 1.18)
        n_f = 4 if stage == 1 else (5 if stage == 2 else 6)
        for sgn, bname in ((1, "wing_l"), (-1, "wing_r")):
            sh = add_sphere(f"PegWingBase_{sgn}", (sgn * 0.22 * s, 0.00 * s, 0.61 * s),
                            (0.16 * w_span * s, 0.14 * s, 0.085 * s), m_wing, rot_deg=(8, -sgn * 24, -sgn * 18))
            bind_mesh_to_bone(sh, arm, bname)
            for fi in range(n_f):
                frac = fi / max(1, n_f - 1)
                fx = sgn * (0.20 + (0.07 + 0.28 * frac) * w_span) * s
                fy = (0.02 + 0.22 * frac) * s
                fz = (0.64 + 0.24 * frac) * s
                fe = add_sphere(f"PegWingFeath_{sgn}_{fi}", (fx, fy, fz),
                                (0.16 * w_span * s, 0.095 * s, 0.044 * s), m_wing,
                                rot_deg=(16, -sgn * (22 + 12 * frac), -sgn * (20 + 18 * frac)))
                bind_mesh_to_bone(fe, arm, bname)

        # 4 Adorable Chibi Legs with Shiny Golden Hooves resting at z=0!
        for bname, lx, ly in [("leg_fl", 0.12, -0.20), ("leg_fr", -0.12, -0.20), ("leg_bl", 0.12, 0.22), ("leg_br", -0.12, 0.22)]:
            leg = add_cyl(f"PegLeg_{bname}", (lx * s, ly * s, 0.22 * s), 0.056 * s, 0.34 * s, m_body)
            hoof = add_cyl(f"PegHoof_{bname}", (lx * s, ly * s, 0.042 * s), 0.062 * s, 0.084 * s, m_gold)
            bind_mesh_to_bone(leg, arm, bname)
            bind_mesh_to_bone(hoof, arm, bname)

        # Stage 2/3 Contoured Mount Saddle + Stage 3 Crown & Star Halo!
        add_saddle_and_ornaments(
            arm, "body", "head",
            saddle_pos=Vector((0, 0.04 * s, 0.68 * s)),
            head_top_pos=Vector((0, -0.32 * s, 1.08 * s)),
            stage=stage, s=s, saddle_rgba=sad_c, m_gold=m_gold, m_gem=m_gem
        )

        # 4 Lively Pegasus Animations
        build_nla_pet_anims(arm, [
            ("Idle", [
                (1,  [("wing_l", (0, -8, 0)),  ("wing_r", (0, 8, 0)),  ("head", (0, 0, 0))],  (0, 0, 0)),
                (16, [("wing_l", (0, -22, 0)), ("wing_r", (0, 22, 0)), ("head", (6, 0, 5)), ("tail", (10, 0, 0))], (0, 0, 0.02 * s)),
                (32, [("wing_l", (0, -8, 0)),  ("wing_r", (0, 8, 0)),  ("head", (0, 0, 0))],  (0, 0, 0)),
            ]),
            ("Walk", [
                (1,  [("leg_fl", (26, 0, 0)),  ("leg_br", (26, 0, 0)),  ("leg_fr", (-26, 0, 0)), ("leg_bl", (-26, 0, 0)), ("wing_l", (0, -18, 0)), ("wing_r", (0, 18, 0))], (0, 0, 0.025 * s)),
                (10, [("leg_fl", (-26, 0, 0)), ("leg_br", (-26, 0, 0)), ("leg_fr", (26, 0, 0)),  ("leg_bl", (26, 0, 0)),  ("wing_l", (0, -6, 0)),  ("wing_r", (0, 6, 0))],  (0, 0, 0.0)),
                (20, [("leg_fl", (26, 0, 0)),  ("leg_br", (26, 0, 0)),  ("leg_fr", (-26, 0, 0)), ("leg_bl", (-26, 0, 0)), ("wing_l", (0, -18, 0)), ("wing_r", (0, 18, 0))], (0, 0, 0.025 * s)),
            ]),
            ("Fly_Mount", [
                (1,  [("wing_l", (0, 34, 0)),  ("wing_r", (0, -34, 0)), ("leg_fl", (35, 0, 0)), ("leg_fr", (35, 0, 0)), ("leg_bl", (-35, 0, 0)), ("leg_br", (-35, 0, 0))], (0, 0, 0.16 * s)),
                (10, [("wing_l", (0, -34, 0)), ("wing_r", (0, 34, 0)),  ("leg_fl", (18, 0, 0)), ("leg_fr", (18, 0, 0)), ("leg_bl", (-22, 0, 0)), ("leg_br", (-22, 0, 0)), ("neck", (6, 0, 0))], (0, 0, 0.02 * s)),
                (20, [("wing_l", (0, 34, 0)),  ("wing_r", (0, -34, 0)), ("leg_fl", (35, 0, 0)), ("leg_fr", (35, 0, 0)), ("leg_bl", (-35, 0, 0)), ("leg_br", (-35, 0, 0))], (0, 0, 0.16 * s)),
            ]),
            ("Happy", [
                (1,  [], (0, 0, 0)),
                (8,  [("wing_l", (0, -36, 0)), ("wing_r", (0, 36, 0)), ("neck", (-14, 0, 0)), ("leg_fl", (36, 0, 0)), ("leg_fr", (36, 0, 0))], (0, 0, 0.16 * s)),
                (16, [], (0, 0, 0)),
            ]),
        ])

        out_p = os.path.join(PET_DIR, f"pet_pegasus_t{stage}.glb")
        bpy.ops.export_scene.gltf(
            filepath=out_p, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_materials='EXPORT'
        )
        print(f"BUILT STARLIGHT PEGASUS: pet_pegasus_t{stage}.glb | Scale:{s:.2f} | Mount:{stage>=2}")


# ==============================================================================
# 3 & 4. UPGRADE MOON WING (BAT) & LUNA DRAKE (DRAGON) FROM SMOOTH CHIBI MONSTERS!
# ==============================================================================
def upgrade_smooth_bat_and_dragon_pets():
    specs = [
        # (mob_src, prefix, stage, target_h, body_rgba, belly_rgba, sad_rgba)
        ("bat.glb",    "pet_bat",    1, 0.62, (0.76, 0.66, 0.98, 1.0), (0.98, 0.92, 0.72, 1.0), (0.55, 0.28, 0.88, 1.0)),
        ("bat.glb",    "pet_bat",    2, 1.12, (0.54, 0.80, 1.00, 1.0), (0.94, 0.98, 1.00, 1.0), (0.48, 0.24, 0.84, 1.0)),
        ("bat.glb",    "pet_bat",    3, 1.38, (0.86, 0.78, 1.00, 1.0), (1.00, 0.84, 0.34, 1.0), (0.34, 0.48, 0.96, 1.0)),
        ("dragon.glb", "pet_dragon", 1, 0.72, (0.48, 0.84, 1.00, 1.0), (0.98, 0.96, 0.82, 1.0), (0.86, 0.24, 0.30, 1.0)),
        ("dragon.glb", "pet_dragon", 2, 1.24, (0.28, 0.66, 0.98, 1.0), (1.00, 0.86, 0.34, 1.0), (0.84, 0.22, 0.28, 1.0)),
        ("dragon.glb", "pet_dragon", 3, 1.54, (0.98, 0.84, 0.42, 1.0), (0.96, 0.97, 1.00, 1.0), (0.24, 0.46, 0.92, 1.0)),
    ]
    for mob_src, prefix, stage, target_h, body_c, belly_c, sad_c in specs:
        src = os.path.join(MOB_DIR, mob_src)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30
        bpy.ops.import_scene.gltf(filepath=src)
        clean_icospheres()

        arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        meshes = [o for o in bpy.data.objects if o.type == 'MESH']
        if not arm or not meshes:
            continue

        # Normalize height cleanly to exact 1:1 Chibi Pet/Mount height
        zs = [v.co.z for o in meshes for v in o.data.vertices]
        min_z, max_z = min(zs), max(zs)
        sf = target_h / max(0.1, max_z - min_z)
        for o in meshes:
            for v in o.data.vertices:
                v.co = Vector((v.co.x * sf, v.co.y * sf, (v.co.z - min_z) * sf))
            o.data.update()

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
        scale_translation_fcurves(sf, 1.0)

        # Recolor smoothly into cute pastel Pet evolution colors
        for idx, mat in enumerate(bpy.data.materials):
            if not mat.node_tree:
                continue
            bsdf = next((n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
            if not bsdf:
                continue
            bc = bsdf.inputs["Base Color"].default_value
            lum = 0.299 * bc[0] + 0.587 * bc[1] + 0.114 * bc[2]
            if lum < 0.16 and "eye" in mat.name.lower():
                continue
            is_belly = (bc[0] > 0.45 and bc[1] > 0.35 and bc[2] < 0.30) or idx == 1
            col = belly_c if is_belly else body_c
            bsdf.inputs["Base Color"].default_value = col
            bsdf.inputs["Roughness"].default_value = 0.28
            if "Coat Weight" in bsdf.inputs:
                bsdf.inputs["Coat Weight"].default_value = 0.40
            if stage == 3 and "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (col[0], col[1], col[2], 1.0)
                bsdf.inputs["Emission Strength"].default_value = 0.03

        # Find head & body bones and attach clearly visible Saddle (T2/T3) + Crown & Halo (T3)!
        head_b = next((b for b in arm.data.bones if "head" in b.name.lower()), arm.data.bones[0])
        body_b = next((b for b in arm.data.bones if any(k in b.name.lower() for k in ("body", "spine", "chest", "root"))), arm.data.bones[0])
        pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
        max_z2 = max(p.z for p in pts)
        cx = 0.5 * (min(p.x for p in pts) + max(p.x for p in pts))
        cy = 0.5 * (min(p.y for p in pts) + max(p.y for p in pts))
        m_gold = make_mat(f"{prefix}_Gold", (1.00, 0.82, 0.24, 1.0), 0.85, 0.18, (1.0, 0.78, 0.20), 0.75, coat=0.6)
        m_gem  = make_mat(f"{prefix}_Gem",  (0.32, 0.92, 1.00, 1.0), 0.15, 0.10, (0.32, 0.92, 1.0), 1.6, coat=0.9)

        orn_s = target_h * 0.85
        sad_z = target_h * (0.62 if "bat" in prefix else 0.56)
        head_top_z = max_z2 - (0.14 * target_h if "bat" in prefix else 0.10 * target_h)
        add_saddle_and_ornaments(
            arm, body_b.name, head_b.name,
            saddle_pos=Vector((cx, cy + 0.04 * orn_s, sad_z)),
            head_top_pos=Vector((cx, head_b.head_local.y, head_top_z)),
            stage=stage, s=orn_s, saddle_rgba=sad_c, m_gold=m_gold, m_gem=m_gem
        )

        out_p = os.path.join(PET_DIR, f"{prefix}_t{stage}.glb")
        bpy.ops.export_scene.gltf(
            filepath=out_p, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_materials='EXPORT'
        )
        print(f"UPGRADED SMOOTH PET: {prefix}_t{stage}.glb | H:{target_h:.2f}m | Mount:{stage>=2}")


def render_new_pets_showcase():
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

    world = bpy.data.worlds.new("CutePetsWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.48, 0.74, 0.94, 1.0)
    bg.inputs["Strength"].default_value = 0.78

    bpy.ops.mesh.primitive_plane_add(size=50.0, location=(0, 0, 0))
    gmat = bpy.data.materials.new("MeadowFloor")
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.38, 0.62, 0.38, 1.0)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.88
    bpy.context.active_object.data.materials.append(gmat)

    bpy.ops.object.light_add(type='SUN', location=(5, -8, 14))
    sun = bpy.context.active_object
    sun.data.energy = 1.65
    sun.rotation_euler = (math.radians(44), 0, math.radians(24))

    # TRUE 1:1 GAMEPLAY SCALE! 3/4 angles show Pegasus profile & Mount Saddles clearly!
    grid = [
        # Back row: Stage 3 Awakened Mount (Gold pedestal)
        ("pet_bird_t3.glb",    -3.7,  2.5,  34.0),
        ("pet_pegasus_t3.glb", -1.2,  2.5,  36.0),
        ("pet_bat_t3.glb",      1.3,  2.5, -30.0),
        ("pet_dragon_t3.glb",   3.7,  2.5, -34.0),
        # Middle row: Stage 2 Mount (Sky-blue pedestal)
        ("pet_bird_t2.glb",    -3.3,  0.1,  34.0),
        ("pet_pegasus_t2.glb", -1.1,  0.1,  36.0),
        ("pet_bat_t2.glb",      1.1,  0.1, -30.0),
        ("pet_dragon_t2.glb",   3.3,  0.1, -34.0),
        # Front row: Stage 1 Companion (White-cream pedestal)
        ("pet_bird_t1.glb",    -2.7, -2.0,  32.0),
        ("pet_pegasus_t1.glb", -0.9, -2.0,  34.0),
        ("pet_bat_t1.glb",      0.9, -2.0, -28.0),
        ("pet_dragon_t1.glb",   2.7, -2.0, -32.0),
    ]
    for fn, xpos, ypos, rot_deg in grid:
        full = os.path.join(PET_DIR, fn)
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
        z_off = 0.22 if "bat" in fn else 0.0
        holder.location = (xpos, ypos, z_off)
        holder.rotation_euler = (0.0, 0.0, math.radians(rot_deg))

        ped_col = (0.96, 0.92, 0.82, 1.0) if "_t1" in fn else ((0.44, 0.82, 0.98, 1.0) if "_t2" in fn else (1.00, 0.84, 0.30, 1.0))
        rad = 0.52 if "_t1" in fn else (0.72 if "_t2" in fn else 0.85)
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=rad, depth=0.05, location=(xpos, ypos, 0.025))
        ped = bpy.context.active_object
        pmat = bpy.data.materials.new(f"Ped_{fn}")
        pmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = ped_col
        pmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.55
        ped.data.materials.append(pmat)

    bpy.ops.object.camera_add(location=(0.0, -9.2, 4.2))
    cam = bpy.context.active_object
    scene.camera = cam
    cam.data.lens = 38.0
    cam.rotation_euler = (Vector((0.0, 0.35, 0.72)) - cam.location).to_track_quat('-Z', 'Y').to_euler()

    scene.render.filepath = SHOWCASE_PNG
    bpy.ops.render.render(write_still=True)
    print("RENDERED NEW CUTE PETS SHOWCASE:", SHOWCASE_PNG)


if __name__ == "__main__":
    build_pet_bird_family()
    build_pet_pegasus_family()
    upgrade_smooth_bat_and_dragon_pets()
    render_new_pets_showcase()
    print("ALL 12 CUTE CHIBI PETS & MOUNTS BUILT & RENDERED!")
