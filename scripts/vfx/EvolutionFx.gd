extends Node3D
class_name EvolutionFx

var _age: float = 0.0
var _lifetime: float = 1.8
var _orb: MeshInstance3D
var _rings: Array[MeshInstance3D] = []
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.45, 0.88, 1.0, 0.82)
	_mat.emission_enabled = true
	_mat.emission = Color("#5AB2E8")
	_mat.emission_energy_multiplier = 3.2
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_orb = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.6
	sph.height = 1.2
	sph.material = _mat
	_orb.mesh = sph
	_orb.position = Vector3(0.0, 0.9, 0.0)
	add_child(_orb)

	for i: int in range(3):
		var rm: MeshInstance3D = MeshInstance3D.new()
		var tor: TorusMesh = TorusMesh.new()
		tor.inner_radius = 0.8 + float(i) * 0.25
		tor.outer_radius = 0.95 + float(i) * 0.25
		tor.material = _mat
		rm.mesh = tor
		rm.position = Vector3(0.0, 0.8, 0.0)
		rm.rotation_degrees = Vector3(float(i) * 45.0, 0.0, float(i) * 35.0)
		add_child(rm)
		_rings.append(rm)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return
	var t: float = _age / _lifetime
	var s: float = 0.4 + sin(t * PI) * 1.9
	_orb.scale = Vector3.ONE * s
	for i: int in range(_rings.size()):
		_rings[i].rotate_y(delta * (3.0 + float(i)))
		_rings[i].rotate_x(delta * 2.0)
		_rings[i].scale = Vector3.ONE * (0.6 + t * 1.6)
	_mat.albedo_color.a = (1.0 - t) * 0.82
