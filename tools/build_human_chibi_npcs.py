r"""
build_human_chibi_npcs.py — Generates 6 Human Chibi NPCs for Starlight Tales in assets/models/npcs/
100% consistent with the main VRoid Chibi 2.85-head standard (AvatarSample_C.vrm / AvatarSample_A.vrm):
  1. npc_guild_master.glb       (Male   — Royal Navy + Gold, Silver hair, cape_royal)
  2. npc_governor.glb           (Male   — Ivory White + Gold + Navy pants, Dark Brown hair, crown_starlight)
  3. npc_blacksmith.glb         (Male   — Forgemaster Leather Brown + Crimson, Auburn hair, bandana_rogue + hammer_A)
  4. npc_quest_receptionist.glb (Female — Sky Blue + Cream uniform, Honey Blonde hair, spellbook_open)
  5. npc_potion_merchant.glb    (Female — Mint Green + Cream + Pink accents, Sakura Pink hair, hat_cat_ears)
  6. npc_forest_guide.glb       (Female — Forest Leaf Green + Warm Leather, Chestnut hair)

Each NPC preserves:
  - 91–135 active bones, 3 continuous organic skinned meshes (Body, Face, Hair), 58 Facial Shape Keys
  - Natural peach anime skin on Face_00_SKIN & Body_00_SKIN (untouched by cloth/hair recolor!)
  - 4 calibrated sockets (RightHandSocket, LeftHandSocket, HeadAccessorySocket, BackAccessorySocket)
  - 3–4 lively NPC animations baked cleanly to NLA strips (Idle, Talk, Wave, + Work for Blacksmith)
Also renders a 1280x720 visual showcase for mandatory inspection!
"""
import bpy
import math
import numpy as np
import os
import sys
from mathutils import Euler, Vector

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_DIR, "Starlight Tales")
NPC_DIR = os.path.join(ST_DIR, "assets", "models", "npcs")
ACC_DIR = os.path.join(ST_DIR, "assets", "models", "characters", "accessories")
WEAPONS_DIR = os.path.join(ST_DIR, "assets", "models", "weapons")
SHOWCASE_PNG = r"C:\Users\ADMIN\.gemini\antigravity\brain\f1836dfd-7f3d-4570-bc1d-fee5e704b983\starlight_tales_human_chibi_npcs_showcase.png"

sys.path.insert(0, os.path.join(ST_DIR, "tools"))
from chibify_vroid_to_glb import (
    import_vrm,
    apply_continuous_chibi_warp,
    apply_job_cloth_tint,
    add_socket_on_bone,
    attach_weapon_to_socket,
    build_nla_action,
    apply_world_pose,
)

os.makedirs(NPC_DIR, exist_ok=True)


def recolor_hair_rich(tint_rgb, lift=0.22, strength=0.82):
    """Recolors VRoid Hair material texture cleanly (preserving dark/light strand shading, NEVER touching skin!)."""
    done = set()
    t = np.array(tint_rgb[:3], dtype=np.float32)
    for mat in bpy.data.materials:
        ln = mat.name.lower()
        if "hair" not in ln or "skin" in ln or not mat.node_tree:
            continue
        for n in mat.node_tree.nodes:
            if n.type == 'TEX_IMAGE' and n.image and n.image.name not in done:
                done.add(n.image.name)
                img = n.image
                if img.size[0] == 0:
                    continue
                px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
                rgb = px[:, :3]
                lum = 0.299 * rgb[:, 0] + 0.587 * rgb[:, 1] + 0.114 * rgb[:, 2]
                # Lift dark hair softly so silver/blonde/pink/chestnut show vibrant anime shading
                lifted_lum = np.clip(lum * 0.85 + lift, 0.08, 1.0)[:, None]
                new_rgb = rgb * (1.0 - strength) + (lifted_lum * t) * strength
                px[:, :3] = np.clip(new_rgb, 0.0, 1.0)
                img.pixels.foreach_set(px.ravel())
                img.update()
                img.pack()


def recolor_iris(tint_rgb, strength=0.70):
    """Subtle anime iris tint without touching white sclera or skin."""
    done = set()
    t = np.array(tint_rgb[:3], dtype=np.float32)
    for mat in bpy.data.materials:
        ln = mat.name.lower()
        if "iris" not in ln or not mat.node_tree:
            continue
        for n in mat.node_tree.nodes:
            if n.type == 'TEX_IMAGE' and n.image and n.image.name not in done:
                done.add(n.image.name)
                img = n.image
                if img.size[0] == 0:
                    continue
                px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
                rgb = px[:, :3]
                lum = 0.299 * rgb[:, 0] + 0.587 * rgb[:, 1] + 0.114 * rgb[:, 2]
                # Keep crisp white specular highlights (>0.85) untouched
                mask = (lum < 0.82).astype(np.float32)[:, None]
                tinted = rgb * (1.0 - strength) + (np.maximum(lum[:, None], 0.18) * t * 1.15) * strength
                px[:, :3] = np.clip(rgb * (1.0 - mask) + tinted * mask, 0.0, 1.0)
                img.pixels.foreach_set(px.ravel())
                img.update()
                img.pack()


def build_npc_sockets_and_animations(arm, npc_role):
    if arm.animation_data:
        arm.animation_data.action = None
        for t in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(t)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act, do_unlink=True)

    # Identical 4 calibrated sockets as main player characters
    r_sock = add_socket_on_bone(arm, "RightHandSocket", "J_Bip_R_Hand", (-0.044, -0.012, -0.016))
    l_sock = add_socket_on_bone(arm, "LeftHandSocket",  "J_Bip_L_Hand", (0.044,  -0.012, -0.016))
    h_sock = add_socket_on_bone(arm, "HeadAccessorySocket", "J_Bip_C_Head", (0.0, 0.01, 0.37))
    b_sock = add_socket_on_bone(arm, "BackAccessorySocket", "J_Bip_C_UpperChest", (0.0, 0.13, 0.02))
    for sock, bname in [(h_sock, "J_Bip_C_Head"), (b_sock, "J_Bip_C_UpperChest")]:
        if sock:
            bn = arm.data.bones.get(bname)
            if bn:
                sock.rotation_euler = bn.matrix_local.to_3x3().inverted().to_euler()

    # Role-tailored relaxed Idle pose (arms natural down, friendly posture!)
    if npc_role == "blacksmith":
        idle_a = [
            ("J_Bip_R_UpperArm", (0, -52, -16)), ("J_Bip_R_LowerArm", (0, -10, -48)),
            ("J_Bip_L_UpperArm", (0, 62, 10)),   ("J_Bip_L_LowerArm", (0, 0, 26)),
            ("J_Bip_C_Head", (2, 0, 3)),
            ("J_Bip_R_UpperLeg", (0, 4, 0)),     ("J_Bip_L_UpperLeg", (0, -4, 0)),
        ]
        gr_idle, gl_idle = 0.95, 0.55
    elif npc_role == "receptionist":
        idle_a = [
            ("J_Bip_R_UpperArm", (0, -64, -10)), ("J_Bip_R_LowerArm", (0, 0, -24)),
            ("J_Bip_L_UpperArm", (0, 50, 22)),   ("J_Bip_L_LowerArm", (0, 12, 54)),
            ("J_Bip_C_Head", (-2, 0, -4)),
            ("J_Bip_R_UpperLeg", (0, 2, 0)),     ("J_Bip_L_UpperLeg", (0, -2, 0)),
        ]
        gr_idle, gl_idle = 0.45, 0.85
    else:
        idle_a = [
            ("J_Bip_R_UpperArm", (0, -64, -10)), ("J_Bip_R_LowerArm", (0, 0, -22)),
            ("J_Bip_L_UpperArm", (0, 64, 10)),   ("J_Bip_L_LowerArm", (0, 0, 22)),
            ("J_Bip_C_Head", (-1, 0, 3)),
            ("J_Bip_R_UpperLeg", (0, 3, 0)),     ("J_Bip_L_UpperLeg", (0, -3, 0)),
        ]
        gr_idle, gl_idle = 0.50, 0.50

    idle_b = idle_a + [("J_Bip_C_Chest", (3, 0, 0)), ("J_Bip_C_Head", (2, 0, -2))]
    build_nla_action(arm, "Idle", [
        (1,  idle_a, (0, 0, 0.0),   gr_idle, gl_idle),
        (20, idle_b, (0, 0, 0.015), gr_idle, gl_idle),
        (40, idle_a, (0, 0, 0.0),   gr_idle, gl_idle),
    ])

    # Talk (warm gesturing & gentle head nod)
    talk_1 = [
        ("J_Bip_C_Chest", (4, 0, -4)), ("J_Bip_C_Head", (-4, 0, 6)),
        ("J_Bip_R_UpperArm", (0, -48, -28)), ("J_Bip_R_LowerArm", (0, -14, -54)),
        ("J_Bip_L_UpperArm", (0, 56, 18)),   ("J_Bip_L_LowerArm", (0, 8, 38)),
    ]
    talk_2 = [
        ("J_Bip_C_Chest", (2, 0, 5)), ("J_Bip_C_Head", (4, 0, -6)),
        ("J_Bip_R_UpperArm", (0, -56, -16)), ("J_Bip_R_LowerArm", (0, -8, -32)),
        ("J_Bip_L_UpperArm", (0, 44, 30)),   ("J_Bip_L_LowerArm", (0, 14, 58)),
    ]
    build_nla_action(arm, "Talk", [
        (1,  idle_a, (0, 0, 0.0),   gr_idle, gl_idle),
        (12, talk_1, (0, 0, 0.012), 0.35 if npc_role != "blacksmith" else 0.95, 0.35 if npc_role != "receptionist" else 0.85),
        (24, talk_2, (0, 0, 0.008), 0.35 if npc_role != "blacksmith" else 0.95, 0.35 if npc_role != "receptionist" else 0.85),
        (36, idle_a, (0, 0, 0.0),   gr_idle, gl_idle),
    ])

    # Wave (friendly welcoming wave with right hand — left hand if blacksmith holding hammer!)
    if npc_role == "blacksmith":
        wave_a = [
            ("J_Bip_C_Head", (-3, 0, 5)),
            ("J_Bip_R_UpperArm", (0, -52, -16)), ("J_Bip_R_LowerArm", (0, -10, -48)),
            ("J_Bip_L_UpperArm", (0, -42, 16)),  ("J_Bip_L_LowerArm", (0, -28, 32)),
        ]
        wave_b = [
            ("J_Bip_C_Head", (-3, 0, -4)),
            ("J_Bip_R_UpperArm", (0, -52, -16)), ("J_Bip_R_LowerArm", (0, -10, -48)),
            ("J_Bip_L_UpperArm", (0, -48, 12)),  ("J_Bip_L_LowerArm", (0, -44, 18)),
        ]
        gr_w, gl_w = 0.95, 0.15
    else:
        wave_a = [
            ("J_Bip_C_Head", (-3, 0, -5)),
            ("J_Bip_R_UpperArm", (0, 42, -16)),  ("J_Bip_R_LowerArm", (0, 28, -32)),
            ("J_Bip_L_UpperArm", (0, 62, 12)),   ("J_Bip_L_LowerArm", (0, 0, 26)),
        ]
        wave_b = [
            ("J_Bip_C_Head", (-3, 0, 5)),
            ("J_Bip_R_UpperArm", (0, 48, -12)),  ("J_Bip_R_LowerArm", (0, 44, -18)),
            ("J_Bip_L_UpperArm", (0, 62, 12)),   ("J_Bip_L_LowerArm", (0, 0, 26)),
        ]
        gr_w, gl_w = 0.15, gl_idle

    build_nla_action(arm, "Wave", [
        (1,  idle_a, (0, 0, 0.0),   gr_idle, gl_idle),
        (10, wave_a, (0, 0, 0.015), gr_w, gl_w),
        (18, wave_b, (0, 0, 0.020), gr_w, gl_w),
        (26, wave_a, (0, 0, 0.015), gr_w, gl_w),
        (36, idle_a, (0, 0, 0.0),   gr_idle, gl_idle),
    ])

    # Work animation for Blacksmith (hammer forging strike loop!)
    if npc_role == "blacksmith":
        work_up = [
            ("J_Bip_C_Chest", (-12, 0, -14)), ("J_Bip_C_Head", (8, 0, 8)),
            ("J_Bip_R_UpperArm", (0, 35, -30)), ("J_Bip_R_LowerArm", (0, 0, -52)),
            ("J_Bip_L_UpperArm", (0, 55, 22)),  ("J_Bip_L_LowerArm", (0, 0, 44)),
        ]
        work_hit = [
            ("J_Bip_C_Chest", (16, 0, 14)), ("J_Bip_C_Head", (12, 0, -4)),
            ("J_Bip_R_UpperArm", (0, -35, -58)), ("J_Bip_R_LowerArm", (0, 0, -24)),
            ("J_Bip_L_UpperArm", (0, 55, 22)),   ("J_Bip_L_LowerArm", (0, 0, 44)),
        ]
        build_nla_action(arm, "Work", [
            (1,  idle_a,   (0, 0, 0.0),    0.95, 0.55),
            (10, work_up,  (0, 0, 0.025),  0.95, 0.55),
            (16, work_hit, (0, 0, -0.025), 0.95, 0.55),
            (28, idle_a,   (0, 0, 0.0),    0.95, 0.55),
        ])

    # Leave resting pose in friendly Idle!
    apply_world_pose(arm, idle_a, (0, 0, 0.0), gr_idle, gl_idle)
    return r_sock, l_sock, h_sock, b_sock


NPC_SPECS = [
    {
        "out": "npc_guild_master.glb",
        "vrm": "AvatarSample_C.vrm",
        "role": "guild_master",
        "tint_top": (0.18, 0.34, 0.72),     # Royal Navy + Gold trim
        "tint_bot": (0.14, 0.18, 0.32),     # Deep Navy boots/pants
        "hair":     (0.86, 0.90, 0.98),     # Silver Platinum hair
        "hair_lift": 0.45,
        "iris":     (0.95, 0.76, 0.25),     # Golden eyes
        "acc":      ("back", os.path.join(ACC_DIR, "cape_royal.glb"), (0, 0, 0), (0, 0, 0), 0.92),
    },
    {
        "out": "npc_governor.glb",
        "vrm": "AvatarSample_C.vrm",
        "role": "governor",
        "tint_top": (0.96, 0.92, 0.80),     # Ivory White & Gold formal coat
        "tint_bot": (0.20, 0.30, 0.52),     # Official Slate Navy trousers
        "hair":     (0.32, 0.22, 0.15),     # Neat Dark Brown hair
        "hair_lift": 0.16,
        "iris":     (0.28, 0.58, 0.90),     # Sky Blue eyes
        "acc":      ("head", os.path.join(ACC_DIR, "crown_starlight.glb"), (0, 0, 0), (0, 0, 0), 0.78),
    },
    {
        "out": "npc_blacksmith.glb",
        "vrm": "AvatarSample_C.vrm",
        "role": "blacksmith",
        "tint_top": (0.74, 0.28, 0.18),     # Forgemaster Crimson/Leather apron
        "tint_bot": (0.28, 0.22, 0.19),     # Charcoal/Brown work pants
        "hair":     (0.55, 0.16, 0.12),     # Deep Auburn/Red hair
        "hair_lift": 0.20,
        "iris":     (0.95, 0.45, 0.15),     # Ember Orange eyes
        "acc":      ("head", os.path.join(ACC_DIR, "bandana_rogue.glb"), (0, 0, -0.14), (0, 0, 0), 0.92),
        "prop":     ("right", os.path.join(WEAPONS_DIR, "hammer_A.gltf"), (90, 0, 90), 0.55),
    },
    {
        "out": "npc_quest_receptionist.glb",
        "vrm": "AvatarSample_A.vrm",
        "role": "receptionist",
        "tint_top": (0.42, 0.76, 0.98),     # Pastel Sky Blue + Cream uniform
        "tint_bot": (0.26, 0.42, 0.72),     # Navy pleated skirt/shoes
        "hair":     (0.96, 0.80, 0.42),     # Honey Blonde hair
        "hair_lift": 0.32,
        "iris":     (0.30, 0.68, 0.98),     # Sapphire eyes
        "prop":     ("left", os.path.join(WEAPONS_DIR, "spellbook_open.gltf"), (25, 180, 90), 0.48),
    },
    {
        "out": "npc_potion_merchant.glb",
        "vrm": "AvatarSample_A.vrm",
        "role": "merchant",
        "tint_top": (0.46, 0.90, 0.72),     # Cheerful Mint Green + Cream
        "tint_bot": (0.94, 0.56, 0.74),     # Pastel Sakura Pink skirt/boots
        "hair":     (0.98, 0.68, 0.80),     # Sakura Pink hair
        "hair_lift": 0.38,
        "iris":     (0.32, 0.85, 0.56),     # Mint Emerald eyes
        "acc":      ("head", os.path.join(ACC_DIR, "hat_cat_ears.glb"), (0, 0, -0.02), (0, 0, 0), 0.88),
    },
    {
        "out": "npc_forest_guide.glb",
        "vrm": "AvatarSample_A.vrm",
        "role": "forest_guide",
        "tint_top": (0.44, 0.82, 0.36),     # Leaf Green adventurer tunic
        "tint_bot": (0.62, 0.42, 0.24),     # Warm Leather brown boots/skirt
        "hair":     (0.68, 0.44, 0.24),     # Warm Chestnut hair
        "hair_lift": 0.24,
        "iris":     (0.34, 0.82, 0.38),     # Emerald Forest eyes
    },
]


def attach_accessory_clean(path, socket_obj, offset=(0, 0, 0), rot_deg=(0, 0, 0), scale_f=1.0):
    if not socket_obj or not os.path.exists(path):
        return None
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new_objs = set(bpy.data.objects) - before
    roots = [o for o in new_objs if o.parent is None]
    holder = bpy.data.objects.new(f"Acc_{os.path.splitext(os.path.basename(path))[0]}", None)
    bpy.context.scene.collection.objects.link(holder)
    for r in roots:
        r.parent = holder
    holder.parent = socket_obj
    holder.location = offset
    holder.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    holder.scale = (scale_f, scale_f, scale_f)
    return holder


def build_all_6_npcs():
    for spec in NPC_SPECS:
        vrm_path = os.path.join(IDE_DIR, spec["vrm"])
        print(f"\n=== Building {spec['out']} from {spec['vrm']} ===")
        arm = import_vrm(vrm_path)
        apply_continuous_chibi_warp(arm)
        apply_job_cloth_tint(spec["tint_top"], spec["tint_bot"], tint_hair=None)
        recolor_hair_rich(spec["hair"], lift=spec.get("hair_lift", 0.25), strength=0.84)
        if spec.get("iris"):
            recolor_iris(spec["iris"], strength=0.68)

        r_sock, l_sock, h_sock, b_sock = build_npc_sockets_and_animations(arm, spec["role"])
        sock_map = {"right": r_sock, "left": l_sock, "head": h_sock, "back": b_sock}

        if spec.get("acc"):
            sk, apath, aoff, arot, asc = spec["acc"]
            attach_accessory_clean(apath, sock_map[sk], aoff, arot, asc)
        if spec.get("prop"):
            sk, ppath, prot, psc = spec["prop"]
            attach_weapon_to_socket(os.path.basename(ppath), sock_map[sk], prot, psc, base_dir=os.path.dirname(ppath))

        out_path = os.path.join(NPC_DIR, spec["out"])
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format='GLB',
            export_yup=True,
            export_animations=True,
            export_nla_strips=True,
            export_morph=True,
            export_materials='EXPORT',
        )
        print(f"EXPORTED: {spec['out']} | Bones:{len(arm.data.bones)} | Anims:{len(bpy.data.actions)}")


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

    world = bpy.data.worlds.new("ChibiNpcWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.58, 0.80, 0.96, 1.0)
    bg.inputs["Strength"].default_value = 0.95

    bpy.ops.mesh.primitive_plane_add(size=40.0, location=(0, 0, 0))
    gmat = bpy.data.materials.new("MeadowFloor")
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.52, 0.78, 0.50, 1.0)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.88
    bpy.context.active_object.data.materials.append(gmat)

    bpy.ops.object.light_add(type='SUN', location=(4, -6, 12))
    sun = bpy.context.active_object
    sun.data.energy = 2.4
    sun.rotation_euler = (math.radians(42), 0, math.radians(20))

    placements = [
        ("npc_guild_master.glb",       -2.75, 0.15,  10.0),
        ("npc_governor.glb",           -1.65, 0.05,   6.0),
        ("npc_blacksmith.glb",         -0.55, 0.00,   2.0),
        ("npc_quest_receptionist.glb",  0.55, 0.00,  -2.0),
        ("npc_potion_merchant.glb",     1.65, 0.05,  -6.0),
        ("npc_forest_guide.glb",        2.75, 0.15, -10.0),
    ]
    for fn, xpos, ypos, rot_deg in placements:
        full = os.path.join(NPC_DIR, fn)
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

        # Pedestal
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.40, depth=0.04, location=(xpos, ypos, 0.02))
        ped = bpy.context.active_object
        pmat = bpy.data.materials.new(f"Ped_{fn}")
        pmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.94, 0.89, 0.78, 1.0)
        pmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6
        ped.data.materials.append(pmat)

    bpy.ops.object.camera_add(location=(0.0, -7.2, 1.25))
    cam = bpy.context.active_object
    scene.camera = cam
    cam.data.lens = 42.0
    cam.rotation_euler = (Vector((0.0, 0.0, 0.80)) - cam.location).to_track_quat('-Z', 'Y').to_euler()

    scene.render.filepath = SHOWCASE_PNG
    bpy.ops.render.render(write_still=True)
    print("RENDERED SHOWCASE:", SHOWCASE_PNG)


if __name__ == "__main__":
    build_all_6_npcs()
    render_showcase()
    print("ALL 6 HUMAN CHIBI NPCs BUILT & RENDERED SUCCESSFULLY!")
