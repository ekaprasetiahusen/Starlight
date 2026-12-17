extends Node3D
class_name InteractableChest

@export var chest_id: String = "chest_01"
@export var display_name: String = "Peti Harta Starlight"
@export var rarity: String = "rare"
@export var reward_gold: int = 85
@export var reward_item_id: String = "potion_s"
@export var reward_item_qty: int = 2
@export var model_path: String = "res://assets/models/env_ruins/chest_gold.gltf"
@export var interact_radius: float = 3.2

var _is_opened: bool = false
var _visual_root: Node3D
var _beacon: MeshInstance3D
var _label: Label3D


func _ready() -> void:
	add_to_group("interactables")
	_build_visual()


func _build_visual() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	if ResourceLoader.exists(model_path):
		var packed: Resource = load(model_path)
		if packed is PackedScene:
			var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE * 0.58
				_visual_root.add_child(inst)

	# Subtle glowing starlight orb above unopened chest so players spot hidden chests
	_beacon = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.14
	sph.height = 0.28
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var col: Color = Color("#FFD859") if rarity in ["epic", "legendary"] else Color("#5AB2FF")
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.4
	sph.material = mat
	_beacon.mesh = sph
	_beacon.position = Vector3(0.0, 1.35, 0.0)
	add_child(_beacon)

	_label = Label3D.new()
	_label.text = display_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0.0, 1.80, 0.0)
	_label.font_size = 24
	_label.outline_size = 4
	_label.modulate = Color("#FFEFA6")
	_label.outline_modulate = Color("#201505")
	add_child(_label)


func _process(delta: float) -> void:
	if not _is_opened and _beacon != null:
		_beacon.position.y = 1.35 + sin(Time.get_ticks_msec() * 0.004) * 0.14
		_beacon.rotate_y(delta * 2.0)


func can_interact() -> bool:
	return not _is_opened


func get_interact_prompt() -> String:
	return "[F] Buka %s" % display_name


func interact(_player: Node3D) -> void:
	if _is_opened:
		return
	_is_opened = true
	if _beacon != null:
		_beacon.visible = false
	if _label != null:
		_label.text = "%s (Terbuka)" % display_name
		_label.modulate = Color("#94A3B8")

	# Animate lid tilt if lid mesh exists
	var lid: Node3D = _visual_root.find_child("*lid*", true, false) as Node3D
	if lid != null:
		var tw: Tween = create_tween()
		tw.tween_property(lid, "rotation_degrees:x", -68.0, 0.35).set_trans(Tween.TRANS_BACK)

	# Spawn LootBeam celebration VFX
	if ResourceLoader.exists("res://scenes/vfx/LootBeam.tscn"):
		var lb_res: Resource = load("res://scenes/vfx/LootBeam.tscn")
		if lb_res is PackedScene:
			var beam: Node3D = (lb_res as PackedScene).instantiate() as Node3D
			add_child(beam)
			if beam.has_method("setup"):
				beam.call("setup", rarity)
			get_tree().create_timer(3.0).timeout.connect(func() -> void:
				if is_instance_valid(beam):
					beam.queue_free()
			)

	GameState.player["gold"] = int(GameState.player.get("gold", 0)) + reward_gold
	if not reward_item_id.is_empty():
		GameState.add_item(reward_item_id, reward_item_qty)
	AudioManager.play_sfx_id("chest_open")
	EventBus.player_stats_changed.emit()
	EventBus.loot_collected.emit(reward_item_id, reward_item_qty, reward_gold)
	EventBus.ui_toast_requested.emit("Peti [%s] dibuka! +%d Gold & %dx %s!" % [rarity.to_upper(), reward_gold, reward_item_qty, reward_item_id])
