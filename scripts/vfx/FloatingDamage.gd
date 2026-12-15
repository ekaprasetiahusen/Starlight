extends Node3D
class_name FloatingDamage

var _age: float = 0.0
var _lifetime: float = 0.85
var _label: Label3D


func setup(world_pos: Vector3, amount: int, is_crit: bool = false, is_heal: bool = false) -> void:
	global_position = world_pos + Vector3(randf_range(-0.3, 0.3), 1.35, randf_range(-0.3, 0.3))
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.outline_size = 6
	if is_heal:
		_label.text = "+%d" % amount
		_label.font_size = 36
		_label.modulate = Color("#4EC96B")
		_label.outline_modulate = Color("#13381E")
	elif is_crit:
		_label.text = "CRIT! %d" % amount
		_label.font_size = 46
		_label.modulate = Color("#FFD859")
		_label.outline_modulate = Color("#8C1E14")
	else:
		_label.text = "%d" % amount
		_label.font_size = 32
		_label.modulate = Color.WHITE
		_label.outline_modulate = Color("#1E1A24")
	add_child(_label)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return
	global_position.y += delta * 1.45
	if _label != null:
		_label.modulate.a = 1.0 - (_age / _lifetime)
