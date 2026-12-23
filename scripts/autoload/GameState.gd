extends Node

const SAVE_SCHEMA_VERSION: int = 3
# Stat reset: memakai 1 item ini (dari Store `store_bundle_reset_pack`) atau membayar Gold seharga price_gold item tersebut.
const STAT_RESET_ITEM_ID: String = "scroll_stat_reset"
const STAT_POINTS_PER_LEVEL: int = 3
const SKILL_POINTS_PER_LEVEL: int = 1
# Naik level skill: biaya skill point per level (ultimate lebih mahal) & syarat level karakter per level skill.
const SKILL_LEVEL_POINT_COST: int = 1
const SKILL_LEVEL_POINT_COST_ULTIMATE: int = 2
const SKILL_LEVEL_PLAYER_LV_STEP: int = 3

var current_zone: String = "StarlightForest"
var is_mounted: bool = false
var auto_battle_enabled: bool = false
var unlocked_zones: Array[String] = ["StarlightForest", "SunnyHarbor", "SunnyMeadow", "ShroomForest", "StarlightRuins"]

var player: Dictionary = {}
var store: Dictionary = {}
var inventory: Array[Dictionary] = []
var pets: Dictionary = {}
var quests: Dictionary = {}
# Quest meta (save v2): {"tracked_quest_id": String, "last_daily_reset": "YYYY-MM-DD", "prologue_seen": bool}
var quest_meta: Dictionary = {}

## Unified "Karakter & Tas" bag capacity (gear pieces + item stacks share the same 60 cells)
const BAG_CAPACITY: int = 60
## True while a full-screen UI window (Karakter & Tas, menus) owns the mouse: combat input is ignored.
var ui_modal_open: bool = false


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
			"equipment": {
				"weapon": {"eq_id": "", "enhance": 0},
				"offhand": {"eq_id": "", "enhance": 0},
				"head": {"eq_id": "", "enhance": 0},
				"body": {"eq_id": "", "enhance": 0},
				"pants": {"eq_id": "", "enhance": 0},
				"hands": {"eq_id": "", "enhance": 0},
				"accessory_1": {"eq_id": "", "enhance": 0},
				"accessory_2": {"eq_id": "", "enhance": 0},
			},
			"equipment_bag": [],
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
		"quest_meta": {
			"tracked_quest_id": "",
			"last_daily_reset": "",
			"prologue_seen": false,
		},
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
	_equip_starter_gear(valid_job)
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
			player["stat_points"] = int(player["stat_points"]) + STAT_POINTS_PER_LEVEL
			player["skill_points"] = int(player["skill_points"]) + SKILL_POINTS_PER_LEVEL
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


func get_stat_reset_gold_cost() -> int:
	var item: ItemData = DataRegistry.get_item(STAT_RESET_ITEM_ID)
	return item.price_gold if item != null else 1000


func get_skill_level(skill_id: String) -> int:
	var sd: SkillData = DataRegistry.get_skill(skill_id)
	var max_lv: int = sd.max_level if sd != null else 10
	return clampi(int((player.get("skill_levels", {}) as Dictionary).get(skill_id, 1)), 1, max_lv)


func get_skill_level_up_cost(skill_id: String) -> int:
	var sd: SkillData = DataRegistry.get_skill(skill_id)
	return SKILL_LEVEL_POINT_COST_ULTIMATE if (sd != null and sd.is_ultimate) else SKILL_LEVEL_POINT_COST


# Level karakter minimum untuk menaikkan skill ke target_level (Lv.2 = Lv.4 karakter, Lv.10 = Lv.28).
func get_skill_level_player_req(target_level: int) -> int:
	return 1 + (target_level - 1) * SKILL_LEVEL_PLAYER_LV_STEP


func can_level_up_skill(skill_id: String) -> Dictionary:
	var sd: SkillData = DataRegistry.get_skill(skill_id)
	var levels: Dictionary = player.get("skill_levels", {}) as Dictionary
	if sd == null or not levels.has(skill_id):
		return {"ok": false, "reason": "Skill belum dipelajari."}
	var cur: int = get_skill_level(skill_id)
	if cur >= sd.max_level:
		return {"ok": false, "reason": "%s sudah level maksimum (Lv.%d)." % [sd.display_name, sd.max_level]}
	var need_lv: int = get_skill_level_player_req(cur + 1)
	if int(player.get("level", 1)) < need_lv:
		return {"ok": false, "reason": "Butuh karakter Lv.%d untuk %s Lv.%d." % [need_lv, sd.display_name, cur + 1]}
	var cost: int = get_skill_level_up_cost(skill_id)
	if int(player.get("skill_points", 0)) < cost:
		return {"ok": false, "reason": "Skill Point kurang (butuh %d)." % cost}
	return {"ok": true, "reason": ""}


func level_up_skill(skill_id: String) -> Dictionary:
	var chk: Dictionary = can_level_up_skill(skill_id)
	if not bool(chk["ok"]):
		return chk
	var sd: SkillData = DataRegistry.get_skill(skill_id)
	var new_lv: int = get_skill_level(skill_id) + 1
	player["skill_points"] = int(player.get("skill_points", 0)) - get_skill_level_up_cost(skill_id)
	(player["skill_levels"] as Dictionary)[skill_id] = new_lv
	EventBus.player_stats_changed.emit()
	return {"ok": true, "reason": "%s naik ke Lv.%d!" % [sd.display_name, new_lv]}


func get_spent_stat_points() -> int:
	var s: Dictionary = player.get("stats", {})
	var spent: int = 0
	for k: String in ["str", "agi", "int", "vit"]:
		spent += maxi(0, int(s.get(k, 5)) - 5)
	return spent


# Reset stat berbayar: use_item=true memakai Stat Reset Scroll, selain itu membayar Gold.
func reset_stats_paid(use_item: bool) -> Dictionary:
	if get_spent_stat_points() <= 0:
		return {"ok": false, "reason": "Belum ada stat point yang dibagikan."}
	if use_item:
		if not remove_item(STAT_RESET_ITEM_ID, 1):
			return {"ok": false, "reason": "Stat Reset Scroll tidak ada di tas (dapatkan dari Adventurer Reset Bundle di Store)."}
	else:
		var cost: int = get_stat_reset_gold_cost()
		if int(player.get("gold", 0)) < cost:
			return {"ok": false, "reason": "Gold tidak cukup (%d G)." % cost}
		player["gold"] = int(player.get("gold", 0)) - cost
	reset_stats()
	_clamp_hp_mp_after_stat_change()
	return {"ok": true, "reason": "Stat berhasil direset. Bagikan ulang stat point-mu!"}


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
			entry["new"] = true
			EventBus.inventory_changed.emit()
			return
	inventory.append({"item_id": item_id, "qty": qty, "new": true})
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


# ==============================================================================
# EQUIPMENT SYSTEM (8 Slots, 21 Level Tiers Lv.1-100, Set Bonuses, Enhance +0..+10)
# ==============================================================================
func _ensure_equipment_containers() -> void:
	if not player.has("equipment") or not (player["equipment"] is Dictionary):
		player["equipment"] = {}
	var eq_map: Dictionary = player["equipment"]
	for slot_name: String in EquipmentData.VALID_SLOTS:
		if not eq_map.has(slot_name) or not (eq_map[slot_name] is Dictionary):
			eq_map[slot_name] = {"eq_id": "", "enhance": 0}
	if not player.has("equipment_bag") or not (player["equipment_bag"] is Array):
		player["equipment_bag"] = []


func _equip_starter_gear(base_job_id: String) -> void:
	_ensure_equipment_containers()
	var starter: Dictionary = DataRegistry.get_starter_equipment_for_job(base_job_id)
	var eq_map: Dictionary = player["equipment"]
	for slot_name: String in starter.keys():
		var eq_id: String = String(starter[slot_name])
		if DataRegistry.get_equipment(eq_id) != null:
			eq_map[slot_name] = {"eq_id": eq_id, "enhance": 0}
	_sync_weapon_enhance_appearance()


func get_base_job_id() -> String:
	var jd: JobData = DataRegistry.get_job(String(player.get("job_id", "fighter")))
	if jd != null and not jd.base_job_id.is_empty():
		return jd.base_job_id
	return "fighter"


func add_equipment_to_bag(eq_id: String, enhance_level: int = 0) -> bool:
	if DataRegistry.get_equipment(eq_id) == null:
		return false
	_ensure_equipment_containers()
	var bag: Array = player["equipment_bag"]
	bag.append({"eq_id": eq_id, "enhance": clampi(enhance_level, 0, 10), "new": true})
	EventBus.inventory_changed.emit()
	return true


func get_bag_used() -> int:
	_ensure_equipment_containers()
	return (player["equipment_bag"] as Array).size() + inventory.size()


## Power Score shown on the Karakter & Tas paperdoll (single comparable number for gear progress).
static func compute_power_score(stats: Dictionary) -> int:
	var prim: int = int(stats.get("str", 0)) + int(stats.get("agi", 0)) + int(stats.get("int", 0)) + int(stats.get("vit", 0))
	var p: float = float(stats.get("patk", 0)) + float(stats.get("matk", 0)) + float(stats.get("def", 0)) * 1.2
	p += float(stats.get("max_hp", 0)) * 0.1 + float(stats.get("max_mp", 0)) * 0.05 + float(prim) * 1.5
	p += float(stats.get("crit_rate", 0.0)) * 8.0
	return int(round(p))


func sell_bag_equipment(bag_index: int) -> Dictionary:
	_ensure_equipment_containers()
	var bag: Array = player["equipment_bag"]
	if bag_index < 0 or bag_index >= bag.size():
		return {"ok": false, "reason": "Slot tas tidak valid."}
	var entry: Dictionary = bag[bag_index] as Dictionary
	var eq: EquipmentData = DataRegistry.get_equipment(String(entry.get("eq_id", "")))
	if eq == null:
		return {"ok": false, "reason": "Equipment tidak ditemukan."}
	var price: int = int(round(float(eq.sell_gold) * (1.0 + 0.15 * float(int(entry.get("enhance", 0))))))
	bag.remove_at(bag_index)
	player["gold"] = int(player.get("gold", 0)) + price
	AudioManager.play_sfx_id("coin")
	EventBus.inventory_changed.emit()
	EventBus.player_stats_changed.emit()
	return {"ok": true, "gold": price, "reason": "Menjual %s (+%d G)." % [eq.display_name, price]}


func sell_item(item_id: String, qty: int = 1) -> Dictionary:
	var it: ItemData = DataRegistry.get_item(item_id)
	if it == null or not remove_item(item_id, qty):
		return {"ok": false, "reason": "Item tidak tersedia."}
	var price: int = maxi(1, it.sell_gold) * qty
	player["gold"] = int(player.get("gold", 0)) + price
	AudioManager.play_sfx_id("coin")
	EventBus.player_stats_changed.emit()
	return {"ok": true, "gold": price, "reason": "Menjual %s x%d (+%d G)." % [it.display_name, qty, price]}


## Uses a stackable item from the bag (HP potion, pet food, pet egg). Returns {ok, reason}.
func use_item(item_id: String) -> Dictionary:
	var it: ItemData = DataRegistry.get_item(item_id)
	if it == null or get_item_qty(item_id) <= 0:
		return {"ok": false, "reason": "Item tidak tersedia."}
	match it.category:
		"potion", "consumable":
			var stats: Dictionary = get_computed_stats()
			var mhp: int = int(stats["max_hp"])
			var heal: int = int(it.effects.get("heal_hp", it.effects.get("hp", 80)))
			remove_item(item_id, 1)
			player["hp"] = mini(mhp, int(player.get("hp", mhp)) + heal)
			AudioManager.play_sfx_id("potion")
			EventBus.player_hp_mp_changed.emit(int(player["hp"]), mhp, int(player.get("mp", 0)), int(stats["max_mp"]))
			return {"ok": true, "reason": "Memulihkan %d HP." % heal}
		"pet_food":
			if feed_active_pet(item_id):
				return {"ok": true, "reason": "Pet menikmati %s!" % it.display_name}
			return {"ok": false, "reason": "Panggil pet dulu untuk memberi makan."}
		"pet_egg":
			if hatch_pet_egg(item_id):
				return {"ok": true, "reason": "%s menetas!" % it.display_name}
			return {"ok": false, "reason": "Telur belum bisa ditetaskan."}
	return {"ok": false, "reason": "%s tidak bisa digunakan langsung." % it.display_name}


func can_equip_equipment(eq_id: String) -> Dictionary:
	var eq: EquipmentData = DataRegistry.get_equipment(eq_id)
	if eq == null:
		return {"ok": false, "reason": "Equipment tidak ditemukan."}
	var plv: int = int(player.get("level", 1))
	if plv < eq.required_level:
		return {"ok": false, "reason": "Membutuhkan minimal Level %d." % eq.required_level}
	var base_job: String = get_base_job_id()
	if not eq.is_allowed_for_base_job(base_job):
		return {"ok": false, "reason": "Khusus job %s." % ", ".join(eq.allowed_base_jobs)}
	return {"ok": true, "reason": ""}


func equip_direct(eq_id: String, enhance_level: int = 0) -> Dictionary:
	var check: Dictionary = can_equip_equipment(eq_id)
	if not bool(check["ok"]):
		return check
	_ensure_equipment_containers()
	var eq: EquipmentData = DataRegistry.get_equipment(eq_id)
	var eq_map: Dictionary = player["equipment"]
	var old_entry: Dictionary = eq_map.get(eq.slot, {"eq_id": "", "enhance": 0}) as Dictionary
	var old_id: String = String(old_entry.get("eq_id", ""))
	if not old_id.is_empty():
		(player["equipment_bag"] as Array).append({"eq_id": old_id, "enhance": int(old_entry.get("enhance", 0))})
	eq_map[eq.slot] = {"eq_id": eq_id, "enhance": clampi(enhance_level, 0, 10)}
	_sync_weapon_enhance_appearance()
	_clamp_hp_mp_after_stat_change()
	EventBus.equipment_changed.emit()
	EventBus.inventory_changed.emit()
	EventBus.player_stats_changed.emit()
	return {"ok": true, "reason": ""}


func equip_from_bag(bag_index: int) -> Dictionary:
	_ensure_equipment_containers()
	var bag: Array = player["equipment_bag"]
	if bag_index < 0 or bag_index >= bag.size():
		return {"ok": false, "reason": "Slot tas tidak valid."}
	var entry: Dictionary = bag[bag_index] as Dictionary
	var eq_id: String = String(entry.get("eq_id", ""))
	var enh: int = int(entry.get("enhance", 0))
	var check: Dictionary = can_equip_equipment(eq_id)
	if not bool(check["ok"]):
		return check
	bag.remove_at(bag_index)
	return equip_direct(eq_id, enh)


func unequip_slot(slot_name: String) -> bool:
	_ensure_equipment_containers()
	var eq_map: Dictionary = player["equipment"]
	if not eq_map.has(slot_name):
		return false
	var cur: Dictionary = eq_map[slot_name] as Dictionary
	var eq_id: String = String(cur.get("eq_id", ""))
	if eq_id.is_empty():
		return false
	(player["equipment_bag"] as Array).append({"eq_id": eq_id, "enhance": int(cur.get("enhance", 0))})
	eq_map[slot_name] = {"eq_id": "", "enhance": 0}
	_sync_weapon_enhance_appearance()
	_clamp_hp_mp_after_stat_change()
	EventBus.equipment_changed.emit()
	EventBus.inventory_changed.emit()
	EventBus.player_stats_changed.emit()
	return true


func enhance_equipped_slot(slot_name: String, use_protection: bool = false, force_success: bool = false) -> Dictionary:
	_ensure_equipment_containers()
	var eq_map: Dictionary = player["equipment"]
	if not eq_map.has(slot_name):
		return {"ok": false, "reason": "Slot tidak ditemukan."}
	var cur: Dictionary = eq_map[slot_name] as Dictionary
	var eq_id: String = String(cur.get("eq_id", ""))
	var eq: EquipmentData = DataRegistry.get_equipment(eq_id)
	if eq == null or not eq.can_enhance:
		return {"ok": false, "reason": "Tidak ada equipment yang bisa di-enhance di slot ini."}
	var cur_enh: int = int(cur.get("enhance", 0))
	if cur_enh >= 10:
		return {"ok": false, "reason": "Sudah mencapai batas maksimal (+10)."}
	var preview: Dictionary = get_enhance_preview(slot_name)
	var stone_cost: int = int(preview["stone_cost"])
	var gold_cost: int = int(preview["gold_cost"])
	if get_item_qty("starlight_stone") < stone_cost:
		return {"ok": false, "reason": "Membutuhkan %d Starlight Stone." % stone_cost}
	if int(player.get("gold", 0)) < gold_cost:
		return {"ok": false, "reason": "Membutuhkan %d Gold." % gold_cost}
	if use_protection and get_item_qty("protection_scroll") < 1:
		return {"ok": false, "reason": "Protection Scroll tidak tersedia."}

	remove_item("starlight_stone", stone_cost)
	player["gold"] = int(player.get("gold", 0)) - gold_cost
	if use_protection:
		remove_item("protection_scroll", 1)

	var rate: float = float(preview["rate"])
	var success: bool = force_success or (randf() <= rate)
	if success:
		cur["enhance"] = cur_enh + 1
		eq_map[slot_name] = cur
		_sync_weapon_enhance_appearance()
		AudioManager.play_sfx_id("enhance_ok")
		EventBus.equipment_changed.emit()
		EventBus.player_stats_changed.emit()
		return {"ok": true, "success": true, "new_enhance": cur_enh + 1, "reason": "Berhasil! %s menjadi +%d!" % [eq.display_name, cur_enh + 1]}
	else:
		if not use_protection and cur_enh >= 5:
			cur["enhance"] = maxi(0, cur_enh - 1)
			eq_map[slot_name] = cur
		_sync_weapon_enhance_appearance()
		AudioManager.play_sfx_id("enhance_fail")
		EventBus.equipment_changed.emit()
		EventBus.player_stats_changed.emit()
		return {"ok": true, "success": false, "new_enhance": int(cur["enhance"]), "reason": "Enhance gagal! (%s tetap +%d)" % [eq.display_name, int(cur["enhance"])]}


## Single source of truth for the Tempa (enhance) UI and enhance_equipped_slot():
## success rate +1..+3 100%, +4 85%, +5 75%, +6 65%, +7 55%, +8 45%, +9 35%, +10 25%.
## Failing at +5 or higher without a Protection Scroll drops the gear by 1.
func get_enhance_preview(slot_name: String) -> Dictionary:
	_ensure_equipment_containers()
	var cur: Dictionary = (player["equipment"] as Dictionary).get(slot_name, {}) as Dictionary
	var eq: EquipmentData = DataRegistry.get_equipment(String(cur.get("eq_id", "")))
	var cur_enh: int = int(cur.get("enhance", 0))
	var res: Dictionary = {
		"eq": eq, "current": cur_enh, "next": mini(10, cur_enh + 1), "maxed": cur_enh >= 10,
		"rate": 1.0 if cur_enh < 3 else clampf(0.95 - float(cur_enh - 2) * 0.10, 0.25, 0.90),
		"stone_cost": 1 + (cur_enh / 3), "gold_cost": 0, "can_downgrade": cur_enh >= 5,
	}
	if eq != null:
		res["gold_cost"] = 40 + cur_enh * 65 + eq.required_level * 8
	return res


func buy_equipment(eq_id: String, auto_equip: bool = false) -> Dictionary:
	var eq: EquipmentData = DataRegistry.get_equipment(eq_id)
	if eq == null:
		return {"ok": false, "reason": "Equipment tidak ditemukan."}
	var gold: int = int(player.get("gold", 0))
	if gold < eq.price_gold:
		return {"ok": false, "reason": "Gold tidak cukup (%d G)." % eq.price_gold}
	player["gold"] = gold - eq.price_gold
	AudioManager.play_sfx_id("coin")
	if auto_equip and bool(can_equip_equipment(eq_id)["ok"]):
		equip_direct(eq_id, 0)
		return {"ok": true, "reason": "Membeli & memakai %s!" % eq.display_name}
	add_equipment_to_bag(eq_id, 0)
	EventBus.player_stats_changed.emit()
	return {"ok": true, "reason": "Membeli %s (masuk Tas Equipment)!" % eq.display_name}


func _sync_weapon_enhance_appearance() -> void:
	var app: Dictionary = player.get("appearance", {})
	var eq_map: Dictionary = player.get("equipment", {})
	var w_entry: Dictionary = eq_map.get("weapon", {}) as Dictionary
	app["weapon_enhance"] = int(w_entry.get("enhance", 0))
	player["appearance"] = app


func _clamp_hp_mp_after_stat_change() -> void:
	var stats: Dictionary = get_computed_stats()
	var mhp: int = int(stats["max_hp"])
	var mmp: int = int(stats["max_mp"])
	player["hp"] = mini(int(player.get("hp", mhp)), mhp)
	player["mp"] = mini(int(player.get("mp", mmp)), mmp)
	EventBus.player_hp_mp_changed.emit(int(player["hp"]), mhp, int(player["mp"]), mmp)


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
		"quest_meta": quest_meta.duplicate(true),
	}


func from_save_dict(data: Dictionary) -> void:
	current_zone = String(data.get("zone", "StarlightForest"))
	unlocked_zones.clear()
	for z: Variant in data.get("unlocked_zones", ["StarlightForest", "SunnyHarbor"]):
		unlocked_zones.append(String(z))
	player = (data.get("player", {}) as Dictionary).duplicate(true)
	_ensure_equipment_containers()
	store = (data.get("store", {}) as Dictionary).duplicate(true)
	inventory.clear()
	for item_entry: Variant in data.get("inventory", []):
		if item_entry is Dictionary:
			inventory.append((item_entry as Dictionary).duplicate(true))
	pets = (data.get("pets", {}) as Dictionary).duplicate(true)
	quests = (data.get("quests", {}) as Dictionary).duplicate(true)
	quest_meta = (data.get("quest_meta", {}) as Dictionary).duplicate(true)
	for mk: String in ["tracked_quest_id", "last_daily_reset"]:
		if not quest_meta.has(mk):
			quest_meta[mk] = ""
	if not quest_meta.has("prologue_seen"):
		quest_meta["prologue_seen"] = true
	_sync_weapon_enhance_appearance()
	is_mounted = false
