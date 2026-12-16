r"""
build_unique_chibi_npcs.py — Builds 8 BRAND-NEW, 100% UNIQUE Chibi NPCs in assets/models/npcs/
using non-player local character assets (ZERO copies of main VRoid AvatarSample_A/C!):
  Group A — Stylized Anime Chibi Mentors (stark.blend & frieren model.blend, 60-61 bones, 16 Shape Keys, original recolor):
    1. npc_arena_captain.glb  (Male   — Amber-Gold hair, Crimson-Gold combat jacket + sword_A)
    2. npc_arcane_elder.glb   (Female — Astral Lavender twin-tails, Royal Violet-Gold scholar robe + staff_A)
  Group B — KayKit Chibi Specialists & Townspeople (23 bones, Chibi ~1.36m-1.42m, distinct faces/beards/hats/hoods + props):
    3. npc_town_guard.glb     (Knight   — Helmet + Cape + shield_badge_color + spear_A)
    4. npc_dwarf_smith.glb    (Barbarian — Bearded veteran smith + hammer_double, includes Work anim!)
    5. npc_tower_wizard.glb   (Mage     — Grand purple wizard hat + staff_holy + spellbook_open)
    6. npc_hunter_master.glb  (Ranger   — Forest scout + bow_A_withString)
    7. npc_relic_trader.glb   (Rogue_Hooded — Mysterious hooded relic/transmog merchant + dagger_A)
    8. npc_village_elder.glb  (Rogue body + swapped friendly bearded elder head from extra heads + lantern/mug!)

All 8 NPCs have:
  - Chibi proportions (~1.35m-1.48m) matching Starlight Tales visual harmony
  - 4 calibrated sockets (RightHandSocket, LeftHandSocket, HeadAccessorySocket, BackAccessorySocket)
  - 3-4 lively NPC animations baked to NLA strips (Idle, Talk, Wave, + Work for smith)
Also renders a clean 1280x720 showcase PNG for mandatory visual inspection!
"""
import bpy
import math
import numpy as np
import os
import sys
from mathutils import Euler, Quaternion, Vector

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_DIR, "Starlight Tales")
NPC_DIR = os.path.join(ST_DIR, "assets", "models", "npcs")
KAYKIT_CHAR_DIR = os.path.join(IDE_DIR, "KayKit_Adventurers_2.0_FREE", "Characters", "gltf")
EXTRA_HEADS_DIR = os.path.join(IDE_DIR, "Models", "Characters", "fbx", "extra heads")
WEAPONS_DIR = os.path.join(ST_DIR, "assets", "models", "weapons")
SHOWCASE_PNG = r"C:\Users\ADMIN\.gemini\antigravity\brain\f1836dfd-7f3d-4570-bc1d-fee5e704b983\starlight_tales_unique_chibi_npcs_showcase.png"

sys.path.insert(0, os.path.join(ST_DIR, "tools"))
from build_sdd_v3_characters import (
    rotate_bone_world,
    reset_pose,
    add_socket,
    scale_character_to_height,
)

os.makedirs(NPC_DIR, exist_ok=True)


def clean_icospheres():
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o.name.startswith("Icosphere") and o.parent is None:
            bpy.data.objects.remove(o, do_unlink=True)


def attach_prop(path, socket_obj, rot_deg=(0, 0, 0), offset=(0, 0, 0), scale_f=1.0):
    if not socket_obj or not os.path.exists(path):
        return None
    before = set(bpy.data.objects)
    if path.lower().endswith(".fbx"):
        bpy.ops.import_scene.fbx(filepath=path)
    else:
        bpy.ops.import_scene.gltf(filepath=path)
    new_objs = set(bpy.data.objects) - before
    roots = [o for o in new_objs if o.parent is None]
    holder = bpy.data.objects.new(f"Prop_{os.path.splitext(os.path.basename(path))[0]}", None)
    bpy.context.scene.collection.objects.link(holder)
    for r in roots:
        r.parent = holder
    holder.parent = socket_obj
    holder.location = offset
    holder.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    holder.scale = (scale_f, scale_f, scale_f)
    return holder


def build_generic_npc_anims(arm, bmap, arm_drop=56.0, include_work=False, hold_right=False, hold_left=False):
    if arm.animation_data:
        arm.animation_data.action = None
        for t in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(t)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act, do_unlink=True)

    def apply_p(plist, root_loc=None):
        reset_pose(arm)
        for k, degs in plist:
            bn = bmap.get(k)
            if bn:
                pb = arm.pose.bones.get(bn)
                if pb:
                    rotate_bone_world(arm, pb, degs)
        if root_loc and bmap.get("hips"):
            hp = arm.pose.bones.get(bmap["hips"])
            if hp:
                hp.location = hp.bone.matrix_local.to_3x3().inverted() @ Vector(root_loc)

    def make_clip(name, frames):
        if not arm.animation_data:
            arm.animation_data_create()
        act = bpy.data.actions.new(name=name)
        arm.animation_data.action = act
        for fr, plist, rloc in frames:
            apply_p(plist, rloc)
            for pb in arm.pose.bones:
                pb.keyframe_insert(data_path="rotation_quaternion", frame=fr)
                pb.keyframe_insert(data_path="location", frame=fr)
        tr = arm.animation_data.nla_tracks.new()
        tr.name = name
        st = tr.strips.new(name=name, start=int(frames[0][0]), action=act)
        st.name = name
        arm.animation_data.action = None

    d = arm_drop
    idle_a = [
        ("uarm_r", (0, -d + (14 if hold_right else 0), -14 if hold_right else -8)),
        ("larm_r", (0, -8 if hold_right else 0, -40 if hold_right else -18)),
        ("uarm_l", (0,  d - (14 if hold_left else 0),  14 if hold_left else 8)),
        ("larm_l", (0,  8 if hold_left else 0,  40 if hold_left else 18)),
        ("head", (-2, 0, 3)),
    ]
    idle_b = idle_a + [("spine", (4, 0, 0)), ("head", (2, 0, -3))]
    make_clip("Idle", [
        (1,  idle_a, (0, 0, 0.0)),
        (20, idle_b, (0, 0, 0.015)),
        (40, idle_a, (0, 0, 0.0)),
    ])

    talk_1 = [
        ("spine", (4, 0, -5)), ("head", (-4, 0, 6)),
        ("uarm_r", (0, -d + 20, -26)), ("larm_r", (0, -10, -46)),
        ("uarm_l", (0,  d - 10,  16)), ("larm_l", (0,  6,  32)),
    ]
    talk_2 = [
        ("spine", (2, 0, 5)), ("head", (3, 0, -6)),
        ("uarm_r", (0, -d + 10, -14)), ("larm_r", (0, -6, -26)),
        ("uarm_l", (0,  d - 22,  26)), ("larm_l", (0, 10,  48)),
    ]
    make_clip("Talk", [
        (1,  idle_a, (0, 0, 0.0)),
        (12, talk_1, (0, 0, 0.012)),
        (24, talk_2, (0, 0, 0.008)),
        (36, idle_a, (0, 0, 0.0)),
    ])

    wave_a = [
        ("head", (-3, 0, -5)),
        ("uarm_r", (0, 38, -14)), ("larm_r", (0, 26, -26)),
        ("uarm_l", (0, d, 10)),   ("larm_l", (0, 0, 22)),
    ]
    wave_b = [
        ("head", (-3, 0, 5)),
        ("uarm_r", (0, 46, -10)), ("larm_r", (0, 42, -16)),
        ("uarm_l", (0, d, 10)),   ("larm_l", (0, 0, 22)),
    ]
    make_clip("Wave", [
        (1,  idle_a, (0, 0, 0.0)),
        (10, wave_a, (0, 0, 0.014)),
        (18, wave_b, (0, 0, 0.018)),
        (26, wave_a, (0, 0, 0.014)),
        (36, idle_a, (0, 0, 0.0)),
    ])

    if include_work:
        work_up = [
            ("spine", (-12, 0, -14)), ("head", (6, 0, 8)),
            ("uarm_r", (0, 34, -28)), ("larm_r", (0, 0, -48)),
            ("uarm_l", (0, d - 10, 20)), ("larm_l", (0, 0, 40)),
        ]
        work_hit = [
            ("spine", (16, 0, 14)), ("head", (10, 0, -4)),
            ("uarm_r", (0, -34, -52)), ("larm_r", (0, 0, -22)),
            ("uarm_l", (0, d - 10, 20)), ("larm_l", (0, 0, 40)),
        ]
        make_clip("Work", [
            (1,  idle_a,   (0, 0, 0.0)),
            (10, work_up,  (0, 0, 0.022)),
            (16, work_hit, (0, 0, -0.022)),
            (28, idle_a,   (0, 0, 0.0)),
        ])

    apply_p(idle_a, (0, 0, 0.0))


def recolor_lowpoly_anime(img, variant):
    """Distinct original palettes for npc_arena_captain (Amber/Gold/Burgundy) & npc_arcane_elder (Lavender/Violet/Gold), protecting peach skin!"""
    px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
    r, g, b = px[:, 0], px[:, 1], px[:, 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    sat = mx - mn

    if variant == "arena_captain":
        # Original stark.blend has crimson red hair/coat (keep skin peach untouched!) -> turn vivid red into Golden Amber hair & Royal Burgundy/Gold trim!
        is_vivid_red = (r > g + 0.18) & (r > b + 0.18) & (sat > 0.38) & (g < 0.45)
        is_dark = (lum < 0.22) & (~is_vivid_red)
        # Golden Amber (#E8A632) for hair/accents
        px[is_vivid_red, 0] = np.clip(lum[is_vivid_red] * 1.45 + 0.25, 0.0, 1.0)
        px[is_vivid_red, 1] = np.clip(lum[is_vivid_red] * 1.05 + 0.12, 0.0, 1.0)
        px[is_vivid_red, 2] = np.clip(lum[is_vivid_red] * 0.32 + 0.04, 0.0, 1.0)
        # Deep Royal Teal/Slate for dark tunic
        px[is_dark, 0] = np.clip(r[is_dark] * 0.65 + 0.04, 0.0, 1.0)
        px[is_dark, 1] = np.clip(g[is_dark] * 0.90 + 0.08, 0.0, 1.0)
        px[is_dark, 2] = np.clip(b[is_dark] * 1.25 + 0.12, 0.0, 1.0)
    elif variant == "arcane_elder":
        # Protect warm peach skin (r > b + 0.05) — ONLY recolor pure neutral white/silver hair & cloth into Soft Astral Lavender!
        is_skin = (r > b + 0.045) & (r > 0.65) & (g > 0.50)
        is_pale_neutral = (lum > 0.72) & (sat < 0.10) & (~is_skin)
        is_gold = (r > 0.55) & (g > 0.40) & (b < 0.35) & (~is_skin)
        is_mid_dark = (lum < 0.40) & (sat < 0.22) & (~is_skin)
        # Soft Astral Lavender (#C8B4F2)
        px[is_pale_neutral, 0] = np.clip(r[is_pale_neutral] * 0.88, 0.0, 1.0)
        px[is_pale_neutral, 1] = np.clip(g[is_pale_neutral] * 0.82, 0.0, 1.0)
        px[is_pale_neutral, 2] = np.clip(b[is_pale_neutral] * 0.99, 0.0, 1.0)
        # Royal Purple/Amethyst trim
        px[is_gold, 0] = np.clip(r[is_gold] * 0.72, 0.0, 1.0)
        px[is_gold, 1] = np.clip(g[is_gold] * 0.45, 0.0, 1.0)
        px[is_gold, 2] = np.clip(b[is_gold] * 0.95 + 0.45, 0.0, 1.0)
        # Deep Indigo boots/under-robe
        px[is_mid_dark, 0] = np.clip(r[is_mid_dark] * 0.80 + 0.08, 0.0, 1.0)
        px[is_mid_dark, 1] = np.clip(g[is_mid_dark] * 0.60 + 0.04, 0.0, 1.0)
        px[is_mid_dark, 2] = np.clip(b[is_mid_dark] * 1.15 + 0.16, 0.0, 1.0)

    img.pixels.foreach_set(px.ravel())
    img.update()
    img.pack()


def build_group_a_anime_npcs():
    specs = [
        (
            "stark.blend", "npc_arena_captain.glb", "arena_captain",
            os.path.join(IDE_DIR, "Textures", "stark tx.png"),
            ["axe", "weapon", "camera", "light", "lamp"],
            {
                "hips": "Hips", "spine": "Spine2", "head": "Head",
                "uarm_r": "arm.R", "larm_r": "elbow.R", "hand_r": "hand.R",
                "uarm_l": "arm.L", "larm_l": "elbow.L", "hand_l": "hand.L",
            },
            1.40,
            os.path.join(WEAPONS_DIR, "sword_A.gltf"),
            (90, 0, 90), 0.50,
        ),
        (
            "frieren model.blend", "npc_arcane_elder.glb", "arcane_elder",
            os.path.join(IDE_DIR, "friren.png"),
            ["staff", "rod", "weapon", "camera", "light", "lamp"],
            {
                "hips": "Hips", "spine": "Spine2", "head": "Head",
                "uarm_r": "Arm.R", "larm_r": "foreArm.R", "hand_r": "hand.R",
                "uarm_l": "Arm.L", "larm_l": "foreArm.L", "hand_l": "hand.L",
            },
            1.36,
            os.path.join(WEAPONS_DIR, "staff_A.gltf"),
            (90, 0, 90), 0.56,
        ),
    ]
    for blend_fn, out_fn, variant, tex_path, drop_kw, bmap, target_h, prop_path, prop_rot, prop_sc in specs:
        src = os.path.join(IDE_DIR, blend_fn)
        if not os.path.exists(src):
            print("SKIP missing:", src)
            continue
        bpy.ops.wm.open_mainfile(filepath=src)
        bpy.context.scene.render.fps = 30
        if bpy.context.active_object and bpy.context.active_object.mode != 'OBJECT':
            bpy.ops.object.mode_set(mode='OBJECT')
        for o in list(bpy.data.objects):
            if o.type in ('CAMERA', 'LIGHT', 'EMPTY', 'CURVE', 'GPENCIL', 'GREASEPENCIL') or any(k in o.name.lower() for k in drop_kw):
                bpy.data.objects.remove(o, do_unlink=True)

        arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        if not arm:
            continue
        if arm.animation_data:
            arm.animation_data.action = None
            for t in list(arm.animation_data.nla_tracks):
                arm.animation_data.nla_tracks.remove(t)
        for act in list(bpy.data.actions):
            bpy.data.actions.remove(act, do_unlink=True)
        reset_pose(arm)

        # Remove non-Armature modifiers (e.g. WAVE/NODES on stark belt)
        for o in bpy.data.objects:
            if o.type == 'MESH':
                for mod in list(o.modifiers):
                    if mod.type != 'ARMATURE':
                        o.modifiers.remove(mod)

        # Pack & recolor palette texture into 100% original Starlight Tales NPC colors
        if os.path.exists(tex_path):
            img = bpy.data.images.load(tex_path, check_existing=True)
            recolor_lowpoly_anime(img, variant)
            for mat in bpy.data.materials:
                if mat.use_nodes and mat.node_tree:
                    for n in mat.node_tree.nodes:
                        if n.type == 'TEX_IMAGE':
                            n.image = img

        # Bake world transforms cleanly (same bone-snapshot safe logic as build_sdd_v3_characters.py!)
        bpy.context.view_layer.update()
        meshes = [o for o in bpy.data.objects if o.type == 'MESH']
        arm_mw = arm.matrix_world.copy()
        mesh_mws = {o.name: o.matrix_world.copy() for o in meshes}
        for o in meshes:
            o.parent = None
            o.matrix_parent_inverse.identity()
            mw = mesh_mws[o.name]
            m = o.data
            if m.shape_keys:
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
            o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0); o.scale = (1, 1, 1)
            o.delta_location = (0, 0, 0); o.delta_rotation_euler = (0, 0, 0); o.delta_scale = (1, 1, 1)

        arm.location = (0, 0, 0); arm.rotation_euler = (0, 0, 0); arm.scale = (1, 1, 1)
        arm.delta_location = (0, 0, 0); arm.delta_rotation_euler = (0, 0, 0); arm.delta_scale = (1, 1, 1)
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

        # 2.85-head Chibi warp (feet z=0, uniform head scale above neck!)
        zs = [v.co.z for o in meshes for v in o.data.vertices]
        min_z, max_z = min(zs), max(zs)
        hb = arm.data.bones.get("Head") or arm.data.bones.get("head")
        z_neck = hb.head_local.z if hb else (min_z + (max_z - min_z) * 0.78)
        raw_body = max(0.2, z_neck - min_z)
        raw_head = max(0.15, max_z - z_neck)
        target_head = target_h / 2.85
        target_body = target_h - target_head
        bzs = target_body / raw_body
        hs = target_head / raw_head
        bxy = bzs * 1.18

        def warp_c(co):
            dz = co.z - min_z
            if co.z <= z_neck:
                return Vector((co.x * bxy, co.y * bxy, dz * bzs))
            else:
                dh = co.z - z_neck
                t = min(1.0, dh / max(0.02, raw_head * 0.25))
                t = t * t * (3.0 - 2.0 * t)
                xy = bxy * (1.0 - t) + hs * t
                return Vector((co.x * xy, co.y * xy, target_body + dh * hs))

        for o in meshes:
            m = o.data
            if m.shape_keys:
                for kb in m.shape_keys.key_blocks:
                    for p in kb.data:
                        p.co = warp_c(p.co)
                basis = m.shape_keys.key_blocks[0]
                for i, v in enumerate(m.vertices):
                    v.co = basis.data[i].co
            else:
                for v in m.vertices:
                    v.co = warp_c(v.co)
            m.update()

        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode='EDIT')
        snap1 = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in arm.data.edit_bones}
        for eb in arm.data.edit_bones:
            eb.use_connect = False
        for eb in arm.data.edit_bones:
            oh, ot = snap1[eb.name]
            nh, nt = warp_c(oh), warp_c(ot)
            if (nt - nh).length < 0.005:
                nt = nh + Vector((0, 0, 0.015))
            eb.head = nh
            eb.tail = nt
        bpy.ops.object.mode_set(mode='OBJECT')

        r_sock = add_socket(arm, "RightHandSocket", bmap["hand_r"], (-0.03, -0.02, -0.02))
        add_socket(arm, "LeftHandSocket", bmap["hand_l"], (0.03, -0.02, -0.02))
        add_socket(arm, "HeadAccessorySocket", bmap["head"], (0.0, 0.0, 0.34))
        add_socket(arm, "BackAccessorySocket", bmap["spine"], (0.0, 0.12, 0.06))

        build_generic_npc_anims(arm, bmap, arm_drop=56.0, include_work=False, hold_right=True)
        attach_prop(prop_path, r_sock, rot_deg=prop_rot, scale_f=prop_sc)

        out_p = os.path.join(NPC_DIR, out_fn)
        bpy.ops.export_scene.gltf(
            filepath=out_p, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_morph=True, export_materials='EXPORT'
        )
        print(f"EXPORTED ANIME CHIBI NPC: {out_fn} | Bones:{len(arm.data.bones)} | Anims:{len(bpy.data.actions)}")


def build_group_b_kaykit_chibi_npcs():
    """Build 6 super-cute rigged KayKit Chibi NPCs (distinct faces, helmets, beards, hats, hoods + swapped extra head!)."""
    kk_bmap = {
        "hips": "hips", "spine": "chest", "head": "head",
        "uarm_r": "upperarm.r", "larm_r": "lowerarm.r", "hand_r": "hand.r",
        "uarm_l": "upperarm.l", "larm_l": "lowerarm.l", "hand_l": "hand.l",
    }
    specs = [
        {
            "src": "Knight.glb", "out": "npc_town_guard.glb", "h": 1.42,
            "work": False, "swap_head": None,
            "r_prop": (os.path.join(WEAPONS_DIR, "spear_A.gltf"), (90, 0, 0), 0.56),
            "l_prop": (os.path.join(WEAPONS_DIR, "shield_badge_color.gltf"), (0, 90, 0), 0.52),
        },
        {
            "src": "Barbarian.glb", "out": "npc_dwarf_smith.glb", "h": 1.38,
            "work": True, "swap_head": None,
            "r_prop": (os.path.join(WEAPONS_DIR, "hammer_double.glb"), (115, 20, 70), 0.35),
            "l_prop": None,
        },
        {
            "src": "Mage.glb", "out": "npc_tower_wizard.glb", "h": 1.44,
            "work": False, "swap_head": None,
            "r_prop": (os.path.join(WEAPONS_DIR, "staff_holy.glb"), (90, 0, 0), 0.55),
            "l_prop": (os.path.join(WEAPONS_DIR, "spellbook_open.gltf"), (25, 180, 90), 0.50),
        },
        {
            "src": "Ranger.glb", "out": "npc_hunter_master.glb", "h": 1.38,
            "work": False, "swap_head": None,
            "r_prop": None,
            "l_prop": (os.path.join(WEAPONS_DIR, "bow_A_withString.gltf"), (0, 90, 0), 0.55),
        },
        {
            "src": "Rogue_Hooded.glb", "out": "npc_relic_trader.glb", "h": 1.38,
            "work": False, "swap_head": None,
            "r_prop": (os.path.join(WEAPONS_DIR, "dagger_A.gltf"), (90, 0, 0), 0.55),
            "l_prop": None,
        },
        {
            "src": "Rogue.glb", "out": "npc_village_elder.glb", "h": 1.38,
            "work": False,
            # Swap default Rogue head with friendly white-bearded Elder head from extra heads!
            "swap_head": os.path.join(EXTRA_HEADS_DIR, "barbarianHeadA.fbx"),
            "r_prop": (os.path.join(WEAPONS_DIR, "wooden_staff.glb"), (90, 0, 0), 0.54),
            "l_prop": None,
        },
    ]

    for sp in specs:
        src = os.path.join(KAYKIT_CHAR_DIR, sp["src"])
        if not os.path.exists(src):
            print("SKIP missing:", src)
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30
        bpy.ops.import_scene.gltf(filepath=src)
        clean_icospheres()
        arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        if not arm:
            continue

        # Normalize orientation/scale cleanly (KayKit faces +Y in Blender glTF -> rotate 180° around Z so ALL NPCs face -Y consistently with VRoid!)
        for o in bpy.data.objects:
            if o.type in ('MESH', 'ARMATURE'):
                o.select_set(True)
        bpy.context.view_layer.objects.active = arm
        arm.rotation_euler = (0.0, 0.0, math.radians(180.0))
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

        # Optional head swap from extra heads BEFORE uniform height scaling!
        if sp["swap_head"] and os.path.exists(sp["swap_head"]):
            old_heads = [o for o in bpy.data.objects if o.type == 'MESH' and any(k in o.name.lower() for k in ("head", "hair", "hood", "hat", "helmet"))]
            head_center = Vector((0, 0, 1.5))
            head_h_ref = 1.0
            if old_heads:
                pts = [o.matrix_world @ Vector(c) for o in old_heads for c in o.bound_box]
                head_center = Vector((
                    0.5 * (min(p.x for p in pts) + max(p.x for p in pts)),
                    0.5 * (min(p.y for p in pts) + max(p.y for p in pts)),
                    min(p.z for p in pts),
                ))
                head_h_ref = max(0.3, max(p.z for p in pts) - min(p.z for p in pts))
                for oh in old_heads:
                    bpy.data.objects.remove(oh, do_unlink=True)

            before = set(bpy.data.objects)
            bpy.ops.import_scene.fbx(filepath=sp["swap_head"])
            new_h = [o for o in (set(bpy.data.objects) - before) if o.type == 'MESH']
            hb = arm.data.bones.get("Head") or arm.data.bones.get("head")
            for nh in new_h:
                # Apply FBX scale cleanly (extra head FBX already faces -Y in Blender, matching our NPC front!)
                bpy.context.view_layer.objects.active = nh
                nh.select_set(True)
                bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
                npts = [nh.matrix_world @ Vector(c) for c in nh.bound_box]
                nh_h = max(0.1, max(p.z for p in npts) - min(p.z for p in npts))
                sf = (head_h_ref / nh_h) * 0.96
                nh.scale = (sf, sf, sf)
                bpy.ops.object.transform_apply(scale=True)
                npts2 = [nh.matrix_world @ Vector(c) for c in nh.bound_box]
                nc = Vector((
                    0.5 * (min(p.x for p in npts2) + max(p.x for p in npts2)),
                    0.5 * (min(p.y for p in npts2) + max(p.y for p in npts2)),
                    min(p.z for p in npts2),
                ))
                delta = head_center - nc
                for v in nh.data.vertices:
                    v.co += delta
                nh.data.update()
                # Bind cleanly to 'head' bone via Armature vertex group!
                vg = nh.vertex_groups.new(name="head")
                vg.add(list(range(len(nh.data.vertices))), 1.0, 'REPLACE')
                nh.parent = arm
                nh.matrix_parent_inverse.identity()
                mod = nh.modifiers.new(name="Armature", type='ARMATURE')
                mod.object = arm

        scale_character_to_height(arm, sp["h"])

        r_sock = add_socket(arm, "RightHandSocket", "hand.r", (-0.03, -0.02, -0.02))
        l_sock = add_socket(arm, "LeftHandSocket",  "hand.l", (0.03,  -0.02, -0.02))
        add_socket(arm, "HeadAccessorySocket", "head", (0.0, 0.0, 0.45))
        add_socket(arm, "BackAccessorySocket", "chest", (0.0, 0.16, 0.05))

        build_generic_npc_anims(
            arm, kk_bmap, arm_drop=50.0,
            include_work=sp["work"],
            hold_right=(sp["r_prop"] is not None),
            hold_left=(sp["l_prop"] is not None),
        )
        if sp["r_prop"]:
            pp, pr, ps = sp["r_prop"]
            attach_prop(pp, r_sock, rot_deg=pr, scale_f=ps)
        if sp["l_prop"]:
            pp, pr, ps = sp["l_prop"]
            attach_prop(pp, l_sock, rot_deg=pr, scale_f=ps)

        out_p = os.path.join(NPC_DIR, sp["out"])
        bpy.ops.export_scene.gltf(
            filepath=out_p, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_materials='EXPORT'
        )
        print(f"EXPORTED KAYKIT CHIBI NPC: {sp['out']} | Bones:{len(arm.data.bones)} | Anims:{len(bpy.data.actions)}")


def render_showcase():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'Standard'

    world = bpy.data.worlds.new("UniqueChibiWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.56, 0.78, 0.96, 1.0)
    bg.inputs["Strength"].default_value = 0.95

    bpy.ops.mesh.primitive_plane_add(size=40.0, location=(0, 0, 0))
    gmat = bpy.data.materials.new("MeadowFloor")
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.52, 0.78, 0.50, 1.0)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.88
    bpy.context.active_object.data.materials.append(gmat)

    bpy.ops.object.light_add(type='SUN', location=(4, -7, 12))
    sun = bpy.context.active_object
    sun.data.energy = 2.4
    sun.rotation_euler = (math.radians(42), 0, math.radians(20))

    # 2 cleanly staggered rows so ZERO NPCs overlap or block each other!
    placements = [
        # Back row (4, staggered in the gaps between front row)
        ("npc_arena_captain.glb",  -2.85,  1.65,  12.0),
        ("npc_arcane_elder.glb",   -0.95,  1.65,   4.0),
        ("npc_town_guard.glb",      0.95,  1.65,  -4.0),
        ("npc_dwarf_smith.glb",     2.85,  1.65, -12.0),
        # Front row (4, offset in X)
        ("npc_tower_wizard.glb",   -1.95, -0.55,   8.0),
        ("npc_hunter_master.glb",  -0.05, -0.55,   0.0),
        ("npc_relic_trader.glb",    1.85, -0.55,  -8.0),
        ("npc_village_elder.glb",   3.40, -0.25, -14.0),
    ]
    for fn, xpos, ypos, rot_deg in placements:
        full = os.path.join(NPC_DIR, fn)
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
        holder.location = (xpos, ypos, 0.0)
        holder.rotation_euler = (0.0, 0.0, math.radians(rot_deg))

        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.45, depth=0.04, location=(xpos, ypos, 0.02))
        ped = bpy.context.active_object
        pmat = bpy.data.materials.new(f"Ped_{fn}")
        pmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.94, 0.89, 0.78, 1.0)
        pmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6
        ped.data.materials.append(pmat)

    bpy.ops.object.camera_add(location=(0.35, -7.8, 2.75))
    cam = bpy.context.active_object
    scene.camera = cam
    cam.data.lens = 40.0
    cam.rotation_euler = (Vector((0.35, 0.45, 0.72)) - cam.location).to_track_quat('-Z', 'Y').to_euler()

    scene.render.filepath = SHOWCASE_PNG
    bpy.ops.render.render(write_still=True)
    print("RENDERED SHOWCASE:", SHOWCASE_PNG)


if __name__ == "__main__":
    build_group_a_anime_npcs()
    build_group_b_kaykit_chibi_npcs()
    render_showcase()
    print("ALL 8 UNIQUE NON-PLAYER CHIBI NPCs BUILT & RENDERED!")
