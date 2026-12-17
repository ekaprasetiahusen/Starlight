extends Node

var _bgm_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _current_bgm_path: String = ""
const SFX_POOL_SIZE: int = 8

const ZONE_BGM_MAP: Dictionary = {
	"MainMenu": "main_menu",
	"CharacterCreation": "char_create",
	"SunnyHarbor": "town_happy",
	"SunnyHarborCalm": "town",
	"GuildHall": "town_guild",
	"StarlightForest": "forest_happy",
	"StarlightForestCalm": "forest_start",
	"StarlightForestDeep": "forest_deep",
	"SunnyMeadow": "meadow",
	"ShroomForest": "shroom_forest",
	"AmberGrove": "autumn_grove",
	"FrostpeakPass": "snow_peak",
	"SuncoastOasis": "desert_oasis",
	"StarlightRuins": "dungeon",
	"AstralSanctum": "astral_sanctum",
	"StarlightNight": "starlight_night",
	"DungeonSlimeCavern": "dungeon",
	"SlimeCavern": "dungeon",
	"DungeonViperCrypt": "dungeon_crypt",
	"ViperCrypt": "dungeon_crypt",
	"DungeonCelestialCitadel": "dungeon_citadel",
	"CelestialCitadel": "dungeon_citadel",
	"DungeonBattle": "dungeon_battle",
	"StarlightTower": "starlight_tower",
	"BossBattle": "ruins_boss",
	"WorldBoss": "world_boss",
}

var master_volume: float = 0.9
var bgm_volume: float = 0.75
var sfx_volume: float = 0.85


func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	add_child(_bgm_player)

	for i: int in range(SFX_POOL_SIZE):
		var sp: AudioStreamPlayer = AudioStreamPlayer.new()
		sp.name = "SfxPlayer_%d" % i
		add_child(sp)
		_sfx_players.append(sp)

	EventBus.settings_changed.connect(_on_settings_changed)
	_apply_volumes()


func _exit_tree() -> void:
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	for sp: AudioStreamPlayer in _sfx_players:
		if sp != null:
			sp.stop()
			sp.stream = null


func _on_settings_changed(settings: Dictionary) -> void:
	var audio: Dictionary = settings.get("audio", {})
	master_volume = clampf(float(audio.get("master", 0.9)), 0.0, 1.0)
	bgm_volume = clampf(float(audio.get("bgm", 0.75)), 0.0, 1.0)
	sfx_volume = clampf(float(audio.get("sfx", 0.85)), 0.0, 1.0)
	_apply_volumes()


func _apply_volumes() -> void:
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(0.0001, master_volume)))
	_bgm_player.volume_db = linear_to_db(maxf(0.0001, bgm_volume))
	for sp: AudioStreamPlayer in _sfx_players:
		sp.volume_db = linear_to_db(maxf(0.0001, sfx_volume))


func play_bgm(resource_path: String) -> void:
	if resource_path == _current_bgm_path and _bgm_player.playing:
		return
	var resolved: String = _resolve_audio_path(resource_path)
	if resolved.is_empty():
		return
	var stream: Resource = load(resolved)
	if stream is AudioStream:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		elif stream is AudioStreamWAV:
			var wav: AudioStreamWAV = (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream = wav
		_current_bgm_path = resource_path
		_bgm_player.stream = stream as AudioStream
		if DisplayServer.get_name() != "headless":
			_bgm_player.play()


func stop_bgm() -> void:
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	_current_bgm_path = ""


func stop_all() -> void:
	stop_bgm()
	for sp: AudioStreamPlayer in _sfx_players:
		if sp != null:
			sp.stop()
			sp.stream = null


func play_sfx(resource_path: String) -> void:
	var resolved: String = _resolve_audio_path(resource_path)
	if resolved.is_empty():
		return
	var stream: Resource = load(resolved)
	if not (stream is AudioStream):
		return
	for sp: AudioStreamPlayer in _sfx_players:
		if not sp.playing:
			sp.stream = stream as AudioStream
			if DisplayServer.get_name() != "headless":
				sp.play()
			return
	_sfx_players[0].stream = stream as AudioStream
	if DisplayServer.get_name() != "headless":
		_sfx_players[0].play()


func play_bgm_id(track_id: String) -> void:
	play_bgm("res://assets/audio/bgm/%s.ogg" % track_id)


func play_zone_bgm(zone_id: String) -> void:
	var track_id: String = String(ZONE_BGM_MAP.get(zone_id, "field"))
	play_bgm_id(track_id)


func play_sfx_id(sfx_id: String) -> void:
	play_sfx("res://assets/audio/sfx/%s.wav" % sfx_id)


func play_skill_sfx(skill_data: SkillData) -> void:
	if skill_data == null:
		return
	if not skill_data.sfx_path.is_empty() and ResourceLoader.exists(skill_data.sfx_path):
		play_sfx(skill_data.sfx_path)
		return
	var by_id: String = "res://assets/audio/sfx/skills/%s.wav" % skill_data.id
	if ResourceLoader.exists(by_id):
		play_sfx(by_id)
		return
	if skill_data.is_magic:
		play_sfx_id("magic")
	elif skill_data.skill_type in ["ranged_single", "ranged_aoe", "ranged_line", "backstep_shot"]:
		play_sfx_id("arrow")
	else:
		play_sfx_id("slash")


func play_ui_click() -> void:
	play_sfx_id("ui_click")


func _resolve_audio_path(path: String) -> String:
	if ResourceLoader.exists(path):
		return path
	var base: String = path.get_basename()
	for ext: String in [".ogg", ".wav", ".mp3"]:
		var alt: String = base + ext
		if ResourceLoader.exists(alt):
			return alt
	return ""
