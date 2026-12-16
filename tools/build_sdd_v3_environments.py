r"""
build_sdd_v3_environments.py — Starlight Tales SDD v3.0 Environment & Props Exporter (Blender 5.3 CLI):
1) Fixes Blender 2017 materials (single clean Principled BSDF with vibrant pastel colors) & exports:
   - Modular Medieval 2017 -> Dummy, Target, TargetWithArrows, Bridge, Well, Banner -> env_town/
   - RPG Asset Pack 2017 / Modular Dungeon -> AnimatedChest, Book_Open, Candelabrum_tall -> env_ruins/
2) Exports 12+ Nature Crops Pack plants (Wheat, Corn, Rice, Tomato, Watermelon, Beet, Lettuce, Orange, Coconut, Bamboo) -> env_crops/
3) Exports 3 Expansion Biomes from Ultimate Nature Pack -> env_biomes/autumn/, env_biomes/snow/, env_biomes/desert/
4) Copies curated Ultimate Fantasy RTS Lv.2-3 + Farm/Mine/Storage/TowerHouse -> env_town/
   and KayKit Dungeon 1.1 interior props -> env_interior/.
"""
import bpy
import os
import shutil

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
ST_DIR = os.path.join(IDE_DIR, "Starlight Tales")
MOD_DIR = os.path.join(ST_DIR, "assets", "models")


def clean_bsdf_materials(color_map=None):
    """Rebuilds legacy/duplicate Material Output shaders into clean single Principled BSDF so glTF never exports gray/white."""
    for mat in bpy.data.materials:
        ln = mat.name.lower()
        base_col = None
        if color_map:
            for k, rgba in color_map.items():
                if k in ln:
                    base_col = rgba
                    break
        if base_col is None and mat.node_tree:
            # Try to preserve existing Principled BSDF or Diffuse color if non-gray
            for n in mat.node_tree.nodes:
                if n.type == 'BSDF_PRINCIPLED' and "Base Color" in n.inputs:
                    c = tuple(n.inputs["Base Color"].default_value)
                    if abs(c[0] - 0.8) > 0.02 or abs(c[1] - 0.8) > 0.02 or abs(c[2] - 0.8) > 0.02:
                        base_col = c
                        break
                elif n.type == 'BSDF_DIFFUSE' and "Color" in n.inputs:
                    c = tuple(n.inputs["Color"].default_value)
                    if abs(c[0] - 0.8) > 0.02 or abs(c[1] - 0.8) > 0.02 or abs(c[2] - 0.8) > 0.02:
                        base_col = c
                        break
        if base_col is None:
            # Smart keyword fallback for legacy 2017 gray materials
            if any(k in ln for k in ("wood", "bark", "trunk", "plank", "log", "brown")):
                base_col = (0.42, 0.26, 0.14, 1.0)
            elif any(k in ln for k in ("stone", "brick", "rock", "cobble", "grey", "gray")):
                base_col = (0.52, 0.54, 0.58, 1.0)
            elif any(k in ln for k in ("gold", "brass", "yellow", "straw", "hay", "wheat", "corn")):
                base_col = (0.92, 0.74, 0.24, 1.0)
            elif any(k in ln for k in ("red", "banner", "cloth", "apple", "tomato", "roof")):
                base_col = (0.82, 0.22, 0.24, 1.0)
            elif any(k in ln for k in ("blue", "water", "crystal")):
                base_col = (0.24, 0.56, 0.88, 1.0)
            elif any(k in ln for k in ("leaf", "leaves", "green", "grass", "bush", "cactus", "palm", "bamboo")):
                base_col = (0.28, 0.66, 0.26, 1.0)
            elif any(k in ln for k in ("snow", "white", "paper", "page", "candle")):
                base_col = (0.94, 0.96, 0.99, 1.0)
            elif any(k in ln for k in ("metal", "iron", "steel", "dark")):
                base_col = (0.28, 0.30, 0.36, 1.0)
            else:
                base_col = (0.68, 0.58, 0.44, 1.0)

        if not mat.node_tree:
            continue
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        # Keep TEX_IMAGE if any exists; otherwise rebuild clean single BSDF
        has_tex = any(n.type == 'TEX_IMAGE' and n.image for n in nodes)
        if not has_tex:
            nodes.clear()
            out_n = nodes.new("ShaderNodeOutputMaterial")
            bsdf = nodes.new("ShaderNodeBsdfPrincipled")
            bsdf.inputs["Base Color"].default_value = base_col
            bsdf.inputs["Roughness"].default_value = 0.65
            bsdf.inputs["Metallic"].default_value = 0.6 if ("gold" in ln or "metal" in ln or "iron" in ln) else 0.0
            links.new(bsdf.outputs["BSDF"], out_n.inputs["Surface"])


def export_blend_to_glb(src_blend, out_glb, color_map=None, keep_anim=False):
    if not os.path.exists(src_blend):
        print(f"SKIP missing blend: {src_blend}")
        return False
    os.makedirs(os.path.dirname(out_glb), exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.open_mainfile(filepath=src_blend)
    for o in list(bpy.data.objects):
        if o.type in ('CAMERA', 'LIGHT'):
            bpy.data.objects.remove(o, do_unlink=True)
    clean_bsdf_materials(color_map)
    bpy.ops.export_scene.gltf(
        filepath=out_glb, export_format='GLB', export_yup=True,
        export_animations=keep_anim, export_materials='EXPORT'
    )
    return True


def export_2017_fixed_props():
    mm_dir = os.path.join(IDE_DIR, "Modular Medieval Buildings - Jul 2017", "Blends")
    rpg_dir = os.path.join(IDE_DIR, "RPG Asset Pack - May 2017", "Blends")
    md_dir = os.path.join(IDE_DIR, "Modular Dungeon Pack - Jan 2018", "Blends")

    town_props = [
        ("Dummy.blend", "training_dummy.glb", {"straw": (0.86, 0.72, 0.36, 1.0), "wood": (0.45, 0.28, 0.14, 1.0)}),
        ("Target.blend", "archery_target.glb", {"red": (0.85, 0.20, 0.20, 1.0), "white": (0.95, 0.94, 0.90, 1.0)}),
        ("TargetWithArrows.blend", "archery_target_arrows.glb", {"red": (0.85, 0.20, 0.20, 1.0), "white": (0.95, 0.94, 0.90, 1.0)}),
        ("Bridge.blend", "town_bridge.glb", None),
        ("Well.blend", "town_well.glb", None),
        ("Banner.blend", "town_banner_2017.glb", {"banner": (0.20, 0.52, 0.88, 1.0)}),
    ]
    c = 0
    for src_fn, out_fn, cmap in town_props:
        if export_blend_to_glb(os.path.join(mm_dir, src_fn), os.path.join(MOD_DIR, "env_town", out_fn), cmap):
            c += 1

    ruins_props = [
        (os.path.join(rpg_dir, "AnimatedChest.blend"), "animated_chest.glb", {"wood": (0.48, 0.28, 0.12, 1.0), "gold": (0.98, 0.78, 0.22, 1.0)}, True),
        (os.path.join(md_dir, "Book_Open.blend"), "book_open.glb", None, False),
        (os.path.join(md_dir, "Candelabrum_tall.blend"), "candelabrum_tall.glb", None, False),
    ]
    for sp, out_fn, cmap, anim in ruins_props:
        if export_blend_to_glb(sp, os.path.join(MOD_DIR, "env_ruins", out_fn), cmap, anim):
            c += 1
    print(f"EXPORTED 2017 FIXED PROPS: {c}")


def export_crops():
    crop_dir = os.path.join(IDE_DIR, "Nature Crops Pack - Jan 2020", "Blends")
    out_dir = os.path.join(MOD_DIR, "env_crops")
    os.makedirs(out_dir, exist_ok=True)
    names = [
        "Wheat_1", "Wheat_3", "Corn_1", "Corn_3", "Rice_1", "Rice_3",
        "Tomato_1", "Tomato_3", "Watermelon_1", "Watermelon_3",
        "Beet_1", "Beet_3", "Lettuce_1", "Lettuce_3",
        "Orange_1", "Orange_3", "Coconut_1", "Coconut_3",
        "Bamboo_1", "Bamboo_3", "Apple_Crop", "Pumpkin_Crop"
    ]
    c = 0
    for nm in names:
        sp = os.path.join(crop_dir, nm + ".blend")
        if export_blend_to_glb(sp, os.path.join(out_dir, nm.lower() + ".glb")):
            c += 1
    print(f"EXPORTED STARLIGHT FARM CROPS: {c}")


def export_3_biomes():
    nat_dir = os.path.join(IDE_DIR, "Ultimate Nature Pack - Jun 2019", "Blends")
    biomes = {
        "autumn": [
            "CommonTree_Autumn_1", "CommonTree_Autumn_2", "BirchTree_Autumn_1", "BirchTree_Autumn_2",
            "PineTree_Autumn_1", "PineTree_Autumn_2", "Willow_Autumn_1", "Rock_Moss_1", "TreeStump_Moss"
        ],
        "snow": [
            "PineTree_Snow_1", "PineTree_Snow_2", "BirchTree_Snow_1", "BirchTree_Snow_2",
            "CommonTree_Snow_1", "Bush_Snow_1", "Rock_Snow_1", "Rock_Snow_2", "TreeStump_Snow", "WoodLog_Snow"
        ],
        "desert": [
            "PalmTree_1", "PalmTree_2", "PalmTree_3", "Cactus_1", "Cactus_2", "Cactus_3",
            "CactusFlower_1", "CactusFlowers_1", "Rock_1", "Rock_2"
        ],
    }
    total = 0
    for bname, items in biomes.items():
        odir = os.path.join(MOD_DIR, "env_biomes", bname)
        os.makedirs(odir, exist_ok=True)
        for nm in items:
            sp = os.path.join(nat_dir, nm + ".blend")
            if export_blend_to_glb(sp, os.path.join(odir, nm.lower() + ".glb")):
                total += 1
    print(f"EXPORTED 3 EXPANSION BIOMES (autumn/snow/desert): {total}")


def copy_rts_and_dungeon_curated():
    # 1. Ultimate Fantasy RTS Level 2-3 + SecondAge + Farm/Mine/Storage/TowerHouse -> env_town/
    rts_src = os.path.join(IDE_DIR, "Ultimate Fantasy RTS - Aug 2022", "glTF")
    town_dst = os.path.join(MOD_DIR, "env_town")
    rts_targets = [
        "TownCenter_FirstAge_Level3", "TownCenter_SecondAge_Level1", "TownCenter_SecondAge_Level3",
        "Barracks_FirstAge_Level3", "Barracks_SecondAge_Level1", "Barracks_SecondAge_Level2", "Barracks_SecondAge_Level3",
        "Archery_FirstAge_Level2", "Archery_FirstAge_Level3", "Archery_SecondAge_Level1",
        "Market_FirstAge_Level3", "Market_SecondAge_Level1", "Market_SecondAge_Level2",
        "Farm_FirstAge_Level1", "Farm_FirstAge_Level2", "Farm_SecondAge_Level1",
        "Mine_FirstAge_Level1", "Storage_FirstAge_Level1", "Storage_FirstAge_Level2",
        "TowerHouse_FirstAge_Level1", "TowerHouse_SecondAge_Level1",
        "Houses_SecondAge_1_Level1", "Houses_SecondAge_2_Level1",
    ]
    rts_count = 0
    for base in rts_targets:
        for ext in (".gltf", ".bin"):
            sp = os.path.join(rts_src, base + ext)
            if os.path.exists(sp):
                shutil.copy2(sp, os.path.join(town_dst, base + ext))
                if ext == ".gltf":
                    rts_count += 1
    # Copy any shared PNG textures in rts_src if not already in town_dst
    for f in os.listdir(rts_src):
        if f.lower().endswith(".png"):
            dst_f = os.path.join(town_dst, f)
            if not os.path.exists(dst_f):
                shutil.copy2(os.path.join(rts_src, f), dst_f)

    # 2. KayKit Dungeon 1.1 Interior Props -> env_interior/
    kd_root = os.path.join(IDE_DIR, "KayKit_Dungeon_Pack_1.1_FREE")
    int_dst = os.path.join(MOD_DIR, "env_interior")
    os.makedirs(int_dst, exist_ok=True)
    want_prefixes = (
        "bed_decorated", "bed_frame", "table_medium", "table_small", "chair", "stool",
        "shelves", "shelf_small_candles", "bottle_A_brown", "bottle_B_green", "bottle_C_blue",
        "candle_lit", "candles_lit", "keg", "keg_decorated", "key", "keyring", "plate",
        "banner_patternA_blue", "banner_patternA_red", "banner_patternA_yellow", "banner_patternA_green",
        "banner_patternB_blue", "banner_patternB_red", "banner_patternB_yellow",
    )
    int_count = 0
    for dirpath, _, filenames in os.walk(kd_root):
        for fn in filenames:
            low = fn.lower()
            if low.endswith(".png") and "dungeon" in low:
                shutil.copy2(os.path.join(dirpath, fn), os.path.join(int_dst, fn))
            elif low.endswith(".gltf"):
                base = fn[:-5]
                if base in want_prefixes:
                    shutil.copy2(os.path.join(dirpath, fn), os.path.join(int_dst, fn))
                    bin_p = os.path.join(dirpath, base + ".bin")
                    if os.path.exists(bin_p):
                        shutil.copy2(bin_p, os.path.join(int_dst, base + ".bin"))
                    int_count += 1
    print(f"COPIED CURATED RTS UPGRADES: {rts_count} | KAYKIT INTERIOR PROPS: {int_count}")


if __name__ == "__main__":
    export_2017_fixed_props()
    export_crops()
    export_3_biomes()
    copy_rts_and_dungeon_curated()
    print("ALL SDD V3 ENVIRONMENTS & PROPS COMPLETE!")
