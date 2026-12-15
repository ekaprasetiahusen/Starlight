extends Node3D
class_name Projectile

var speed: float = 22.0
var max_life: float = 1.5
var _age: float = 0.0
var _target: Node3D
var _direction: Vector3 = Vector3.FORWARD
var _on_hit: Callable
var _hit_done: bool = false


func launch(start_pos: Vector3, target_node: Node3D, fallback_dir: Vector3, orb_color: Color, on_hit_cb: Callable) -> void:
	global_position = start_pos
	_target = target_node
	_direction = fallback_dir.normalized() if fallback_dir.length() > 0.01 else Vector3.FORWARD
	_on_hit = on_hit_cb

	var mi: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.22
	sph.height = 0.44
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = orb_color
	mat.emission_enabled = true
	mat.emission = orb_color
	mat.emission_energy_multiplier = 2.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sph.material = mat
	mi.mesh = sph
	add_child(mi)


func _process(delta: float) -> void:
	if _hit_done:
		return
	_age += delta
	if _age >= max_life:
		queue_free()
		return
	if is_instance_valid(_target):
		var target_pos: Vector3 = _target.global_position + Vector3(0.0, 0.8, 0.0)
		var to_t: Vector3 = target_pos - global_position
		if to_t.length() <= 0.65:
			_hit_done = true
			if _on_hit.is_valid():
				_on_hit.call(_target)
			queue_free()
			return
		_direction = to_t.normalized()
	global_position += _direction * speed * delta
