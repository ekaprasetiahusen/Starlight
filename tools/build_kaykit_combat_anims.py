import bpy
import math
import os
from mathutils import Euler

BASE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
OUT_CHAR = os.path.join(BASE_DIR, "Starlight Tales", "assets", "models", "characters")
OUT_NPCS = os.path.join(BASE_DIR, "Starlight Tales", "assets", "models", "npcs")
OUT_MOBS = os.path.join(BASE_DIR, "Starlight Tales", "assets", "models", "monsters")

os.makedirs(OUT_CHAR, exist_ok=True)
os.makedirs(OUT_NPCS, exist_ok=True)
os.makedirs(OUT_MOBS, exist_ok=True)


def clear_all_actions(arm):
    if arm.animation_data:
        arm.animation_data.action = None
        for t in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(t)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act, do_unlink=True)


def reset_pose(arm):
    for pb in arm.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_mode = 'XYZ'
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)


def keyframe_pose(arm, frame, bone_rot_deg, bone_loc=None):
    """Apply Euler XYZ rotations in degrees and optional locations to named pose bones and insert keyframes."""
    reset_pose(arm)
    for bname, degs in bone_rot_deg.items():
        pb = arm.pose.bones.get(bname)
        if pb:
            pb.rotation_mode = 'XYZ'
            pb.rotation_euler = Euler((math.radians(degs[0]), math.radians(degs[1]), math.radians(degs[2])), 'XYZ')
    if bone_loc:
        for bname, loc in bone_loc.items():
            pb = arm.pose.bones.get(bname)
            if pb:
                pb.location = loc
    for pb in arm.pose.bones:
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)
        pb.keyframe_insert(data_path="location", frame=frame)


def build_action(arm, name, keyframes):
    """keyframes: list of (frame, rot_dict, loc_dict_or_None)"""
    if not arm.animation_data:
        arm.animation_data_create()
    act = bpy.data.actions.new(name=name)
    arm.animation_data.action = act
    for item in keyframes:
        frame = item[0]
        rots = item[1]
        locs = item[2] if len(item) > 2 else None
        keyframe_pose(arm, frame, rots, locs)
    # Push action to its own NLA track so glTF exporter reliably exports every clip
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    start_f = int(keyframes[0][0])
    strip = track.strips.new(name=name, start=start_f, action=act)
    strip.name = name
    arm.animation_data.action = None
    return act


def build_kaykit_combat_mount():
    src = os.path.join(BASE_DIR, "KayKit_Adventurers_2.0_FREE", "Animations", "gltf", "Rig_Medium", "Rig_Medium_General.glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    bpy.context.scene.render.fps = 30

    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    clear_all_actions(arm)

    # 1. Attack_Melee (fast horizontal sword/dagger slash)
    build_action(arm, "Attack_Melee", [
        (1,  {"spine": (0, 0, 0), "upperarm.r": (0, 0, 0), "upperarm.l": (0, 0, 0)}, None),
        (6,  {"spine": (5, -25, 0), "chest": (5, -20, 0), "upperarm.r": (-75, -30, -35), "lowerarm.r": (-35, 0, 0), "upperarm.l": (-25, 20, 15)}, None),
        (12, {"spine": (12, 35, 0), "chest": (10, 28, 0), "upperarm.r": (-85, 55, 20), "lowerarm.r": (-15, 0, 0), "upperarm.l": (20, -20, -15)}, None),
        (20, {"spine": (0, 0, 0), "upperarm.r": (0, 0, 0), "upperarm.l": (0, 0, 0)}, None),
    ])

    # 2. Attack_Heavy (overhead two-handed greatsword/axe slam)
    build_action(arm, "Attack_Heavy", [
        (1,  {}, None),
        (9,  {"spine": (-15, 0, 0), "chest": (-15, 0, 0), "upperarm.r": (-145, 0, -15), "lowerarm.r": (-30, 0, 0), "upperarm.l": (-145, 0, 15), "lowerarm.l": (-30, 0, 0)}, {"hips": (0, 0.08, 0)}),
        (16, {"spine": (30, 10, 0), "chest": (25, 10, 0), "upperarm.r": (-30, 15, 10), "lowerarm.r": (-15, 0, 0), "upperarm.l": (-30, -15, -10), "lowerarm.l": (-15, 0, 0)}, {"hips": (0, -0.10, 0)}),
        (26, {}, None),
    ])

    # 3. Attack_Bow (draw & release bow)
    build_action(arm, "Attack_Bow", [
        (1,  {}, None),
        (6,  {"spine": (0, -35, 0), "chest": (0, -25, 0), "head": (0, 50, 0), "upperarm.l": (-85, 20, 0), "lowerarm.l": (-10, 0, 0), "upperarm.r": (-80, -35, -20), "lowerarm.r": (-85, 0, 0)}, None),
        (14, {"spine": (0, -40, 0), "chest": (0, -28, 0), "head": (0, 55, 0), "upperarm.l": (-85, 20, 0), "upperarm.r": (-85, -55, -25), "lowerarm.r": (-105, 0, 0)}, None),
        (17, {"spine": (0, -30, 0), "chest": (0, -20, 0), "head": (0, 45, 0), "upperarm.l": (-80, 20, 0), "upperarm.r": (-70, -65, -35), "lowerarm.r": (-45, 0, 0)}, None),
        (22, {}, None),
    ])

    # 4. Attack_Cast (raise staff / channel starlight magic -> forward release)
    build_action(arm, "Attack_Cast", [
        (1,  {}, None),
        (8,  {"spine": (-10, 0, 0), "chest": (-10, 0, 0), "head": (-12, 0, 0), "upperarm.r": (-130, 0, -25), "lowerarm.r": (-25, 0, 0), "upperarm.l": (-120, 0, 25), "lowerarm.l": (-25, 0, 0)}, {"hips": (0, 0.06, 0)}),
        (15, {"spine": (15, 0, 0), "chest": (12, 0, 0), "upperarm.r": (-85, 10, 0), "lowerarm.r": (-10, 0, 0), "upperarm.l": (-80, -10, 0), "lowerarm.l": (-10, 0, 0)}, None),
        (24, {}, None),
    ])

    # 5. Dash (fast forward evade lean)
    build_action(arm, "Dash", [
        (1,  {}, None),
        (4,  {"spine": (32, 0, 0), "chest": (20, 0, 0), "head": (-25, 0, 0), "upperarm.r": (45, 0, -20), "upperarm.l": (45, 0, 20), "upperleg.l": (-40, 0, 0), "lowerleg.l": (55, 0, 0), "upperleg.r": (35, 0, 0), "lowerleg.r": (30, 0, 0)}, {"hips": (0, -0.15, 0)}),
        (10, {"spine": (28, 0, 0), "chest": (18, 0, 0), "head": (-22, 0, 0), "upperarm.r": (40, 0, -18), "upperarm.l": (40, 0, 18), "upperleg.l": (30, 0, 0), "lowerleg.l": (25, 0, 0), "upperleg.r": (-35, 0, 0), "lowerleg.r": (50, 0, 0)}, {"hips": (0, -0.12, 0)}),
        (14, {}, None),
    ])

    # 6. Sit_Mount (loopable mounted riding pose on Pet Stage 2 / Stage 3)
    sit_base = {
        "spine": (8, 0, 0), "chest": (4, 0, 0), "head": (-6, 0, 0),
        "upperleg.l": (-78, 0, 18), "lowerleg.l": (72, 0, 0), "foot.l": (12, 0, 0),
        "upperleg.r": (-78, 0, -18), "lowerleg.r": (72, 0, 0), "foot.r": (12, 0, 0),
        "upperarm.l": (-45, 0, 12), "lowerarm.l": (-35, 0, 0),
        "upperarm.r": (-45, 0, -12), "lowerarm.r": (-35, 0, 0),
    }
    sit_bob = dict(sit_base)
    sit_bob["spine"] = (12, 0, 0)
    sit_bob["upperarm.l"] = (-52, 0, 12)
    sit_bob["upperarm.r"] = (-52, 0, -12)
    build_action(arm, "Sit_Mount", [
        (1,  sit_base, {"hips": (0, -0.22, 0)}),
        (15, sit_bob,  {"hips": (0, -0.16, 0)}),
        (30, sit_base, {"hips": (0, -0.22, 0)}),
    ])

    # 7. Cheer_LevelUp (happy celebratory hop)
    build_action(arm, "Cheer_LevelUp", [
        (1,  {}, None),
        (6,  {"spine": (10, 0, 0), "upperleg.l": (-25, 0, 0), "lowerleg.l": (40, 0, 0), "upperleg.r": (-25, 0, 0), "lowerleg.r": (40, 0, 0)}, {"hips": (0, -0.12, 0)}),
        (14, {"spine": (-8, 0, 0), "head": (-10, 0, 0), "upperarm.r": (-155, 0, -25), "upperarm.l": (-155, 0, 25)}, {"hips": (0, 0.25, 0)}),
        (22, {"spine": (5, 0, 0), "upperarm.r": (-120, 0, -20), "upperarm.l": (-120, 0, 20)}, {"hips": (0, -0.04, 0)}),
        (28, {}, None),
    ])

    out_path = os.path.join(OUT_CHAR, "Rig_Medium_CombatMount.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format='GLB',
        export_yup=True,
        export_animations=True,
        export_animation_mode='NLA_TRACKS',
        export_nla_strips=True,
    )
    print(f"EXPORTED: {out_path}")


def find_file(root_dir, filename):
    for r, _, fns in os.walk(root_dir):
        if filename in fns:
            return os.path.join(r, filename)
    return None


def upgrade_humanoid_kit(src_path, out_path, is_monster=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src_path)
    bpy.context.scene.render.fps = 30
    arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
    if not arm:
        print(f"SKIP (no armature): {src_path}")
        return
    clear_all_actions(arm)

    # Discover thigh/calf bone names dynamically if present
    bnames = set(b.name for b in arm.data.bones)
    tl = "thigh_l" if "thigh_l" in bnames else ("upperleg_l" if "upperleg_l" in bnames else None)
    tr = "thigh_r" if "thigh_r" in bnames else ("upperleg_r" if "upperleg_r" in bnames else None)
    cl = "calf_l" if "calf_l" in bnames else ("lowerleg_l" if "lowerleg_l" in bnames else None)
    cr = "calf_r" if "calf_r" in bnames else ("lowerleg_r" if "lowerleg_r" in bnames else None)

    # Idle (gentle breathing & head sway)
    build_action(arm, "Idle", [
        (1,  {"spine_01": (0, 0, 0), "spine_02": (0, 0, 0), "Head": (0, 0, 0)}, None),
        (20, {"spine_01": (3, 0, 0), "spine_02": (2, 0, 0), "Head": (-3, 4, 0), "upperarm_l": (0, 0, 4), "upperarm_r": (0, 0, -4)}, None),
        (40, {"spine_01": (0, 0, 0), "spine_02": (0, 0, 0), "Head": (0, 0, 0)}, None),
    ])

    if not is_monster:
        # NPC Wave_Greet
        build_action(arm, "Wave_Greet", [
            (1,  {}, None),
            (8,  {"spine_02": (0, 0, -5), "Head": (-5, 5, 0), "upperarm_r": (-120, 0, -35), "lowerarm_r": (-35, 0, 0)}, None),
            (14, {"spine_02": (0, 0, -5), "Head": (-5, -5, 0), "upperarm_r": (-125, 0, -15), "lowerarm_r": (-55, 0, 0)}, None),
            (20, {"spine_02": (0, 0, -5), "Head": (-5, 5, 0), "upperarm_r": (-120, 0, -35), "lowerarm_r": (-35, 0, 0)}, None),
            (28, {}, None),
        ])
    else:
        # Monster Walk
        w1 = {"spine_01": (6, 4, 0), "upperarm_l": (22, 0, 0), "upperarm_r": (-22, 0, 0)}
        w2 = {"spine_01": (6, -4, 0), "upperarm_l": (-22, 0, 0), "upperarm_r": (22, 0, 0)}
        if tl and tr:
            w1[tl] = (-28, 0, 0); w1[tr] = (24, 0, 0)
            w2[tl] = (24, 0, 0);  w2[tr] = (-28, 0, 0)
        if cl and cr:
            w1[cl] = (22, 0, 0); w2[cr] = (22, 0, 0)
        build_action(arm, "Walk", [
            (1,  w1, None),
            (12, w2, None),
            (24, w1, None),
        ])
        # Monster Attack
        build_action(arm, "Attack", [
            (1,  {}, None),
            (7,  {"spine_01": (-12, -18, 0), "upperarm_r": (-110, 0, -25), "lowerarm_r": (-30, 0, 0)}, None),
            (14, {"spine_01": (22, 24, 0), "upperarm_r": (-30, 20, 15), "lowerarm_r": (-10, 0, 0)}, None),
            (22, {}, None),
        ])
        # Monster Death
        build_action(arm, "Death", [
            (1,  {}, None),
            (10, {"pelvis": (-35, 0, 0), "spine_01": (-15, 0, 0), "upperarm_l": (-40, 0, 30), "upperarm_r": (-40, 0, -30)}, {"pelvis": (0, -0.25, 0)}),
            (20, {"pelvis": (-88, 0, 0), "spine_01": (-10, 0, 0), "upperarm_l": (-15, 0, 55), "upperarm_r": (-15, 0, -55)}, {"pelvis": (0, -0.75, 0)}),
        ])

    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format='GLB',
        export_yup=True,
        export_animations=True,
        export_animation_mode='NLA_TRACKS',
        export_nla_strips=True,
    )
    print(f"EXPORTED: {out_path}")


if __name__ == "__main__":
    build_kaykit_combat_mount()

    races_root = os.path.join(BASE_DIR, "Characters - Fantasy Races Kit[Standard]")
    for fn in ["Elf_Female.glb", "Elf_Male.glb", "Orc_Female.glb", "Orc_Male.glb"]:
        p = find_file(races_root, fn)
        if p:
            upgrade_humanoid_kit(p, os.path.join(OUT_NPCS, fn), is_monster=False)

    bestiary_root = os.path.join(BASE_DIR, "Bestiary - Dungeon Monsters Kit[Standard]")
    for fn, out_fn in [("Imp.glb", "imp.glb"), ("Puglin.glb", "puglin.glb")]:
        p = find_file(bestiary_root, fn)
        if p:
            upgrade_humanoid_kit(p, os.path.join(OUT_MOBS, out_fn), is_monster=True)
