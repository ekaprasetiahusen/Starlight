extends Node3D
class_name LevelUpFx

var _age: float = 0.0
var _lifetime: float = 1.35
var _pillar: MeshInstance3D
var _ring: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(1.0, 0.86, 0.32, 0.72)
	_mat.emission_enabled = true
	_mat.emission = Color("#FFD859")
	_mat.emission_energy_multiplier = 2.8
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_pillar = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.65
	cyl.bottom_radius = 0.95
	cyl.height = 4.2
	cyl.material = _mat
	_pillar.mesh = cyl
	_pillar.position = Vector3(0.0, 2.1, 0.0)
	add_child(_pillar)

	_ring = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 0.75
	tor.outer_radius = 1.05
	tor.material = _mat
	_ring.mesh = tor
	add_child(_ring)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return
	var t: float = _age / _lifetime
	_ring.position.y = t * 3.2
	_ring.scale = Vector3.ONE * (1.0 + t * 0.9)
	_pillar.rotate_y(delta * 4.5)
	_mat.albedo_color.a = (1.0 - t) * 0.72
