extends SceneTree

# Generates all Starlight Tales Phase 2 .tres resources directly via Godot 4.7.2 ResourceSaver
# Run: Godot_v4.7.2-stable_win64_console.exe --path "<project>" --headless --script "res://tools/generate_data_tres.gd"

const WEAPON_DIR: String = "res://assets/models/weapons/"
const MONSTER_DIR: String = "res://assets/models/monsters/"
const PET_DIR: String = "res://assets/models/pets/"
const ITEM_DIR: String = "res://assets/models/items/"
const ACC_DIR: String = "res://assets/models/characters/accessories/"


func _init() -> void:
	_ensure_dirs()
	var counts: Dictionary = {
		"config": _gen_config(),
		"jobs": _gen_jobs(),
		"skills": _gen_skills(),
		"monsters": _gen_monsters(),
		"pets": _gen_pets(),
		"items": _gen_items(),
		"quests": _gen_quests(),
		"store": _gen_store(),
	}
	print("GENERATED STARLIGHT TALES DATA LAYER: ", JSON.stringify(counts))
	quit(0)


func _ensure_dirs() -> void:
	for sub: String in ["config", "overrides", "jobs", "skills", "monsters", "pets", "items", "quests", "store"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/" + sub))


func _save(res: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(res, path)
	if err != OK:
		push_error("Failed saving %s (err=%d)" % [path, err])


func _gen_config() -> int:
	var ff: FeatureFlags = FeatureFlags.new()
	ff.enable_auto_battle = true
	ff.enable_pet_mount = true
	ff.enable_store = true
	ff.enable_repeatable_quests = true
	ff.enable_starlight_styled_model = false
	ff.enable_debug_overlay = false
	_save(ff, "res://data/config/feature_flags.tres")
	return 1


func _gen_jobs() -> int:
	# Exact 21 Jobs across 4 Tiers (01_GAME_DESIGN_AND_SYSTEMS.md Section 4.4)
	var specs: Array[Dictionary] = [
		# --- FIGHTER LINE ---
		{
			"id": "fighter", "name": "Fighter", "tier": 1, "parent": "", "base": "fighter",
			"lv": 1, "quest": "", "cost": 0, "wtype": "sword",
			"wmesh": WEAPON_DIR + "sword_A.gltf", "omesh": WEAPON_DIR + "shield_round_color.gltf", "glow": false,
			"wpatk": 12, "wmatk": 0, "adef": 8,
			"str": 4, "agi": 0, "int": 0, "vit": 4,
			"pid": "sturdy_body", "pname": "Sturdy Body", "pdesc": "+10% Max HP",
			"pmod": {"max_hp_pct": 0.10},
			"skills": ["f_slash", "f_guard", "f_charge"],
			"role": "Petarung jarak dekat seimbang, mudah dimainkan untuk pemula. Fokus: STR & VIT.",
		},
		{
			"id": "knight", "name": "Knight", "tier": 2, "parent": "fighter", "base": "fighter",
			"lv": 20, "quest": "q3_tier2", "cost": 500, "wtype": "sword",
			"wmesh": WEAPON_DIR + "sword_C.gltf", "omesh": WEAPON_DIR + "shield_A.gltf", "glow": false,
			"wpatk": 32, "wmatk": 0, "adef": 28,
			"str": 6, "agi": 0, "int": 0, "vit": 12,
			"pid": "shield_wall", "pname": "Shield Wall", "pdesc": "+15% DEF, -10% Damage Diterima",
			"pmod": {"def_pct": 0.15, "damage_taken_reduction_pct": 0.10},
			"skills": ["k_bash", "k_taunt"],
			"role": "Pelindung tangguh bertameng; nyaman tanking gerombolan monster & auto-grinding.",
		},
		{
			"id": "paladin", "name": "Paladin", "tier": 3, "parent": "knight", "base": "fighter",
			"lv": 50, "quest": "q5_tier3", "cost": 3000, "wtype": "sword",
			"wmesh": WEAPON_DIR + "sword_golden.glb", "omesh": WEAPON_DIR + "shield_B.gltf", "glow": false,
			"wpatk": 72, "wmatk": 24, "adef": 64,
			"str": 10, "agi": 0, "int": 6, "vit": 18,
			"pid": "holy_vigor", "pname": "Holy Vigor", "pdesc": "Regen +1.5% Max HP tiap 3 detik saat combat",
			"pmod": {"hp_regen_pct_3s": 0.015},
			"skills": ["p_holy", "p_lance"],
			"role": "Ksatria suci yang memadukan pertahanan tebal dengan self-heal & cahaya.",
		},
		{
			"id": "crusader", "name": "Crusader", "tier": 4, "parent": "paladin", "base": "fighter",
			"lv": 80, "quest": "q7_tier4", "cost": 12000, "wtype": "sword",
			"wmesh": WEAPON_DIR + "sword_golden.glb", "omesh": WEAPON_DIR + "shield_celtic_golden.glb", "glow": true,
			"wpatk": 135, "wmatk": 55, "adef": 120,
			"str": 16, "agi": 0, "int": 10, "vit": 26,
			"pid": "starlight_bastion", "pname": "Starlight Bastion", "pdesc": "+20% DEF, kebal stun/slow, refleksikan 15% damage fisik",
			"pmod": {"def_pct": 0.20, "cc_immune": true, "reflect_phys_pct": 0.15},
			"skills": ["cr_consecrate", "cr_judgment"],
			"role": "Benteng Cahaya Bintang. Hampir mustahil tumbang saat duel Boss Lv. 100.",
		},
		{
			"id": "warrior", "name": "Warrior", "tier": 2, "parent": "fighter", "base": "fighter",
			"lv": 20, "quest": "q3_tier2", "cost": 500, "wtype": "greatsword",
			"wmesh": WEAPON_DIR + "sword_D.gltf", "omesh": "", "glow": false,
			"wpatk": 44, "wmatk": 0, "adef": 16,
			"str": 14, "agi": 0, "int": 0, "vit": 4,
			"pid": "battle_fury", "pname": "Battle Fury", "pdesc": "+12% PATK, +10% Attack Speed",
			"pmod": {"patk_pct": 0.12, "attack_speed_pct": 0.10},
			"skills": ["w_spin", "w_warcry"],
			"role": "Pendekar pedang besar berfokus burst damage dan sapuan area jarak dekat.",
		},
		{
			"id": "gladiator", "name": "Gladiator", "tier": 3, "parent": "warrior", "base": "fighter",
			"lv": 50, "quest": "q5_tier3", "cost": 3000, "wtype": "greatsword",
			"wmesh": WEAPON_DIR + "claymore.glb", "omesh": "", "glow": false,
			"wpatk": 96, "wmatk": 0, "adef": 34,
			"str": 22, "agi": 6, "int": 0, "vit": 6,
			"pid": "bloodlust", "pname": "Bloodlust", "pdesc": "Kill pulihkan 6% Max HP & +15% PATK (6s)",
			"pmod": {"on_kill_heal_pct": 0.06, "on_kill_patk_pct": 0.15},
			"skills": ["g_cleave", "g_rend"],
			"role": "Petarung arena agresif, raja farming cepat di kerumunan monster.",
		},
		{
			"id": "destroyer", "name": "Destroyer", "tier": 4, "parent": "gladiator", "base": "fighter",
			"lv": 80, "quest": "q7_tier4", "cost": 12000, "wtype": "axe",
			"wmesh": WEAPON_DIR + "axe_double.glb", "omesh": "", "glow": true,
			"wpatk": 175, "wmatk": 0, "adef": 55,
			"str": 32, "agi": 10, "int": 0, "vit": 10,
			"pid": "titan_breaker", "pname": "Titan Breaker", "pdesc": "+20% PATK, serangan abaikan 20% DEF musuh",
			"pmod": {"patk_pct": 0.20, "armor_penetration_pct": 0.20},
			"skills": ["ds_quake", "ds_cataclysm"],
			"role": "Penghancur Garis Depan. Spesialis burst fisik brutal untuk Boss ber-HP tebal.",
		},

		# --- ROGUE LINE ---
		{
			"id": "rogue", "name": "Rogue", "tier": 1, "parent": "", "base": "rogue",
			"lv": 1, "quest": "", "cost": 0, "wtype": "dagger",
			"wmesh": WEAPON_DIR + "dagger_A.gltf", "omesh": "", "glow": false,
			"wpatk": 11, "wmatk": 0, "adef": 5,
			"str": 3, "agi": 5, "int": 0, "vit": 0,
			"pid": "nimble_feet", "pname": "Nimble Feet", "pdesc": "+10% Move Speed, +5% Crit Rate",
			"pmod": {"move_speed_pct": 0.10, "crit_rate": 5.0},
			"skills": ["r_dash", "r_agility", "r_throw"],
			"role": "Karakter lincah dengan mobilitas & critical tinggi untuk hit-and-run.",
		},
		{
			"id": "ranger", "name": "Ranger", "tier": 2, "parent": "rogue", "base": "rogue",
			"lv": 20, "quest": "q3_tier2", "cost": 500, "wtype": "bow",
			"wmesh": WEAPON_DIR + "bow_A_withString.gltf", "omesh": WEAPON_DIR + "quiver.gltf", "glow": false,
			"wpatk": 38, "wmatk": 0, "adef": 14,
			"str": 6, "agi": 12, "int": 0, "vit": 0,
			"pid": "eagle_eye", "pname": "Eagle Eye", "pdesc": "+2.5m jangkauan panah, +10% Crit Rate",
			"pmod": {"bow_range_bonus": 2.5, "crit_rate": 10.0},
			"skills": ["rg_volley", "rg_backflip"],
			"role": "Pemanah jarak jauh spesialis kiting sambil menghindari serangan monster.",
		},
		{
			"id": "sniper", "name": "Sniper", "tier": 3, "parent": "ranger", "base": "rogue",
			"lv": 50, "quest": "q5_tier3", "cost": 3000, "wtype": "bow",
			"wmesh": WEAPON_DIR + "bow_golden.glb", "omesh": WEAPON_DIR + "quiver.gltf", "glow": false,
			"wpatk": 88, "wmatk": 0, "adef": 28,
			"str": 10, "agi": 24, "int": 0, "vit": 0,
			"pid": "lethal_aim", "pname": "Lethal Aim", "pdesc": "+0.35x Crit Multiplier (1.75x -> 2.10x)",
			"pmod": {"crit_mult": 0.35},
			"skills": ["sn_pierce", "sn_mark"],
			"role": "Penembak jitu berdaya kritis ekstrem sebelum musuh mendekat.",
		},
		{
			"id": "hawkeye", "name": "Hawkeye", "tier": 4, "parent": "sniper", "base": "rogue",
			"lv": 80, "quest": "q7_tier4", "cost": 12000, "wtype": "bow",
			"wmesh": WEAPON_DIR + "bow_evil.glb", "omesh": WEAPON_DIR + "quiver.gltf", "glow": true,
			"wpatk": 162, "wmatk": 0, "adef": 46,
			"str": 16, "agi": 36, "int": 0, "vit": 0,
			"pid": "starlight_barrage", "pname": "Starlight Barrage", "pdesc": "25% peluang tembakan memicu panah bintang ekstra (0.7x PATK)",
			"pmod": {"extra_arrow_proc_chance": 0.25, "extra_arrow_mult": 0.70},
			"skills": ["hk_cyclone", "hk_meteor_bow"],
			"role": "Pemanah Langit. Hujan proyektil critical non-stop jarak jauh.",
		},
		{
			"id": "assassin", "name": "Assassin", "tier": 2, "parent": "rogue", "base": "rogue",
			"lv": 20, "quest": "q3_tier2", "cost": 500, "wtype": "dagger",
			"wmesh": WEAPON_DIR + "dagger_A.gltf", "omesh": WEAPON_DIR + "dagger_B.gltf", "glow": false,
			"wpatk": 40, "wmatk": 0, "adef": 14,
			"str": 8, "agi": 10, "int": 0, "vit": 0,
			"pid": "shadow_step", "pname": "Shadow Step", "pdesc": "+12% Evasion, +15% Attack Speed",
			"pmod": {"evasion": 12.0, "attack_speed_pct": 0.15},
			"skills": ["as_venom", "as_smoke"],
			"role": "Pembunuh bayangan jarak dekat berbasis racun DoT & kombo super cepat.",
		},
		{
			"id": "shadow", "name": "Shadow", "tier": 3, "parent": "assassin", "base": "rogue",
			"lv": 50, "quest": "q5_tier3", "cost": 3000, "wtype": "dagger",
			"wmesh": WEAPON_DIR + "dagger_B.gltf", "omesh": WEAPON_DIR + "dagger.gltf", "glow": false,
			"wpatk": 90, "wmatk": 0, "adef": 30,
			"str": 14, "agi": 20, "int": 0, "vit": 0,
			"pid": "venom_mastery", "pname": "Venom Mastery", "pdesc": "Damage racun +40%, serang musuh keracunan +15% Crit Rate",
			"pmod": {"poison_dmg_pct": 0.40, "crit_vs_poisoned": 15.0},
			"skills": ["sh_flurry", "sh_blink"],
			"role": "Penguasa bayangan dengan DPS single-target sangat mematikan.",
		},
		{
			"id": "phantom", "name": "Phantom", "tier": 4, "parent": "shadow", "base": "rogue",
			"lv": 80, "quest": "q7_tier4", "cost": 12000, "wtype": "dagger",
			"wmesh": WEAPON_DIR + "scythe.glb", "omesh": WEAPON_DIR + "dagger_B.gltf", "glow": true,
			"wpatk": 168, "wmatk": 0, "adef": 48,
			"str": 22, "agi": 30, "int": 0, "vit": 0,
			"pid": "mirage_dance", "pname": "Mirage Dance", "pdesc": "Setelah Dash, serangan berikutnya 100% CRIT & pulihkan 15 MP",
			"pmod": {"post_dash_guaranteed_crit": true, "post_dash_mp_restore": 15.0},
			"skills": ["ph_blades", "ph_eclipse"],
			"role": "Bayangan Tak Tersentuh. Dash -> Guaranteed Crit Burst -> Poison.",
		},

		# --- MAGE LINE ---
		{
			"id": "mage", "name": "Mage", "tier": 1, "parent": "", "base": "mage",
			"lv": 1, "quest": "", "cost": 0, "wtype": "staff",
			"wmesh": WEAPON_DIR + "wooden_staff.glb", "omesh": "", "glow": false,
			"wpatk": 4, "wmatk": 14, "adef": 5,
			"str": 0, "agi": 0, "int": 6, "vit": 2,
			"pid": "arcane_flow", "pname": "Arcane Flow", "pdesc": "Regen +2 MP/detik, +8% Max MP",
			"pmod": {"mp_regen_per_sec": 2.0, "max_mp_pct": 0.08},
			"skills": ["m_bolt", "m_nova", "m_shield"],
			"role": "Penyihir pemula dengan serangan elemen jarak jauh dan kontrol area.",
		},
		{
			"id": "wizard", "name": "Wizard", "tier": 2, "parent": "mage", "base": "mage",
			"lv": 20, "quest": "q3_tier2", "cost": 500, "wtype": "staff",
			"wmesh": WEAPON_DIR + "staff_A.gltf", "omesh": WEAPON_DIR + "spellbook_open.gltf", "glow": false,
			"wpatk": 10, "wmatk": 46, "adef": 12,
			"str": 0, "agi": 0, "int": 15, "vit": 3,
			"pid": "elemental_surge", "pname": "Elemental Surge", "pdesc": "+15% MATK, radius skill AoE +15%",
			"pmod": {"matk_pct": 0.15, "aoe_radius_pct": 0.15},
			"skills": ["wz_meteor", "wz_chain"],
			"role": "Penyihir destruktif spesialis menyapu banyak monster sekaligus.",
		},
		{
			"id": "archmage", "name": "Archmage", "tier": 3, "parent": "wizard", "base": "mage",
			"lv": 50, "quest": "q5_tier3", "cost": 3000, "wtype": "staff",
			"wmesh": WEAPON_DIR + "ice_staff.glb", "omesh": WEAPON_DIR + "spellbook_open.gltf", "glow": false,
			"wpatk": 16, "wmatk": 102, "adef": 26,
			"str": 0, "agi": 0, "int": 28, "vit": 6,
			"pid": "spell_weaver", "pname": "Spell Weaver", "pdesc": "Cooldown semua skill -12%, biaya MP -10%",
			"pmod": {"cooldown_reduction_pct": 0.12, "mp_cost_reduction_pct": 0.10},
			"skills": ["am_supernova", "am_blizzard"],
			"role": "Penyihir agung yang merangkai combo meteor & badai es terus-menerus.",
		},
		{
			"id": "starweaver", "name": "Starweaver", "tier": 4, "parent": "archmage", "base": "mage",
			"lv": 80, "quest": "q7_tier4", "cost": 12000, "wtype": "staff",
			"wmesh": WEAPON_DIR + "ice_staff.glb", "omesh": WEAPON_DIR + "spellbook_open.gltf", "glow": true,
			"wpatk": 24, "wmatk": 188, "adef": 44,
			"str": 0, "agi": 0, "int": 42, "vit": 10,
			"pid": "astral_overload", "pname": "Astral Overload", "pdesc": "+25% MATK, tiap skill ke-3 memicu ledakan bintang bonus (1.2x MATK AoE)",
			"pmod": {"matk_pct": 0.25, "third_cast_nova_mult": 1.20},
			"skills": ["sw_blackhole", "sw_galaxy"],
			"role": "Penenun Bintang. Nuker sihir puncak dengan ledakan kosmik paling masif.",
		},
		{
			"id": "cleric", "name": "Cleric", "tier": 2, "parent": "mage", "base": "mage",
			"lv": 20, "quest": "q3_tier2", "cost": 500, "wtype": "staff",
			"wmesh": WEAPON_DIR + "staff_B.gltf", "omesh": WEAPON_DIR + "shield_badge_color.gltf", "glow": false,
			"wpatk": 12, "wmatk": 38, "adef": 22,
			"str": 0, "agi": 0, "int": 11, "vit": 7,
			"pid": "graceful_light", "pname": "Graceful Light", "pdesc": "+20% Heal Power, +10% Max HP",
			"pmod": {"heal_power_pct": 0.20, "max_hp_pct": 0.10},
			"skills": ["cl_heal", "cl_smite"],
			"role": "Pendeta cahaya tahan lama berkat heal mandiri & buff Pet.",
		},
		{
			"id": "bishop", "name": "Bishop", "tier": 3, "parent": "cleric", "base": "mage",
			"lv": 50, "quest": "q5_tier3", "cost": 3000, "wtype": "staff",
			"wmesh": WEAPON_DIR + "staff_holy.glb", "omesh": WEAPON_DIR + "shield_C.gltf", "glow": false,
			"wpatk": 18, "wmatk": 84, "adef": 46,
			"str": 0, "agi": 0, "int": 22, "vit": 12,
			"pid": "divine_ward", "pname": "Divine Ward", "pdesc": "Saat HP < 35%, otomatis muncul perisai cahaya 30% Max HP (CD 30s)",
			"pmod": {"auto_shield_threshold": 0.35, "auto_shield_hp_pct": 0.30, "auto_shield_cd": 30.0},
			"skills": ["bs_sanctuary", "bs_aegis_buff"],
			"role": "Penjaga suci dengan sustain tak terbatas + damage sihir Holy solid.",
		},
		{
			"id": "saint", "name": "Saint", "tier": 4, "parent": "bishop", "base": "mage",
			"lv": 80, "quest": "q7_tier4", "cost": 12000, "wtype": "staff",
			"wmesh": WEAPON_DIR + "staff_holy.glb", "omesh": WEAPON_DIR + "shield_celtic_golden.glb", "glow": true,
			"wpatk": 26, "wmatk": 152, "adef": 78,
			"str": 0, "agi": 0, "int": 32, "vit": 20,
			"pid": "celestial_blessing", "pname": "Celestial Blessing", "pdesc": "+35% Heal Power, Pet aktif menerima +40% efektivitas buff & damage",
			"pmod": {"heal_power_pct": 0.35, "pet_effectiveness_pct": 0.40},
			"skills": ["st_beam", "st_miracle"],
			"role": "Orang Suci Bintang. Sinergi puncak dengan Pet evolusi tinggi & nyaris kebal mati.",
		},
	]

	for s: Dictionary in specs:
		var jd: JobData = JobData.new()
		jd.id = s["id"]
		jd.display_name = s["name"]
		jd.role_summary = s["role"]
		jd.tier = s["tier"]
		jd.parent_job_id = s["parent"]
		jd.base_job_id = s["base"]
		jd.required_level = s["lv"]
		jd.required_quest_id = s["quest"]
		jd.advancement_cost_gold = s["cost"]
		jd.weapon_type = s["wtype"]
		jd.weapon_mesh_path = s["wmesh"]
		jd.offhand_mesh_path = s["omesh"]
		jd.weapon_has_starlight_glow = s["glow"]
		jd.weapon_patk = s["wpatk"]
		jd.weapon_matk = s["wmatk"]
		jd.armor_def = s["adef"]
		jd.bonus_str = s["str"]
		jd.bonus_agi = s["agi"]
		jd.bonus_int = s["int"]
		jd.bonus_vit = s["vit"]
		jd.passive_id = s["pid"]
		jd.passive_name = s["pname"]
		jd.passive_description = s["pdesc"]
		jd.passive_modifiers = s["pmod"]
		var sk_arr: Array[String] = []
		for sid: String in s["skills"]:
			sk_arr.append(sid)
		jd.unlocked_skill_ids = sk_arr
		_save(jd, "res://data/jobs/%s.tres" % jd.id)
	return specs.size()


func _gen_skills() -> int:
	# Exact 45 Active Skills (01_GAME_DESIGN_AND_SYSTEMS.md Section 4.5)
	var specs: Array[Dictionary] = [
		# Fighter (15)
		{"id": "f_slash", "name": "Power Slash", "job": "fighter", "tier": 1, "ult": false, "type": "melee_single", "magic": false, "mult": 1.5, "mp": 8, "cd": 3.0, "range": 2.6, "aoe": 0.0, "fx": {}, "desc": "Tebasan energi cepat."},
		{"id": "f_guard", "name": "Iron Stance", "job": "fighter", "tier": 1, "ult": false, "type": "self_buff", "magic": false, "mult": 0.0, "mp": 12, "cd": 12.0, "range": 0.0, "aoe": 0.0, "fx": {"def_pct": 0.30, "duration": 8.0}, "desc": "+30% DEF selama 8s."},
		{"id": "f_charge", "name": "Vanguard Charge", "job": "fighter", "tier": 1, "ult": false, "type": "dash_melee", "magic": false, "mult": 1.35, "mp": 10, "cd": 5.0, "range": 5.0, "aoe": 1.5, "fx": {"knockback": 1.8}, "desc": "Menerjang maju 5m ke target + mini knockback."},
		{"id": "k_bash", "name": "Shield Bash", "job": "knight", "tier": 2, "ult": false, "type": "melee_cone", "magic": false, "mult": 1.8, "mp": 14, "cd": 6.0, "range": 2.8, "aoe": 2.5, "fx": {"stun": 1.5}, "desc": "Hantaman perisai stun musuh 1.5s."},
		{"id": "k_taunt", "name": "Guardian Roar", "job": "knight", "tier": 2, "ult": false, "type": "melee_aoe", "magic": false, "mult": 1.1, "mp": 16, "cd": 10.0, "range": 0.0, "aoe": 5.0, "fx": {"taunt": true, "enemy_atk_pct": -0.15, "duration": 6.0}, "desc": "Tarik aggro 5m + turunkan ATK musuh -15% (6s)."},
		{"id": "p_holy", "name": "Starlight Aegis", "job": "paladin", "tier": 3, "ult": false, "type": "melee_aoe", "magic": false, "mult": 2.4, "mp": 26, "cd": 10.0, "range": 0.0, "aoe": 4.0, "fx": {"heal_max_hp_pct": 0.25}, "desc": "Damage cahaya 4m + pulihkan 25% Max HP."},
		{"id": "p_lance", "name": "Radiant Lance", "job": "paladin", "tier": 3, "ult": false, "type": "ranged_line", "magic": false, "mult": 2.5, "mp": 22, "cd": 7.5, "range": 7.0, "aoe": 1.6, "fx": {"self_patk_pct": 0.15, "duration": 6.0}, "desc": "Tombak cahaya menembus 7m + buff +15% PATK (6s)."},
		{"id": "cr_consecrate", "name": "Starlight Consecration", "job": "crusader", "tier": 4, "ult": false, "type": "ground_aoe", "magic": false, "mult": 0.9, "mp": 34, "cd": 11.0, "range": 0.0, "aoe": 5.5, "fx": {"duration": 5.0, "tick_rate": 1.0, "self_hp_regen_pct_s": 0.03}, "desc": "Zona cahaya 5s membakar musuh + regen 3% HP/s."},
		{"id": "cr_judgment", "name": "Heaven's Bastion", "job": "crusader", "tier": 4, "ult": true, "type": "melee_aoe", "magic": false, "mult": 3.8, "mp": 45, "cd": 16.0, "range": 0.0, "aoe": 6.0, "fx": {"invulnerable": 2.5, "heal_max_hp_pct": 0.35}, "desc": "Ultimate: Hantaman cahaya 6m + kebal 2.5s + pulihkan 35% HP."},
		{"id": "w_spin", "name": "Whirlwind Spin", "job": "warrior", "tier": 2, "ult": false, "type": "melee_aoe", "magic": false, "mult": 2.0, "mp": 18, "cd": 6.5, "range": 0.0, "aoe": 3.5, "fx": {}, "desc": "Putaran pedang 3.5m mengenai semua musuh sekitar."},
		{"id": "w_warcry", "name": "Berserk Roar", "job": "warrior", "tier": 2, "ult": false, "type": "self_buff", "magic": false, "mult": 0.0, "mp": 16, "cd": 14.0, "range": 0.0, "aoe": 0.0, "fx": {"patk_pct": 0.25, "attack_speed_pct": 0.15, "duration": 8.0}, "desc": "+25% PATK & +15% Attack Speed selama 8s."},
		{"id": "g_cleave", "name": "Titan Cleave", "job": "gladiator", "tier": 3, "ult": false, "type": "melee_cone", "magic": false, "mult": 3.0, "mp": 28, "cd": 9.0, "range": 4.5, "aoe": 4.5, "fx": {"knockback": 3.0, "enemy_def_pct": -0.20, "duration": 5.0}, "desc": "Tebasan berat + knockback & -20% DEF target (5s)."},
		{"id": "g_rend", "name": "Crimson Rend", "job": "gladiator", "tier": 3, "ult": false, "type": "melee_cone", "magic": false, "mult": 2.2, "mp": 22, "cd": 7.0, "range": 3.2, "aoe": 3.0, "fx": {"bleed_mult": 0.45, "duration": 5.0}, "desc": "Tebasan berdarah (Bleed 0.45x PATK/s selama 5s)."},
		{"id": "ds_quake", "name": "Astral Shockwave", "job": "destroyer", "tier": 4, "ult": false, "type": "ranged_line", "magic": false, "mult": 3.4, "mp": 36, "cd": 9.5, "range": 8.0, "aoe": 2.4, "fx": {"stun": 1.2}, "desc": "Gelombang retakan 8m menembus depan + Stun 1.2s."},
		{"id": "ds_cataclysm", "name": "Starbreaker Slam", "job": "destroyer", "tier": 4, "ult": true, "type": "melee_aoe", "magic": false, "mult": 4.8, "mp": 48, "cd": 15.0, "range": 4.0, "aoe": 6.0, "fx": {"waves": 3}, "desc": "Ultimate: Lompat & hantam tanah, 3 gelombang retakan bintang."},

		# Rogue (15)
		{"id": "r_dash", "name": "Quick Strike", "job": "rogue", "tier": 1, "ult": false, "type": "dash_melee", "magic": false, "mult": 1.4, "mp": 8, "cd": 3.5, "range": 4.5, "aoe": 0.0, "fx": {}, "desc": "Menerjang cepat ke target."},
		{"id": "r_agility", "name": "Wind Step", "job": "rogue", "tier": 1, "ult": false, "type": "self_buff", "magic": false, "mult": 0.0, "mp": 12, "cd": 14.0, "range": 0.0, "aoe": 0.0, "fx": {"move_speed_pct": 0.25, "crit_rate": 15.0, "duration": 8.0}, "desc": "+25% Move Speed & +15% Crit Rate selama 8s."},
		{"id": "r_throw", "name": "Star Kunai", "job": "rogue", "tier": 1, "ult": false, "type": "ranged_single", "magic": false, "mult": 1.35, "mp": 9, "cd": 3.0, "range": 8.0, "aoe": 0.0, "fx": {}, "desc": "Lempar belati cepat 8m untuk kiting."},
		{"id": "rg_volley", "name": "Arrow Rain", "job": "ranger", "tier": 2, "ult": false, "type": "ranged_aoe", "magic": false, "mult": 1.9, "mp": 16, "cd": 6.0, "range": 10.0, "aoe": 4.0, "fx": {}, "desc": "Hujan panah radius 4m di lokasi target."},
		{"id": "rg_backflip", "name": "Evasive Shot", "job": "ranger", "tier": 2, "ult": false, "type": "backstep_shot", "magic": false, "mult": 1.7, "mp": 14, "cd": 6.5, "range": 9.5, "aoe": 0.0, "fx": {"backstep_m": 4.0, "slow_pct": 0.35, "duration": 3.0}, "desc": "Lompat mundur 4m sambil menembak + Slow 35% (3s)."},
		{"id": "sn_pierce", "name": "Starlight Snipe", "job": "sniper", "tier": 3, "ult": false, "type": "ranged_line", "magic": false, "mult": 3.1, "mp": 26, "cd": 8.5, "range": 11.0, "aoe": 1.2, "fx": {"extra_crit_rate": 30.0}, "desc": "Tembakan menembus 11m dengan +30% Crit Rate."},
		{"id": "sn_mark", "name": "Hunter's Mark", "job": "sniper", "tier": 3, "ult": false, "type": "debuff", "magic": false, "mult": 1.2, "mp": 18, "cd": 11.0, "range": 12.0, "aoe": 0.0, "fx": {"crit_dmg_taken_pct": 0.25, "duration": 8.0}, "desc": "Tandai musuh 8s: terima +25% damage kritis dari Player & Pet."},
		{"id": "hk_cyclone", "name": "Gale Arrow Storm", "job": "hawkeye", "tier": 4, "ult": false, "type": "ranged_aoe", "magic": false, "mult": 3.3, "mp": 35, "cd": 10.0, "range": 11.0, "aoe": 5.0, "fx": {"pull_center": true, "hits": 4}, "desc": "Pusaran panah angin 5m menarik musuh ke tengah + damage beruntun."},
		{"id": "hk_meteor_bow", "name": "Celestial Volley", "job": "hawkeye", "tier": 4, "ult": true, "type": "ranged_aoe", "magic": false, "mult": 4.5, "mp": 44, "cd": 15.0, "range": 12.0, "aoe": 6.5, "fx": {"arrows": 12, "slow_pct": 0.40, "duration": 4.0}, "desc": "Ultimate: 12 panah bintang jatuh beruntun, pasti slow 40% (4s)."},
		{"id": "as_venom", "name": "Venom Fang", "job": "assassin", "tier": 2, "ult": false, "type": "melee_single", "magic": false, "mult": 1.8, "mp": 14, "cd": 5.0, "range": 2.4, "aoe": 0.0, "fx": {"poison_mult": 0.40, "duration": 6.0}, "desc": "Racun DoT 0.4x PATK/s selama 6s."},
		{"id": "as_smoke", "name": "Smoke Veil", "job": "assassin", "tier": 2, "ult": false, "type": "self_buff", "magic": false, "mult": 0.0, "mp": 16, "cd": 12.0, "range": 0.0, "aoe": 3.5, "fx": {"evasion": 35.0, "enemy_acc_pct": -0.25, "duration": 5.0}, "desc": "Kabut asap: +35% Evasion (5s) & turunkan akurasi musuh sekitar."},
		{"id": "sh_flurry", "name": "Phantom Flurry", "job": "shadow", "tier": 3, "ult": false, "type": "melee_single", "magic": false, "mult": 3.0, "mp": 25, "cd": 8.0, "range": 2.6, "aoe": 0.0, "fx": {"hits": 4}, "desc": "4 tebasan bayangan beruntun sangat cepat."},
		{"id": "sh_blink", "name": "Shadow Ambush", "job": "shadow", "tier": 3, "ult": false, "type": "blink_burst", "magic": false, "mult": 2.4, "mp": 20, "cd": 7.0, "range": 7.0, "aoe": 0.0, "fx": {"poison_mult": 0.40, "stun": 1.0, "duration": 6.0}, "desc": "Blink 7m ke belakang target, pasti racun + Stun 1.0s."},
		{"id": "ph_blades", "name": "Spinning Moonblades", "job": "phantom", "tier": 4, "ult": false, "type": "melee_aoe", "magic": false, "mult": 3.5, "mp": 34, "cd": 9.0, "range": 0.0, "aoe": 4.5, "fx": {"orbit_blades": 4, "poison_mult": 0.45, "duration": 6.0}, "desc": "4 belati berputar 4.5m + racuni semua musuh sekitar."},
		{"id": "ph_eclipse", "name": "Eclipse Assassination", "job": "phantom", "tier": 4, "ult": true, "type": "blink_burst", "magic": false, "mult": 4.9, "mp": 46, "cd": 14.0, "range": 8.5, "aoe": 2.5, "fx": {"hits": 6, "detonate_poison": true}, "desc": "Ultimate: Teleport ke belakang target, 6 tebasan bayangan + ledakkan racun."},

		# Mage (15)
		{"id": "m_bolt", "name": "Star Bolt", "job": "mage", "tier": 1, "ult": false, "type": "magic_ranged", "magic": true, "mult": 1.6, "mp": 10, "cd": 2.5, "range": 10.0, "aoe": 0.0, "fx": {}, "desc": "Proyektil bintang cepat (MATK)."},
		{"id": "m_nova", "name": "Frost Ring", "job": "mage", "tier": 1, "ult": false, "type": "magic_aoe", "magic": true, "mult": 1.5, "mp": 16, "cd": 7.0, "range": 0.0, "aoe": 3.5, "fx": {"slow_pct": 0.40, "duration": 3.5}, "desc": "Ledakan es 3.5m + Slow 40% selama 3.5s."},
		{"id": "m_shield", "name": "Mana Barrier", "job": "mage", "tier": 1, "ult": false, "type": "self_shield", "magic": true, "mult": 1.2, "mp": 15, "cd": 13.0, "range": 0.0, "aoe": 0.0, "fx": {"shield_hp_pct": 0.20, "shield_matk_mult": 1.2, "duration": 6.0}, "desc": "Perisai sihir serap 20% Max HP + 1.2x MATK (6s)."},
		{"id": "wz_meteor", "name": "Starfall", "job": "wizard", "tier": 2, "ult": false, "type": "magic_aoe", "magic": true, "mult": 2.4, "mp": 22, "cd": 7.5, "range": 10.0, "aoe": 4.5, "fx": {}, "desc": "Meteor cahaya jatuh di area 4.5m."},
		{"id": "wz_chain", "name": "Starlight Chain", "job": "wizard", "tier": 2, "ult": false, "type": "magic_chain", "magic": true, "mult": 2.1, "mp": 20, "cd": 6.0, "range": 10.0, "aoe": 4.0, "fx": {"bounces": 4}, "desc": "Petir bintang memantul hingga 4 musuh terdekat."},
		{"id": "am_supernova", "name": "Cosmic Nova", "job": "archmage", "tier": 3, "ult": false, "type": "magic_aoe", "magic": true, "mult": 3.4, "mp": 34, "cd": 10.5, "range": 10.5, "aoe": 5.5, "fx": {}, "desc": "Ledakan magic kosmik area 5.5m."},
		{"id": "am_blizzard", "name": "Astral Blizzard", "job": "archmage", "tier": 3, "ult": false, "type": "ground_aoe", "magic": true, "mult": 0.95, "mp": 30, "cd": 9.5, "range": 10.5, "aoe": 5.5, "fx": {"duration": 4.0, "tick_rate": 1.0, "slow_pct": 0.50}, "desc": "Badai kristal es 4s + Slow 50% semua musuh di area."},
		{"id": "sw_blackhole", "name": "Gravity Singularity", "job": "starweaver", "tier": 4, "ult": false, "type": "magic_aoe", "magic": true, "mult": 3.6, "mp": 40, "cd": 11.5, "range": 11.5, "aoe": 6.0, "fx": {"pull_center": true}, "desc": "Lubang bintang menyedot monster radius 6m lalu meledak."},
		{"id": "sw_galaxy", "name": "Astral Cataclysm", "job": "starweaver", "tier": 4, "ult": true, "type": "magic_aoe", "magic": true, "mult": 5.2, "mp": 55, "cd": 16.0, "range": 12.0, "aoe": 7.5, "fx": {"waves": 3}, "desc": "Ultimate: Rasi bintang jatuh menghujani seluruh area 7.5m."},
		{"id": "cl_heal", "name": "Blessing Light", "job": "cleric", "tier": 2, "ult": false, "type": "heal", "magic": true, "mult": 2.2, "mp": 20, "cd": 8.0, "range": 0.0, "aoe": 0.0, "fx": {"heal_pet": true}, "desc": "Pulihkan HP Player & Pet sebesar MATK * 2.2."},
		{"id": "cl_smite", "name": "Holy Smite", "job": "cleric", "tier": 2, "ult": false, "type": "magic_aoe", "magic": true, "mult": 2.0, "mp": 16, "cd": 4.5, "range": 9.5, "aoe": 2.5, "fx": {}, "desc": "Pilar cahaya cepat & hemat MP untuk solo leveling."},
		{"id": "bs_sanctuary", "name": "Holy Sanctuary", "job": "bishop", "tier": 3, "ult": false, "type": "magic_aoe", "magic": true, "mult": 2.4, "mp": 30, "cd": 11.0, "range": 0.0, "aoe": 4.5, "fx": {"self_hp_regen_pct_s": 0.06, "duration": 6.0}, "desc": "Damage suci 4.5m + regen 6% Max HP/s selama 6s."},
		{"id": "bs_aegis_buff", "name": "Aura of Dawn", "job": "bishop", "tier": 3, "ult": false, "type": "party_buff", "magic": true, "mult": 0.0, "mp": 24, "cd": 15.0, "range": 0.0, "aoe": 8.0, "fx": {"atk_matk_pct": 0.20, "def_pct": 0.20, "cleanse": true, "duration": 10.0}, "desc": "+20% ATK/MATK, +20% DEF & hapus debuff (10s) untuk Player & Pet."},
		{"id": "st_beam", "name": "Seraphic Ray", "job": "saint", "tier": 4, "ult": false, "type": "ranged_line", "magic": true, "mult": 3.5, "mp": 38, "cd": 9.5, "range": 10.0, "aoe": 2.2, "fx": {"heal_max_hp_pct": 0.15, "heal_pet": true}, "desc": "Sinar suci lebar 10m + pulihkan 15% HP Player & Pet."},
		{"id": "st_miracle", "name": "Starlight Miracle", "job": "saint", "tier": 4, "ult": true, "type": "magic_aoe", "magic": true, "mult": 3.9, "mp": 50, "cd": 16.0, "range": 0.0, "aoe": 6.5, "fx": {"heal_max_hp_pct": 0.80, "cleanse": true, "all_stats_pct": 0.25, "duration": 10.0}, "desc": "Ultimate: Pulihkan 80% HP, hapus debuff, +25% semua stat (10s) & ledakan suci 6.5m."},
	]

	for s: Dictionary in specs:
		var sd: SkillData = SkillData.new()
		sd.id = s["id"]
		sd.display_name = s["name"]
		sd.job_id = s["job"]
		sd.tier = s["tier"]
		sd.is_ultimate = s["ult"]
		sd.skill_type = s["type"]
		sd.is_magic = s["magic"]
		sd.multiplier = s["mult"]
		sd.mp_cost = s["mp"]
		sd.cooldown = s["cd"]
		sd.range_m = s["range"]
		sd.aoe_radius = s["aoe"]
		sd.effects = s["fx"]
		sd.description = s["desc"]
		sd.icon_path = "res://assets/ui/icons/skills/%s.png" % sd.id
		sd.sfx_path = "res://assets/audio/sfx/skills/%s.wav" % sd.id
		_save(sd, "res://data/skills/%s.tres" % sd.id)
	return specs.size()


func _gen_monsters() -> int:
	# Full-Scale 27 Monsters & Bosses Lv. 2 - Lv. 100 (15 Core + 2 Biome Base + 10 Fierce Elites, using all 24 GLBs!)
	var specs: Array[Dictionary] = [
		# --- 15 Core Progression Monsters & Bosses ---
		{"id": "slime_blue", "name": "Blue Slime", "zone": "StarlightForest", "lv": 2, "mb": false, "boss": false, "hp": 85, "atk": 10, "def": 3, "exp": 42, "gold": 12, "sc": 0, "scc": 0.0, "model": "slime.glb", "scale": 1.0, "respawn": 8.0, "drops": [{"item_id": "food_apple", "chance": 0.25, "min_qty": 1, "max_qty": 1}, {"item_id": "monster_essence", "chance": 0.15, "min_qty": 1, "max_qty": 1}, {"item_id": "egg_bird", "chance": 0.02, "min_qty": 1, "max_qty": 1}]},
		{"id": "frog_forest", "name": "Forest Frog", "zone": "StarlightForest", "lv": 6, "mb": false, "boss": false, "hp": 150, "atk": 18, "def": 6, "exp": 95, "gold": 22, "sc": 0, "scc": 0.0, "model": "frog.glb", "scale": 1.0, "respawn": 8.0, "drops": [{"item_id": "food_carrot", "chance": 0.25, "min_qty": 1, "max_qty": 1}, {"item_id": "potion_s", "chance": 0.18, "min_qty": 1, "max_qty": 1}]},
		{"id": "frog_meadow", "name": "Meadow Frog", "zone": "SunnyMeadow", "lv": 12, "mb": false, "boss": false, "hp": 290, "atk": 30, "def": 11, "exp": 210, "gold": 36, "sc": 0, "scc": 0.0, "model": "frog.glb", "scale": 1.05, "respawn": 8.0, "drops": [{"item_id": "food_carrot", "chance": 0.25, "min_qty": 1, "max_qty": 1}, {"item_id": "potion_s", "chance": 0.20, "min_qty": 1, "max_qty": 1}, {"item_id": "starlight_stone", "chance": 0.12, "min_qty": 1, "max_qty": 1}]},
		{"id": "rat_field", "name": "Field Rat", "zone": "SunnyMeadow", "lv": 18, "mb": false, "boss": false, "hp": 520, "atk": 48, "def": 18, "exp": 490, "gold": 65, "sc": 0, "scc": 0.0, "model": "rat.glb", "scale": 1.0, "respawn": 8.0, "drops": [{"item_id": "food_berries", "chance": 0.30, "min_qty": 1, "max_qty": 1}, {"item_id": "monster_essence", "chance": 0.20, "min_qty": 1, "max_qty": 1}, {"item_id": "egg_bird", "chance": 0.03, "min_qty": 1, "max_qty": 1}]},
		{"id": "slime_king", "name": "King Slime", "zone": "SunnyMeadow", "lv": 22, "mb": true, "boss": false, "hp": 2600, "atk": 76, "def": 26, "exp": 2800, "gold": 350, "sc": 15, "scc": 1.0, "model": "slime.glb", "scale": 1.7, "respawn": 45.0, "drops": [{"item_id": "egg_bird", "chance": 0.35, "min_qty": 1, "max_qty": 1}, {"item_id": "egg_pegasus", "chance": 0.15, "min_qty": 1, "max_qty": 1}, {"item_id": "starlight_stone", "chance": 0.80, "min_qty": 2, "max_qty": 3}]},
		{"id": "snake_green", "name": "Forest Snake", "zone": "ShroomForest", "lv": 28, "mb": false, "boss": false, "hp": 980, "atk": 82, "def": 30, "exp": 1150, "gold": 110, "sc": 0, "scc": 0.0, "model": "snake.glb", "scale": 1.0, "respawn": 8.0, "drops": [{"item_id": "food_berries", "chance": 0.25, "min_qty": 1, "max_qty": 1}, {"item_id": "potion_m", "chance": 0.20, "min_qty": 1, "max_qty": 1}]},
		{"id": "spider_shroom", "name": "Shroom Spider", "zone": "ShroomForest", "lv": 38, "mb": false, "boss": false, "hp": 1650, "atk": 118, "def": 44, "exp": 2100, "gold": 175, "sc": 0, "scc": 0.0, "model": "spider.glb", "scale": 1.05, "respawn": 8.0, "drops": [{"item_id": "food_pumpkin", "chance": 0.25, "min_qty": 1, "max_qty": 1}, {"item_id": "egg_bat", "chance": 0.025, "min_qty": 1, "max_qty": 1}, {"item_id": "starlight_stone", "chance": 0.18, "min_qty": 1, "max_qty": 1}]},
		{"id": "wasp_giant", "name": "Giant Wasp", "zone": "ShroomForest", "lv": 46, "mb": false, "boss": false, "hp": 2350, "atk": 148, "def": 54, "exp": 3150, "gold": 240, "sc": 0, "scc": 0.0, "model": "wasp.glb", "scale": 1.1, "respawn": 8.0, "drops": [{"item_id": "potion_m", "chance": 0.25, "min_qty": 1, "max_qty": 1}, {"item_id": "egg_bat", "chance": 0.03, "min_qty": 1, "max_qty": 1}]},
		{"id": "snake_boss", "name": "Alpha Viper", "zone": "ShroomForest", "lv": 52, "mb": true, "boss": false, "hp": 11500, "atk": 210, "def": 72, "exp": 16000, "gold": 1200, "sc": 35, "scc": 1.0, "model": "snake_boss.glb", "scale": 1.5, "respawn": 45.0, "drops": [{"item_id": "egg_bat", "chance": 0.35, "min_qty": 1, "max_qty": 1}, {"item_id": "dungeon_key", "chance": 0.65, "min_qty": 1, "max_qty": 1}]},
		{"id": "bat_star", "name": "Starlight Bat", "zone": "StarlightRuins", "lv": 58, "mb": false, "boss": false, "hp": 3600, "atk": 195, "def": 72, "exp": 5200, "gold": 360, "sc": 0, "scc": 0.0, "model": "bat.glb", "scale": 1.0, "respawn": 8.0, "drops": [{"item_id": "food_pumpkin", "chance": 0.30, "min_qty": 1, "max_qty": 1}, {"item_id": "potion_l", "chance": 0.20, "min_qty": 1, "max_qty": 1}, {"item_id": "monster_essence", "chance": 0.30, "min_qty": 1, "max_qty": 1}]},
		{"id": "skeleton_guard", "name": "Ruin Skeleton", "zone": "StarlightRuins", "lv": 68, "mb": false, "boss": false, "hp": 5400, "atk": 245, "def": 95, "exp": 7900, "gold": 510, "sc": 0, "scc": 0.0, "model": "skeleton.glb", "scale": 1.05, "respawn": 8.0, "drops": [{"item_id": "potion_l", "chance": 0.25, "min_qty": 1, "max_qty": 1}, {"item_id": "egg_dragon", "chance": 0.02, "min_qty": 1, "max_qty": 1}, {"item_id": "starlight_stone", "chance": 0.25, "min_qty": 1, "max_qty": 2}]},
		{"id": "drake_boss", "name": "Starlight Drake", "zone": "StarlightRuins", "lv": 80, "mb": false, "boss": true, "hp": 28000, "atk": 340, "def": 125, "exp": 42000, "gold": 3200, "sc": 60, "scc": 1.0, "model": "dragon.glb", "scale": 1.6, "respawn": 90.0, "drops": [{"item_id": "egg_dragon", "chance": 0.40, "min_qty": 1, "max_qty": 1}, {"item_id": "starlight_core", "chance": 0.70, "min_qty": 1, "max_qty": 2}]},
		{"id": "bat_astral", "name": "Astral Wraith Bat", "zone": "AstralSanctum", "lv": 86, "mb": false, "boss": false, "hp": 8800, "atk": 335, "def": 132, "exp": 14500, "gold": 850, "sc": 3, "scc": 0.15, "model": "bat.glb", "scale": 1.15, "respawn": 8.0, "drops": [{"item_id": "potion_l", "chance": 0.30, "min_qty": 1, "max_qty": 1}, {"item_id": "egg_pegasus", "chance": 0.04, "min_qty": 1, "max_qty": 1}]},
		{"id": "skeleton_lord", "name": "Ancient Ruin Lord", "zone": "AstralSanctum", "lv": 94, "mb": true, "boss": false, "hp": 18500, "atk": 410, "def": 160, "exp": 24000, "gold": 1450, "sc": 15, "scc": 0.5, "model": "skeleton_lord.glb", "scale": 1.15, "respawn": 20.0, "drops": [{"item_id": "potion_l", "chance": 0.35, "min_qty": 1, "max_qty": 1}, {"item_id": "egg_dragon", "chance": 0.05, "min_qty": 1, "max_qty": 1}, {"item_id": "starlight_core", "chance": 0.35, "min_qty": 1, "max_qty": 1}]},
		{"id": "dragon_boss", "name": "Celestial Starlight Dragon", "zone": "AstralSanctum", "lv": 100, "mb": false, "boss": true, "hp": 65000, "atk": 520, "def": 195, "exp": 95000, "gold": 8500, "sc": 150, "scc": 1.0, "model": "dragon_celestial.glb", "scale": 1.8, "respawn": 90.0, "drops": [{"item_id": "egg_dragon", "chance": 0.75, "min_qty": 1, "max_qty": 1}, {"item_id": "starlight_crown", "chance": 1.0, "min_qty": 1, "max_qty": 1}, {"item_id": "gem_diamond", "chance": 0.60, "min_qty": 1, "max_qty": 1}]},
		# --- 2 Expansion Biome Base Monsters ---
		{"id": "puglin_oasis", "name": "Oasis Puglin", "zone": "SuncoastOasis", "lv": 26, "mb": false, "boss": false, "hp": 860, "atk": 74, "def": 28, "exp": 980, "gold": 120, "sc": 0, "scc": 0.0, "model": "puglin.glb", "scale": 1.0, "respawn": 8.0, "drops": [{"item_id": "starlight_stone", "chance": 0.20, "min_qty": 1, "max_qty": 1}, {"item_id": "monster_essence", "chance": 0.25, "min_qty": 1, "max_qty": 1}]},
		{"id": "imp_amber", "name": "Amber Fire Imp", "zone": "AmberGrove", "lv": 42, "mb": false, "boss": false, "hp": 1980, "atk": 136, "def": 48, "exp": 2650, "gold": 210, "sc": 0, "scc": 0.0, "model": "imp.glb", "scale": 1.0, "respawn": 8.0, "drops": [{"item_id": "starlight_stone", "chance": 0.22, "min_qty": 1, "max_qty": 1}, {"item_id": "gem_ruby", "chance": 0.08, "min_qty": 1, "max_qty": 1}]},
		# --- 10 Fierce Elite Monster Variants (Side Quest, Dungeon & Bounty Targets!) ---
		{"id": "slime_crimson", "name": "Crimson Slime Elite", "zone": "SlimeCavern", "lv": 10, "mb": true, "boss": false, "hp": 680, "atk": 32, "def": 12, "exp": 620, "gold": 120, "sc": 5, "scc": 0.5, "model": "slime_crimson.glb", "scale": 1.0, "respawn": 30.0, "drops": [{"item_id": "starlight_stone", "chance": 0.60, "min_qty": 1, "max_qty": 2}, {"item_id": "monster_essence", "chance": 0.80, "min_qty": 1, "max_qty": 2}]},
		{"id": "rat_shadow", "name": "Shadow Rat Elite", "zone": "SunnyMeadow", "lv": 19, "mb": true, "boss": false, "hp": 1800, "atk": 68, "def": 24, "exp": 1950, "gold": 280, "sc": 8, "scc": 0.8, "model": "rat_shadow.glb", "scale": 1.0, "respawn": 35.0, "drops": [{"item_id": "starlight_stone", "chance": 0.70, "min_qty": 1, "max_qty": 2}, {"item_id": "gem_topaz", "chance": 0.20, "min_qty": 1, "max_qty": 1}]},
		{"id": "frog_venom", "name": "Venom Frog Elite", "zone": "ShroomForest", "lv": 36, "mb": true, "boss": false, "hp": 4600, "atk": 135, "def": 50, "exp": 5800, "gold": 560, "sc": 12, "scc": 0.8, "model": "frog_venom.glb", "scale": 1.0, "respawn": 35.0, "drops": [{"item_id": "starlight_stone", "chance": 0.75, "min_qty": 2, "max_qty": 3}, {"item_id": "gem_emerald", "chance": 0.20, "min_qty": 1, "max_qty": 1}]},
		{"id": "snake_flame", "name": "Flame Viper Elite", "zone": "AmberGrove", "lv": 44, "mb": true, "boss": false, "hp": 7200, "atk": 168, "def": 62, "exp": 9200, "gold": 840, "sc": 15, "scc": 1.0, "model": "snake_flame.glb", "scale": 1.0, "respawn": 40.0, "drops": [{"item_id": "protection_scroll", "chance": 0.25, "min_qty": 1, "max_qty": 1}, {"item_id": "gem_ruby", "chance": 0.25, "min_qty": 1, "max_qty": 1}]},
		{"id": "wasp_crimson", "name": "Crimson Wasp Elite", "zone": "ShroomForest", "lv": 48, "mb": true, "boss": false, "hp": 8400, "atk": 185, "def": 66, "exp": 11000, "gold": 960, "sc": 18, "scc": 1.0, "model": "wasp_crimson.glb", "scale": 1.0, "respawn": 40.0, "drops": [{"item_id": "dungeon_key", "chance": 0.50, "min_qty": 1, "max_qty": 1}, {"item_id": "starlight_stone", "chance": 0.80, "min_qty": 2, "max_qty": 4}]},
		{"id": "snake_boss_abyss", "name": "Abyss Viper Sovereign", "zone": "ViperCrypt", "lv": 56, "mb": false, "boss": true, "hp": 18500, "atk": 248, "def": 88, "exp": 26000, "gold": 2100, "sc": 40, "scc": 1.0, "model": "snake_boss_abyss.glb", "scale": 1.15, "respawn": 60.0, "drops": [{"item_id": "protection_scroll", "chance": 0.45, "min_qty": 1, "max_qty": 1}, {"item_id": "gem_sapphire", "chance": 0.40, "min_qty": 1, "max_qty": 1}]},
		{"id": "bat_blood", "name": "Blood Bat Elite", "zone": "StarlightRuins", "lv": 64, "mb": true, "boss": false, "hp": 14000, "atk": 255, "def": 96, "exp": 19500, "gold": 1550, "sc": 22, "scc": 1.0, "model": "bat_blood.glb", "scale": 1.0, "respawn": 45.0, "drops": [{"item_id": "egg_pegasus", "chance": 0.12, "min_qty": 1, "max_qty": 1}, {"item_id": "starlight_stone", "chance": 0.85, "min_qty": 3, "max_qty": 4}]},
		{"id": "spider_frost", "name": "Frost Spider Elite", "zone": "FrostpeakPass", "lv": 68, "mb": true, "boss": false, "hp": 16800, "atk": 278, "def": 108, "exp": 23000, "gold": 1800, "sc": 25, "scc": 1.0, "model": "spider_frost.glb", "scale": 1.0, "respawn": 45.0, "drops": [{"item_id": "protection_scroll", "chance": 0.35, "min_qty": 1, "max_qty": 1}, {"item_id": "gem_sapphire", "chance": 0.30, "min_qty": 1, "max_qty": 1}]},
		{"id": "puglin_berserker", "name": "Puglin Berserker Elite", "zone": "CelestialCitadel", "lv": 78, "mb": true, "boss": false, "hp": 24000, "atk": 345, "def": 130, "exp": 34000, "gold": 2700, "sc": 35, "scc": 1.0, "model": "puglin_berserker.glb", "scale": 1.05, "respawn": 50.0, "drops": [{"item_id": "starlight_core", "chance": 0.55, "min_qty": 1, "max_qty": 2}, {"item_id": "gem_ruby", "chance": 0.35, "min_qty": 1, "max_qty": 1}]},
		{"id": "imp_overlord", "name": "Imp Overlord Elite", "zone": "AstralSanctum", "lv": 88, "mb": true, "boss": false, "hp": 32000, "atk": 415, "def": 158, "exp": 46000, "gold": 3800, "sc": 45, "scc": 1.0, "model": "imp_overlord.glb", "scale": 1.1, "respawn": 60.0, "drops": [{"item_id": "starlight_core", "chance": 0.75, "min_qty": 1, "max_qty": 2}, {"item_id": "gem_diamond", "chance": 0.25, "min_qty": 1, "max_qty": 1}]},
	]

	for s: Dictionary in specs:
		var md: MonsterData = MonsterData.new()
		md.id = s["id"]
		md.display_name = s["name"]
		md.zone_id = s["zone"]
		md.level = s["lv"]
		md.is_mini_boss = s["mb"]
		md.is_boss = s["boss"]
		md.max_hp = s["hp"]
		md.atk = s["atk"]
		md.def = s["def"]
		md.exp_reward = s["exp"]
		md.gold_reward = s["gold"]
		md.starlight_coins_reward = s["sc"]
		md.starlight_coins_chance = s["scc"]
		md.model_path = MONSTER_DIR + s["model"]
		md.model_scale = s["scale"]
		md.respawn_time = s["respawn"]
		var drop_arr: Array[Dictionary] = []
		for d: Dictionary in s["drops"]:
			drop_arr.append(d)
		md.drops = drop_arr
		_save(md, "res://data/monsters/%s.tres" % md.id)
	return specs.size()


func _gen_pets() -> int:
	# 4 Universal Cute Pet & Mount Lines (Starlight Bird, Starlight Pegasus, Moon Wing Bat, Luna Drake)
	var specs: Array[Dictionary] = [
		{
			"id": "pet_bird", "name": "Starlight Bird", "theme": "Tank / Heal",
			"egg": "egg_bird", "price": 250, "stat": "hp_vit", "base_pct": 0.06, "max_pct": 0.24,
			"pdesc": "+6% -> +24% Max HP & VIT (Universal semua Job)",
			"sname": "Feather Heal", "sdesc": "Pulihkan 12% Max HP Player setiap 10 detik saat combat.",
			"sfx": {"heal_max_hp_pct": 0.12},
			"stages": ["Starlight Chick", "Sky Griffon Bird", "Celestial Starlight Phoenix"],
			"models": [PET_DIR + "pet_bird_t1.glb", PET_DIR + "pet_bird_t2.glb", PET_DIR + "pet_bird_t3.glb"],
			"motion": "hover",
		},
		{
			"id": "pet_pegasus", "name": "Starlight Pegasus", "theme": "Balanced / Aura",
			"egg": "egg_pegasus", "price": 2500, "stat": "all_stats", "base_pct": 0.05, "max_pct": 0.24,
			"pdesc": "+5% -> +24% All Stats & Move Speed (Universal semua Job)",
			"sname": "Celestial Gallop", "sdesc": "Memberi aura bintang (+15% Attack & +15% Move Speed) selama 6 detik.",
			"sfx": {"atk_pct": 0.15, "move_speed_pct": 0.15, "duration": 6.0},
			"stages": ["Baby Starlight Pony", "Sky Wing Pegasus", "Celestial Alicorn Pegasus"],
			"models": [PET_DIR + "pet_pegasus_t1.glb", PET_DIR + "pet_pegasus_t2.glb", PET_DIR + "pet_pegasus_t3.glb"],
			"motion": "hover",
		},
		{
			"id": "pet_bat", "name": "Moon Wing", "theme": "Speed / Crit",
			"egg": "egg_bat", "price": 1200, "stat": "agi_crit", "base_pct": 0.05, "max_pct": 0.22,
			"pdesc": "+5% -> +22% AGI & Crit Rate (Universal semua Job)",
			"sname": "Sonic Spark", "sdesc": "Serangan sihir ringan + Buff Move Speed selama 4 detik.",
			"sfx": {"magic_mult": 1.1, "move_speed_pct": 0.15, "duration": 4.0},
			"stages": ["Baby Pastel Bat", "Winged Star Bat", "Radiant Astral Wing"],
			"models": [PET_DIR + "pet_bat_t1.glb", PET_DIR + "pet_bat_t2.glb", PET_DIR + "pet_bat_t3.glb"],
			"motion": "hover",
		},
		{
			"id": "pet_dragon", "name": "Luna Drake", "theme": "Offense",
			"egg": "egg_dragon", "price": 4000, "stat": "patk_matk", "base_pct": 0.06, "max_pct": 0.26,
			"pdesc": "+6% -> +26% PATK & MATK (Universal semua Job)",
			"sname": "Star Breath", "sdesc": "Semburan napas bintang AoE di depan Pet.",
			"sfx": {"aoe_radius": 3.5, "magic_mult": 1.5},
			"stages": ["Tiny Hatchling Drake", "Sky Wing Drake", "Majestic Starlight Dragon"],
			"models": [PET_DIR + "pet_dragon_t1.glb", PET_DIR + "pet_dragon_t2.glb", PET_DIR + "pet_dragon_t3.glb"],
			"motion": "hover",
		},
	]

	for s: Dictionary in specs:
		var pd: PetData = PetData.new()
		pd.id = s["id"]
		pd.display_name = s["name"]
		pd.theme = s["theme"]
		pd.allowed_jobs = []
		pd.egg_item_id = s["egg"]
		pd.shop_price_gold = s["price"]
		pd.passive_stat_type = s["stat"]
		pd.passive_base_pct = s["base_pct"]
		pd.passive_max_pct = s["max_pct"]
		pd.passive_description = s["pdesc"]
		pd.active_skill_name = s["sname"]
		pd.active_skill_description = s["sdesc"]
		pd.active_skill_effects = s["sfx"]
		var st_names: Array[String] = []
		for n: String in s["stages"]:
			st_names.append(n)
		pd.stage_names = st_names
		var st_models: Array[String] = []
		for m: String in s["models"]:
			st_models.append(m)
		pd.stage_model_paths = st_models
		pd.mount_motion_style = s["motion"]
		_save(pd, "res://data/pets/%s.tres" % pd.id)
	return specs.size()


func _gen_items() -> int:
	var specs: Array[Dictionary] = [
		{"id": "potion_s", "name": "HP Potion (S)", "cat": "potion", "price": 40, "sell": 15, "model": ITEM_DIR + "potion_s.glb", "fx": {"heal_hp": 120, "cooldown": 5.0}, "desc": "Memulihkan 120 HP secara instan."},
		{"id": "potion_m", "name": "HP Potion (M)", "cat": "potion", "price": 140, "sell": 50, "model": ITEM_DIR + "potion_m.glb", "fx": {"heal_hp": 450, "cooldown": 5.0}, "desc": "Memulihkan 450 HP secara instan."},
		{"id": "potion_l", "name": "HP Potion (L)", "cat": "potion", "price": 420, "sell": 150, "model": ITEM_DIR + "potion_l.glb", "fx": {"heal_hp": 1600, "cooldown": 5.0}, "desc": "Memulihkan 1.600 HP secara instan."},
		{"id": "food_apple", "name": "Starlight Apple", "cat": "pet_food", "price": 25, "sell": 10, "model": ITEM_DIR + "food_apple.glb", "fx": {"hunger": 35, "affinity": 5}, "desc": "Makanan Pet manis (+35 Hunger, +5% Affinity)."},
		{"id": "food_carrot", "name": "Crunchy Carrot", "cat": "pet_food", "price": 30, "sell": 12, "model": ITEM_DIR + "food_carrot.glb", "fx": {"hunger": 35, "affinity": 5}, "desc": "Wortel segar favorit Pet (+35 Hunger, +5% Affinity)."},
		{"id": "food_berries", "name": "Forest Berries", "cat": "pet_food", "price": 45, "sell": 18, "model": ITEM_DIR + "food_berries.glb", "fx": {"hunger": 40, "affinity": 6}, "desc": "Beri hutan wangi (+40 Hunger, +6% Affinity)."},
		{"id": "food_pumpkin", "name": "Golden Pumpkin", "cat": "pet_food", "price": 75, "sell": 30, "model": ITEM_DIR + "food_pumpkin.glb", "fx": {"hunger": 50, "affinity": 8}, "desc": "Labu emas spesial (+50 Hunger, +8% Affinity)."},
		{"id": "egg_bird", "name": "Starlight Bird Egg", "cat": "pet_egg", "price": 250, "sell": 80, "model": ITEM_DIR + "pet_egg.glb", "fx": {"pet_id": "pet_bird"}, "desc": "Telur kuning hangat yang menetas menjadi Starlight Bird lucu."},
		{"id": "egg_pegasus", "name": "Starlight Pegasus Egg", "cat": "pet_egg", "price": 2500, "sell": 800, "model": ITEM_DIR + "pet_egg.glb", "fx": {"pet_id": "pet_pegasus"}, "desc": "Telur mutiara bersayap yang menetas menjadi Starlight Pegasus."},
		{"id": "egg_bat", "name": "Moon Wing Egg", "cat": "pet_egg", "price": 1200, "sell": 400, "model": ITEM_DIR + "pet_egg.glb", "fx": {"pet_id": "pet_bat"}, "desc": "Telur ungu berkilau yang menetas menjadi Moon Wing."},
		{"id": "egg_dragon", "name": "Luna Drake Egg", "cat": "pet_egg", "price": 4000, "sell": 1200, "model": ITEM_DIR + "pet_egg.glb", "fx": {"pet_id": "pet_dragon"}, "desc": "Telur langka cahaya bintang yang menetas menjadi Luna Drake."},
		{"id": "scroll_stat_reset", "name": "Stat Reset Scroll", "cat": "scroll", "price": 1000, "sell": 250, "model": ITEM_DIR + "reset_scroll.glb", "fx": {"action": "reset_stats"}, "desc": "Mengembalikan seluruh Stat Point bebas untuk dialokasikan ulang."},
		{"id": "scroll_job_reset", "name": "Job Branch Reset Scroll", "cat": "scroll", "price": 5000, "sell": 1000, "model": ITEM_DIR + "reset_scroll.glb", "fx": {"action": "reset_job_branch"}, "desc": "Berpindah cabang Job dalam Base Job yang sama tanpa kehilangan level."},
		{"id": "starlight_crown", "name": "Starlight Crown", "cat": "cosmetic", "price": 0, "sell": 5000, "model": ITEM_DIR + "starlight_gems.glb", "fx": {"cosmetic_slot": "head"}, "desc": "Mahkota kehormatan dari Celestial Starlight Dragon (Lv. 100)."},
		# --- 10 SDD v3.0 Enhance, Craft, Dungeon & Socket Gem Items ---
		{"id": "starlight_stone", "name": "Starlight Stone", "cat": "material", "price": 200, "sell": 60, "model": ITEM_DIR + "starlight_stone.glb", "fx": {"enhance_tier": 1}, "desc": "Batu tempa berkilau untuk upgrade senjata & armor (+1 s/d +7)."},
		{"id": "starlight_core", "name": "Starlight Core", "cat": "material", "price": 1800, "sell": 500, "model": ITEM_DIR + "starlight_core.glb", "fx": {"enhance_tier": 2}, "desc": "Inti energi kosmik untuk tempa tingkat tinggi (+8 s/d +10) & craft Mythic."},
		{"id": "protection_scroll", "name": "Blessed Protection Scroll", "cat": "scroll", "price": 1200, "sell": 300, "model": ITEM_DIR + "protection_scroll.glb", "fx": {"prevent_downgrade": true}, "desc": "Melindungi senjata agar tidak turun level saat gagal tempa (+4 ke atas)."},
		{"id": "dungeon_key", "name": "Starlight Dungeon Key", "cat": "key", "price": 600, "sell": 150, "model": ITEM_DIR + "dungeon_key.glb", "fx": {"unlock_dungeon": true}, "desc": "Kunci emas kuno untuk memasuki Instanced Dungeon & membuka peti harta."},
		{"id": "monster_essence", "name": "Monster Essence", "cat": "material", "price": 80, "sell": 25, "model": ITEM_DIR + "monster_essence.glb", "fx": {"craft_essence": 1}, "desc": "Intisari monster untuk crafting Blacksmith & riset Pemerintah SunnyHarbor."},
		{"id": "gem_ruby", "name": "Ruby Socket Gem", "cat": "gem", "price": 1500, "sell": 400, "model": ITEM_DIR + "gem_ruby.glb", "fx": {"patk": 25}, "desc": "Batu permata merah untuk socket senjata/gear (+25 PATK)."},
		{"id": "gem_sapphire", "name": "Sapphire Socket Gem", "cat": "gem", "price": 1500, "sell": 400, "model": ITEM_DIR + "gem_sapphire.glb", "fx": {"matk": 25}, "desc": "Batu permata biru untuk socket senjata/gear (+25 MATK)."},
		{"id": "gem_emerald", "name": "Emerald Socket Gem", "cat": "gem", "price": 1500, "sell": 400, "model": ITEM_DIR + "gem_emerald.glb", "fx": {"agi": 8, "crit_rate": 4.0}, "desc": "Batu permata hijau untuk socket gear (+8 AGI, +4% Crit Rate)."},
		{"id": "gem_topaz", "name": "Topaz Socket Gem", "cat": "gem", "price": 1500, "sell": 400, "model": ITEM_DIR + "gem_topaz.glb", "fx": {"max_hp": 180, "def": 15}, "desc": "Batu permata kuning untuk socket armor (+180 Max HP, +15 DEF)."},
		{"id": "gem_diamond", "name": "Starlight Diamond", "cat": "gem", "price": 5000, "sell": 1500, "model": ITEM_DIR + "gem_diamond.glb", "fx": {"all_stats": 10, "exp_pct": 0.08}, "desc": "Berlian kosmik langka untuk socket gear (+10 All Stats, +8% EXP)."},
	]

	for s: Dictionary in specs:
		var it: ItemData = ItemData.new()
		it.id = s["id"]
		it.display_name = s["name"]
		it.category = s["cat"]
		it.price_gold = s["price"]
		it.sell_gold = s["sell"]
		it.model_path = s["model"]
		it.effects = s["fx"]
		it.description = s["desc"]
		_save(it, "res://data/items/%s.tres" % it.id)
	return specs.size()


func _gen_quests() -> int:
	# Full-Scale Lv. 1 -> Lv. 100 Quest System: 50 Quests (20 Main + 18 Side + 12 Daily Repeatable)
	var specs: Array[Dictionary] = [
		# =========================================================================
		# A. MAIN QUESTS (20 Chapters: Lv. 1 -> Lv. 100, Chain Progression!)
		# =========================================================================
		{
			"id": "mq_01_arrival_forest", "name": "Ch.1: Pendatang Baru di Dunia Starlight", "cat": "main", "issuer": "story",
			"npc": "npc_forest_guide", "zone": "StarlightForest", "lv": 1, "rlv": 1, "prereq": "", "rep": false,
			"desc": "Bicara dengan Pemandu Hutan di StarlightForest, kalahkan 3 Blue Slime, lalu berjalan menuju gerbang Kota SunnyHarbor.",
			"obj": [{"type": "kill", "target_id": "slime_blue", "required": 3}, {"type": "visit", "target_id": "SunnyHarbor", "required": 1}],
			"exp": 180, "gold": 150, "sc": 0, "gexp": 20, "grep": 10, "items": [{"item_id": "egg_bird", "qty": 1}],
			"grank": "", "title": "", "unlock": "SunnyHarbor", "tier": 0,
		},
		{
			"id": "mq_02_citizen_register", "name": "Ch.2: Registrasi Warga Baru SunnyHarbor", "cat": "main", "issuer": "government",
			"npc": "npc_governor", "zone": "SunnyHarbor", "lv": 4, "rlv": 4, "prereq": "mq_01_arrival_forest", "rep": false,
			"desc": "Lapor ke Pejabat Pemerintah di Balai Kota SunnyHarbor dan daftarkan dirimu sebagai petualang resmi di Balai Guild.",
			"obj": [{"type": "talk", "target_id": "npc_governor", "required": 1}, {"type": "talk", "target_id": "npc_guild_receptionist", "required": 1}],
			"exp": 320, "gold": 220, "sc": 20, "gexp": 30, "grep": 40, "items": [{"item_id": "potion_s", "qty": 3}],
			"grank": "E", "title": "Citizen", "unlock": "SunnyMeadow", "tier": 0,
		},
		{
			"id": "mq_03_forest_threat", "name": "Ch.3: Gangguan di Hutan Starlight", "cat": "main", "issuer": "guild",
			"npc": "npc_guild_receptionist", "zone": "StarlightForest", "lv": 8, "rlv": 8, "prereq": "mq_02_citizen_register", "rep": false,
			"desc": "Balai Guild menerima laporan monster agresif. Kalahkan 6 Forest Frog dan 1 Crimson Slime Elite di pinggiran hutan.",
			"obj": [{"type": "kill", "target_id": "frog_forest", "required": 6}, {"type": "kill", "target_id": "slime_crimson", "required": 1}],
			"exp": 750, "gold": 350, "sc": 10, "gexp": 60, "grep": 15, "items": [{"item_id": "starlight_stone", "qty": 2}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "mq_04_meadow_patrol", "name": "Ch.4: Patroli Padang Rumput SunnyMeadow", "cat": "main", "issuer": "government",
			"npc": "npc_governor", "zone": "SunnyMeadow", "lv": 12, "rlv": 12, "prereq": "mq_03_forest_threat", "rep": false,
			"desc": "Amankan jalur pertanian SunnyMeadow dengan mengalahkan 8 Meadow Frog dan 4 Field Rat.",
			"obj": [{"type": "kill", "target_id": "frog_meadow", "required": 8}, {"type": "kill", "target_id": "rat_field", "required": 4}],
			"exp": 1600, "gold": 500, "sc": 15, "gexp": 50, "grep": 60, "items": [{"item_id": "potion_s", "qty": 4}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "mq_05_blacksmith_call", "name": "Ch.5: Api Pertama di Landasan Tempa", "cat": "main", "issuer": "story",
			"npc": "npc_blacksmith", "zone": "SunnyHarbor", "lv": 16, "rlv": 16, "prereq": "mq_04_meadow_patrol", "rep": false,
			"desc": "Kumpulkan 3 Monster Essence dan tempa senjatamu hingga +2 di Blacksmith untuk bersiap menghadapi ujian Tier 2.",
			"obj": [{"type": "deliver", "target_id": "monster_essence", "required": 3}, {"type": "enhance", "target_id": "weapon_plus_2", "required": 1}],
			"exp": 2400, "gold": 650, "sc": 15, "gexp": 70, "grep": 20, "items": [{"item_id": "starlight_stone", "qty": 3}, {"item_id": "gem_ruby", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "q3_tier2", "name": "Ch.6: Kontrak Padang Rumput & Ujian Job Tier 2", "cat": "main", "issuer": "guild",
			"npc": "npc_guild_master", "zone": "SunnyMeadow", "lv": 20, "rlv": 20, "prereq": "mq_05_blacksmith_call", "rep": false,
			"desc": "Capai Lv. 20 lalu kalahkan 8 Field Rat & 1 King Slime di SunnyMeadow untuk lulus ujian naik ke Tier 2 Job!",
			"obj": [{"type": "kill", "target_id": "rat_field", "required": 8}, {"type": "kill", "target_id": "slime_king", "required": 1}],
			"exp": 4500, "gold": 900, "sc": 20, "gexp": 150, "grep": 30, "items": [{"item_id": "dungeon_key", "qty": 1}],
			"grank": "D", "title": "", "unlock": "ShroomForest", "tier": 2,
		},
		{
			"id": "mq_07_slime_cavern_seal", "name": "Ch.7: Misteri Gua Slime (Dungeon I)", "cat": "main", "issuer": "government",
			"npc": "npc_town_guard", "zone": "SlimeCavern", "lv": 25, "rlv": 25, "prereq": "q3_tier2", "rep": false,
			"desc": "Masuki Dungeon Slime Cavern dan hentikan penyebaran 2 Crimson Slime Elite yang mengancam mata air kota.",
			"obj": [{"type": "kill", "target_id": "slime_crimson", "required": 2}],
			"exp": 6500, "gold": 1200, "sc": 25, "gexp": 100, "grep": 80, "items": [{"item_id": "starlight_stone", "qty": 3}],
			"grank": "", "title": "", "unlock": "SuncoastOasis", "tier": 0,
		},
		{
			"id": "mq_08_shroom_outpost", "name": "Ch.8: Pos Perbatasan Hutan Jamur", "cat": "main", "issuer": "story",
			"npc": "npc_hunter_master", "zone": "ShroomForest", "lv": 30, "rlv": 30, "prereq": "mq_07_slime_cavern_seal", "rep": false,
			"desc": "Buka jalur pos pengintai di ShroomForest dengan mengalahkan 10 Forest Snake lalu lapor ke Hunter Master.",
			"obj": [{"type": "kill", "target_id": "snake_green", "required": 10}, {"type": "talk", "target_id": "npc_hunter_master", "required": 1}],
			"exp": 9500, "gold": 1450, "sc": 20, "gexp": 120, "grep": 40, "items": [{"item_id": "potion_m", "qty": 4}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "mq_09_shroom_patrol", "name": "Ch.9: Pengamanan Jalur Hutan Jamur", "cat": "main", "issuer": "government",
			"npc": "npc_governor", "zone": "ShroomForest", "lv": 36, "rlv": 36, "prereq": "mq_08_shroom_outpost", "rep": false,
			"desc": "Misi resmi Pemerintah: kalahkan 10 Shroom Spider & 1 Venom Frog Elite untuk mengamankan jalur perdagangan.",
			"obj": [{"type": "kill", "target_id": "spider_shroom", "required": 10}, {"type": "kill", "target_id": "frog_venom", "required": 1}],
			"exp": 14000, "gold": 1900, "sc": 35, "gexp": 120, "grep": 140, "items": [{"item_id": "potion_m", "qty": 4}],
			"grank": "C", "title": "City Guardian", "unlock": "AmberGrove", "tier": 0,
		},
		{
			"id": "mq_10_amber_flames", "name": "Ch.10: Bara Api di Hutan Musim Gugur", "cat": "main", "issuer": "guild",
			"npc": "npc_arena_captain", "zone": "AmberGrove", "lv": 43, "rlv": 43, "prereq": "mq_09_shroom_patrol", "rep": false,
			"desc": "Hutan AmberGrove membara oleh serbuan monster api! Kalahkan 10 Amber Fire Imp & 1 Flame Viper Elite.",
			"obj": [{"type": "kill", "target_id": "imp_amber", "required": 10}, {"type": "kill", "target_id": "snake_flame", "required": 1}],
			"exp": 20000, "gold": 2400, "sc": 25, "gexp": 180, "grep": 60, "items": [{"item_id": "starlight_stone", "qty": 4}, {"item_id": "protection_scroll", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "q5_tier3", "name": "Ch.11: Perburuan Alpha Viper & Ujian Tier 3", "cat": "main", "issuer": "guild",
			"npc": "npc_guild_master", "zone": "ShroomForest", "lv": 50, "rlv": 50, "prereq": "mq_10_amber_flames", "rep": false,
			"desc": "Capai Lv. 50 lalu kalahkan 12 Giant Wasp & 1 Alpha Viper di ShroomForest untuk naik ke Tier 3 Master Job!",
			"obj": [{"type": "kill", "target_id": "wasp_giant", "required": 12}, {"type": "kill", "target_id": "snake_boss", "required": 1}],
			"exp": 28000, "gold": 3000, "sc": 35, "gexp": 260, "grep": 80, "items": [{"item_id": "dungeon_key", "qty": 1}],
			"grank": "B", "title": "", "unlock": "StarlightRuins", "tier": 3,
		},
		{
			"id": "mq_12_viper_crypt_raid", "name": "Ch.12: Ekspedisi Kripta Viper (Dungeon II)", "cat": "main", "issuer": "government",
			"npc": "npc_arcane_elder", "zone": "ViperCrypt", "lv": 56, "rlv": 56, "prereq": "q5_tier3", "rep": false,
			"desc": "Masuki Dungeon Viper Crypt bersama segel sihir Arcane Elder dan tumbangkan Abyss Viper Sovereign.",
			"obj": [{"type": "kill", "target_id": "snake_boss_abyss", "required": 1}],
			"exp": 34000, "gold": 3600, "sc": 45, "gexp": 200, "grep": 150, "items": [{"item_id": "protection_scroll", "qty": 1}, {"item_id": "gem_sapphire", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "mq_13_ruins_expedition", "name": "Ch.13: Ekspedisi Reruntuhan Bintang", "cat": "main", "issuer": "government",
			"npc": "npc_governor", "zone": "StarlightRuins", "lv": 62, "rlv": 62, "prereq": "mq_12_viper_crypt_raid", "rep": false,
			"desc": "Misi resmi Pemerintah: kalahkan 12 Starlight Bat & 1 Blood Bat Elite di StarlightRuins untuk gelar Royal Protector.",
			"obj": [{"type": "kill", "target_id": "bat_star", "required": 12}, {"type": "kill", "target_id": "bat_blood", "required": 1}],
			"exp": 44000, "gold": 4400, "sc": 50, "gexp": 220, "grep": 220, "items": [{"item_id": "potion_l", "qty": 4}],
			"grank": "", "title": "Royal Protector", "unlock": "FrostpeakPass", "tier": 0,
		},
		{
			"id": "mq_14_frostpeak_trial", "name": "Ch.14: Badai Es di Puncak Frostpeak", "cat": "main", "issuer": "guild",
			"npc": "npc_hunter_master", "zone": "FrostpeakPass", "lv": 68, "rlv": 68, "prereq": "mq_13_ruins_expedition", "rep": false,
			"desc": "Hawa dingin aneh menyelimuti FrostpeakPass. Kalahkan 10 Ruin Skeleton & 1 Frost Spider Elite.",
			"obj": [{"type": "kill", "target_id": "skeleton_guard", "required": 10}, {"type": "kill", "target_id": "spider_frost", "required": 1}],
			"exp": 56000, "gold": 5200, "sc": 40, "gexp": 280, "grep": 100, "items": [{"item_id": "starlight_stone", "qty": 5}, {"item_id": "gem_emerald", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "mq_15_skeleton_citadel", "name": "Ch.15: Pecahkan Segel Kuil Malam", "cat": "main", "issuer": "story",
			"npc": "npc_tower_wizard", "zone": "StarlightRuins", "lv": 74, "rlv": 74, "prereq": "mq_14_frostpeak_trial", "rep": false,
			"desc": "Bantu Tower Wizard memecahkan segel kuno dengan mengalahkan 15 Ruin Skeleton & 1 Ancient Ruin Lord.",
			"obj": [{"type": "kill", "target_id": "skeleton_guard", "required": 15}, {"type": "kill", "target_id": "skeleton_lord", "required": 1}],
			"exp": 68000, "gold": 6000, "sc": 45, "gexp": 300, "grep": 120, "items": [{"item_id": "starlight_core", "qty": 1}, {"item_id": "potion_l", "qty": 4}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "q7_tier4", "name": "Ch.16: Ujian Kebangkitan Starlight (Tier 4)", "cat": "main", "issuer": "guild",
			"npc": "npc_guild_master", "zone": "StarlightRuins", "lv": 80, "rlv": 80, "prereq": "mq_15_skeleton_citadel", "rep": false,
			"desc": "Capai Lv. 80 lalu kalahkan 15 Ruin Skeleton & 1 Starlight Drake di StarlightRuins untuk naik ke Tier 4 Ascended Job!",
			"obj": [{"type": "kill", "target_id": "skeleton_guard", "required": 15}, {"type": "kill", "target_id": "drake_boss", "required": 1}],
			"exp": 82000, "gold": 7200, "sc": 60, "gexp": 450, "grep": 150, "items": [{"item_id": "starlight_core", "qty": 1}],
			"grank": "A", "title": "", "unlock": "AstralSanctum", "tier": 4,
		},
		{
			"id": "mq_17_astral_gateway", "name": "Ch.17: Gerbang Suci AstralSanctum", "cat": "main", "issuer": "government",
			"npc": "npc_governor", "zone": "AstralSanctum", "lv": 85, "rlv": 85, "prereq": "q7_tier4", "rep": false,
			"desc": "Masuki AstralSanctum dan bersihkan 12 Astral Wraith Bat serta 1 Imp Overlord Elite yang menjaga gerbang langit.",
			"obj": [{"type": "kill", "target_id": "bat_astral", "required": 12}, {"type": "kill", "target_id": "imp_overlord", "required": 1}],
			"exp": 98000, "gold": 8500, "sc": 65, "gexp": 380, "grep": 260, "items": [{"item_id": "starlight_core", "qty": 1}, {"item_id": "dungeon_key", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "mq_18_citadel_vanguard", "name": "Ch.18: Penaklukan Benteng Langit (Dungeon III)", "cat": "main", "issuer": "guild",
			"npc": "npc_arena_captain", "zone": "CelestialCitadel", "lv": 90, "rlv": 90, "prereq": "mq_17_astral_gateway", "rep": false,
			"desc": "Serbu Dungeon Celestial Citadel! Kalahkan 2 Ancient Ruin Lord & 1 Puglin Berserker Elite.",
			"obj": [{"type": "kill", "target_id": "skeleton_lord", "required": 2}, {"type": "kill", "target_id": "puglin_berserker", "required": 1}],
			"exp": 120000, "gold": 10500, "sc": 75, "gexp": 500, "grep": 200, "items": [{"item_id": "starlight_core", "qty": 2}, {"item_id": "protection_scroll", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "mq_19_ancient_guardians", "name": "Ch.19: Penjaga Terakhir Bintang", "cat": "main", "issuer": "story",
			"npc": "npc_arcane_elder", "zone": "AstralSanctum", "lv": 95, "rlv": 95, "prereq": "mq_18_citadel_vanguard", "rep": false,
			"desc": "Hancurkan barisan terakhir sebelum altar naga: kalahkan 10 Ancient Ruin Lord & 1 Starlight Drake.",
			"obj": [{"type": "kill", "target_id": "skeleton_lord", "required": 10}, {"type": "kill", "target_id": "drake_boss", "required": 1}],
			"exp": 150000, "gold": 13500, "sc": 90, "gexp": 600, "grep": 300, "items": [{"item_id": "gem_diamond", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "mq_20_starlight_legend", "name": "Ch.20: Penguasa Langit Starlight (Final)", "cat": "main", "issuer": "guild_government",
			"npc": "npc_governor", "zone": "AstralSanctum", "lv": 98, "rlv": 100, "prereq": "mq_19_ancient_guardians", "rep": false,
			"desc": "Misi puncak gabungan Guild & Pemerintah: taklukkan Celestial Starlight Dragon (Lv. 100) untuk menjadi Legenda Starlight!",
			"obj": [{"type": "kill", "target_id": "dragon_boss", "required": 1}],
			"exp": 220000, "gold": 25000, "sc": 250, "gexp": 1000, "grep": 1000, "items": [{"item_id": "starlight_crown", "qty": 1}, {"item_id": "egg_pegasus", "qty": 1}],
			"grank": "S", "title": "Legend of Starlight", "unlock": "", "tier": 0,
		},

		# =========================================================================
		# B. SIDE QUESTS (18 Quests: Lv. 3 -> Lv. 96 — NPC Lore, Pet, Farm, Forge, Elites!)
		# =========================================================================
		{
			"id": "sq_01_apple_harvest", "name": "[Side] Panen Apel Pertama", "cat": "side", "issuer": "story",
			"npc": "npc_village_elder", "zone": "SunnyHarbor", "lv": 3, "rlv": 3, "prereq": "", "rep": false,
			"desc": "Tetua Desa membutuhkan 3 Starlight Apple segar dari hutan untuk menyambut pendatang baru.",
			"obj": [{"type": "deliver", "target_id": "food_apple", "required": 3}],
			"exp": 220, "gold": 180, "sc": 5, "gexp": 15, "grep": 25, "items": [{"item_id": "food_carrot", "qty": 3}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_02_first_pet_bond", "name": "[Side] Ikatan Pertama dengan Pet", "cat": "side", "issuer": "story",
			"npc": "npc_potion_merchant", "zone": "StarlightForest", "lv": 7, "rlv": 7, "prereq": "mq_01_arrival_forest", "rep": false,
			"desc": "Ajak Pet barumu berburu 5 Blue Slime & siapkan 2 Starlight Apple sebagai camilan favoritnya.",
			"obj": [{"type": "kill", "target_id": "slime_blue", "required": 5}, {"type": "deliver", "target_id": "food_apple", "required": 2}],
			"exp": 520, "gold": 300, "sc": 10, "gexp": 25, "grep": 15, "items": [{"item_id": "food_apple", "qty": 5}, {"item_id": "food_berries", "qty": 3}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_03_training_arena", "name": "[Side] Uji Kombo di Arena Latihan", "cat": "side", "issuer": "guild",
			"npc": "npc_arena_captain", "zone": "StarlightForest", "lv": 10, "rlv": 10, "prereq": "", "rep": false,
			"desc": "Kapten Arena ingin menguji teknik bertarungmu. Kalahkan 6 Forest Frog lalu lapor kembali ke Arena SunnyHarbor.",
			"obj": [{"type": "kill", "target_id": "frog_forest", "required": 6}, {"type": "talk", "target_id": "npc_arena_captain", "required": 1}],
			"exp": 1100, "gold": 420, "sc": 10, "gexp": 60, "grep": 0, "items": [{"item_id": "starlight_stone", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_04_dwarf_ore_hunt", "name": "[Side] Rahasia Batu Bintang Dwarf", "cat": "side", "issuer": "story",
			"npc": "npc_dwarf_smith", "zone": "SunnyMeadow", "lv": 15, "rlv": 15, "prereq": "", "rep": false,
			"desc": "Pandai Besi Dwarf sedang meneliti batu socket. Kalahkan 8 Field Rat & kirim 2 Monster Essence.",
			"obj": [{"type": "kill", "target_id": "rat_field", "required": 8}, {"type": "deliver", "target_id": "monster_essence", "required": 2}],
			"exp": 2200, "gold": 680, "sc": 10, "gexp": 40, "grep": 20, "items": [{"item_id": "starlight_stone", "qty": 3}, {"item_id": "gem_topaz", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_05_shadow_rat_bounty", "name": "[Side] Buronan Tikus Bayangan", "cat": "side", "issuer": "guild",
			"npc": "npc_guild_receptionist", "zone": "SunnyMeadow", "lv": 19, "rlv": 19, "prereq": "", "rep": false,
			"desc": "Papan Buronan Guild: tumbangkan 1 Shadow Rat Elite yang mencuri karung gandum di SunnyMeadow!",
			"obj": [{"type": "kill", "target_id": "rat_shadow", "required": 1}],
			"exp": 3600, "gold": 950, "sc": 15, "gexp": 110, "grep": 20, "items": [{"item_id": "starlight_stone", "qty": 2}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_06_mount_license", "name": "[Side] Izin Tunggangan Langit (Mount)", "cat": "side", "issuer": "government",
			"npc": "npc_governor", "zone": "SunnyHarbor", "lv": 25, "rlv": 25, "prereq": "mq_02_citizen_register", "rep": false,
			"desc": "Evolusikan Pet-mu ke Stage 2 (Lv. 25) agar bisa ditunggangi, lalu lapor ke Governor untuk izin tunggangan kota!",
			"obj": [{"type": "pet_evolve", "target_id": "stage_2", "required": 1}, {"type": "talk", "target_id": "npc_governor", "required": 1}],
			"exp": 6000, "gold": 1200, "sc": 25, "gexp": 40, "grep": 100, "items": [{"item_id": "food_pumpkin", "qty": 5}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_07_suncoast_oasis", "name": "[Side] Ekspedisi Oasis Pantai Tropis", "cat": "side", "issuer": "story",
			"npc": "npc_relic_trader", "zone": "SuncoastOasis", "lv": 28, "rlv": 28, "prereq": "", "rep": false,
			"desc": "Pedagang Relik kehilangan muatan di SuncoastOasis. Kalahkan 8 Oasis Puglin untuk mengamankan jalur pantai.",
			"obj": [{"type": "kill", "target_id": "puglin_oasis", "required": 8}],
			"exp": 8200, "gold": 1500, "sc": 15, "gexp": 90, "grep": 30, "items": [{"item_id": "starlight_stone", "qty": 2}, {"item_id": "gem_emerald", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_08_moon_wing_legend", "name": "[Side] Bisikan Telur Sayap Bulan", "cat": "side", "issuer": "story",
			"npc": "npc_arcane_elder", "zone": "ShroomForest", "lv": 34, "rlv": 34, "prereq": "", "rep": false,
			"desc": "Kalahkan 10 Shroom Spider di Hutan Jamur untuk membantu Arcane Elder menyelamatkan 1 telur Moon Wing langka.",
			"obj": [{"type": "kill", "target_id": "spider_shroom", "required": 10}],
			"exp": 12500, "gold": 1800, "sc": 20, "gexp": 110, "grep": 40, "items": [{"item_id": "egg_bat", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_09_smith_plus5", "name": "[Side] Cahaya Ungu Tempa +5", "cat": "side", "issuer": "story",
			"npc": "npc_blacksmith", "zone": "SunnyHarbor", "lv": 40, "rlv": 40, "prereq": "mq_05_blacksmith_call", "rep": false,
			"desc": "Buktikan keahlian tempamu! Tempa senjata hingga +4/+5 dan serahkan 3 Monster Essence kepada Blacksmith.",
			"obj": [{"type": "enhance", "target_id": "weapon_plus_5", "required": 1}, {"type": "deliver", "target_id": "monster_essence", "required": 3}],
			"exp": 17500, "gold": 2500, "sc": 25, "gexp": 100, "grep": 40, "items": [{"item_id": "starlight_stone", "qty": 4}, {"item_id": "protection_scroll", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_10_crimson_wasp_hive", "name": "[Side] Sarang Tawon Merah Elite", "cat": "side", "issuer": "guild",
			"npc": "npc_hunter_master", "zone": "ShroomForest", "lv": 46, "rlv": 46, "prereq": "", "rep": false,
			"desc": "Buru 1 Crimson Wasp Elite dan 8 Giant Wasp di jantung Hutan Jamur untuk mendapatkan kunci Dungeon.",
			"obj": [{"type": "kill", "target_id": "wasp_crimson", "required": 1}, {"type": "kill", "target_id": "wasp_giant", "required": 8}],
			"exp": 24000, "gold": 3100, "sc": 25, "gexp": 180, "grep": 40, "items": [{"item_id": "dungeon_key", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_11_relic_trade_route", "name": "[Side] Relik Kuno Reruntuhan", "cat": "side", "issuer": "story",
			"npc": "npc_relic_trader", "zone": "StarlightRuins", "lv": 54, "rlv": 54, "prereq": "", "rep": false,
			"desc": "Kalahkan 10 Starlight Bat di Reruntuhan dan kirim 3 Monster Essence kepada Relic Trader.",
			"obj": [{"type": "kill", "target_id": "bat_star", "required": 10}, {"type": "deliver", "target_id": "monster_essence", "required": 3}],
			"exp": 33000, "gold": 3800, "sc": 30, "gexp": 150, "grep": 60, "items": [{"item_id": "gem_sapphire", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_12_pegasus_feathers", "name": "[Side] Legenda Kuda Terbang Bintang", "cat": "side", "issuer": "story",
			"npc": "npc_village_elder", "zone": "StarlightRuins", "lv": 60, "rlv": 60, "prereq": "", "rep": false,
			"desc": "Kalahkan 1 Blood Bat Elite untuk merebut bulu bintang suci dan menerima hadiah 1 Starlight Pegasus Egg!",
			"obj": [{"type": "kill", "target_id": "bat_blood", "required": 1}, {"type": "talk", "target_id": "npc_village_elder", "required": 1}],
			"exp": 45000, "gold": 5000, "sc": 35, "gexp": 180, "grep": 120, "items": [{"item_id": "egg_pegasus", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_13_frost_crystal_hunt", "name": "[Side] Kristal Beku Puncak Frostpeak", "cat": "side", "issuer": "guild",
			"npc": "npc_dwarf_smith", "zone": "FrostpeakPass", "lv": 66, "rlv": 66, "prereq": "", "rep": false,
			"desc": "Dwarf Smith butuh kristal es murni dari 1 Frost Spider Elite di FrostpeakPass.",
			"obj": [{"type": "kill", "target_id": "spider_frost", "required": 1}],
			"exp": 54000, "gold": 5500, "sc": 30, "gexp": 220, "grep": 60, "items": [{"item_id": "starlight_stone", "qty": 5}, {"item_id": "protection_scroll", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_14_tower_challenge", "name": "[Side] Undangan Menara Starlight", "cat": "side", "issuer": "story",
			"npc": "npc_tower_wizard", "zone": "StarlightRuins", "lv": 72, "rlv": 72, "prereq": "", "rep": false,
			"desc": "Penyihir Menara menguji kesiapanmu menuju Endless Tower: kalahkan 12 Ruin Skeleton dan lapor kembali.",
			"obj": [{"type": "kill", "target_id": "skeleton_guard", "required": 12}, {"type": "talk", "target_id": "npc_tower_wizard", "required": 1}],
			"exp": 66000, "gold": 6500, "sc": 45, "gexp": 260, "grep": 80, "items": [{"item_id": "starlight_core", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_15_berserker_duel", "name": "[Side] Duel Puglin Berserker", "cat": "side", "issuer": "guild",
			"npc": "npc_arena_captain", "zone": "CelestialCitadel", "lv": 78, "rlv": 78, "prereq": "", "rep": false,
			"desc": "Buktikan ketangguhanmu kepada Kapten Arena dengan menaklukkan 1 Puglin Berserker Elite!",
			"obj": [{"type": "kill", "target_id": "puglin_berserker", "required": 1}],
			"exp": 78000, "gold": 7500, "sc": 40, "gexp": 320, "grep": 60, "items": [{"item_id": "gem_ruby", "qty": 1}, {"item_id": "protection_scroll", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_16_master_forger", "name": "[Side] Menuju Cahaya Kosmik +7", "cat": "side", "issuer": "story",
			"npc": "npc_blacksmith", "zone": "SunnyHarbor", "lv": 84, "rlv": 84, "prereq": "sq_09_smith_plus5", "rep": false,
			"desc": "Serahkan 5 Monster Essence & 2 Starlight Core untuk menempa mahakarya +7 bersama Blacksmith!",
			"obj": [{"type": "deliver", "target_id": "monster_essence", "required": 5}, {"type": "deliver", "target_id": "starlight_core", "required": 2}],
			"exp": 94000, "gold": 9000, "sc": 55, "gexp": 280, "grep": 100, "items": [{"item_id": "protection_scroll", "qty": 2}, {"item_id": "gem_diamond", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_17_luna_drake_egg", "name": "[Side] Warisan Telur Naga Bintang", "cat": "side", "issuer": "story",
			"npc": "npc_arcane_elder", "zone": "AstralSanctum", "lv": 90, "rlv": 90, "prereq": "", "rep": false,
			"desc": "Kalahkan 1 Starlight Drake & 1 Imp Overlord Elite untuk membuktikan kelayakan merawat Luna Drake Egg!",
			"obj": [{"type": "kill", "target_id": "drake_boss", "required": 1}, {"type": "kill", "target_id": "imp_overlord", "required": 1}],
			"exp": 125000, "gold": 11000, "sc": 60, "gexp": 400, "grep": 180, "items": [{"item_id": "egg_dragon", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "sq_18_celestial_hunter", "name": "[Side] Pemburu Elite Starlight (Endgame)", "cat": "side", "issuer": "guild",
			"npc": "npc_guild_master", "zone": "AstralSanctum", "lv": 96, "rlv": 96, "prereq": "", "rep": false,
			"desc": "Kontrak kehormatan tertinggi Guild Master: kalahkan 1 Ancient Ruin Lord & 1 Abyss Viper Sovereign.",
			"obj": [{"type": "kill", "target_id": "skeleton_lord", "required": 1}, {"type": "kill", "target_id": "snake_boss_abyss", "required": 1}],
			"exp": 160000, "gold": 18000, "sc": 120, "gexp": 750, "grep": 250, "items": [{"item_id": "starlight_core", "qty": 3}, {"item_id": "gem_diamond", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},

		# =========================================================================
		# C. DAILY / REPEATABLE QUESTS (12 Quests: Lv. 2 -> Lv. 92+ Guild & Gov!)
		# =========================================================================
		{
			"id": "dq_01_guild_slime", "name": "[Harian Guild] Pembersihan Slime", "cat": "daily", "issuer": "guild",
			"npc": "npc_guild_receptionist", "zone": "StarlightForest", "lv": 2, "rlv": 2, "prereq": "", "rep": true,
			"desc": "Kontrak harian Balai Guild: kalahkan 5 Blue Slime di Hutan Starlight untuk EXP & Gold rutin.",
			"obj": [{"type": "kill", "target_id": "slime_blue", "required": 5}],
			"exp": 280, "gold": 150, "sc": 5, "gexp": 30, "grep": 0, "items": [],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_02_gov_apples", "name": "[Harian Pemerintah] Pasokan Apel Kota", "cat": "daily", "issuer": "government",
			"npc": "npc_governor", "zone": "SunnyHarbor", "lv": 5, "rlv": 5, "prereq": "", "rep": true,
			"desc": "Misi harian Pemerintah: kirim 3 Starlight Apple ke Balai Kota SunnyHarbor.",
			"obj": [{"type": "deliver", "target_id": "food_apple", "required": 3}],
			"exp": 340, "gold": 200, "sc": 10, "gexp": 0, "grep": 35, "items": [],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_03_guild_meadow", "name": "[Harian Guild] Patroli Padang Rumput", "cat": "daily", "issuer": "guild",
			"npc": "npc_guild_receptionist", "zone": "SunnyMeadow", "lv": 12, "rlv": 15, "prereq": "", "rep": true,
			"desc": "Kontrak harian Lv. 12+: kalahkan 8 Meadow Frog & 5 Field Rat di SunnyMeadow.",
			"obj": [{"type": "kill", "target_id": "frog_meadow", "required": 8}, {"type": "kill", "target_id": "rat_field", "required": 5}],
			"exp": 1400, "gold": 450, "sc": 10, "gexp": 60, "grep": 0, "items": [{"item_id": "starlight_stone", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_04_gov_carrots", "name": "[Harian Pemerintah] Logistik Wortel Kota", "cat": "daily", "issuer": "government",
			"npc": "npc_governor", "zone": "SunnyHarbor", "lv": 15, "rlv": 15, "prereq": "", "rep": true,
			"desc": "Misi harian logistik pangan Pemerintah: kirim 4 Crunchy Carrot ke Balai Kota.",
			"obj": [{"type": "deliver", "target_id": "food_carrot", "required": 4}],
			"exp": 1600, "gold": 520, "sc": 15, "gexp": 0, "grep": 55, "items": [{"item_id": "potion_s", "qty": 2}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_05_guild_shroom", "name": "[Harian Guild] Perburuan Hutan Jamur", "cat": "daily", "issuer": "guild",
			"npc": "npc_guild_receptionist", "zone": "ShroomForest", "lv": 28, "rlv": 32, "prereq": "", "rep": true,
			"desc": "Kontrak harian Lv. 28+: kalahkan 10 Forest Snake & 6 Shroom Spider di ShroomForest.",
			"obj": [{"type": "kill", "target_id": "snake_green", "required": 10}, {"type": "kill", "target_id": "spider_shroom", "required": 6}],
			"exp": 6200, "gold": 1100, "sc": 15, "gexp": 110, "grep": 0, "items": [{"item_id": "starlight_stone", "qty": 2}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_06_gov_essence", "name": "[Harian Pemerintah] Riset Monster Essence", "cat": "daily", "issuer": "government",
			"npc": "npc_governor", "zone": "SunnyHarbor", "lv": 35, "rlv": 38, "prereq": "", "rep": true,
			"desc": "Kirim 3 Monster Essence kepada tim riset Pemerintah SunnyHarbor.",
			"obj": [{"type": "deliver", "target_id": "monster_essence", "required": 3}],
			"exp": 8500, "gold": 1400, "sc": 20, "gexp": 0, "grep": 90, "items": [{"item_id": "potion_m", "qty": 2}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_07_guild_wasp_imp", "name": "[Harian Guild] Sapu Bersih Tawon & Imp", "cat": "daily", "issuer": "guild",
			"npc": "npc_guild_receptionist", "zone": "AmberGrove", "lv": 45, "rlv": 46, "prereq": "", "rep": true,
			"desc": "Kontrak harian Lv. 45+: kalahkan 10 Giant Wasp & 6 Amber Fire Imp.",
			"obj": [{"type": "kill", "target_id": "wasp_giant", "required": 10}, {"type": "kill", "target_id": "imp_amber", "required": 6}],
			"exp": 15000, "gold": 2100, "sc": 20, "gexp": 160, "grep": 0, "items": [{"item_id": "starlight_stone", "qty": 2}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_08_guild_ruins", "name": "[Harian Guild] Patroli Reruntuhan Malam", "cat": "daily", "issuer": "guild",
			"npc": "npc_guild_receptionist", "zone": "StarlightRuins", "lv": 58, "rlv": 62, "prereq": "", "rep": true,
			"desc": "Kontrak harian Lv. 58+: kalahkan 10 Starlight Bat & 8 Ruin Skeleton di StarlightRuins.",
			"obj": [{"type": "kill", "target_id": "bat_star", "required": 10}, {"type": "kill", "target_id": "skeleton_guard", "required": 8}],
			"exp": 28000, "gold": 3200, "sc": 25, "gexp": 220, "grep": 0, "items": [{"item_id": "starlight_stone", "qty": 3}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_09_gov_pumpkins", "name": "[Harian Pemerintah] Festival Labu Emas", "cat": "daily", "issuer": "government",
			"npc": "npc_governor", "zone": "SunnyHarbor", "lv": 60, "rlv": 60, "prereq": "", "rep": true,
			"desc": "Misi harian Pemerintah: kirim 4 Golden Pumpkin untuk jamuan kota & hadiah Dungeon Key!",
			"obj": [{"type": "deliver", "target_id": "food_pumpkin", "required": 4}],
			"exp": 30000, "gold": 3500, "sc": 30, "gexp": 0, "grep": 140, "items": [{"item_id": "dungeon_key", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_10_guild_elite_bounty", "name": "[Harian Bounty] Perburuan Monster Elite", "cat": "daily", "issuer": "guild",
			"npc": "npc_hunter_master", "zone": "StarlightRuins", "lv": 70, "rlv": 72, "prereq": "", "rep": true,
			"desc": "Bounty harian Hunter Master: tumbangkan 1 Blood Bat Elite & 1 Frost Spider Elite untuk Protection Scroll!",
			"obj": [{"type": "kill", "target_id": "bat_blood", "required": 1}, {"type": "kill", "target_id": "spider_frost", "required": 1}],
			"exp": 48000, "gold": 5000, "sc": 35, "gexp": 320, "grep": 50, "items": [{"item_id": "protection_scroll", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_11_guild_astral", "name": "[Harian Guild] Penjaga Sanctum Astral", "cat": "daily", "issuer": "guild",
			"npc": "npc_guild_receptionist", "zone": "AstralSanctum", "lv": 85, "rlv": 88, "prereq": "", "rep": true,
			"desc": "Kontrak harian Endgame (Lv. 85+): kalahkan 10 Astral Wraith Bat & 6 Ancient Ruin Lord.",
			"obj": [{"type": "kill", "target_id": "bat_astral", "required": 10}, {"type": "kill", "target_id": "skeleton_lord", "required": 6}],
			"exp": 75000, "gold": 7500, "sc": 45, "gexp": 420, "grep": 0, "items": [{"item_id": "starlight_core", "qty": 1}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
		{
			"id": "dq_12_gov_dragon_raid", "name": "[Harian Puncak] Tantangan Naga Langit", "cat": "daily", "issuer": "guild_government",
			"npc": "npc_governor", "zone": "AstralSanctum", "lv": 92, "rlv": 96, "prereq": "", "rep": true,
			"desc": "Misi harian gabungan Lv. 92+: kalahkan 1 Starlight Drake & kirim 5 Monster Essence untuk 2 Starlight Core!",
			"obj": [{"type": "kill", "target_id": "drake_boss", "required": 1}, {"type": "deliver", "target_id": "monster_essence", "required": 5}],
			"exp": 110000, "gold": 11000, "sc": 65, "gexp": 550, "grep": 300, "items": [{"item_id": "starlight_core", "qty": 2}, {"item_id": "potion_l", "qty": 2}],
			"grank": "", "title": "", "unlock": "", "tier": 0,
		},
	]

	var story_scripts: Dictionary = _get_main_story_scripts()
	for s: Dictionary in specs:
		var qd: QuestData = QuestData.new()
		qd.id = s["id"]
		qd.display_name = s["name"]
		qd.quest_category = s["cat"]
		qd.issuer_type = s["issuer"]
		qd.issuer_npc_id = s["npc"]
		qd.zone_id = s["zone"]
		qd.required_level = s["lv"]
		qd.recommended_level = s["rlv"]
		qd.prerequisite_quest_id = s["prereq"]
		qd.is_repeatable = s["rep"]
		qd.description = s["desc"]
		var objs: Array[Dictionary] = []
		for o: Dictionary in s["obj"]:
			objs.append(o)
		qd.objectives = objs
		qd.reward_exp = s["exp"]
		qd.reward_gold = s["gold"]
		qd.reward_starlight_coins = s["sc"]
		qd.guild_exp_reward = s["gexp"]
		qd.gov_rep_reward = s["grep"]
		var ritems: Array[Dictionary] = []
		for ri: Dictionary in s["items"]:
			ritems.append(ri)
		qd.reward_items = ritems
		qd.reward_guild_rank = s["grank"]
		qd.reward_citizen_title = s["title"]
		qd.unlocks_zone_id = s["unlock"]
		qd.advances_job_tier = s["tier"]
		if story_scripts.has(qd.id):
			var sc: Dictionary = story_scripts[qd.id]
			qd.story_act = int(sc["act"])
			var a_lines: Array[Dictionary] = []
			for ln: Dictionary in sc["accept"]:
				a_lines.append(ln)
			qd.accept_dialogue = a_lines
			var p_lines: Array[Dictionary] = []
			for ln: Dictionary in sc["progress"]:
				p_lines.append(ln)
			qd.progress_dialogue = p_lines
			var c_lines: Array[Dictionary] = []
			for ln: Dictionary in sc["complete"]:
				c_lines.append(ln)
			qd.complete_dialogue = c_lines
		_save(qd, "res://data/quests/%s.tres" % qd.id)
	return specs.size()


func _dlg(speaker: String, npc_id: String, emotion: String, text: String) -> Dictionary:
	return {"speaker": speaker, "npc_id": npc_id, "emotion": emotion, "text": text}


func _get_main_story_scripts() -> Dictionary:
	# Complete 5-Act, 20-Chapter Main Quest Dialogue Script ("The Shattered Starcore")
	return {
		# --- ACT I: AWAL SANG STARBORN (Ch.1 - Ch.6) ---
		"mq_01_arrival_forest": {
			"act": 1,
			"accept": [
				_dlg("Lina (Pemandu Hutan)", "npc_forest_guide", "surprised", "Hei, kamu baik-baik saja?! Tadi malam bintang jatuh menerangi hutan ini, lalu aku menemukanmu terbaring di sini!"),
				_dlg("Lina (Pemandu Hutan)", "npc_forest_guide", "happy", "Lihat punggung tanganmu — ada Tanda Bintang kecil yang bersinar! Wah, selamat datang di Dunia Starlight, pendatang baru!"),
				_dlg("Lina (Pemandu Hutan)", "npc_forest_guide", "cheerful", "Slime di sekitar sini sedang agak gelisah sejak hujan bintang. Coba latih senjatamu melawan 3 Blue Slime, lalu ayo ikut aku ke Kota SunnyHarbor!"),
			],
			"progress": [
				_dlg("Lina (Pemandu Hutan)", "npc_forest_guide", "cheerful", "Tekan klik kiri atau tombol skill [1-3] untuk menghadapi Blue Slime, lalu ikuti jalan batu ke gerbang Kota SunnyHarbor ya!"),
			],
			"complete": [
				_dlg("Lina (Pemandu Hutan)", "npc_forest_guide", "happy", "Keren sekali! Gerakanmu luwes seperti petualang berpengalaman!"),
				_dlg("Lina (Pemandu Hutan)", "npc_forest_guide", "smile", "Ini hadiah selamat datang dariku — sebutir Starlight Bird Egg! Semua Pet di dunia ini pasti langsung menyukai cahaya bintangmu."),
			],
		},
		"mq_02_citizen_register": {
			"act": 1,
			"accept": [
				_dlg("Governor Aldric", "npc_governor", "warm", "Selamat datang di Balai Kota SunnyHarbor, nak. Lina sudah menceritakan tentang kehadiranmu yang misterius di Hutan Starlight."),
				_dlg("Governor Aldric", "npc_governor", "serious", "Setiap pendatang baru berhak menjadi warga resmi kota kami. Silakan temui Mira di Balai Guild di seberang alun-alun agar namamu tercatat sebagai petualang resmi!"),
			],
			"progress": [
				_dlg("Governor Aldric", "npc_governor", "warm", "Jangan lupa kunjungi Mira di Balai Guild SunnyHarbor agar izin perjalananmu menuju SunnyMeadow bisa langsung kuterbitkan."),
			],
			"complete": [
				_dlg("Mira (Resepsionis Guild)", "npc_guild_receptionist", "cheerful", "Yeay! Resmi tercatat sebagai Petualang Rank E! Selamat bergabung di keluarga besar Adventurer's Guild!"),
				_dlg("Governor Aldric", "npc_governor", "warm", "Dengan ini kamu resmi menyandang gelar Citizen of SunnyHarbor. Gerbang menuju Padang Rumput SunnyMeadow kini terbuka untukmu."),
			],
		},
		"mq_03_forest_threat": {
			"act": 1,
			"accept": [
				_dlg("Mira (Resepsionis Guild)", "npc_guild_receptionist", "worried", "Petualang baru, ada laporan mendesak dari pinggiran Hutan Starlight! Katak hutan mulai menyerang, dan muncul seekor Slime merah raksasa yang memancarkan aura aneh!"),
				_dlg("Mira (Resepsionis Guild)", "npc_guild_receptionist", "determined", "Maukah kamu membantu membersihkan 6 Forest Frog dan menyelidiki Crimson Slime Elite itu?"),
			],
			"progress": [
				_dlg("Mira (Resepsionis Guild)", "npc_guild_receptionist", "worried", "Hati-hati terhadap Crimson Slime Elite — ia jauh lebih kuat dari slime biru biasa. Siapkan HP Potion [Q] sebelum bertarung!"),
			],
			"complete": [
				_dlg("Mira (Resepsionis Guild)", "npc_guild_receptionist", "surprised", "Luar biasa! Kamu menemukan serpihan batu berkilau dari Crimson Slime itu?! Itu... Starlight Stone!"),
				_dlg("Mira (Resepsionis Guild)", "npc_guild_receptionist", "serious", "Sepertinya serpihan energi dari langit malam itu benar-benar membuat monster berubah menjadi varian Elite ganas. Simpan batu itu baik-baik!"),
			],
		},
		"mq_04_meadow_patrol": {
			"act": 1,
			"accept": [
				_dlg("Governor Aldric", "npc_governor", "worried", "Jalur panen di SunnyMeadow sedang terganggu. Gerombolan Meadow Frog dan Field Rat menakuti para petani yang hendak membawa hasil kebun ke kota."),
				_dlg("Governor Aldric", "npc_governor", "warm", "Pemerintah SunnyHarbor memercayakan patroli ini padamu. Kalahkan 8 Meadow Frog dan 4 Field Rat agar jalur tani kembali aman."),
			],
			"progress": [
				_dlg("Governor Aldric", "npc_governor", "warm", "Para petani menunggu kabar baik dari SunnyMeadow. Semoga perjalanan patrolimu lancar!"),
			],
			"complete": [
				_dlg("Governor Aldric", "npc_governor", "happy", "Kerja bagus! Kereta gandum dan apel sudah kembali masuk ke pasar SunnyHarbor dengan selamat."),
				_dlg("Governor Aldric", "npc_governor", "warm", "Terimalah Starlight Coins ini sebagai penghargaan resmi Pemerintah. Oh ya, Pandai Besi Bram mencarimu soal batu bintang yang kamu temukan!"),
			],
		},
		"mq_05_blacksmith_call": {
			"act": 1,
			"accept": [
				_dlg("Bram (Blacksmith)", "npc_blacksmith", "excited", "Haha! Akhirnya kamu datang juga! Aku dengar kamu menemukan Starlight Stone dari monster Elite!"),
				_dlg("Bram (Blacksmith)", "npc_blacksmith", "proud", "Batu ini bukan batu biasa — jika ditempa bersama Monster Essence, senjatamu bisa naik ke +2, +4, bahkan sampai +7 menyala terang! Ayo kumpulkan 3 Monster Essence dan coba tempa senjatamu ke +2!"),
			],
			"progress": [
				_dlg("Bram (Blacksmith)", "npc_blacksmith", "cheerful", "Kumpulkan 3 Monster Essence dari monster sekitar dan tempa senjatamu hingga +2 di landasanku!"),
			],
			"complete": [
				_dlg("Bram (Blacksmith)", "npc_blacksmith", "excited", "WOOOW! Lihat kilau cahaya di bilah senjatamu! Itu baru permulaan — di +4 nanti cahayanya bakal menyala biru kristal!"),
				_dlg("Bram (Blacksmith)", "npc_blacksmith", "proud", "Dengan senjata setajam itu, kamu sudah siap menghadap Master Vance untuk mengikuti Ujian Kenaikan Job Tier 2!"),
			],
		},
		"q3_tier2": {
			"act": 1,
			"accept": [
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "serious", "Jadi kamulah Starborn yang terus dibicarakan seluruh SunnyHarbor. Bakatmu memang mengesankan, tapi petualang sejati harus lulus Ujian Tier 2."),
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "determined", "Capai Level 20, kalahkan 8 Field Rat, dan tumbangkan penguasa padang rumput: King Slime! Setelah itu, kamu berhak memilih cabang Job Tier 2!"),
			],
			"progress": [
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "serious", "King Slime akan melancarkan serangan area merah sebelum melompat. Gunakan Dash [Shift] untuk menghindar dengan gaya!"),
			],
			"complete": [
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "proud", "Sempurna! King Slime takluk di hadapanmu. Kamu resmi naik ke Guild Rank D dan membuka gerbang menuju Job Tier 2!"),
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "warm", "Buka panel Job [J] untuk memilih jalur spesialisasimu — dan terimalah Kunci Dungeon ini. Penjaga gerbang Rowan punya laporan darurat dari Gua Slime."),
			],
		},

		# --- ACT II: SEGEL GUA & HUTAN JAMUR (Ch.7 - Ch.11) ---
		"mq_07_slime_cavern_seal": {
			"act": 2,
			"accept": [
				_dlg("Kapten Rowan (Penjaga Kota)", "npc_town_guard", "serious", "Bagus kamu sudah naik Tier 2! Di bawah bukit SunnyMeadow terdapat Dungeon Slime Cavern, sumber mata air bersih kota kita."),
				_dlg("Kapten Rowan (Penjaga Kota)", "npc_town_guard", "worried", "Dua Crimson Slime Elite bersarang di dekat pilar cahaya kuno di dalamnya. Tolong gunakan Kunci Dungeon-mu dan bersihkan gua itu!"),
			],
			"progress": [
				_dlg("Kapten Rowan (Penjaga Kota)", "npc_town_guard", "serious", "Pilar cahaya di dalam Slime Cavern berkedip tak stabil. Tumbangkan 2 Crimson Slime Elite di sana!"),
			],
			"complete": [
				_dlg("Kapten Rowan (Penjaga Kota)", "npc_town_guard", "surprised", "Air mata air langsung jernih kembali! Dan lihat — cahaya di tanganmu menyalakan kembali Segel Bintang Pertama di dalam gua!"),
				_dlg("Kapten Rowan (Penjaga Kota)", "npc_town_guard", "warm", "Sekarang jalan pantai SuncoastOasis aman dibuka, dan Pemburu Sera menunggumu di perbatasan Hutan Jamur ShroomForest!"),
			],
		},
		"mq_08_shroom_outpost": {
			"act": 2,
			"accept": [
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "cool", "Jadi kamu yang menyalakan Segel Pertama di Slime Cavern? Selamat datang di ShroomForest — hutan jamur raksasa yang indah tapi licin."),
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "determined", "Ular hutan mulai mengepung pos pengintai kita. Bantu aku menyingkirkan 10 Forest Snake agar jalur pengintaian terbuka!"),
			],
			"progress": [
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "cool", "Amati pola gerak Forest Snake di antara jamur raksasa — jangan biarkan mereka mengepungmu!"),
			],
			"complete": [
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "smile", "Rapi dan cepat! Pos perbatasan ShroomForest kini aman dipakai para petualang."),
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "serious", "Tapi jauh di dalam hutan, laba-laba raksasa dan katak beracun mulai menutup jalan dagang. Governor Aldric sudah mengirim perintah resmi untukmu."),
			],
		},
		"mq_09_shroom_patrol": {
			"act": 2,
			"accept": [
				_dlg("Governor Aldric", "npc_governor", "serious", "Kafilah pedagang kota terjebak karena Shroom Spider dan seekor Venom Frog Elite berkeliaran di jalur tengah ShroomForest."),
				_dlg("Governor Aldric", "npc_governor", "warm", "Bila kamu berhasil membersihkan ancaman ini, aku akan menganugerahkan gelar City Guardian dan izin memasuki hutan musim gugur AmberGrove!"),
			],
			"progress": [
				_dlg("Governor Aldric", "npc_governor", "warm", "Kalahkan 10 Shroom Spider dan 1 Venom Frog Elite di ShroomForest. Seluruh warga kota mendoakan keselamatanmu."),
			],
			"complete": [
				_dlg("Governor Aldric", "npc_governor", "proud", "Luar biasa! Jalur dagang ShroomForest kembali ramai! Dengan ini kamu resmi menyandang gelar City Guardian dan Guild Rank C!"),
				_dlg("Governor Aldric", "npc_governor", "worried", "Namun langit di arah timur memerah... Kapten Leo melaporkan bara api aneh melahap pepohonan emas di AmberGrove."),
			],
		},
		"mq_10_amber_flames": {
			"act": 2,
			"accept": [
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "excited", "Haha, akhirnya rekan tanding yang sepadan tiba! Lihat hutan AmberGrove ini — serpihan Starcore api jatuh tepat di tengah lembah!"),
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "determined", "Amber Fire Imp dan Flame Viper Elite menyerap energinya dan mengamuk. Ayo padamkan kegilaan mereka — kalahkan 10 Amber Fire Imp dan 1 Flame Viper Elite!"),
			],
			"progress": [
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "cheerful", "Hati-hati dengan semburan panas Flame Viper Elite! Bawa Protection Scroll ini nanti kalau kamu mau tempa senjata tinggi ya!"),
			],
			"complete": [
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "proud", "BOOOOM! Api liar padam dan daun musim gugur kembali tenang berkilauan! Kamu benar-benar pahlawan sejati!"),
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "smile", "Master Vance mengirim pesan — kekuatanku saja belum tentu menandingimu sekarang. Waktunya kamu menantang Ujian Job Tier 3!"),
			],
		},
		"q5_tier3": {
			"act": 2,
			"accept": [
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "proud", "Kamu telah menaklukkan hutan, gua, hingga lembah api. Kini saatnya melangkah ke tingkat Master — Ujian Job Tier 3!"),
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "serious", "Capai Level 50, sapu bersih 12 Giant Wasp, dan kalahkan penguasa racun ShroomForest: Alpha Viper!"),
			],
			"progress": [
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "serious", "Alpha Viper sangat cepat dan mematikan. Pastikan Pet-mu aktif membantu heal dan buff selama pertarungan!"),
			],
			"complete": [
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "excited", "HEBAT! Alpha Viper telah tumbang! Kamu resmi naik ke Guild Rank B dan membuka kekuatan Job Tier 3 (Master)!"),
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "serious", "Jalan menuju Reruntuhan Bintang kuno — StarlightRuins — kini terbuka. Tetua Sihir Lyraen ingin mengungkap rahasia besar tentang asal-usulmu."),
			],
		},

		# --- ACT III: KRIPTA & RERUNTUHAN MALAM (Ch.12 - Ch.16) ---
		"mq_12_viper_crypt_raid": {
			"act": 3,
			"accept": [
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "wise", "Salam, Starborn. Sudah saatnya kamu tahu kebenarannya: hujan bintang yang membawamu ke sini adalah retaknya Grand Starcore di puncak langit."),
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "serious", "Untuk menyatukannya kembali dan membangunkan naga penjaga Aurelion dari badai astral, kita harus menyalakan 4 Segel Bintang. Segel Kedua tersembunyi di Dungeon Viper Crypt, dijaga Abyss Viper Sovereign!"),
			],
			"progress": [
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "wise", "Masukilah Viper Crypt dan tenangkan Abyss Viper Sovereign agar Segel Bintang Kedua dapat bersinar lagi."),
			],
			"complete": [
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "happy", "Cahaya safir memancar ke langit malam! Segel Bintang Kedua telah pulih sepenuhnya!"),
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "wise", "Dua segel lagi tersisa. Temuilah Governor Aldric — pemerintah telah menyiapkan ekspedisi resmi menuju StarlightRuins."),
			],
		},
		"mq_13_ruins_expedition": {
			"act": 3,
			"accept": [
				_dlg("Governor Aldric", "npc_governor", "serious", "Ekspedisi ke StarlightRuins adalah misi paling penting bagi keselamatan seluruh benua Starlight."),
				_dlg("Governor Aldric", "npc_governor", "warm", "Bersihkan langit reruntuhan dari 12 Starlight Bat dan 1 Blood Bat Elite agar tim sarjana kita bisa memetakan jalan menuju Puncak Salju FrostpeakPass!"),
			],
			"progress": [
				_dlg("Governor Aldric", "npc_governor", "serious", "StarlightRuins selalu diselimuti cahaya malam berbintang. Waspadalah terhadap serangan cepat Blood Bat Elite!"),
			],
			"complete": [
				_dlg("Governor Aldric", "npc_governor", "proud", "Langit StarlightRuins kembali tenang! Atas jasamu yang luar biasa, aku anugerahkan gelar Royal Protector kepadamu!"),
				_dlg("Governor Aldric", "npc_governor", "warm", "Jalur pegunungan salju FrostpeakPass kini terbuka — Sera sudah berangkat duluan mencari lokasi Segel Bintang Ketiga."),
			],
		},
		"mq_14_frostpeak_trial": {
			"act": 3,
			"accept": [
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "serious", "Brrr! Selamat datang di FrostpeakPass! Serpihan Starcore es membekukan altar Segel Ketiga di puncak ini."),
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "determined", "Pasukan tengkorak reruntuhan dan seekor Frost Spider Elite menjaga altarnya. Kalahkan 10 Ruin Skeleton dan 1 Frost Spider Elite bersamaku!"),
			],
			"progress": [
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "cool", "Jangan berhenti bergerak di salju! Kalahkan 10 Ruin Skeleton dan 1 Frost Spider Elite agar altar es mencair."),
			],
			"complete": [
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "happy", "Hangat sekali! Cahaya emas dari tanganmu mencairkan es abadi dan menyalakan Segel Bintang Ketiga!"),
				_dlg("Sera (Hunter Master)", "npc_hunter_master", "smile", "Tiga dari empat segel sudah menyala! Segera kembali ke StarlightRuins — Archmage Orin menemukan gerbang tersembunyi di Kuil Malam."),
			],
		},
		"mq_15_skeleton_citadel": {
			"act": 3,
			"accept": [
				_dlg("Archmage Orin (Tower Wizard)", "npc_tower_wizard", "excited", "Aha! Tepat waktu, wahai Starborn! Aku telah mengurai mantra kuno di pintu gerbang dalam StarlightRuins!"),
				_dlg("Archmage Orin (Tower Wizard)", "npc_tower_wizard", "serious", "Namun Ancient Ruin Lord membangkitkan 15 Ruin Skeleton untuk menahan siapa pun yang lewat. Bantu aku menumbangkan mereka agar segel kuil terbuka!"),
			],
			"progress": [
				_dlg("Archmage Orin (Tower Wizard)", "npc_tower_wizard", "serious", "Kalahkan 15 Ruin Skeleton dan 1 Ancient Ruin Lord — aku akan menjaga lingkaran sihirnya tetap terbuka!"),
			],
			"complete": [
				_dlg("Archmage Orin (Tower Wizard)", "npc_tower_wizard", "happy", "BRILIAN! Gerbang dalam Kuil Malam terbuka lebar, dan lihat — Starlight Core murni muncul dari reruntuhan!"),
				_dlg("Archmage Orin (Tower Wizard)", "npc_tower_wizard", "wise", "Di balik gerbang ini bersarang Starlight Drake, penjaga ujian tertinggi para petualang. Temui Master Vance untuk Ujian Tier 4!"),
			],
		},
		"q7_tier4": {
			"act": 3,
			"accept": [
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "proud", "Hanya segelintir pahlawan dalam satu abad yang sampai di titik ini. Ini adalah Ujian Kebangkitan Starlight — gerbang menuju Job Tier 4 Ascended!"),
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "determined", "Capai Level 80, kalahkan 15 Ruin Skeleton, dan taklukkan naga penjaga reruntuhan: Starlight Drake! Bangkitkan Ultimate Skill [R]-mu!"),
			],
			"progress": [
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "serious", "Starlight Drake adalah ujian sejati sebelum langit Astral. Pastikan gear dan Pet Mount-mu berada di kondisi terbaik!"),
			],
			"complete": [
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "excited", "MENAKJUBKAN! Langit bergemuruh menyambut kebangkitanmu! Kamu resmi meraih Guild Rank A dan membuka Job Tier 4 Ascended!"),
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "proud", "Kini gerbang langit menuju AstralSanctum terbuka! Takdir Dunia Starlight ada di tanganmu, pahlawan!"),
			],
		},

		# --- ACT IV: LANGIT ASTRAL & BENTENG BINTANG (Ch.17 - Ch.19) ---
		"mq_17_astral_gateway": {
			"act": 4,
			"accept": [
				_dlg("Governor Aldric", "npc_governor", "warm", "Dulu kamu datang sebagai pendatang baru tanpa tahu apa-apa... sekarang seluruh SunnyHarbor menatap ke langit menaruh harapan padamu."),
				_dlg("Governor Aldric", "npc_governor", "serious", "AstralSanctum telah terbuka. Bersihkan 12 Astral Wraith Bat dan 1 Imp Overlord Elite di pelataran langit agar kita bisa mencapai Celestial Citadel!"),
			],
			"progress": [
				_dlg("Governor Aldric", "npc_governor", "warm", "Kalahkan 12 Astral Wraith Bat dan 1 Imp Overlord Elite di AstralSanctum. Cahaya bintang menyertaimu!"),
			],
			"complete": [
				_dlg("Governor Aldric", "npc_governor", "happy", "Pelataran AstralSanctum berhasil diamankan! Seluruh aliansi Guild dan Pemerintah kini bisa mendirikan kemah di atas awan."),
				_dlg("Governor Aldric", "npc_governor", "serious", "Kapten Leo sudah menunggu di depan Benteng Langit Celestial Citadel — tempat Segel Bintang Keempat berada!"),
			],
		},
		"mq_18_citadel_vanguard": {
			"act": 4,
			"accept": [
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "excited", "Lihat benteng kristal ini! Ini dia Dungeon terakhir: Celestial Citadel!"),
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "determined", "Dua Ancient Ruin Lord dan Puglin Berserker Elite menghalangi altar Segel Keempat. Ayo tunjukkan kekuatan Ultimate Tier 4-mu!"),
			],
			"progress": [
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "cheerful", "Serang habis-habisan! Kalahkan 2 Ancient Ruin Lord dan 1 Puglin Berserker Elite di Celestial Citadel!"),
			],
			"complete": [
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "excited", "WOOHOO!! EMPAT SEGEL BINTANG AKHIRNYA MENYALA SEMUA! Lihat pilar cahaya pelangi yang membelah awan itu!"),
				_dlg("Kapten Leo (Arena Captain)", "npc_arena_captain", "proud", "Cepat temui Tetua Lyraen di depan Altar Langit — jembatan menuju sang Naga Langit Aurelion mulai terbentuk!"),
			],
		},
		"mq_19_ancient_guardians": {
			"act": 4,
			"accept": [
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "wise", "Keempat Segel Bintang telah bersatu... namun badai astral di sekeliling Aurelion masih memanggil penjaga terakhirnya."),
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "serious", "Kalahkan 10 Ancient Ruin Lord dan 1 Starlight Drake di jembatan langit agar aku dapat menyalurkan cahaya keempat segel ke altar puncak!"),
			],
			"progress": [
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "wise", "Bersihkan jembatan AstralSanctum dari 10 Ancient Ruin Lord dan 1 Starlight Drake — altar puncak sudah di depan mata!"),
			],
			"complete": [
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "happy", "Jembatan bintang terbuka sepenuhnya! Terimalah Starlight Diamond suci ini sebagai berkah para leluhur."),
				_dlg("Tetua Lyraen (Arcane Elder)", "npc_arcane_elder", "warm", "Aurelion bukanlah naga jahat — ia hanya tersesat dalam badai energi yang pecah. Pergilah, Starborn, dan tenangkan hatinya!"),
			],
		},

		# --- ACT V: LEGENDA LANGIT STARLIGHT (Ch.20 - FINAL) ---
		"mq_20_starlight_legend": {
			"act": 5,
			"accept": [
				_dlg("Governor Aldric", "npc_governor", "proud", "Ini adalah momen bersejarah bagi Dunia Starlight. Gabungan Balai Guild dan Pemerintah berdiri di belakangmu hari ini."),
				_dlg("Master Vance (Guild Master)", "npc_guild_master", "cheerful", "Jangan lupa ajak Pet kesayanganmu! Kalian berdua sudah menempuh perjalanan dari Lv. 1 sampai puncak langit!"),
				_dlg("Lina (Pemandu Hutan)", "npc_forest_guide", "happy", "Ayo selamatkan Aurelion — Celestial Starlight Dragon — dan bawa kembali senyum untuk seluruh Dunia Starlight! Kami tunggu di pesta SunnyHarbor!"),
			],
			"progress": [
				_dlg("Governor Aldric", "npc_governor", "warm", "Celestial Starlight Dragon (Lv. 100) menantimu di puncak AstralSanctum. Waspadai lingkaran AoE merahnya dan lepaskan Ultimate-mu!"),
			],
			"complete": [
				_dlg("Aurelion (Celestial Starlight Dragon)", "dragon_boss", "serene", "Cahaya bintang di tanganmu sungguh hangat, wahai Starborn... Badai astral telah sirna, dan Grand Starcore kembali utuh. Terima kasih!"),
				_dlg("Governor Aldric", "npc_governor", "excited", "HOREE!! Langit SunnyHarbor kembali cerah bermandikan bintang! Dengan bangga kami anugerahkan Guild Rank S, Starlight Crown, Starlight Pegasus Egg, dan gelar abadi: LEGEND OF STARLIGHT!"),
			],
		},
	}


func _gen_store() -> int:
	var specs: Array[Dictionary] = [
		{"id": "store_hat_wizard_star", "name": "Starlight Wizard Hat", "tab": "cosmetics", "gold": 0, "sc": 40, "slot": "head", "model": ACC_DIR + "hat_wizard_star.glb", "items": [], "once": true, "desc": "Topi penyihir bintang pastel untuk HeadAccessorySocket."},
		{"id": "store_hat_cat_ears", "name": "Pastel Cat Ears", "tab": "cosmetics", "gold": 0, "sc": 35, "slot": "head", "model": ACC_DIR + "hat_cat_ears.glb", "items": [], "once": true, "desc": "Bando telinga kucing lucu ala Celestia Luna."},
		{"id": "store_knight_helmet", "name": "Royal Knight Helm", "tab": "cosmetics", "gold": 600, "sc": 25, "slot": "head", "model": ACC_DIR + "knight_helmet.glb", "items": [], "once": true, "desc": "Helm ksatria berkilau untuk aksesoris kepala."},
		{"id": "store_pet_skin_pegasus", "name": "Celestial Alicorn Pegasus Skin", "tab": "pet_skins", "gold": 0, "sc": 55, "slot": "pet_pegasus", "model": PET_DIR + "pet_pegasus_t3.glb", "items": [], "once": true, "desc": "Skin Alicorn Pegasus bertanduk emas & halo bintang."},
		{"id": "store_bundle_reset_pack", "name": "Adventurer Reset Bundle", "tab": "bundles", "gold": 0, "sc": 150, "slot": "", "model": ITEM_DIR + "reset_scroll.glb", "items": [{"item_id": "scroll_stat_reset", "qty": 1}, {"item_id": "scroll_job_reset", "qty": 1}], "once": false, "desc": "Paket hemat: 1 Stat Reset Scroll + 1 Job Branch Reset Scroll."},
		{"id": "store_bundle_starter_pet", "name": "Starter Pet Care Pack", "tab": "bundles", "gold": 300, "sc": 20, "slot": "", "model": ITEM_DIR + "pet_egg.glb", "items": [{"item_id": "egg_bird", "qty": 1}, {"item_id": "food_apple", "qty": 5}, {"item_id": "potion_s", "qty": 5}], "once": false, "desc": "1 Starlight Bird Egg + 5 Starlight Apple + 5 HP Potion (S)."},
	]

	for s: Dictionary in specs:
		var st: StoreItemData = StoreItemData.new()
		st.id = s["id"]
		st.display_name = s["name"]
		st.tab = s["tab"]
		st.price_gold = s["gold"]
		st.price_starlight_coins = s["sc"]
		st.cosmetic_slot = s["slot"]
		st.model_path = s["model"]
		var g_items: Array[Dictionary] = []
		for gi: Dictionary in s["items"]:
			g_items.append(gi)
		st.grant_items = g_items
		st.is_one_time = s["once"]
		st.description = s["desc"]
		_save(st, "res://data/store/%s.tres" % st.id)
	return specs.size()
