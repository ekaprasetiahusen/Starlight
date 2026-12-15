extends Node

var _bgm_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _current_bgm_path: String = ""
const SFX_POOL_SIZE: int = 8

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
	if not ResourceLoader.exists(resource_path):
		return
	var stream: Resource = load(resource_path)
	if stream is AudioStream:
		_current_bgm_path = resource_path
		_bgm_player.stream = stream as AudioStream
		_bgm_player.play()


func stop_bgm() -> void:
	_bgm_player.stop()
	_current_bgm_path = ""


func play_sfx(resource_path: String) -> void:
	if not ResourceLoader.exists(resource_path):
		return
	var stream: Resource = load(resource_path)
	if not (stream is AudioStream):
		return
	for sp: AudioStreamPlayer in _sfx_players:
		if not sp.playing:
			sp.stream = stream as AudioStream
			sp.play()
			return
	_sfx_players[0].stream = stream as AudioStream
	_sfx_players[0].play()
