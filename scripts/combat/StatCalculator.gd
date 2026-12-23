class_name StatCalculator
extends RefCounted

const MAX_LEVEL: int = 100
const BASE_STAT_VALUE: int = 5
const BASE_MOVE_SPEED: float = 6.0


static func exp_required(level: int) -> int:
	var lv: int = clampi(level, 1, MAX_LEVEL)
	return int(floor(100.0 * pow(float(lv), 1.62)))


static func calculate_player_stats(
	player_state: Dictionary,
	job_chain: Array[JobData],
	active_pet_data: PetData = null,
	active_pet_state: Dictionary = {},
	is_mounted: bool = false
) -> Dictionary:
	var level: int = clampi(int(player_state.get("level", 1)), 1, MAX_LEVEL)
	var base_stats: Dictionary = player_state.get("stats", {})

	var total_str: int = int(base_stats.get("str", BASE_STAT_VALUE))
	var total_agi: int = int(base_stats.get("agi", BASE_STAT_VALUE))
	var total_int: int = int(base_stats.get("int", BASE_STAT_VALUE))
	var total_vit: int = int(base_stats.get("vit", BASE_STAT_VALUE))

	var weapon_patk: int = 0
	var weapon_matk: int = 0
	var armor_def: int = 0
	var eq_patk: int = 0
	var eq_matk: int = 0
	var eq_def: int = 0
	var eq_max_hp: int = 0
	var eq_max_mp: int = 0
	var eq_crit_rate: float = 0.0
	var eq_as_pct: float = 0.0
	var eq_ms_pct: float = 0.0
	var active_sets: Array[Dictionary] = []
	var passives: Dictionary = {}

	# Stack permanent stat bonuses & passive traits across the full job lineage (Tier 1 -> Current Tier)
	for job: JobData in job_chain:
		if job == null:
			continue
		total_str += job.bonus_str
		total_agi += job.bonus_agi
		total_int += job.bonus_int
		total_vit += job.bonus_vit
		# Use highest tier weapon/armor base values along the chain
		weapon_patk = maxi(weapon_patk, job.weapon_patk)
		weapon_matk = maxi(weapon_matk, job.weapon_matk)
		armor_def = maxi(armor_def, job.armor_def)
		for mod_key: String in job.passive_modifiers.keys():
			var mod_val: Variant = job.passive_modifiers[mod_key]
			if mod_val is float or mod_val is int:
				passives[mod_key] = float(passives.get(mod_key, 0.0)) + float(mod_val)
			elif mod_val is bool:
				passives[mod_key] = bool(passives.get(mod_key, false)) or bool(mod_val)

	# Aggregate all 8 Equipment Slots (scaled by +8% per Enhance level) + 2pc/4pc Armor Set Bonuses!
	var main_loop: MainLoop = Engine.get_main_loop()
	var reg: Node = (main_loop as SceneTree).root.get_node_or_null("DataRegistry") if main_loop is SceneTree else null
	var eq_map: Variant = player_state.get("equipment", {})
	var set_counts: Dictionary = {}
	if eq_map is Dictionary and reg != null:
		for slot_key: String in (eq_map as Dictionary).keys():
			var slot_entry: Variant = (eq_map as Dictionary)[slot_key]
			if not (slot_entry is Dictionary):
				continue
			var eq_id: String = String((slot_entry as Dictionary).get("eq_id", ""))
			if eq_id.is_empty():
				continue
			var eq: EquipmentData = reg.call("get_equipment", eq_id) as EquipmentData
			if eq == null:
				continue
			var enh_lv: int = clampi(int((slot_entry as Dictionary).get("enhance", 0)), 0, 10)
			var sc: Dictionary = eq.get_scaled_stats(enh_lv)
			eq_patk += int(sc["patk"])
			eq_matk += int(sc["matk"])
			eq_def += int(sc["def"])
			eq_max_hp += int(sc["max_hp"])
			eq_max_mp += int(sc["max_mp"])
			total_str += int(sc["str"])
			total_agi += int(sc["agi"])
			total_int += int(sc["int"])
			total_vit += int(sc["vit"])
			eq_crit_rate += float(sc["crit_rate"])
			eq_as_pct += float(sc["attack_speed_pct"])
			eq_ms_pct += float(sc["move_speed_pct"])
			if not eq.set_id.is_empty():
				set_counts[eq.set_id] = int(set_counts.get(eq.set_id, 0)) + 1

	# Apply active 2-piece & 4-piece EquipmentSetData bonuses
	if reg != null:
		for sid: String in set_counts.keys():
			var cnt: int = int(set_counts[sid])
			var sdata: EquipmentSetData = reg.call("get_equipment_set", sid) as EquipmentSetData
			if sdata == null:
				continue
			var bonus_dicts: Array[Dictionary] = []
			if cnt >= 2:
				bonus_dicts.append(sdata.bonus_2pc_stats)
			if cnt >= 4:
				bonus_dicts.append(sdata.bonus_4pc_stats)
			for bd: Dictionary in bonus_dicts:
				for k: String in bd.keys():
					var v: Variant = bd[k]
					match k:
						"max_hp_pct", "max_mp_pct", "patk_pct", "matk_pct", "def_pct":
							passives[k] = float(passives.get(k, 0.0)) + float(v)
						"def": eq_def += int(v)
						"max_hp": eq_max_hp += int(v)
						"max_mp": eq_max_mp += int(v)
						"patk": eq_patk += int(v)
						"matk": eq_matk += int(v)
						"str": total_str += int(v)
						"agi": total_agi += int(v)
						"int": total_int += int(v)
						"vit": total_vit += int(v)
						"crit_rate": eq_crit_rate += float(v)
						"attack_speed_pct": eq_as_pct += float(v)
						"move_speed_pct": eq_ms_pct += float(v)
			active_sets.append({
				"set_id": sid,
				"display_name": sdata.display_name,
				"count": cnt,
				"bonus_2pc_active": cnt >= 2,
				"bonus_2pc_desc": sdata.bonus_2pc_desc,
				"bonus_4pc_active": cnt >= 4,
				"bonus_4pc_desc": sdata.bonus_4pc_desc,
			})

	# Combine job base weapon/armor + equipped gear bonuses
	weapon_patk += eq_patk
	weapon_matk += eq_matk
	armor_def += eq_def

	# Pet passive scaling (boosted by Saint's pet_effectiveness_pct if unlocked)
	var pet_hp_pct: float = 0.0
	var pet_vit_pct: float = 0.0
	var pet_agi_pct: float = 0.0
	var pet_crit_bonus: float = 0.0
	var pet_patk_pct: float = 0.0
	var pet_matk_pct: float = 0.0
	var mount_speed_bonus: float = 0.0

	if active_pet_data != null and not active_pet_state.is_empty():
		var pet_lv: int = clampi(int(active_pet_state.get("level", 1)), 1, MAX_LEVEL)
		var pet_aff: float = float(active_pet_state.get("affinity", 50.0))
		var pet_eff: float = 1.0 + float(passives.get("pet_effectiveness_pct", 0.0))
		var pet_pct: float = active_pet_data.get_passive_pct(pet_lv, pet_aff) * pet_eff

		match active_pet_data.passive_stat_type:
			"hp_vit":
				pet_hp_pct += pet_pct
				pet_vit_pct += pet_pct
			"agi_crit":
				pet_agi_pct += pet_pct
				pet_crit_bonus += pet_pct * 50.0
			"patk_matk":
				pet_patk_pct += pet_pct
				pet_matk_pct += pet_pct

		if is_mounted:
			var pet_stage: int = int(active_pet_state.get("stage", 1))
			mount_speed_bonus = active_pet_data.get_mount_speed_bonus(pet_stage)

	var eff_vit: float = float(total_vit) * (1.0 + pet_vit_pct)
	var eff_agi: float = float(total_agi) * (1.0 + pet_agi_pct)

	# Exact SDD base derived formulas (01_GAME_DESIGN_AND_SYSTEMS.md Section 3.2) + Equipment bonuses
	var base_max_hp: float = 120.0 + float(level) * 24.0 + eff_vit * 18.0 + float(total_str) * 4.0 + float(eq_max_hp)
	var base_max_mp: float = 60.0 + float(level) * 10.0 + float(total_int) * 12.0 + float(eq_max_mp)
	var base_patk: float = 14.0 + float(level) * 2.5 + float(total_str) * 2.8 + eff_agi * 0.7 + float(weapon_patk)
	var base_matk: float = 14.0 + float(level) * 2.5 + float(total_int) * 3.2 + float(weapon_matk)
	var base_def: float = 6.0 + float(level) * 1.4 + eff_vit * 1.9 + float(armor_def)
	var base_as: float = clampf(1.0 + eff_agi * 0.008, 1.0, 2.6)
	var base_crit_rate: float = clampf(5.0 + eff_agi * 0.25 + eq_crit_rate, 5.0, 75.0)
	var base_crit_mult: float = 1.75
	var base_evasion: float = clampf(2.0 + eff_agi * 0.18, 2.0, 45.0)

	# Apply cumulative Job Passive percentages + Equipment/Set + Pet bonuses
	var max_hp: int = maxi(1, int(round(base_max_hp * (1.0 + float(passives.get("max_hp_pct", 0.0)) + pet_hp_pct))))
	var max_mp: int = maxi(1, int(round(base_max_mp * (1.0 + float(passives.get("max_mp_pct", 0.0))))))
	var patk: int = maxi(1, int(round(base_patk * (1.0 + float(passives.get("patk_pct", 0.0)) + pet_patk_pct))))
	var matk: int = maxi(1, int(round(base_matk * (1.0 + float(passives.get("matk_pct", 0.0)) + pet_matk_pct))))
	var def_val: int = maxi(1, int(round(base_def * (1.0 + float(passives.get("def_pct", 0.0))))))
	var attack_speed: float = clampf(base_as * (1.0 + float(passives.get("attack_speed_pct", 0.0)) + eq_as_pct), 1.0, 3.2)
	var crit_rate: float = clampf(base_crit_rate + float(passives.get("crit_rate", 0.0)) + pet_crit_bonus, 5.0, 95.0)
	var crit_mult: float = base_crit_mult + float(passives.get("crit_mult", 0.0))
	var evasion: float = clampf(base_evasion + float(passives.get("evasion", 0.0)), 2.0, 70.0)
	var move_speed: float = BASE_MOVE_SPEED * (1.0 + float(passives.get("move_speed_pct", 0.0)) + eq_ms_pct + mount_speed_bonus)

	return {
		"level": level,
		"str": total_str,
		"agi": int(round(eff_agi)),
		"int": total_int,
		"vit": int(round(eff_vit)),
		"max_hp": max_hp,
		"max_mp": max_mp,
		"patk": patk,
		"matk": matk,
		"def": def_val,
		"attack_speed": attack_speed,
		"crit_rate": crit_rate,
		"crit_mult": crit_mult,
		"evasion": evasion,
		"move_speed": move_speed,
		"weapon_patk": weapon_patk,
		"weapon_matk": weapon_matk,
		"armor_def": armor_def,
		"active_sets": active_sets,
		"passives": passives,
	}


static func _apply_set_bonus_dict(bonus_dict: Dictionary, passives: Dictionary, flat_cb: Callable) -> void:
	for k: String in bonus_dict.keys():
		var v: Variant = bonus_dict[k]
		if k in ["max_hp_pct", "max_mp_pct", "patk_pct", "matk_pct", "def_pct"]:
			passives[k] = float(passives.get(k, 0.0)) + float(v)
		else:
			flat_cb.call(k, v)
