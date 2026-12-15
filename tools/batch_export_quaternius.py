import bpy
import os

BASE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
OUT_ROOT = os.path.join(BASE_DIR, "Starlight Tales", "assets", "models")

OUT_MOBS = os.path.join(OUT_ROOT, "monsters")
OUT_WEAPONS = os.path.join(OUT_ROOT, "weapons")
OUT_ITEMS = os.path.join(OUT_ROOT, "items")
OUT_NATURE = os.path.join(OUT_ROOT, "env_nature")
OUT_ACC = os.path.join(OUT_ROOT, "characters", "accessories")

for d in (OUT_MOBS, OUT_WEAPONS, OUT_ITEMS, OUT_NATURE, OUT_ACC):
    os.makedirs(d, exist_ok=True)


def push_all_actions_to_nla(arm):
    if not arm.animation_data:
        arm.animation_data_create()
    for t in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(t)
    arm.animation_data.action = None
    for act in list(bpy.data.actions):
        track = arm.animation_data.nla_tracks.new()
        track.name = act.name
        start_f = int(act.frame_range[0]) if act.frame_range[1] > act.frame_range[0] else 1
        strip = track.strips.new(name=act.name, start=start_f, action=act)
        strip.name = act.name


def clean_and_upgrade_materials(color_map=None):
    """Rebuild every material to a SINGLE clean Principled BSDF -> Material Output so glTF 2.0 never exports white from duplicate legacy Material Output nodes!"""
    color_map = color_map or {}
    for mat in bpy.data.materials:
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links

        # Preserve real color from existing Principled BSDF, Diffuse BSDF, or diffuse_color
        base_col = tuple(mat.diffuse_color)
        rough = 0.55
        metal = 0.0
        for n in nodes:
            if n.type == 'BSDF_PRINCIPLED':
                base_col = tuple(n.inputs['Base Color'].default_value)
                rough = n.inputs['Roughness'].default_value
                metal = n.inputs['Metallic'].default_value
                break
            elif n.type == 'BSDF_DIFFUSE':
                base_col = tuple(n.inputs['Color'].default_value)

        # Clear duplicate legacy Material Output / Frame / Diffuse BSDF nodes!
        nodes.clear()
        out_n = nodes.new('ShaderNodeOutputMaterial')
        out_n.is_active_output = True
        bsdf = nodes.new('ShaderNodeBsdfPrincipled')
        links.new(bsdf.outputs['BSDF'], out_n.inputs['Surface'])
        bsdf.inputs['Base Color'].default_value = base_col
        bsdf.inputs['Roughness'].default_value = rough
        bsdf.inputs['Metallic'].default_value = metal

        # Apply curated color override if name matches
        lname = mat.name.lower()
        for key, spec in color_map.items():
            if key in lname:
                bsdf.inputs['Base Color'].default_value = spec['color']
                bsdf.inputs['Roughness'].default_value = spec.get('roughness', 0.45)
                bsdf.inputs['Metallic'].default_value = spec.get('metallic', 0.0)
                if 'emission' in spec and 'Emission Color' in bsdf.inputs:
                    bsdf.inputs['Emission Color'].default_value = spec['emission']
                    bsdf.inputs['Emission Strength'].default_value = spec.get('emission_strength', 1.2)
                break


def export_blend_to_glb(src_blend, out_glb, with_anims=False, color_map=None):
    if not os.path.exists(src_blend):
        print(f"MISSING: {src_blend}")
        return
    bpy.ops.wm.open_mainfile(filepath=src_blend)
    clean_and_upgrade_materials(color_map)
    arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
    if with_anims and arm:
        push_all_actions_to_nla(arm)
    bpy.ops.export_scene.gltf(
        filepath=out_glb,
        export_format='GLB',
        export_yup=True,
        export_animations=with_anims,
        export_animation_mode='NLA_TRACKS' if (with_anims and arm) else 'ACTIONS',
        export_nla_strips=with_anims and bool(arm),
        export_materials='EXPORT',
    )
    print(f"EXPORTED: {os.path.basename(out_glb)}")


if __name__ == "__main__":
    # 1. All 10 Animated Quaternius Monsters
    m1 = os.path.join(BASE_DIR, "Animated Monster Pack by @Quaternius", "Blend")
    for src_fn, out_fn in [("Slime.blend", "slime.glb"), ("Bat.blend", "bat.glb"), ("Skeleton.blend", "skeleton.glb"), ("Dragon.blend", "dragon.glb")]:
        export_blend_to_glb(os.path.join(m1, src_fn), os.path.join(OUT_MOBS, out_fn), with_anims=True)

    m2 = os.path.join(BASE_DIR, "Easy Animated Enemy Pack - Jan 2019", "Blends")
    for src_fn, out_fn in [("Frog.blend", "frog.glb"), ("Rat.blend", "rat.glb"), ("Snake.blend", "snake.glb"), ("Snake_Angry.blend", "snake_boss.glb"), ("Spider.blend", "spider.glb"), ("Wasp.blend", "wasp.glb")]:
        export_blend_to_glb(os.path.join(m2, src_fn), os.path.join(OUT_MOBS, out_fn), with_anims=True)

    # 2. Epic/Golden Weapons from Quaternius Medieval Weapons Pack (Tier 3/4 complements KayKit)
    w_dir = os.path.join(BASE_DIR, "Medieval Weapons Pack by @Quaternius", "Blends")
    for src_fn, out_fn in [
        ("Sword_Golden.blend", "sword_golden.glb"),
        ("Shield_Celtic_Golden.blend", "shield_celtic_golden.glb"),
        ("Claymore.blend", "claymore.glb"),
        ("Axe_Double.blend", "axe_double.glb"),
        ("Hammer_Double.blend", "hammer_double.glb"),
        ("Bow_Golden.blend", "bow_golden.glb"),
        ("Bow_Evil.blend", "bow_evil.glb"),
        ("Scythe.blend", "scythe.glb"),
    ]:
        export_blend_to_glb(os.path.join(w_dir, src_fn), os.path.join(OUT_WEAPONS, out_fn))

    # 3. UPGRADED 2017 RPG Asset Pack (Fix legacy non-BSDF grey materials -> vibrant Principled BSDF!)
    rpg_dir = os.path.join(BASE_DIR, "RPG Asset Pack - May 2017", "Blends")
    rpg_palette = {
        "wood":  {"color": (0.42, 0.24, 0.12, 1.0), "roughness": 0.65},
        "gem":   {"color": (0.30, 0.82, 1.00, 1.0), "roughness": 0.15, "emission": (0.30, 0.82, 1.00, 1.0), "emission_strength": 1.6},
        "ice":   {"color": (0.50, 0.90, 1.00, 1.0), "roughness": 0.12, "emission": (0.40, 0.88, 1.00, 1.0), "emission_strength": 1.8},
        "gold":  {"color": (1.00, 0.80, 0.22, 1.0), "roughness": 0.25, "metallic": 0.85},
        "metal": {"color": (0.72, 0.78, 0.88, 1.0), "roughness": 0.30, "metallic": 0.80},
        "steel": {"color": (0.72, 0.78, 0.88, 1.0), "roughness": 0.30, "metallic": 0.80},
        "paper": {"color": (0.96, 0.90, 0.75, 1.0), "roughness": 0.75},
        "red":   {"color": (0.90, 0.24, 0.32, 1.0), "roughness": 0.35},
        "blue":  {"color": (0.25, 0.58, 0.95, 1.0), "roughness": 0.35},
    }
    export_blend_to_glb(os.path.join(rpg_dir, "WoodenStaff.blend"), os.path.join(OUT_WEAPONS, "wooden_staff.glb"), color_map=rpg_palette)
    export_blend_to_glb(os.path.join(rpg_dir, "Staff.blend"), os.path.join(OUT_WEAPONS, "staff_holy.glb"), color_map=rpg_palette)
    export_blend_to_glb(os.path.join(rpg_dir, "IceStaff.blend"), os.path.join(OUT_WEAPONS, "ice_staff.glb"), color_map=rpg_palette)
    export_blend_to_glb(os.path.join(rpg_dir, "Gems.blend"), os.path.join(OUT_ITEMS, "starlight_gems.glb"), color_map=rpg_palette)
    export_blend_to_glb(os.path.join(rpg_dir, "Scroll.blend"), os.path.join(OUT_ITEMS, "reset_scroll.glb"), color_map=rpg_palette)
    export_blend_to_glb(os.path.join(rpg_dir, "KnightHelmet.blend"), os.path.join(OUT_ACC, "knight_helmet.glb"), color_map=rpg_palette)

    # 4. Potions (Modular Dungeon Pack) & Pet Food (Nature Crops Pack)
    dun_dir = os.path.join(BASE_DIR, "Modular Dungeon Pack - Jan 2018", "Blends")
    for src_fn, out_fn in [("Potion.blend", "potion_s.glb"), ("Potion2.blend", "potion_m.glb"), ("Potion3.blend", "potion_l.glb")]:
        export_blend_to_glb(os.path.join(dun_dir, src_fn), os.path.join(OUT_ITEMS, out_fn))

    crop_dir = os.path.join(BASE_DIR, "Nature Crops Pack - Jan 2020", "Blends")
    for src_fn, out_fn in [
        ("Apple_1.blend", "food_apple.glb"),
        ("Carrot_1.blend", "food_carrot.glb"),
        ("BushBerries_1.blend", "food_berries.glb"),
        ("Pumpkin_1.blend", "food_pumpkin.glb"),
    ]:
        export_blend_to_glb(os.path.join(crop_dir, src_fn), os.path.join(OUT_ITEMS, out_fn))

    # Giant Mushrooms for ShroomForest
    for i in range(1, 5):
        fn = f"Mushroom_{i}.blend"
        if os.path.exists(os.path.join(crop_dir, fn)):
            export_blend_to_glb(os.path.join(crop_dir, fn), os.path.join(OUT_NATURE, f"mushroom_{i}.glb"))

    # 5. Curated Nature Models for StarlightForest, SunnyMeadow & ShroomForest
    nat_dir = os.path.join(BASE_DIR, "Ultimate Nature Pack - Jun 2019", "Blends")
    nature_picks = [
        "CommonTree_1.blend", "CommonTree_2.blend", "CommonTree_3.blend",
        "BirchTree_1.blend", "BirchTree_2.blend", "BirchTree_3.blend",
        "PineTree_1.blend", "PineTree_2.blend", "PineTree_3.blend",
        "Willow_1.blend", "Willow_2.blend",
        "Bush_1.blend", "Bush_2.blend", "BushBerries_1.blend",
        "Flowers.blend", "Grass.blend", "Grass_2.blend",
        "Rock_1.blend", "Rock_2.blend", "Rock_3.blend",
        "TreeStump.blend", "WoodLog_Moss.blend",
    ]
    for fn in nature_picks:
        export_blend_to_glb(os.path.join(nat_dir, fn), os.path.join(OUT_NATURE, fn.replace(".blend", ".glb").lower()))
