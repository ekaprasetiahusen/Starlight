import bpy
import math
import os

BASE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
OUT_PETS = os.path.join(BASE_DIR, "Starlight Tales", "assets", "models", "pets")
OUT_ITEMS = os.path.join(BASE_DIR, "Starlight Tales", "assets", "models", "items")
OUT_CHAR = os.path.join(BASE_DIR, "Starlight Tales", "assets", "models", "characters")
OUT_ACC = os.path.join(OUT_CHAR, "accessories")

for d in (OUT_PETS, OUT_ITEMS, OUT_CHAR, OUT_ACC):
    os.makedirs(d, exist_ok=True)


def make_mat(name, rgba, roughness=0.45, metallic=0.0, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = emission
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def export_glb(path, with_anims=False):
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format='GLB',
        export_yup=True,
        export_animations=with_anims,
        export_animation_mode='NLA_TRACKS' if with_anims else 'ACTIONS',
        export_nla_strips=with_anims,
        export_materials='EXPORT',
    )
    print(f"EXPORTED: {path}")


def push_all_actions_to_nla(arm):
    if not arm.animation_data:
        arm.animation_data_create()
    for t in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(t)
    arm.animation_data.action = None
    for act in list(bpy.data.actions):
        if act.users == 0 and len(act.fcurves) == 0 if hasattr(act, 'fcurves') else False:
            continue
        track = arm.animation_data.nla_tracks.new()
        track.name = act.name
        start_f = int(act.frame_range[0]) if act.frame_range[1] > act.frame_range[0] else 1
        strip = track.strips.new(name=act.name, start=start_f, action=act)
        strip.name = act.name


def add_crown(parent_obj, loc_z, scale_val, mat_gold, mat_gem):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.22 * scale_val, depth=0.14 * scale_val, location=(0, 0, loc_z))
    crown = bpy.context.active_object
    crown.name = "Starlight_Crown"
    crown.data.materials.append(mat_gold)
    crown.parent = parent_obj

    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.09 * scale_val, location=(0, -0.20 * scale_val, loc_z + 0.04 * scale_val))
    gem = bpy.context.active_object
    gem.name = "Crown_Gem"
    gem.data.materials.append(mat_gem)
    gem.parent = parent_obj


def add_halo_ring(parent_obj, loc_z, radius_val, mat_glow):
    bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=8, major_radius=radius_val, minor_radius=0.035, location=(0, 0, loc_z))
    halo = bpy.context.active_object
    halo.name = "Starlight_Halo"
    halo.data.materials.append(mat_glow)
    halo.parent = parent_obj


def build_pet_evolution(src_blend, pet_prefix, stage_specs):
    """stage_specs: list of (stage_num, scale, body_tint_rgba, mount_seat_z_or_None, add_crown_z, add_halo_z)"""
    for stage_num, scale_val, tint_rgba, seat_z, crown_z, halo_z in stage_specs:
        bpy.ops.wm.open_mainfile(filepath=src_blend)
        # Ensure OBJECT mode (some .blend files like Bat.blend were saved in POSE mode)
        for obj in bpy.data.objects:
            if obj.mode != 'OBJECT':
                bpy.context.view_layer.objects.active = obj
                try:
                    bpy.ops.object.mode_set(mode='OBJECT')
                except Exception:
                    pass
        arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        roots = [o for o in bpy.data.objects if o.parent is None and o.type in ('ARMATURE', 'MESH')]
        for r in roots:
            r.scale = (r.scale[0] * scale_val, r.scale[1] * scale_val, r.scale[2] * scale_val)

        # Clean duplicate legacy Material Output nodes on ALL materials & tint primary body cleanly!
        for mat in bpy.data.materials:
            nodes = mat.node_tree.nodes if mat.node_tree else None
            base_col = tuple(mat.diffuse_color)
            if nodes:
                for n in nodes:
                    if n.type == 'BSDF_PRINCIPLED':
                        base_col = tuple(n.inputs['Base Color'].default_value)
                        break
            mat.use_nodes = True
            nodes = mat.node_tree.nodes
            links = mat.node_tree.links
            nodes.clear()
            out_n = nodes.new('ShaderNodeOutputMaterial')
            out_n.is_active_output = True
            bsdf = nodes.new('ShaderNodeBsdfPrincipled')
            links.new(bsdf.outputs['BSDF'], out_n.inputs['Surface'])
            is_primary = mat.name.lower() in ('body', 'main', 'belly', 'material', 'wings')
            final_col = tint_rgba if is_primary else base_col
            bsdf.inputs["Base Color"].default_value = final_col
            bsdf.inputs["Roughness"].default_value = 0.42
            if is_primary and stage_num == 3 and "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = tint_rgba
                bsdf.inputs["Emission Strength"].default_value = 0.22

        anchor_parent = arm if arm else (roots[0] if roots else None)

        # Add MountSeatSocket for Stage 2 & Stage 3 via bpy.data (mode-safe!)
        if seat_z is not None:
            seat = bpy.data.objects.new("MountSeatSocket", None)
            seat.empty_display_type = 'PLAIN_AXES'
            seat.location = (0.0, 0.0, seat_z)
            bpy.context.scene.collection.objects.link(seat)

        mat_gold = make_mat("Starlight_Gold", (0.98, 0.80, 0.22, 1.0), roughness=0.25, metallic=0.8)
        mat_gem = make_mat("Starlight_Gem", (0.35, 0.85, 1.0, 1.0), roughness=0.15, emission=(0.35, 0.85, 1.0, 1.0), emission_strength=1.5)
        mat_halo = make_mat("Starlight_Aura", (1.0, 0.90, 0.45, 1.0), roughness=0.2, emission=(1.0, 0.88, 0.40, 1.0), emission_strength=2.2)

        if crown_z is not None and anchor_parent:
            add_crown(anchor_parent, crown_z / scale_val, 1.0, mat_gold, mat_gem)
        if halo_z is not None and anchor_parent:
            add_halo_ring(anchor_parent, halo_z / scale_val, 0.55, mat_halo)

        if arm:
            push_all_actions_to_nla(arm)

        out_path = os.path.join(OUT_PETS, f"{pet_prefix}_t{stage_num}.glb")
        export_glb(out_path, with_anims=bool(arm))


def build_pet_egg():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=0.32, location=(0, 0, 0.42))
    egg = bpy.context.active_object
    egg.name = "PetEgg"
    egg.scale = (0.88, 0.88, 1.22)
    bpy.ops.object.transform_apply(scale=True)
    egg.data.materials.append(make_mat("Egg_Shell", (0.85, 0.72, 1.0, 1.0), roughness=0.25, emission=(0.65, 0.55, 1.0, 1.0), emission_strength=0.2))

    # Golden decorative band around egg
    bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=8, major_radius=0.285, minor_radius=0.03, location=(0, 0, 0.42))
    band = bpy.context.active_object
    band.name = "Egg_StarBand"
    band.data.materials.append(make_mat("Egg_Gold", (1.0, 0.82, 0.25, 1.0), roughness=0.25, metallic=0.85))

    # Pastel star gem on front
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.08, location=(0, -0.28, 0.44))
    gem = bpy.context.active_object
    gem.name = "Egg_Gem"
    gem.data.materials.append(make_mat("Egg_GemMat", (0.40, 0.90, 1.0, 1.0), roughness=0.1, emission=(0.40, 0.90, 1.0, 1.0), emission_strength=1.8))

    export_glb(os.path.join(OUT_ITEMS, "pet_egg.glb"))


def build_gold_coin():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.24, depth=0.06, location=(0, 0, 0.26), rotation=(math.radians(90), 0, 0))
    coin = bpy.context.active_object
    coin.name = "GoldCoin"
    coin.data.materials.append(make_mat("Coin_Gold", (1.0, 0.80, 0.16, 1.0), roughness=0.22, metallic=0.9, emission=(1.0, 0.78, 0.15, 1.0), emission_strength=0.15))

    bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=8, major_radius=0.22, minor_radius=0.032, location=(0, 0, 0.26), rotation=(math.radians(90), 0, 0))
    rim = bpy.context.active_object
    rim.name = "Coin_Rim"
    rim.data.materials.append(make_mat("Coin_RimGold", (0.95, 0.68, 0.10, 1.0), roughness=0.25, metallic=0.92))

    export_glb(os.path.join(OUT_ITEMS, "gold_coin.glb"))


def build_store_accessories():
    # 1. Starry Wizard Hat
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_hat = make_mat("WizardHat_Blue", (0.20, 0.34, 0.78, 1.0), roughness=0.55)
    mat_gold = make_mat("WizardHat_Gold", (1.0, 0.82, 0.25, 1.0), roughness=0.25, metallic=0.8)
    mat_star = make_mat("WizardHat_Star", (1.0, 0.92, 0.45, 1.0), roughness=0.2, emission=(1.0, 0.90, 0.40, 1.0), emission_strength=2.0)

    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.52, depth=0.05, location=(0, 0, 0.02))
    brim = bpy.context.active_object; brim.name = "Hat_Brim"; brim.data.materials.append(mat_hat)

    bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=0.30, radius2=0.03, depth=0.68, location=(0, 0.04, 0.36), rotation=(math.radians(-10), 0, 0))
    cone = bpy.context.active_object; cone.name = "Hat_Cone"; cone.data.materials.append(mat_hat)

    bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=8, major_radius=0.30, minor_radius=0.035, location=(0, 0, 0.08))
    band = bpy.context.active_object; band.name = "Hat_Band"; band.data.materials.append(mat_gold)

    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.075, location=(0, -0.05, 0.72))
    star = bpy.context.active_object; star.name = "Hat_Star"; star.data.materials.append(mat_star)

    export_glb(os.path.join(OUT_ACC, "hat_wizard_star.glb"))

    # 2. Cute Cat Ears Headband
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_band = make_mat("CatBand", (0.25, 0.22, 0.30, 1.0), roughness=0.5)
    mat_ear = make_mat("CatEar_Outer", (1.0, 0.95, 0.98, 1.0), roughness=0.45)
    mat_pink = make_mat("CatEar_Inner", (1.0, 0.58, 0.72, 1.0), roughness=0.4)

    bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=8, major_radius=0.28, minor_radius=0.028, location=(0, 0, 0.0), rotation=(math.radians(90), 0, 0))
    hb = bpy.context.active_object; hb.name = "Headband"; hb.data.materials.append(mat_band)

    for sign, side in ((-1, "L"), (1, "R")):
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.12, radius2=0.01, depth=0.24, location=(sign * 0.20, 0, 0.28), rotation=(0, math.radians(sign * 22), 0))
        ear = bpy.context.active_object; ear.name = f"CatEar_{side}"; ear.data.materials.append(mat_ear)
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.07, radius2=0.01, depth=0.16, location=(sign * 0.19, -0.04, 0.27), rotation=(0, math.radians(sign * 22), 0))
        inn = bpy.context.active_object; inn.name = f"CatEarInner_{side}"; inn.data.materials.append(mat_pink)

    export_glb(os.path.join(OUT_ACC, "hat_cat_ears.glb"))


def build_modular_hairs():
    """4 cute stylized low-poly hair attachments sharing Mat_Hair for dynamic tinting in CharacterCreation."""
    hair_configs = {
        "hair_spiky": [
            ("cap", (0, 0, 0.10), (0.34, 0.34, 0.24), (0, 0, 0), "SPHERE"),
            ("spike1", (0, -0.18, 0.32), (0.12, 0.12, 0.24), (math.radians(-30), 0, 0), "CONE"),
            ("spike2", (0.16, -0.10, 0.30), (0.11, 0.11, 0.22), (math.radians(-15), math.radians(32), 0), "CONE"),
            ("spike3", (-0.16, -0.10, 0.30), (0.11, 0.11, 0.22), (math.radians(-15), math.radians(-32), 0), "CONE"),
            ("spike4", (0, 0.16, 0.28), (0.13, 0.13, 0.24), (math.radians(35), 0, 0), "CONE"),
        ],
        "hair_bob": [
            ("cap", (0, 0, 0.10), (0.36, 0.36, 0.26), (0, 0, 0), "SPHERE"),
            ("sideL", (-0.28, 0.02, -0.04), (0.14, 0.24, 0.28), (0, 0, 0), "SPHERE"),
            ("sideR", (0.28, 0.02, -0.04), (0.14, 0.24, 0.28), (0, 0, 0), "SPHERE"),
            ("back", (0, 0.24, -0.02), (0.30, 0.16, 0.28), (0, 0, 0), "SPHERE"),
        ],
        "hair_ponytail": [
            ("cap", (0, 0, 0.10), (0.35, 0.35, 0.25), (0, 0, 0), "SPHERE"),
            ("tail_top", (0, 0.34, 0.14), (0.14, 0.16, 0.18), (math.radians(30), 0, 0), "SPHERE"),
            ("tail_end", (0, 0.44, -0.08), (0.12, 0.12, 0.30), (math.radians(165), 0, 0), "CONE"),
        ],
        "hair_long": [
            ("cap", (0, 0, 0.10), (0.36, 0.36, 0.26), (0, 0, 0), "SPHERE"),
            ("back_upper", (0, 0.25, -0.05), (0.34, 0.16, 0.34), (0, 0, 0), "SPHERE"),
            ("back_lower", (0, 0.28, -0.34), (0.30, 0.14, 0.32), (0, 0, 0), "SPHERE"),
            ("sideL", (-0.28, -0.02, -0.14), (0.12, 0.16, 0.32), (0, 0, 0), "SPHERE"),
            ("sideR", (0.28, -0.02, -0.14), (0.12, 0.16, 0.32), (0, 0, 0), "SPHERE"),
        ],
    }

    for hname, parts in hair_configs.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        mat_hair = make_mat("Mat_Hair", (0.35, 0.68, 0.92, 1.0), roughness=0.48)
        for pname, loc, scl, rot, shape in parts:
            if shape == "SPHERE":
                bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0, location=loc, rotation=rot)
            else:
                bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=1.0, radius2=0.05, depth=2.0, location=loc, rotation=rot)
            obj = bpy.context.active_object
            obj.name = f"{hname}_{pname}"
            obj.scale = scl
            bpy.ops.object.transform_apply(scale=True)
            obj.data.materials.append(mat_hair)
        export_glb(os.path.join(OUT_CHAR, f"{hname}.glb"))


if __name__ == "__main__":
    monster_dir = os.path.join(BASE_DIR, "Animated Monster Pack by @Quaternius", "Blend")

    # 1. Pudding Slime Pet (T1 Baby -> T2 Mountable Crowned Aqua -> T3 Awakened Starlight King Slime)
    build_pet_evolution(os.path.join(monster_dir, "Slime.blend"), "pet_slime", [
        (1, 0.55, (0.38, 0.80, 1.00, 1.0), None, None, None),
        (2, 1.35, (0.25, 0.88, 0.95, 1.0), 1.35, 1.48, None),
        (3, 1.75, (0.45, 0.92, 1.00, 1.0), 1.75, 1.92, 2.25),
    ])

    # 2. Moon Wing Pet (T1 Baby Pastel Bat -> T2 Mountable Winged Star -> T3 Radiant Astral Wing)
    build_pet_evolution(os.path.join(monster_dir, "Bat.blend"), "pet_bat", [
        (1, 0.55, (0.68, 0.52, 0.95, 1.0), None, None, None),
        (2, 1.30, (0.55, 0.65, 1.00, 1.0), 1.25, 1.55, None),
        (3, 1.65, (0.78, 0.60, 1.00, 1.0), 1.55, 1.95, 2.25),
    ])

    # 3. Luna Drake Pet (T1 Tiny Hatchling -> T2 Mountable Sky Drake -> T3 Majestic Starlight Dragon)
    build_pet_evolution(os.path.join(monster_dir, "Dragon.blend"), "pet_dragon", [
        (1, 0.38, (0.42, 0.78, 1.00, 1.0), None, None, None),
        (2, 1.05, (0.30, 0.68, 0.98, 1.0), 1.45, 2.05, None),
        (3, 1.45, (0.95, 0.78, 0.35, 1.0), 1.95, 2.80, 3.20),
    ])

    # 4. New 3D Items, Store Accessories & Modular Hairs
    build_pet_egg()
    build_gold_coin()
    build_store_accessories()
    build_modular_hairs()
