extends Node3D
class_name GatherNode

@export var resource_name: String = "Bunga Starlight"
@export var item_id: String = "food_apple"
@export var reward_gold: int = 12
@export var reward_exp: int = 15
@export var respawn_seconds: float = 25.0
@export var model_path: String = "res://assets/models/env_nature/flowers.glb"
@export var model_scale: float = 1.25
@export var interact_radius: float = 2.8

var _available: bool = true
var _respawn_left: float = 0.0
var _visual: Node3D
var _spark: MeshInstance3D
var _label: Label3D


func _ready() -> void:
	add_to_group("interactables")
	_visual = Node3D.new()
	add_child(_visual)
	if ResourceLoader.exists(model_path):
		var packed: Resource = load(model_path)
		if packed is PackedScene:
			var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE * model_scale
				_visual.add_child(inst)

	_spark = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.09
	sph.height = 0.18
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color("#7DF9B6")
	mat.emission_enabled = true
	mat.emission = Color("#5CE89E")
	mat.emission_energy_multiplier = 2.0
	sph.material = mat
	_spark.mesh = sph
	_spark.position = Vector3(0.0, 0.95, 0.0)
	add_child(_spark)

	_label = Label3D.new()
	_label.text = resource_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0.0, 1.32, 0.0)
	_label.font_size = 20
	_label.outline_size = 4
	_label.modulate = Color("#B8FFE0")
	_label.outline_modulate = Color("#0D2B1D")
	add_child(_label)


func _process(delta: float) -> void:
	if _available:
		if _spark != null:
			_spark.position.y = 0.95 + sin(Time.get_ticks_msec() * 0.005 + position.x) * 0.12
	else:
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			_available = true
			if _visual != null:
				_visual.scale = Vector3.ONE
				_visual.visible = true
			if _spark != null:
				_spark.visible = true
			if _label != null:
				_label.visible = true


func can_interact() -> bool:
	return _available


func get_interact_prompt() -> String:
	return "[F] Panen / Petik %s" % resource_name


func interact(_player: Node3D) -> void:
	if not _available:
		return
	_available = false
	_respawn_left = respawn_seconds
	if _visual != null:
		_visual.visible = false
	if _spark != null:
		_spark.visible = false
	if _label != null:
		_label.visible = false

	GameState.add_item(item_id, 1)
	GameState.player["gold"] = int(GameState.player.get("gold", 0)) + reward_gold
	GameState.add_exp(reward_exp)
	AudioManager.play_sfx_id("coin")
	EventBus.player_stats_changed.emit()
	EventBus.ui_toast_requested.emit("Memetik %s (+1 %s, +%d EXP, +%d G)" % [resource_name, item_id, reward_exp, reward_gold])
