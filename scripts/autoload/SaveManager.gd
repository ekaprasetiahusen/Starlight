extends Node

const SAVE_PATH: String = "user://starlight_save.json"
const SETTINGS_PATH: String = "user://starlight_settings.json"
const CURRENT_SAVE_VERSION: int = 3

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
	if version < 3:
		# v3: aura senjata mengikuti enhance senjata yang dipakai (save lama bisa menyimpan
		# appearance.weapon_enhance +7 dari layar buat karakter padahal senjatanya +0),
		# dan level skill dirapikan ke bilangan bulat Lv.1-10 untuk sistem naik level skill.
		var pl: Dictionary = migrated.get("player", {}) if migrated.get("player", {}) is Dictionary else {}
		var app: Dictionary = pl.get("appearance", {}) if pl.get("appearance", {}) is Dictionary else {}
		var eq_map: Dictionary = pl.get("equipment", {}) if pl.get("equipment", {}) is Dictionary else {}
		var w_entry: Dictionary = eq_map.get("weapon", {}) if eq_map.get("weapon", {}) is Dictionary else {}
		app["weapon_enhance"] = int(w_entry.get("enhance", 0))
		pl["appearance"] = app
		var sk_levels: Dictionary = pl.get("skill_levels", {}) if pl.get("skill_levels", {}) is Dictionary else {}
		for sid: Variant in sk_levels.keys():
			sk_levels[sid] = clampi(int(sk_levels[sid]), 1, 10)
		pl["skill_levels"] = sk_levels
		migrated["player"] = pl
		migrated["version"] = 3
	migrated = merge_defaults(migrated, GameState.create_default_save_dict())
	migrated["version"] = CURRENT_SAVE_VERSION
	return migrated


func has_save_file(path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


# starlight_save.json -> starlight_save.json.tmp (sementara) & starlight_save.bak.json (cadangan)
static func get_tmp_path(path: String) -> String:
	return path + ".tmp"


static func get_backup_path(path: String) -> String:
	return path.get_basename() + ".bak." + path.get_extension()


# Penyimpanan aman: tulis ke .tmp, simpan save lama sebagai .bak, lalu ganti nama .tmp menjadi file save.
func save_game(path: String = SAVE_PATH) -> bool:
	var payload: Dictionary = GameState.to_save_dict()
	var json_text: String = JSON.stringify(payload, "\t")
	var tmp_path: String = get_tmp_path(path)
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_text)
	f.close()
	# Pastikan .tmp terbaca utuh sebelum menggantikan save lama.
	if not (_read_save_dict(tmp_path) is Dictionary):
		return false
	var abs_path: String = ProjectSettings.globalize_path(path)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_bak: String = ProjectSettings.globalize_path(get_backup_path(path))
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(get_backup_path(path)):
			DirAccess.remove_absolute(abs_bak)
		if DirAccess.rename_absolute(abs_path, abs_bak) != OK:
			DirAccess.copy_absolute(abs_path, abs_bak)
			DirAccess.remove_absolute(abs_path)
	return DirAccess.rename_absolute(abs_tmp, abs_path) == OK


static func _read_save_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var json: JSON = JSON.new()
	var err: Error = json.parse(f.get_as_text())
	f.close()
	if err != OK:
		return null
	return json.data if json.data is Dictionary else null


func load_game(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = _read_save_dict(path)
	if not (parsed is Dictionary):
		# Save utama rusak: pakai cadangan .bak bila ada.
		parsed = _read_save_dict(get_backup_path(path))
		if not (parsed is Dictionary):
			return false
		push_warning("SaveManager: save utama rusak, memuat cadangan %s" % get_backup_path(path))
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
	for p: String in [path, get_tmp_path(path), get_backup_path(path)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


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
