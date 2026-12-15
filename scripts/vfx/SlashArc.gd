extends Node3D
class_name SlashArc

var _age: float = 0.0
var _lifetime: float = 0.25
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D


func setup(arc_color: Color = Color("#FFD859"), arc_scale: float = 1.0) -> void:
	_mesh = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.65 * arc_scale
	torus.outer_radius = 1.15 * arc_scale
	torus.rings = 18
	torus.ring_segments = 6
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = arc_color
	_mat.emission_enabled = true
	_mat.emission = arc_color
	_mat.emission_energy_multiplier = 2.2
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = _mat
	_mesh.mesh = torus
	_mesh.scale = Vector3(1.0, 0.15, 0.7)
	add_child(_mesh)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return
	var t: float = _age / _lifetime
	rotate_y(delta * 14.0)
	scale = Vector3.ONE * (0.85 + t * 0.55)
	if _mat != null:
		_mat.albedo_color.a = 1.0 - t
