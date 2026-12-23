extends Node

const SAVE_PATH: String = "user://starlight_save.json"
const SETTINGS_PATH: String = "user://starlight_settings.json"
const CURRENT_SAVE_VERSION: int = 2

var current_settings: Dictionary = {}


func _ready() -> void:
	current_settings = load_settings()


static func create_default_settings() -> Dictionary:
	return {
		"audio": {"master": 0.9, "bgm": 0.75, "sfx": 0.85},
		"display": {"fullscreen": false, "resolution": "1280x720", "vsync": true},
		"graphics": {"shadows": true, "glow": true},
		"controls": {"camera_sensitivity": 1.0, "invert_y": false},
	}


static func merge_defaults(loaded: Dictionary, defaults: Dictionary) -> Dictionary:
	var result: Dictionary = defaults.duplicate(true)
	for key: Variant in loaded.keys():
		var val: Variant = loaded[key]
		if result.has(key) and result[key] is Dictionary and val is Dictionary:
			result[key] = merge_defaults(val as Dictionary, result[key] as Dictionary)
		else:
			result[key] = val
	return result


static func migrate_save(data: Dictionary) -> Dictionary:
	var version: int = int(data.get("version", 0))
	var migrated: Dictionary = data.duplicate(true)
	# Forward migration hooks for mid-dev schema changes
	if version < 1:
		migrated["version"] = 1
	if version < 2:
		# v2: QuestManager memakai GameState.quests {id: {status, progress[], completed_at}} + quest_meta.
		# Save lama tidak pernah mencatat progres quest, jadi entri tak valid dibuang, dan prolog dianggap sudah dilihat.
		var old_quests: Variant = migrated.get("quests", {})
		var clean_quests: Dictionary = {}
		if old_quests is Dictionary:
			for qid: Variant in (old_quests as Dictionary).keys():
				var entry: Variant = (old_quests as Dictionary)[qid]
				if entry is Dictionary and String((entry as Dictionary).get("status", "")) in ["active", "ready", "completed"]:
					clean_quests[String(qid)] = entry
		migrated["quests"] = clean_quests
		var meta: Dictionary = migrated.get("quest_meta", {}) if migrated.get("quest_meta", {}) is Dictionary else {}
		meta["prologue_seen"] = true
		migrated["quest_meta"] = meta
		migrated["version"] = 2
	migrated = merge_defaults(migrated, GameState.create_default_save_dict())
	migrated["version"] = CURRENT_SAVE_VERSION
	return migrated


func has_save_file(path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


func save_game(path: String = SAVE_PATH) -> bool:
	var payload: Dictionary = GameState.to_save_dict()
	var json_text: String = JSON.stringify(payload, "\t")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_text)
	f.close()
	return true


func load_game(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return false
	var clean_data: Dictionary = migrate_save(parsed as Dictionary)
	GameState.from_save_dict(clean_data)
	EventBus.player_stats_changed.emit()
	return true


func get_save_preview(path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {}
	var clean: Dictionary = migrate_save(parsed as Dictionary)
	var p: Dictionary = clean.get("player", {})
	return {
		"name": String(p.get("name", "StarlightHero")),
		"level": int(p.get("level", 1)),
		"job_id": String(p.get("job_id", "fighter")),
		"zone": String(clean.get("zone", "StarlightForest")),
		"saved_at": String(clean.get("saved_at", "")),
	}


func delete_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func save_settings(settings_dict: Dictionary, path: String = SETTINGS_PATH) -> bool:
	current_settings = merge_defaults(settings_dict, create_default_settings())
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(current_settings, "\t"))
	f.close()
	EventBus.settings_changed.emit(current_settings)
	return true


func load_settings(path: String = SETTINGS_PATH) -> Dictionary:
	var defaults: Dictionary = create_default_settings()
	if not FileAccess.file_exists(path):
		return defaults
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return defaults
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return merge_defaults(parsed as Dictionary, defaults)
	return defaults
