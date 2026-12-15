extends Node3D
class_name AoERing

var _age: float = 0.0
var _lifetime: float = 0.45
var _max_radius: float = 3.5
var _mat: StandardMaterial3D


func setup(radius: float, ring_color: Color = Color("#5AB2E8")) -> void:
	_max_radius = maxf(1.0, radius)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.06
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(ring_color.r, ring_color.g, ring_color.b, 0.60)
	_mat.emission_enabled = true
	_mat.emission = ring_color
	_mat.emission_energy_multiplier = 2.0
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cyl.material = _mat
	mi.mesh = cyl
	add_child(mi)
	scale = Vector3(0.25, 1.0, 0.25)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return
	var t: float = _age / _lifetime
	var r: float = lerpf(0.35, _max_radius, ease(t, 0.4))
	scale = Vector3(r, 1.0, r)
	if _mat != null:
		_mat.albedo_color.a = (1.0 - t) * 0.65
