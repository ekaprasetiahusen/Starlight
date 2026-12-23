extends Node

const DATA_ROOT: String = "res://data"

var jobs: Dictionary = {}
var skills: Dictionary = {}
var monsters: Dictionary = {}
var pets: Dictionary = {}
var items: Dictionary = {}
var equipment: Dictionary = {}
var equipment_sets: Dictionary = {}
var quests: Dictionary = {}
var store_items: Dictionary = {}
var feature_flags: FeatureFlags = FeatureFlags.new()
var overrides: Dictionary = {}


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	jobs.clear()
	skills.clear()
	monsters.clear()
	pets.clear()
	items.clear()
	equipment.clear()
	equipment_sets.clear()
	quests.clear()
	store_items.clear()
	overrides.clear()

	_load_feature_flags()
	_scan_resource_folder(DATA_ROOT + "/jobs", jobs)
	_scan_resource_folder(DATA_ROOT + "/skills", skills)
	_scan_resource_folder(DATA_ROOT + "/monsters", monsters)
	_scan_resource_folder(DATA_ROOT + "/pets", pets)
	_scan_resource_folder(DATA_ROOT + "/items", items)
	_scan_resource_folder_recursive(DATA_ROOT + "/equipment", equipment)
	_scan_resource_folder(DATA_ROOT + "/equipment_sets", equipment_sets)
	_scan_resource_folder(DATA_ROOT + "/quests", quests)
	_scan_resource_folder(DATA_ROOT + "/store", store_items)
	_apply_overrides(DATA_ROOT + "/overrides")


func _load_feature_flags() -> void:
	var flags_path: String = DATA_ROOT + "/config/feature_flags.tres"
	if ResourceLoader.exists(flags_path):
		var loaded: Resource = load(flags_path)
		if loaded is FeatureFlags:
			feature_flags = loaded as FeatureFlags
			return
	feature_flags = FeatureFlags.new()


func _scan_resource_folder(folder_path: String, target_dict: Dictionary) -> void:
	var dir: DirAccess = DirAccess.open(folder_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var clean_name: String = file_name
			if clean_name.ends_with(".remap"):
				clean_name = clean_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres") or clean_name.ends_with(".res"):
				var full_path: String = folder_path + "/" + clean_name
				var res: Resource = load(full_path)
				if res != null:
					var res_id: Variant = res.get("id")
					if res_id is String and not (res_id as String).is_empty():
						target_dict[res_id] = res
		file_name = dir.get_next()
	dir.list_dir_end()


func _scan_resource_folder_recursive(folder_path: String, target_dict: Dictionary) -> void:
	var dir: DirAccess = DirAccess.open(folder_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if file_name.begins_with("."):
			file_name = dir.get_next()
			continue
		var full_path: String = folder_path + "/" + file_name
		if dir.current_is_dir():
			_scan_resource_folder_recursive(full_path, target_dict)
		else:
			var clean_name: String = file_name
			if clean_name.ends_with(".remap"):
				clean_name = clean_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres") or clean_name.ends_with(".res"):
				var res: Resource = load(folder_path + "/" + clean_name)
				if res != null:
					var res_id: Variant = res.get("id")
					if res_id is String and not (res_id as String).is_empty():
						target_dict[res_id] = res
		file_name = dir.get_next()
	dir.list_dir_end()


func _apply_overrides(folder_path: String) -> void:
	var dir: DirAccess = DirAccess.open(folder_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			var full_path: String = folder_path + "/" + file_name
			var f: FileAccess = FileAccess.open(full_path, FileAccess.READ)
			if f != null:
				var parsed: Variant = JSON.parse_string(f.get_as_text())
				f.close()
				if parsed is Dictionary:
					overrides[file_name] = parsed
					_apply_override_dict(parsed as Dictionary)
		file_name = dir.get_next()
	dir.list_dir_end()


func _apply_override_dict(data: Dictionary) -> void:
	var map_by_cat: Dictionary = {
		"jobs": jobs,
		"skills": skills,
		"monsters": monsters,
		"pets": pets,
		"items": items,
		"equipment": equipment,
		"equipment_sets": equipment_sets,
		"quests": quests,
		"store": store_items,
	}
	for cat_key: String in data.keys():
		if not map_by_cat.has(cat_key) or not (data[cat_key] is Dictionary):
			continue
		var registry: Dictionary = map_by_cat[cat_key]
		var cat_overrides: Dictionary = data[cat_key]
		for entry_id: String in cat_overrides.keys():
			if registry.has(entry_id) and cat_overrides[entry_id] is Dictionary:
				var res: Resource = registry[entry_id]
				var prop_map: Dictionary = cat_overrides[entry_id]
				for prop: String in prop_map.keys():
					res.set(prop, prop_map[prop])


func get_job(job_id: String) -> JobData:
	return jobs.get(job_id, null) as JobData


func get_skill(skill_id: String) -> SkillData:
	return skills.get(skill_id, null) as SkillData


func get_monster(mob_id: String) -> MonsterData:
	return monsters.get(mob_id, null) as MonsterData


func get_pet(pet_id: String) -> PetData:
	return pets.get(pet_id, null) as PetData


func get_item(item_id: String) -> ItemData:
	return items.get(item_id, null) as ItemData


func get_equipment(eq_id: String) -> EquipmentData:
	return equipment.get(eq_id, null) as EquipmentData


func get_equipment_set(set_id: String) -> EquipmentSetData:
	return equipment_sets.get(set_id, null) as EquipmentSetData


func get_equipment_for_level_range(min_lv: int, max_lv: int, base_job_id: String = "") -> Array[EquipmentData]:
	var result: Array[EquipmentData] = []
	for eq: EquipmentData in equipment.values():
		if eq.required_level >= min_lv and eq.required_level <= max_lv:
			if base_job_id.is_empty() or eq.is_allowed_for_base_job(base_job_id):
				result.append(eq)
	result.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool:
		if a.required_level != b.required_level:
			return a.required_level < b.required_level
		return a.id < b.id
	)
	return result


func get_starter_equipment_for_job(base_job_id: String) -> Dictionary:
	var jb: String = base_job_id if base_job_id in ["fighter", "rogue", "mage"] else "fighter"
	return {
		"weapon": "eq_t01_%s_weapon" % jb,
		"offhand": "eq_t01_%s_offhand" % jb,
		"head": "eq_t01_%s_head" % jb,
		"body": "eq_t01_%s_body" % jb,
		"pants": "eq_t01_%s_pants" % jb,
		"hands": "eq_t01_%s_hands" % jb,
		"accessory_1": "eq_t01_all_acc1",
		"accessory_2": "eq_t01_all_acc2",
	}


func get_quest(quest_id: String) -> QuestData:
	return quests.get(quest_id, null) as QuestData


func get_store_item(store_id: String) -> StoreItemData:
	return store_items.get(store_id, null) as StoreItemData


func get_job_chain(job_id: String) -> Array[JobData]:
	var chain: Array[JobData] = []
	var visited: Dictionary = {}
	var current_id: String = job_id
	while not current_id.is_empty() and not visited.has(current_id):
		visited[current_id] = true
		var jd: JobData = get_job(current_id)
		if jd == null:
			break
		chain.push_front(jd)
		current_id = jd.parent_job_id
	return chain


func get_unlocked_skill_ids_for_job(job_id: String) -> Array[String]:
	var out: Array[String] = []
	for jd: JobData in get_job_chain(job_id):
		for sid: String in jd.unlocked_skill_ids:
			if not (sid in out):
				out.append(sid)
	return out


func get_child_jobs(parent_id: String) -> Array[JobData]:
	var result: Array[JobData] = []
	for jd: JobData in jobs.values():
		if jd.parent_job_id == parent_id:
			result.append(jd)
	result.sort_custom(func(a: JobData, b: JobData) -> bool: return a.id < b.id)
	return result


func get_quests_by_issuer(issuer_type: String) -> Array[QuestData]:
	var result: Array[QuestData] = []
	for qd: QuestData in quests.values():
		if qd.issuer_type == issuer_type or (issuer_type in ["guild", "government"] and qd.issuer_type == "guild_government"):
			result.append(qd)
	result.sort_custom(func(a: QuestData, b: QuestData) -> bool: return a.required_level < b.required_level)
	return result


func get_quests_by_category(category: String) -> Array[QuestData]:
	var result: Array[QuestData] = []
	for qd: QuestData in quests.values():
		if qd.quest_category == category:
			result.append(qd)
	result.sort_custom(func(a: QuestData, b: QuestData) -> bool: return a.required_level < b.required_level)
	return result


func get_quests_by_npc(npc_id: String) -> Array[QuestData]:
	var result: Array[QuestData] = []
	for qd: QuestData in quests.values():
		if qd.issuer_npc_id == npc_id:
			result.append(qd)
	result.sort_custom(func(a: QuestData, b: QuestData) -> bool: return a.required_level < b.required_level)
	return result


func is_feature_enabled(flag_name: String) -> bool:
	return feature_flags.is_enabled(flag_name)
