r"""
generate_equipment_catalog.py
Generates 21 progressive tiers (Lv. 1, 5, 10, 15, ..., 95, 100) of EquipmentData (.tres)
and EquipmentSetData (.tres) for Starlight Tales across all 8 slots:
  - weapon, offhand, head, body, pants, hands (x3 base jobs: fighter, rogue, mage)
  - accessory_1, accessory_2 (universal all-jobs)
Total: 420 EquipmentData .tres + 63 EquipmentSetData .tres.
Every referenced mesh_path is validated against real res://assets/models/ files!
"""
import os

PROJECT_ROOT = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales"
EQ_ROOT = os.path.join(PROJECT_ROOT, "data", "equipment")
SET_ROOT = os.path.join(PROJECT_ROOT, "data", "equipment_sets")

# 21 Tiers: Lv. 1, 5, 10, 15, ..., 95, 100
TIERS = [
    # (tier_idx, req_lv, theme_name, rarity, tint_fighter, tint_rogue, tint_mage)
    (1,   1,  "Novice Starlight",   "common",    "#8C9AAF", "#5E8C6A", "#5B7AC4"),
    (2,   5,  "Woodland Scout",     "common",    "#7A8C72", "#4B7F52", "#4C7CA8"),
    (3,  10,  "Sunny Meadow",       "uncommon",  "#6FA37A", "#469B78", "#5A8FD9"),
    (4,  15,  "Starlight Breeze",   "uncommon",  "#5D94B8", "#3F8E9B", "#6D7BE0"),
    (5,  20,  "Harbor Guard",       "uncommon",  "#4E7DA6", "#3E7A8C", "#5E6BD6"),
    (6,  25,  "Suncoast Oasis",     "rare",      "#C9974A", "#B8843B", "#3B9CB8"),
    (7,  30,  "Silver Vanguard",    "rare",      "#9BB0C9", "#4B6F94", "#6B6FD6"),
    (8,  35,  "Amber Grove",        "rare",      "#D4863B", "#B86E2E", "#8A6BD6"),
    (9,  40,  "Shroom Warden",      "rare",      "#5E9E76", "#3F8766", "#7F5CC4"),
    (10, 45,  "Twilight Stalker",   "rare",      "#5B6994", "#45527A", "#6A4CB8"),
    (11, 50,  "Emerald Champion",   "rare",      "#2FA86E", "#268C66", "#3B8EC4"),
    (12, 55,  "Crimson Guardian",   "rare",      "#C44A4A", "#9E3B52", "#8E44AD"),
    (13, 60,  "Ruins Sentinel",     "epic",      "#7C8BA6", "#58688C", "#5E72E4"),
    (14, 65,  "Frostpeak Knight",   "epic",      "#67B8E8", "#4D9FD6", "#56CCF2"),
    (15, 70,  "Glacier Sovereign",  "epic",      "#52A7E0", "#3D8AC7", "#76B8FF"),
    (16, 75,  "Valor Tempest",      "epic",      "#D99B38", "#C46B38", "#9B5DE5"),
    (17, 80,  "Astral Paragon",     "epic",      "#6E7BFF", "#5C6BC0", "#7B61FF"),
    (18, 85,  "Golden Seraph",      "legendary", "#F2C14E", "#E6A93B", "#7CD4FD"),
    (19, 90,  "Dragonheart",        "legendary", "#E0533C", "#B83B5E", "#9C4DF4"),
    (20, 95,  "Eclipse Overlord",   "legendary", "#5E5CE6", "#4B3F9E", "#64D2FF"),
    (21, 100, "Celestial Starlight","legendary", "#FFD95A", "#7CE7FF", "#E2B8FF"),
]

FIGHTER_WEAPONS = [
    "sword_A.gltf", "axe_A.gltf", "hammer_A.gltf", "sword_B.gltf", "spear_A.gltf",
    "axe_B.gltf", "sword_C.gltf", "hammer_B.gltf", "halberd.gltf", "axe_C.gltf",
    "sword_D.gltf", "hammer_C.gltf", "axe_2handed.gltf", "claymore.glb", "sword_E.gltf",
    "hammer_double.glb", "axe_double.glb", "sword_golden.glb", "scythe.glb",
    "weapon_dragon_greataxe.glb", "weapon_dragon_sword.glb",
]
FIGHTER_OFFHANDS = [
    "shield_round_color.gltf", "shield_round_color.gltf", "shield_round_color.gltf", "shield_round_color.gltf",
    "shield_square_color.gltf", "shield_square_color.gltf", "shield_square_color.gltf",
    "shield_A.gltf", "shield_A.gltf", "shield_A.gltf",
    "shield_B.gltf", "shield_B.gltf", "shield_B.gltf",
    "shield_badge_color.gltf", "shield_badge_color.gltf",
    "shield_C.gltf", "shield_C.gltf",
    "shield_celtic_golden.glb", "shield_celtic_golden.glb",
    "weapon_dragon_shield.glb", "weapon_dragon_shield.glb",
]
ROGUE_WEAPONS = [
    "dagger.gltf", "bow_withString.gltf", "dagger_A.gltf", "fistweapon_A.gltf", "bow_A_withString.gltf",
    "dagger_B.gltf", "fistweapon_B.gltf", "bow_B_withString.gltf", "crossbow_2handed.gltf", "dagger_A.gltf",
    "bow_A.gltf", "fistweapon_A_stacked.gltf", "dagger_B.gltf", "bow_B.gltf", "fistweapon_B_stacked.gltf",
    "bow_evil.glb", "crossbow_2handed.gltf", "bow_golden.glb", "weapon_dragon_dagger.glb",
    "weapon_dragon_bow.glb", "weapon_dragon_dagger.glb",
]
ROGUE_OFFHANDS = [
    "quiver.gltf", "quiver.gltf", "dagger.gltf", "quiver.gltf", "quiver.gltf",
    "dagger_A.gltf", "quiver.gltf", "quiver.gltf", "quiver.gltf", "dagger_A.gltf",
    "quiver.gltf", "dagger_B.gltf", "dagger_B.gltf", "quiver.gltf", "dagger_B.gltf",
    "quiver.gltf", "quiver.gltf", "quiver.gltf", "weapon_dragon_dagger.glb",
    "quiver.gltf", "weapon_dragon_dagger.glb",
]
MAGE_WEAPONS = [
    "wooden_staff.glb", "wand.gltf", "staff.gltf", "wand_A.gltf", "staff_A.gltf",
    "staff_B.gltf", "wooden_staff.glb", "wand_A.gltf", "staff_A.gltf", "staff_B.gltf",
    "ice_staff.glb", "staff_holy.glb", "ice_staff.glb", "staff_holy.glb", "ice_staff.glb",
    "staff_holy.glb", "weapon_dragon_staff.glb", "weapon_dragon_holy_staff.glb", "weapon_dragon_staff.glb",
    "weapon_dragon_holy_staff.glb", "weapon_dragon_holy_staff.glb",
]
MAGE_OFFHANDS = ["spellbook_open.gltf"] * 21

RARITY_MULT = {
    "common": 1.00,
    "uncommon": 1.12,
    "rare": 1.25,
    "epic": 1.42,
    "legendary": 1.65,
}


def hex_to_godot_color(hex_str: str) -> str:
    h = hex_str.lstrip("#")
    r = int(h[0:2], 16) / 255.0
    g = int(h[2:4], 16) / 255.0
    b = int(h[4:6], 16) / 255.0
    return f"Color({r:.4f}, {g:.4f}, {b:.4f}, 1)"


def head_mesh_for(job: str, req_lv: int) -> str:
    acc_dir = "res://assets/models/characters/accessories/"
    if job == "fighter":
        if req_lv >= 80:
            return acc_dir + "crown_starlight.glb"
        if req_lv >= 35:
            return acc_dir + "knight_helmet.glb"
        if req_lv >= 20:
            return acc_dir + "bandana_rogue.glb"
        return ""
    if job == "rogue":
        if req_lv >= 80:
            return acc_dir + "crown_starlight.glb"
        if req_lv >= 50:
            return acc_dir + "hat_cat_ears.glb"
        return acc_dir + "bandana_rogue.glb"
    # mage
    if req_lv >= 80:
        return acc_dir + "crown_starlight.glb"
    return acc_dir + "hat_wizard_star.glb"


def back_mesh_for(req_lv: int) -> str:
    acc_dir = "res://assets/models/characters/accessories/"
    if req_lv >= 85:
        return acc_dir + "wing_starlight.glb"
    if req_lv >= 60:
        return acc_dir + "wing_angel.glb"
    if req_lv >= 30:
        return acc_dir + "cape_royal.glb"
    return ""


def verify_res_path(res_path: str) -> None:
    if not res_path:
        return
    rel = res_path.replace("res://", "").replace("/", os.sep)
    full = os.path.join(PROJECT_ROOT, rel)
    if not os.path.exists(full):
        raise FileNotFoundError(f"Missing referenced mesh asset: {res_path} ({full})")


def dedupe_words(name: str) -> str:
    """'Novice Starlight Starlight Charm' -> 'Novice Starlight Charm', 'Robe Robe' -> 'Robe'."""
    out = []
    for w in name.split():
        if not out or out[-1].lower() != w.lower():
            out.append(w)
    return " ".join(out)


def write_equipment_tres(out_path: str, d: dict) -> None:
    verify_res_path(d.get("mesh_path", ""))
    d["display_name"] = dedupe_words(d["display_name"])
    jobs_lit = ", ".join(f'"{j}"' for j in d["allowed_base_jobs"])
    lines = [
        '[gd_resource type="Resource" script_class="EquipmentData" format=3]',
        '',
        '[ext_resource type="Script" path="res://scripts/resources/EquipmentData.gd" id="1_eq"]',
        '',
        '[resource]',
        'script = ExtResource("1_eq")',
        f'id = "{d["id"]}"',
        f'display_name = "{d["display_name"]}"',
        f'description = "{d["description"]}"',
        f'slot = "{d["slot"]}"',
        f'required_level = {d["required_level"]}',
        f'tier_index = {d["tier_index"]}',
        f'rarity = "{d["rarity"]}"',
        f'allowed_base_jobs = Array[String]([{jobs_lit}])',
        f'set_id = "{d.get("set_id", "")}"',
        f'price_gold = {d["price_gold"]}',
        f'sell_gold = {d["sell_gold"]}',
        f'can_enhance = {"true" if d.get("can_enhance", True) else "false"}',
        f'patk = {d.get("patk", 0)}',
        f'matk = {d.get("matk", 0)}',
        f'def = {d.get("def", 0)}',
        f'max_hp = {d.get("max_hp", 0)}',
        f'max_mp = {d.get("max_mp", 0)}',
        f'bonus_str = {d.get("bonus_str", 0)}',
        f'bonus_agi = {d.get("bonus_agi", 0)}',
        f'bonus_int = {d.get("bonus_int", 0)}',
        f'bonus_vit = {d.get("bonus_vit", 0)}',
        f'crit_rate = {d.get("crit_rate", 0.0):.2f}',
        f'attack_speed_pct = {d.get("attack_speed_pct", 0.0):.3f}',
        f'move_speed_pct = {d.get("move_speed_pct", 0.0):.3f}',
        f'mesh_path = "{d.get("mesh_path", "")}"',
        f'icon_path = "res://assets/ui/icons/gear/{d["id"]}.png"',
        f'armor_tint = {hex_to_godot_color(d.get("armor_tint", "#FFFFFF"))}',
        '',
    ]
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def fmt_dict(d: dict) -> str:
    items = []
    for k, v in d.items():
        if isinstance(v, float):
            items.append(f'"{k}": {v:.3f}')
        else:
            items.append(f'"{k}": {v}')
    return "{\n" + ",\n".join(items) + "\n}"


def write_set_tres(out_path: str, d: dict) -> None:
    lines = [
        '[gd_resource type="Resource" script_class="EquipmentSetData" format=3]',
        '',
        '[ext_resource type="Script" path="res://scripts/resources/EquipmentSetData.gd" id="1_set"]',
        '',
        '[resource]',
        'script = ExtResource("1_set")',
        f'id = "{d["id"]}"',
        f'display_name = "{d["display_name"]}"',
        f'required_level = {d["required_level"]}',
        f'tier_index = {d["tier_index"]}',
        f'base_job_id = "{d["base_job_id"]}"',
        f'rarity = "{d["rarity"]}"',
        f'bonus_2pc_desc = "{d["bonus_2pc_desc"]}"',
        f'bonus_2pc_stats = {fmt_dict(d["bonus_2pc_stats"])}',
        f'bonus_4pc_desc = "{d["bonus_4pc_desc"]}"',
        f'bonus_4pc_stats = {fmt_dict(d["bonus_4pc_stats"])}',
        '',
    ]
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def generate_all() -> None:
    eq_count = 0
    set_count = 0
    w_dir = "res://assets/models/weapons/"

    job_defs = {
        "fighter": {
            "armor_style": "Plate",
            "weapon_names": ["Blade", "Battleaxe", "Warhammer", "Broadsword", "Spear", "Cleaver", "Longsword", "Maul", "Halberd", "Greataxe", "Knightblade", "Crusher", "Executioner", "Claymore", "Greatsword", "Twinhammer", "Twinaxe", "Solarblade", "Reaper", "Dragon Greataxe", "Starlight Excalibur"],
            "offhand_label": "Shield",
            "head_label": "Helm",
            "body_label": "Armor",
            "pants_label": "Greaves",
            "hands_label": "Gauntlets",
            "weapons": FIGHTER_WEAPONS,
            "offhands": FIGHTER_OFFHANDS,
            "patk_w": 1.00, "matk_w": 0.00, "def_w": 1.25, "hp_w": 1.30, "mp_w": 0.45,
        },
        "rogue": {
            "armor_style": "Leather",
            "weapon_names": ["Dirk", "Shortbow", "Stiletto", "Knuckles", "Recurve Bow", "Shadow Dagger", "Claw Blade", "Hunter Bow", "Crossbow", "Viper Fang", "Wind Bow", "Twin Fist", "Nightblade", "Composite Bow", "Storm Claws", "Abyssal Bow", "Siege Crossbow", "Golden Longbow", "Dragon Fang", "Dragon Longbow", "Starlight Phantom Edge"],
            "offhand_label": "Quiver",
            "head_label": "Hood",
            "body_label": "Tunic",
            "pants_label": "Leggings",
            "hands_label": "Gloves",
            "weapons": ROGUE_WEAPONS,
            "offhands": ROGUE_OFFHANDS,
            "patk_w": 0.92, "matk_w": 0.00, "def_w": 0.92, "hp_w": 0.95, "mp_w": 0.70,
        },
        "mage": {
            "armor_style": "Robe",
            "weapon_names": ["Oak Staff", "Spark Wand", "Apprentice Rod", "Crystal Wand", "Arcane Staff", "Rune Staff", "Elder Staff", "Star Wand", "Sage Staff", "Astral Rod", "Frost Staff", "Holy Scepter", "Glacier Staff", "Seraph Scepter", "Blizzard Staff", "Divine Staff", "Dragon Staff", "Dragon Holy Staff", "Eclipse Staff", "Celestial Scepter", "Starlight Astral Staff"],
            "offhand_label": "Grimoire",
            "head_label": "Hat",
            "body_label": "Robe",
            "pants_label": "Trousers",
            "hands_label": "Cuffs",
            "weapons": MAGE_WEAPONS,
            "offhands": MAGE_OFFHANDS,
            "patk_w": 0.00, "matk_w": 1.08, "def_w": 0.78, "hp_w": 0.80, "mp_w": 1.45,
        },
    }

    for idx_zero, (t_idx, req_lv, theme, rarity, tint_f, tint_r, tint_m) in enumerate(TIERS):
        t_code = f"t{t_idx:02d}"
        rm = RARITY_MULT[rarity]
        # Smooth Lv 1..100 RPG progression curve
        base_power = (10.0 + req_lv * 2.8 + (req_lv ** 1.32) * 0.65) * rm
        base_def_total = (8.0 + req_lv * 2.1 + (req_lv ** 1.25) * 0.45) * rm
        base_hp_total = (45.0 + req_lv * 16.0 + (req_lv ** 1.35) * 3.0) * rm
        base_mp_total = (25.0 + req_lv * 7.5 + (req_lv ** 1.22) * 1.4) * rm
        base_stat = max(1, int(round((1.0 + req_lv * 0.34) * rm)))
        base_price = int(round((55.0 + req_lv * 48.0 + (req_lv ** 1.75) * 3.2) * rm))

        tints = {"fighter": tint_f, "rogue": tint_r, "mage": tint_m}

        for job_id, jcfg in job_defs.items():
            set_id = f"set_{t_code}_{job_id}"
            set_name = f"{theme} {jcfg['armor_style']} Set (Lv.{req_lv})"
            tint_hex = tints[job_id]

            # Armor Set Data (2-piece & 4-piece bonuses)
            if job_id == "fighter":
                b2_desc = f"+{int(round(base_def_total * 0.25))} DEF, +{int(round(base_hp_total * 0.35))} Max HP"
                b2_stats = {"def": int(round(base_def_total * 0.25)), "max_hp": int(round(base_hp_total * 0.35))}
                b4_desc = "+10% Max HP, +12% DEF, +8% P.ATK"
                b4_stats = {"max_hp_pct": 0.10, "def_pct": 0.12, "patk_pct": 0.08}
            elif job_id == "rogue":
                b2_desc = f"+{base_stat * 2} AGI, +{2.5 + t_idx * 0.35:.1f}% Crit Rate"
                b2_stats = {"agi": base_stat * 2, "crit_rate": round(2.5 + t_idx * 0.35, 2)}
                b4_desc = "+12% P.ATK, +10% Attack Speed, +8% Move Speed"
                b4_stats = {"patk_pct": 0.12, "attack_speed_pct": 0.10, "move_speed_pct": 0.08}
            else:
                b2_desc = f"+{base_stat * 2} INT, +{int(round(base_mp_total * 0.45))} Max MP"
                b2_stats = {"int": base_stat * 2, "max_mp": int(round(base_mp_total * 0.45))}
                b4_desc = "+14% M.ATK, +12% Max MP, +6% Crit Rate"
                b4_stats = {"matk_pct": 0.14, "max_mp_pct": 0.12, "crit_rate": 6.0}

            write_set_tres(os.path.join(SET_ROOT, f"{set_id}.tres"), {
                "id": set_id,
                "display_name": set_name,
                "required_level": req_lv,
                "tier_index": t_idx,
                "base_job_id": job_id,
                "rarity": rarity,
                "bonus_2pc_desc": b2_desc,
                "bonus_2pc_stats": b2_stats,
                "bonus_4pc_desc": b4_desc,
                "bonus_4pc_stats": b4_stats,
            })
            set_count += 1

            # 1. Primary Weapon
            wp_patk = int(round(base_power * jcfg["patk_w"]))
            wp_matk = int(round(base_power * jcfg["matk_w"]))
            write_equipment_tres(os.path.join(EQ_ROOT, "weapons", f"eq_{t_code}_{job_id}_weapon.tres"), {
                "id": f"eq_{t_code}_{job_id}_weapon",
                "display_name": f"{theme} {jcfg['weapon_names'][idx_zero]}",
                "description": f"Senjata tingkat Lv.{req_lv} ({rarity.title()}) untuk jalur {job_id.title()}.",
                "slot": "weapon",
                "required_level": req_lv,
                "tier_index": t_idx,
                "rarity": rarity,
                "allowed_base_jobs": [job_id],
                "set_id": "",
                "price_gold": int(round(base_price * 1.45)),
                "sell_gold": int(round(base_price * 0.45)),
                "patk": wp_patk,
                "matk": wp_matk,
                "bonus_str": base_stat if job_id == "fighter" else 0,
                "bonus_agi": base_stat if job_id == "rogue" else 0,
                "bonus_int": base_stat if job_id == "mage" else 0,
                "crit_rate": round(1.5 + t_idx * 0.35, 2) if job_id == "rogue" else round(0.5 + t_idx * 0.15, 2),
                "attack_speed_pct": round(0.02 + t_idx * 0.005, 3) if job_id == "rogue" else 0.0,
                "mesh_path": w_dir + jcfg["weapons"][idx_zero],
                "armor_tint": tint_hex,
            })
            eq_count += 1

            # 2. Offhand (Shield / Quiver / Grimoire)
            oh_def = int(round(base_def_total * 0.42 * jcfg["def_w"])) if job_id == "fighter" else int(round(base_def_total * 0.18))
            oh_patk = int(round(base_power * 0.24)) if job_id == "rogue" else int(round(base_power * 0.10)) if job_id == "fighter" else 0
            oh_matk = int(round(base_power * 0.28)) if job_id == "mage" else 0
            write_equipment_tres(os.path.join(EQ_ROOT, "weapons", f"eq_{t_code}_{job_id}_offhand.tres"), {
                "id": f"eq_{t_code}_{job_id}_offhand",
                "display_name": f"{theme} {jcfg['offhand_label']}",
                "description": f"Pelengkap tangan kiri Lv.{req_lv} ({rarity.title()}) untuk jalur {job_id.title()}.",
                "slot": "offhand",
                "required_level": req_lv,
                "tier_index": t_idx,
                "rarity": rarity,
                "allowed_base_jobs": [job_id],
                "set_id": "",
                "price_gold": int(round(base_price * 1.05)),
                "sell_gold": int(round(base_price * 0.35)),
                "patk": oh_patk,
                "matk": oh_matk,
                "def": oh_def,
                "max_hp": int(round(base_hp_total * 0.25)) if job_id == "fighter" else 0,
                "max_mp": int(round(base_mp_total * 0.35)) if job_id == "mage" else 0,
                "bonus_vit": max(1, base_stat // 2) if job_id == "fighter" else 0,
                "bonus_agi": max(1, base_stat // 2) if job_id == "rogue" else 0,
                "bonus_int": max(1, base_stat // 2) if job_id == "mage" else 0,
                "mesh_path": w_dir + jcfg["offhands"][idx_zero],
                "armor_tint": tint_hex,
            })
            eq_count += 1

            # 3-6. 4-Piece Armor Set: Head, Body, Pants, Hands
            armor_slots = [
                ("head",  jcfg["head_label"],  0.22, 0.22, 0.25, head_mesh_for(job_id, req_lv), "Pelindung kepala"),
                ("body",  jcfg["body_label"],  0.36, 0.38, 0.35, "",                            "Pelindung badan utama"),
                ("pants", jcfg["pants_label"], 0.26, 0.26, 0.25, "",                            "Pelindung kaki & celana"),
                ("hands", jcfg["hands_label"], 0.16, 0.14, 0.15, "",                            "Pelindung tangan"),
            ]
            for slot_key, label, def_share, hp_share, mp_share, mpath, desc_prefix in armor_slots:
                a_def = max(1, int(round(base_def_total * def_share * jcfg["def_w"])))
                a_hp = max(5, int(round(base_hp_total * hp_share * jcfg["hp_w"])))
                a_mp = max(3, int(round(base_mp_total * mp_share * jcfg["mp_w"])))
                # Hands add offensive precision / attack speed; Pants add subtle move speed; Head adds primary stat
                hand_patk = int(round(base_power * 0.12)) if (slot_key == "hands" and job_id in ["fighter", "rogue"]) else 0
                hand_matk = int(round(base_power * 0.12)) if (slot_key == "hands" and job_id == "mage") else 0
                write_equipment_tres(os.path.join(EQ_ROOT, "armor", f"eq_{t_code}_{job_id}_{slot_key}.tres"), {
                    "id": f"eq_{t_code}_{job_id}_{slot_key}",
                    "display_name": f"{theme} {jcfg['armor_style']} {label}",
                    "description": f"{desc_prefix} bagian dari {set_name}.",
                    "slot": slot_key,
                    "required_level": req_lv,
                    "tier_index": t_idx,
                    "rarity": rarity,
                    "allowed_base_jobs": [job_id],
                    "set_id": set_id,
                    "price_gold": int(round(base_price * (0.75 + def_share))),
                    "sell_gold": int(round(base_price * (0.25 + def_share * 0.35))),
                    "patk": hand_patk,
                    "matk": hand_matk,
                    "def": a_def,
                    "max_hp": a_hp,
                    "max_mp": a_mp,
                    "bonus_str": max(1, base_stat // 2) if (job_id == "fighter" and slot_key in ["body", "hands"]) else 0,
                    "bonus_vit": max(1, base_stat // 2) if (job_id == "fighter" and slot_key in ["head", "pants"]) else 0,
                    "bonus_agi": max(1, base_stat // 2) if (job_id == "rogue" and slot_key in ["head", "hands", "pants"]) else 0,
                    "bonus_int": max(1, base_stat // 2) if (job_id == "mage" and slot_key in ["head", "body", "hands"]) else 0,
                    "crit_rate": round(0.6 + t_idx * 0.14, 2) if slot_key == "hands" else 0.0,
                    "attack_speed_pct": round(0.015 + t_idx * 0.003, 3) if slot_key == "hands" else 0.0,
                    "move_speed_pct": round(0.01 + t_idx * 0.0025, 3) if slot_key == "pants" else 0.0,
                    "mesh_path": mpath,
                    "armor_tint": tint_hex,
                })
                eq_count += 1

        # 7. Universal Accessory 1 (Ring / Amulet — All Jobs)
        acc1_type = "Ring" if t_idx % 2 == 1 else "Amulet"
        write_equipment_tres(os.path.join(EQ_ROOT, "accessories", f"eq_{t_code}_all_acc1.tres"), {
            "id": f"eq_{t_code}_all_acc1",
            "display_name": f"{theme} {acc1_type}",
            "description": f"Aksesori universal Lv.{req_lv} ({rarity.title()}) penambah daya serang & kritikal.",
            "slot": "accessory_1",
            "required_level": req_lv,
            "tier_index": t_idx,
            "rarity": rarity,
            "allowed_base_jobs": ["all"],
            "set_id": "",
            "price_gold": int(round(base_price * 1.15)),
            "sell_gold": int(round(base_price * 0.38)),
            "patk": int(round(base_power * 0.22)),
            "matk": int(round(base_power * 0.22)),
            "max_hp": int(round(base_hp_total * 0.18)),
            "max_mp": int(round(base_mp_total * 0.18)),
            "bonus_str": max(1, base_stat // 2),
            "bonus_agi": max(1, base_stat // 2),
            "bonus_int": max(1, base_stat // 2),
            "crit_rate": round(1.2 + t_idx * 0.28, 2),
            "mesh_path": "",
            "armor_tint": "#FFFFFF",
        })
        eq_count += 1

        # 8. Universal Accessory 2 (Charm / Royal Cape / Angel Wing / Starlight Wing — All Jobs!)
        acc2_label = "Starlight Wings" if req_lv >= 85 else ("Angel Wings" if req_lv >= 60 else ("Royal Cape" if req_lv >= 30 else "Starlight Charm"))
        write_equipment_tres(os.path.join(EQ_ROOT, "accessories", f"eq_{t_code}_all_acc2.tres"), {
            "id": f"eq_{t_code}_all_acc2",
            "display_name": f"{theme} {acc2_label}",
            "description": f"Aksesori punggung/jimat universal Lv.{req_lv} ({rarity.title()}) untuk semua job.",
            "slot": "accessory_2",
            "required_level": req_lv,
            "tier_index": t_idx,
            "rarity": rarity,
            "allowed_base_jobs": ["all"],
            "set_id": "",
            "price_gold": int(round(base_price * 1.25)),
            "sell_gold": int(round(base_price * 0.42)),
            "def": int(round(base_def_total * 0.22)),
            "max_hp": int(round(base_hp_total * 0.24)),
            "max_mp": int(round(base_mp_total * 0.24)),
            "bonus_vit": max(1, base_stat // 2),
            "move_speed_pct": round(0.02 + t_idx * 0.004, 3),
            "attack_speed_pct": round(0.01 + t_idx * 0.0025, 3),
            "mesh_path": back_mesh_for(req_lv),
            "armor_tint": "#FFFFFF",
        })
        eq_count += 1

    print(f"GENERATED {eq_count} EquipmentData .tres & {set_count} EquipmentSetData .tres across {len(TIERS)} level tiers (Lv.1..100)!")


if __name__ == "__main__":
    generate_all()
