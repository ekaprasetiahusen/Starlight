extends Node3D
class_name AoETelegraph

# Red glowing Boss AoE warning circle that fills over duration (default 1.8s) before detonating!
signal detonated(world_pos: Vector3, radius: float)

var _duration: float = 1.8
var _radius: float = 4.5
var _age: float = 0.0
var _inner_disc: MeshInstance3D
var _done: bool = false


func setup(radius: float = 4.5, duration: float = 1.8) -> void:
	_radius = maxf(1.0, radius)
	_duration = maxf(0.3, duration)

	var border_mat: StandardMaterial3D = StandardMaterial3D.new()
	border_mat.albedo_color = Color(1.0, 0.16, 0.14, 0.85)
	border_mat.emission_enabled = true
	border_mat.emission = Color("#FF2A24")
	border_mat.emission_energy_multiplier = 2.4
	border_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	border_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var outer: MeshInstance3D = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = _radius - 0.12
	tor.outer_radius = _radius
	tor.material = border_mat
	outer.mesh = tor
	outer.position = Vector3(0.0, 0.06, 0.0)
	add_child(outer)

	var fill_mat: StandardMaterial3D = StandardMaterial3D.new()
	fill_mat.albedo_color = Color(1.0, 0.18, 0.16, 0.34)
	fill_mat.emission_enabled = true
	fill_mat.emission = Color("#FF3B30")
	fill_mat.emission_energy_multiplier = 1.4
	fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_inner_disc = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.04
	cyl.material = fill_mat
	_inner_disc.mesh = cyl
	_inner_disc.position = Vector3(0.0, 0.04, 0.0)
	_inner_disc.scale = Vector3(0.05, 1.0, 0.05)
	add_child(_inner_disc)


func _process(delta: float) -> void:
	if _done:
		return
	_age += delta
	var t: float = clampf(_age / _duration, 0.0, 1.0)
	if _inner_disc != null:
		var r: float = lerpf(0.15, _radius, t)
		_inner_disc.scale = Vector3(r, 1.0, r)
	if _age >= _duration:
		_done = true
		detonated.emit(global_position, _radius)
		queue_free()
