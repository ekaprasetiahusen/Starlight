r"""
build_sdd_v3_mobs_pets_items.py — Starlight Tales SDD v3.0 Monsters, Pet #4 (Starlight Puglin), & Upgrade/Gem Items:
1) Adds 4 combat NLA animations (Idle, Walk, Attack, Death) to monsters/imp.glb & monsters/puglin.glb (55 bones).
2) Builds 3 evolution stages of Pet #4 (Starlight Puglin) in assets/models/pets/:
   pet_puglin_t1.glb, pet_puglin_t2.glb (+crown/saddle + MountSeatSocket), pet_puglin_t3.glb (+wings/aura + MountSeatSocket).
3) Builds 10 3D upgrade/gem/key items in assets/models/items/:
   starlight_stone, starlight_core, protection_scroll, dungeon_key, monster_essence,
   gem_ruby, gem_sapphire, gem_emerald, gem_topaz, gem_diamond.
"""
import bpy
import math
import os
import sys
from mathutils import Euler, Quaternion, Vector

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_DIR, "Starlight Tales")
MOB_DIR = os.path.join(ST_DIR, "assets", "models", "monsters")
PET_DIR = os.path.join(ST_DIR, "assets", "models", "pets")
ITEM_DIR = os.path.join(ST_DIR, "assets", "models", "items")
sys.path.insert(0, os.path.join(ST_DIR, "tools"))

from build_sdd_v3_characters import rotate_bone_world, reset_pose, scale_character_to_height, make_mat


def build_4_mob_animations(arm):
    if arm.animation_data:
        arm.animation_data.action = None
        for t in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(t)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act, do_unlink=True)

    def apply_p(plist, root_loc=None):
        reset_pose(arm)
        for bn, degs in plist:
            pb = arm.pose.bones.get(bn)
            if pb:
                rotate_bone_world(arm, pb, degs)
        if root_loc:
            hp = arm.pose.bones.get("pelvis")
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

    idle_a = [("upperarm_r", (0, -45, -10)), ("lowerarm_r", (0, 0, -24)), ("upperarm_l", (0, 45, 10)), ("lowerarm_l", (0, 0, 24))]
    idle_b = [("spine_02", (6, 0, 0)), ("Head", (-5, 0, 0)), ("upperarm_r", (0, -40, -14)), ("upperarm_l", (0, 40, 14))]
    make_clip("Idle", [(1, idle_a, (0, 0, 0)), (16, idle_b, (0, 0, 0.025)), (32, idle_a, (0, 0, 0))])

    walk_a = [
        ("spine_02", (10, 0, 6)),
        ("thigh_l", (-28, 0, 0)), ("calf_l", (30, 0, 0)),
        ("thigh_r", (26, 0, 0)),  ("calf_r", (14, 0, 0)),
        ("upperarm_r", (0, -46, -26)), ("upperarm_l", (0, 46, -20)),
    ]
    walk_b = [
        ("spine_02", (10, 0, -6)),
        ("thigh_r", (-28, 0, 0)), ("calf_r", (30, 0, 0)),
        ("thigh_l", (26, 0, 0)),  ("calf_l", (14, 0, 0)),
        ("upperarm_l", (0, 46, 26)), ("upperarm_r", (0, -46, 20)),
    ]
    make_clip("Walk", [(1, walk_a, (0, 0, 0.03)), (10, walk_b, (0, 0, 0.03)), (20, walk_a, (0, 0, 0.03))])

    make_clip("Attack", [
        (1, idle_a, (0, 0, 0)),
        (6, [("spine_02", (-14, 0, 22)), ("upperarm_r", (0, -10, 40)), ("lowerarm_r", (0, 0, -35)), ("upperarm_l", (0, 40, 18))], (0, 0, 0.02)),
        (12, [("spine_02", (22, 0, -28)), ("upperarm_r", (0, -38, -76)), ("lowerarm_r", (0, 0, -18)), ("upperarm_l", (0, 45, -18))], (0, -0.05, 0)),
        (20, idle_a, (0, 0, 0)),
    ])

    make_clip("Death", [
        (1, idle_a, (0, 0, 0)),
        (8, [("pelvis", (-35, 0, 0)), ("spine_02", (-20, 0, 0)), ("upperarm_r", (0, -10, 20)), ("upperarm_l", (0, 10, -20))], (0, 0.12, -0.15)),
        (18, [("pelvis", (-86, 0, 0)), ("spine_02", (-10, 0, 0)), ("upperarm_r", (0, -5, 35)), ("upperarm_l", (0, 5, -35))], (0, 0.28, -0.38)),
    ])
    apply_p(idle_a, (0, 0, 0))


def animate_monsters():
    for fn, target_h in [("imp.glb", 1.25), ("puglin.glb", 1.05)]:
        path = os.path.join(MOB_DIR, fn)
        if not os.path.exists(path):
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30
        bpy.ops.import_scene.gltf(filepath=path)
        arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        if not arm:
            continue
        for o in bpy.data.objects:
            if o.type in ('MESH', 'ARMATURE'):
                o.select_set(True)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        scale_character_to_height(arm, target_h)
        build_4_mob_animations(arm)
        bpy.ops.export_scene.gltf(
            filepath=path, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_materials='EXPORT'
        )
        print(f"ANIMATED MONSTER: {fn} | Bones:{len(arm.data.bones)} | Anims:{len(bpy.data.actions)}")


def build_pet_puglin_evolutions():
    src = os.path.join(MOB_DIR, "puglin.glb")
    if not os.path.exists(src):
        return
    for stage, target_h, add_mount in [(1, 0.72, False), (2, 1.28, True), (3, 1.58, True)]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30
        bpy.ops.import_scene.gltf(filepath=src)
        arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        if not arm:
            continue
        for o in bpy.data.objects:
            if o.type in ('MESH', 'ARMATURE'):
                o.select_set(True)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        scale_character_to_height(arm, target_h)

        # Stage ornaments
        m_gold = make_mat(f"PugGold_T{stage}", (1.0, 0.82, 0.24, 1.0), 0.8, 0.22, (1.0, 0.82, 0.25, 1.0), 0.5)
        m_aura = make_mat(f"PugAura_T{stage}", (0.35, 0.90, 1.0, 1.0), 0.1, 0.18, (0.35, 0.92, 1.0, 1.0), 1.8)

        head_b = arm.data.bones.get("Head")
        spine_b = arm.data.bones.get("spine_02")
        if head_b and stage >= 2:
            # Snug golden crown sitting neatly on top of Puglin's head (in world space, then bone-parented cleanly!)
            bpy.ops.mesh.primitive_torus_add(major_radius=0.075 * (1.0 + (stage - 2) * 0.2), minor_radius=0.015, location=(0, head_b.head_local.y, head_b.tail_local.z + 0.04))
            crown = bpy.context.active_object
            crown.name = f"PuglinCrown_T{stage}"
            crown.data.materials.append(m_gold)
            crown.parent = arm
            crown.parent_type = 'BONE'
            crown.parent_bone = "Head"
            crown.matrix_parent_inverse = (arm.matrix_world @ head_b.matrix_local @ Euler((0,0,0)).to_matrix().to_4x4()).inverted()
            # Keep exact world position cleanly via bone-tail delta
            crown.matrix_parent_inverse.identity()
            inv_r = head_b.matrix_local.to_3x3().inverted()
            crown.location = inv_r @ (Vector((0, head_b.head_local.y, head_b.tail_local.z + 0.03)) - head_b.tail_local)
            crown.rotation_euler = inv_r.to_euler()

        if spine_b and add_mount:
            # Sleek thin contoured saddle pad resting neatly on Puglin's upper back + MountSeatSocket!
            inv_s = spine_b.matrix_local.to_3x3().inverted()
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0))
            sad = bpy.context.active_object
            sad.name = f"PuglinSaddle_T{stage}"
            sad.scale = (0.24, 0.22, 0.045)
            sad.data.materials.append(m_gold if stage == 3 else make_mat("PugSaddle_Red", (0.72, 0.18, 0.24, 1.0), 0.1, 0.5))
            sad.parent = arm
            sad.parent_type = 'BONE'
            sad.parent_bone = "spine_02"
            sad.matrix_parent_inverse.identity()
            sad.location = inv_s @ (Vector((0, spine_b.head_local.y + 0.14, spine_b.tail_local.z + 0.02)) - spine_b.tail_local)
            sad.rotation_euler = inv_s.to_euler()

            seat = bpy.data.objects.new("MountSeatSocket", None)
            seat.empty_display_type = 'PLAIN_AXES'
            seat.empty_display_size = 0.15
            bpy.context.scene.collection.objects.link(seat)
            seat.parent = arm
            seat.parent_type = 'BONE'
            seat.parent_bone = "spine_02"
            seat.location = inv_s @ (Vector((0, spine_b.head_local.y + 0.15, spine_b.tail_local.z + 0.08)) - spine_b.tail_local)
            seat.rotation_euler = inv_s.to_euler()

        if spine_b and stage == 3:
            inv_s = spine_b.matrix_local.to_3x3().inverted()
            for sign in (-1, 1):
                bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.085, depth=0.46, location=(0, 0, 0))
                w = bpy.context.active_object
                w.name = f"PuglinWing_{sign}"
                w.scale = (1.0, 0.22, 1.0)
                w.data.materials.append(m_aura)
                w.parent = arm
                w.parent_type = 'BONE'
                w.parent_bone = "spine_02"
                w.matrix_parent_inverse.identity()
                w.location = inv_s @ (Vector((sign * 0.28, spine_b.head_local.y + 0.18, spine_b.tail_local.z + 0.04)) - spine_b.tail_local)
                w.rotation_euler = (inv_s @ Euler((0, math.radians(sign * 72), 0)).to_matrix()).to_euler()

        build_4_mob_animations(arm)
        out_p = os.path.join(PET_DIR, f"pet_puglin_t{stage}.glb")
        bpy.ops.export_scene.gltf(
            filepath=out_p, export_format='GLB', export_yup=True,
            export_animations=True, export_nla_strips=True, export_materials='EXPORT'
        )
        print(f"BUILT PET #4: pet_puglin_t{stage}.glb | Mount:{add_mount}")


def build_10_upgrade_and_gem_items():
    # 1. starlight_stone.glb
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = make_mat("StarStone", (0.35, 0.78, 1.0, 1.0), 0.2, 0.15, (0.30, 0.76, 1.0, 1.0), 1.6)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.18, location=(0, 0, 0.20))
    o = bpy.context.active_object; o.scale = (0.85, 0.85, 1.35); o.data.materials.append(m)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEM_DIR, "starlight_stone.glb"), export_format='GLB', export_yup=True)

    # 2. starlight_core.glb
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m1 = make_mat("StarCore_Orb", (0.72, 0.32, 1.0, 1.0), 0.15, 0.12, (0.78, 0.36, 1.0, 1.0), 2.4)
    m2 = make_mat("StarCore_Ring", (1.0, 0.82, 0.24, 1.0), 0.85, 0.20, (1.0, 0.82, 0.24, 1.0), 1.0)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.16, location=(0, 0, 0.24))
    bpy.context.active_object.data.materials.append(m1)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.25, minor_radius=0.022, location=(0, 0, 0.24), rotation=(math.radians(55), 0, 0))
    bpy.context.active_object.data.materials.append(m2)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.25, minor_radius=0.022, location=(0, 0, 0.24), rotation=(math.radians(-55), math.radians(45), 0))
    bpy.context.active_object.data.materials.append(m2)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEM_DIR, "starlight_core.glb"), export_format='GLB', export_yup=True)

    # 3. protection_scroll.glb
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mp = make_mat("ProtScroll_Paper", (0.98, 0.94, 0.82, 1.0), 0.0, 0.6)
    mr = make_mat("ProtScroll_Seal", (0.24, 0.72, 1.0, 1.0), 0.2, 0.25, (0.28, 0.78, 1.0, 1.0), 1.4)
    mg = make_mat("ProtScroll_Gold", (0.98, 0.80, 0.24, 1.0), 0.8, 0.25)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.075, depth=0.42, location=(0, 0, 0.12), rotation=(0, math.radians(90), 0))
    bpy.context.active_object.data.materials.append(mp)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.08, minor_radius=0.018, location=(0, 0, 0.12), rotation=(0, math.radians(90), 0))
    bpy.context.active_object.data.materials.append(mr)
    for sx in (-0.22, 0.22):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.045, location=(sx, 0, 0.12))
        bpy.context.active_object.data.materials.append(mg)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEM_DIR, "protection_scroll.glb"), export_format='GLB', export_yup=True)

    # 4. dungeon_key.glb
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mg = make_mat("DungKey_Gold", (1.0, 0.80, 0.22, 1.0), 0.88, 0.20)
    mb = make_mat("DungKey_Gem", (0.25, 0.65, 1.0, 1.0), 0.1, 0.15, (0.25, 0.70, 1.0, 1.0), 1.6)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.10, minor_radius=0.022, location=(0, 0, 0.34), rotation=(math.radians(90), 0, 0))
    bpy.context.active_object.data.materials.append(mg)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.055, location=(0, 0, 0.34))
    bpy.context.active_object.data.materials.append(mb)
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.022, depth=0.30, location=(0, 0, 0.14))
    bpy.context.active_object.data.materials.append(mg)
    for tz in (0.04, 0.10):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.06, 0, tz))
        t = bpy.context.active_object; t.scale = (0.08, 0.022, 0.028); t.data.materials.append(mg)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEM_DIR, "dungeon_key.glb"), export_format='GLB', export_yup=True)

    # 5. monster_essence.glb
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = make_mat("MobEssence", (0.68, 0.26, 0.96, 1.0), 0.0, 0.15, (0.72, 0.30, 1.0, 1.0), 2.0)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=0.14, location=(0, 0, 0.22))
    bpy.context.active_object.data.materials.append(me)
    bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.11, depth=0.22, location=(0, 0, 0.38))
    bpy.context.active_object.data.materials.append(me)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEM_DIR, "monster_essence.glb"), export_format='GLB', export_yup=True)

    # 6-10. 5 Socket Gems (Ruby, Sapphire, Emerald, Topaz, Diamond)
    gems = [
        ("gem_ruby.glb",     (0.95, 0.14, 0.24, 1.0)),
        ("gem_sapphire.glb", (0.16, 0.56, 1.00, 1.0)),
        ("gem_emerald.glb",  (0.16, 0.86, 0.44, 1.0)),
        ("gem_topaz.glb",    (1.00, 0.74, 0.14, 1.0)),
        ("gem_diamond.glb",  (0.84, 0.96, 1.00, 1.0)),
    ]
    for fn, col in gems:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        mgem = make_mat(fn[:-4], col, 0.12, 0.08, col, 1.6)
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.14, depth=0.16, location=(0, 0, 0.24))
        bpy.context.active_object.data.materials.append(mgem)
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.14, depth=0.18, location=(0, 0, 0.07), rotation=(math.radians(180), 0, 0))
        bpy.context.active_object.data.materials.append(mgem)
        bpy.ops.export_scene.gltf(filepath=os.path.join(ITEM_DIR, fn), export_format='GLB', export_yup=True)

    print("BUILT 10 UPGRADE/GEM/KEY ITEMS!")


if __name__ == "__main__":
    animate_monsters()
    build_pet_puglin_evolutions()
    build_10_upgrade_and_gem_items()
    print("ALL SDD V3 MOBS, PET #4, & ITEMS COMPLETE!")
