extends Node

const SAVE_SCHEMA_VERSION: int = 1

var current_zone: String = "StarlightForest"
var is_mounted: bool = false
var auto_battle_enabled: bool = false
var unlocked_zones: Array[String] = ["StarlightForest", "SunnyHarbor", "SunnyMeadow", "ShroomForest", "StarlightRuins"]

var player: Dictionary = {}
var store: Dictionary = {}
var inventory: Array[Dictionary] = []
var pets: Dictionary = {}
var quests: Dictionary = {}


func _ready() -> void:
	reset_to_defaults()


static func create_default_save_dict() -> Dictionary:
	return {
		"version": SAVE_SCHEMA_VERSION,
		"saved_at": "",
		"zone": "StarlightForest",
		"unlocked_zones": ["StarlightForest", "SunnyHarbor", "SunnyMeadow", "ShroomForest", "StarlightRuins"],
		"player": {
			"name": "StarlightHero",
			"guild_rank": "E",
			"guild_exp": 0,
			"citizen_title": "Newcomer",
			"gov_reputation": 0,
			"appearance": {
				"gender": "male",
				"preset_id": "vroid_chibi",
				"model_variant": "chibi_vroid",
				"body_style": "style_a",
				"hair_style": "hair_spiky",
				"hair_color": "default",
				"skin_color": "#FFE0C2",
				"eye_style": "eye_bright",
				"outfit_color": "#3B82F6",
				"head_accessory": "",
				"back_accessory": "",
				"weapon_enhance": 0,
			},
			"level": 1,
			"exp": 0,
			"job_id": "fighter",
			"stat_points": 0,
			"skill_points": 0,
			"stats": {"str": 5, "agi": 5, "int": 5, "vit": 5},
			"skill_levels": {},
			"hotbar": ["", "", "", "", "", ""],
			"gold": 100,
			"starlight_coins": 0,
			"hp": 250,
			"mp": 130,
		},
		"store": {
			"unlocked_cosmetics": [],
		},
		"inventory": [
			{"item_id": "potion_s", "qty": 5},
			{"item_id": "food_apple", "qty": 3},
		],
		"pets": {
			"active_index": -1,
			"auto_loot": true,
			"owned": [],
		},
		"quests": {},
	}


func reset_to_defaults() -> void:
	from_save_dict(create_default_save_dict())


func new_game(character_name: String, base_job_id: String, appearance_overrides: Dictionary = {}) -> void:
	reset_to_defaults()
	player["name"] = character_name.strip_edges() if not character_name.strip_edges().is_empty() else "StarlightHero"
	var valid_job: String = base_job_id if DataRegistry.get_job(base_job_id) != null else "fighter"
	player["job_id"] = valid_job
	var app: Dictionary = player["appearance"]
	for k: String in appearance_overrides.keys():
		app[k] = appearance_overrides[k]

	_unlock_job_skills_to_state(valid_job)
	var computed: Dictionary = get_computed_stats()
	player["hp"] = int(computed["max_hp"])
	player["mp"] = int(computed["max_mp"])
	current_zone = "StarlightForest"
	is_mounted = false
	EventBus.player_stats_changed.emit()
	EventBus.player_hp_mp_changed.emit(int(player["hp"]), int(computed["max_hp"]), int(player["mp"]), int(computed["max_mp"]))


func _unlock_job_skills_to_state(job_id: String) -> void:
	var unlocked: Array[String] = DataRegistry.get_unlocked_skill_ids_for_job(job_id)
	var skill_levels: Dictionary = player.get("skill_levels", {})
	var hotbar: Array = player.get("hotbar", ["", "", "", "", "", ""])
	while hotbar.size() < 6:
		hotbar.append("")

	for sid: String in unlocked:
		if not skill_levels.has(sid):
			skill_levels[sid] = 1
		var sdata: SkillData = DataRegistry.get_skill(sid)
		if sdata != null and sdata.is_ultimate:
			hotbar[5] = sid
		elif not (sid in hotbar):
			for i: int in range(5):
				if String(hotbar[i]).is_empty():
					hotbar[i] = sid
					break
	player["skill_levels"] = skill_levels
	player["hotbar"] = hotbar


func get_active_pet_state() -> Dictionary:
	var idx: int = int(pets.get("active_index", -1))
	var owned: Array = pets.get("owned", [])
	if idx >= 0 and idx < owned.size() and owned[idx] is Dictionary:
		return owned[idx] as Dictionary
	return {}


func get_active_pet_data() -> PetData:
	var pstate: Dictionary = get_active_pet_state()
	if pstate.is_empty():
		return null
	return DataRegistry.get_pet(String(pstate.get("pet_id", "")))


func get_computed_stats() -> Dictionary:
	var job_chain: Array[JobData] = DataRegistry.get_job_chain(String(player.get("job_id", "fighter")))
	return StatCalculator.calculate_player_stats(
		player,
		job_chain,
		get_active_pet_data(),
		get_active_pet_state(),
		is_mounted
	)


func add_exp(amount: int) -> void:
	if amount <= 0:
		return
	var lv: int = int(player["level"])
	if lv < StatCalculator.MAX_LEVEL:
		player["exp"] = int(player["exp"]) + amount
		var leveled_up: bool = false
		while lv < StatCalculator.MAX_LEVEL:
			var req: int = StatCalculator.exp_required(lv)
			if int(player["exp"]) < req:
				break
			player["exp"] = int(player["exp"]) - req
			lv += 1
			player["level"] = lv
			player["stat_points"] = int(player["stat_points"]) + 3
			player["skill_points"] = int(player["skill_points"]) + 1
			leveled_up = true
			EventBus.player_leveled_up.emit(lv)
		if lv >= StatCalculator.MAX_LEVEL:
			player["exp"] = 0
		if leveled_up:
			var stats: Dictionary = get_computed_stats()
			player["hp"] = int(stats["max_hp"])
			player["mp"] = int(stats["max_mp"])
			EventBus.player_stats_changed.emit()
			EventBus.player_hp_mp_changed.emit(int(player["hp"]), int(stats["max_hp"]), int(player["mp"]), int(stats["max_mp"]))
		EventBus.player_exp_changed.emit(int(player["exp"]), StatCalculator.exp_required(lv), lv)

	# Active pet gains 50% of monster EXP (01_GAME_DESIGN_AND_SYSTEMS.md Section 5.3)
	var pet_state: Dictionary = get_active_pet_state()
	if not pet_state.is_empty():
		_add_pet_exp(pet_state, maxi(1, int(floor(float(amount) * 0.5))))


func _add_pet_exp(pet_state: Dictionary, amount: int) -> void:
	var plv: int = int(pet_state.get("level", 1))
	if plv >= StatCalculator.MAX_LEVEL:
		return
	pet_state["exp"] = int(pet_state.get("exp", 0)) + amount
	while plv < StatCalculator.MAX_LEVEL:
		var req: int = StatCalculator.exp_required(plv)
		if int(pet_state["exp"]) < req:
			break
		pet_state["exp"] = int(pet_state["exp"]) - req
		plv += 1
		pet_state["level"] = plv
	EventBus.pet_updated.emit(pet_state)


func allocate_stat(stat_key: String, points: int = 1) -> bool:
	if not (stat_key in ["str", "agi", "int", "vit"]) or points <= 0:
		return false
	if int(player["stat_points"]) < points:
		return false
	player["stat_points"] = int(player["stat_points"]) - points
	var s: Dictionary = player["stats"]
	s[stat_key] = int(s.get(stat_key, 5)) + points
	EventBus.player_stats_changed.emit()
	return true


func reset_stats() -> void:
	var s: Dictionary = player["stats"]
	var spent: int = 0
	for k: String in ["str", "agi", "int", "vit"]:
		var val: int = int(s.get(k, 5))
		if val > 5:
			spent += val - 5
		s[k] = 5
	player["stat_points"] = int(player["stat_points"]) + spent
	EventBus.player_stats_changed.emit()


func can_advance_job(target_job_id: String) -> Dictionary:
	var target: JobData = DataRegistry.get_job(target_job_id)
	if target == null:
		return {"ok": false, "reason": "Job tidak ditemukan."}
	var cur_job_id: String = String(player["job_id"])
	if target.parent_job_id != cur_job_id:
		return {"ok": false, "reason": "Harus naik dari job cabang sebelumnya."}
	if int(player["level"]) < target.required_level:
		return {"ok": false, "reason": "Minimal Level %d diperlukan." % target.required_level}
	if int(player["gold"]) < target.advancement_cost_gold:
		return {"ok": false, "reason": "Gold tidak cukup (%d G)." % target.advancement_cost_gold}
	if not target.required_quest_id.is_empty():
		var qstate: Dictionary = quests.get(target.required_quest_id, {})
		if String(qstate.get("status", "")) != "completed":
			return {"ok": false, "reason": "Selesaikan ujian %s terlebih dahulu." % target.required_quest_id}
	return {"ok": true, "reason": ""}


func advance_job(target_job_id: String) -> bool:
	var check: Dictionary = can_advance_job(target_job_id)
	if not bool(check["ok"]):
		return false
	var target: JobData = DataRegistry.get_job(target_job_id)
	player["gold"] = int(player["gold"]) - target.advancement_cost_gold
	player["job_id"] = target.id
	_unlock_job_skills_to_state(target.id)
	var stats: Dictionary = get_computed_stats()
	player["hp"] = int(stats["max_hp"])
	player["mp"] = int(stats["max_mp"])
	EventBus.player_job_changed.emit(target.id)
	EventBus.player_stats_changed.emit()
	EventBus.player_hp_mp_changed.emit(int(player["hp"]), int(stats["max_hp"]), int(player["mp"]), int(stats["max_mp"]))
	return true


func add_item(item_id: String, qty: int = 1) -> void:
	if qty <= 0 or DataRegistry.get_item(item_id) == null:
		return
	for entry: Dictionary in inventory:
		if String(entry.get("item_id", "")) == item_id:
			entry["qty"] = int(entry.get("qty", 0)) + qty
			EventBus.inventory_changed.emit()
			return
	inventory.append({"item_id": item_id, "qty": qty})
	EventBus.inventory_changed.emit()


func remove_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0:
		return false
	for i: int in range(inventory.size()):
		if String(inventory[i].get("item_id", "")) == item_id:
			var cur: int = int(inventory[i].get("qty", 0))
			if cur < qty:
				return false
			if cur == qty:
				inventory.remove_at(i)
			else:
				inventory[i]["qty"] = cur - qty
			EventBus.inventory_changed.emit()
			return true
	return false


func get_item_qty(item_id: String) -> int:
	for entry: Dictionary in inventory:
		if String(entry.get("item_id", "")) == item_id:
			return int(entry.get("qty", 0))
	return 0


func hatch_pet_egg(egg_item_id: String, nickname: String = "") -> bool:
	var item: ItemData = DataRegistry.get_item(egg_item_id)
	if item == null or item.category != "pet_egg":
		return false
	var pet_id: String = String(item.effects.get("pet_id", ""))
	var pdata: PetData = DataRegistry.get_pet(pet_id)
	if pdata == null or not remove_item(egg_item_id, 1):
		return false
	var new_pet: Dictionary = {
		"pet_id": pdata.id,
		"nickname": nickname if not nickname.is_empty() else pdata.display_name,
		"level": 1,
		"exp": 0,
		"stage": 1,
		"affinity": 50,
		"hunger": 100,
	}
	var owned: Array = pets.get("owned", [])
	owned.append(new_pet)
	pets["owned"] = owned
	if int(pets.get("active_index", -1)) < 0:
		pets["active_index"] = owned.size() - 1
	EventBus.pet_updated.emit(get_active_pet_state())
	EventBus.player_stats_changed.emit()
	return true


func feed_active_pet(food_item_id: String) -> bool:
	var pstate: Dictionary = get_active_pet_state()
	var food: ItemData = DataRegistry.get_item(food_item_id)
	if pstate.is_empty() or food == null or food.category != "pet_food":
		return false
	if not remove_item(food_item_id, 1):
		return false
	var h_gain: int = int(food.effects.get("hunger", 35))
	var a_gain: int = int(food.effects.get("affinity", 5))
	pstate["hunger"] = mini(100, int(pstate.get("hunger", 0)) + h_gain)
	pstate["affinity"] = mini(100, int(pstate.get("affinity", 0)) + a_gain)
	EventBus.pet_updated.emit(pstate)
	EventBus.player_stats_changed.emit()
	return true


func evolve_active_pet() -> bool:
	var pstate: Dictionary = get_active_pet_state()
	var pdata: PetData = get_active_pet_data()
	if pstate.is_empty() or pdata == null:
		return false
	var cur_stage: int = int(pstate.get("stage", 1))
	var target_stage: int = pdata.get_stage_for_level(int(pstate.get("level", 1)))
	if target_stage <= cur_stage:
		return false
	pstate["stage"] = cur_stage + 1
	EventBus.pet_updated.emit(pstate)
	EventBus.player_stats_changed.emit()
	return true


func toggle_mount() -> bool:
	if not DataRegistry.is_feature_enabled("enable_pet_mount"):
		return false
	var pstate: Dictionary = get_active_pet_state()
	var pdata: PetData = get_active_pet_data()
	if pstate.is_empty() or pdata == null:
		is_mounted = false
		return false
	var stage: int = int(pstate.get("stage", 1))
	if not is_mounted and stage < pdata.mount_unlock_stage:
		return false
	is_mounted = not is_mounted
	EventBus.mount_state_changed.emit(is_mounted, pdata.id, stage)
	EventBus.player_stats_changed.emit()
	return is_mounted


func to_save_dict() -> Dictionary:
	return {
		"version": SAVE_SCHEMA_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"zone": current_zone,
		"unlocked_zones": unlocked_zones.duplicate(),
		"player": player.duplicate(true),
		"store": store.duplicate(true),
		"inventory": inventory.duplicate(true),
		"pets": pets.duplicate(true),
		"quests": quests.duplicate(true),
	}


func from_save_dict(data: Dictionary) -> void:
	current_zone = String(data.get("zone", "StarlightForest"))
	unlocked_zones.clear()
	for z: Variant in data.get("unlocked_zones", ["StarlightForest", "SunnyHarbor"]):
		unlocked_zones.append(String(z))
	player = (data.get("player", {}) as Dictionary).duplicate(true)
	store = (data.get("store", {}) as Dictionary).duplicate(true)
	inventory.clear()
	for item_entry: Variant in data.get("inventory", []):
		if item_entry is Dictionary:
			inventory.append((item_entry as Dictionary).duplicate(true))
	pets = (data.get("pets", {}) as Dictionary).duplicate(true)
	quests = (data.get("quests", {}) as Dictionary).duplicate(true)
	is_mounted = false
