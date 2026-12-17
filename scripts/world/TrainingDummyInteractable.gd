extends StaticBody3D
class_name TrainingDummyInteractable

@export var dummy_name: String = "Training Dummy (DPS Meter)"
@export var model_path: String = "res://assets/models/env_town/training_dummy.glb"

var is_alive: bool = true
var current_hp: int = 999999
var defense_value: float = 5.0
var _visual: Node3D
var _label: Label3D
var _hit_log: Array[Dictionary] = []
var _total_dmg: int = 0


func _ready() -> void:
	collision_layer = 4 # Monster/Targetable layer so Player attacks & skills hit it!
	collision_mask = 1
	add_to_group("monsters")
	add_to_group("training_dummies")

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.52
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	_visual = Node3D.new()
	add_child(_visual)
	if ResourceLoader.exists(model_path):
		var packed: Resource = load(model_path)
		if packed is PackedScene:
			var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
			if inst != null:
				_visual.add_child(inst)

	_label = Label3D.new()
	_label.text = "%s\nDPS: 0" % dummy_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0.0, 2.05, 0.0)
	_label.font_size = 24
	_label.outline_size = 5
	_label.modulate = Color("#FFE394")
	_label.outline_modulate = Color("#241404")
	add_child(_label)


func _process(_delta: float) -> void:
	if _hit_log.is_empty():
		return
	var now: float = float(Time.get_ticks_msec()) * 0.001
	while not _hit_log.is_empty() and (now - float(_hit_log[0]["t"])) > 5.0:
		_hit_log.remove_at(0)
	var sum_5s: int = 0
	for h: Dictionary in _hit_log:
		sum_5s += int(h["dmg"])
	var dps: float = float(sum_5s) / 5.0
	if _label != null:
		_label.text = "%s\nDPS (5s): %d | Total: %d" % [dummy_name, int(round(dps)), _total_dmg]


func take_damage(amount: int, is_crit: bool = false) -> void:
	var now: float = float(Time.get_ticks_msec()) * 0.001
	_hit_log.append({"t": now, "dmg": amount})
	_total_dmg += amount
	EventBus.damage_dealt.emit(global_position + Vector3(0.0, 1.5, 0.0), amount, is_crit, false)
	if _visual != null:
		var tw: Tween = create_tween()
		tw.tween_property(_visual, "rotation_degrees:z", 14.0 if randf() > 0.5 else -14.0, 0.07)
		tw.tween_property(_visual, "rotation_degrees:z", 0.0, 0.22).set_trans(Tween.TRANS_ELASTIC)
