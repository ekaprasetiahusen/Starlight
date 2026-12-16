extends Node3D
class_name EnhanceAuraFx

# Visual aura rings & star particles attached to +4 .. +10 weapons/gear
@export_range(0, 10) var enhance_level: int = 0

var _ring_a: MeshInstance3D
var _ring_b: MeshInstance3D
var _sparkles: Array[MeshInstance3D] = []
var _time: float = 0.0


func _ready() -> void:
	set_enhance_level(enhance_level)


static func get_color_for_level(lv: int) -> Color:
	if lv <= 3:
		return Color("#C2E6FF")
	if lv == 4:
		return Color("#38D4FF")
	if lv == 5:
		return Color("#A855F7")
	if lv == 6:
		return Color("#FFD859")
	if lv == 7:
		return Color("#FF6B35")
	return Color("#FF85F3")


func set_enhance_level(lv: int) -> void:
	enhance_level = clampi(lv, 0, 10)
	for ch: Node in get_children():
		ch.queue_free()
	_sparkles.clear()
	_ring_a = null
	_ring_b = null
	if enhance_level < 4:
		visible = false
		return
	visible = true

	var col: Color = get_color_for_level(enhance_level)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.78)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.0 + float(enhance_level - 4) * 0.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# +5+ Starlight particles orbiting blade
	var spark_count: int = 4 if enhance_level == 5 else (6 if enhance_level == 6 else (8 if enhance_level >= 7 else 2))
	for i: int in range(spark_count):
		var sp: MeshInstance3D = MeshInstance3D.new()
		var oct: SphereMesh = SphereMesh.new()
		oct.radius = 0.032 if enhance_level >= 7 else 0.024
		oct.height = oct.radius * 2.0
		oct.material = mat
		sp.mesh = oct
		add_child(sp)
		_sparkles.append(sp)

	# +7+ Celestial rotating rune rings
	if enhance_level >= 7:
		var t1: TorusMesh = TorusMesh.new()
		t1.inner_radius = 0.16
		t1.outer_radius = 0.19
		t1.material = mat
		_ring_a = MeshInstance3D.new()
		_ring_a.mesh = t1
		add_child(_ring_a)

		var t2: TorusMesh = TorusMesh.new()
		t2.inner_radius = 0.22
		t2.outer_radius = 0.25
		t2.material = mat
		_ring_b = MeshInstance3D.new()
		_ring_b.mesh = t2
		_ring_b.rotation_degrees = Vector3(60.0, 0.0, 45.0)
		add_child(_ring_b)


func _process(delta: float) -> void:
	if enhance_level < 4:
		return
	_time += delta
	for i: int in range(_sparkles.size()):
		var ang: float = _time * 3.2 + float(i) * (TAU / maxf(1.0, float(_sparkles.size())))
		var rad: float = 0.14 + 0.04 * sin(_time * 4.0 + float(i))
		_sparkles[i].position = Vector3(cos(ang) * rad, 0.25 + float(i % 4) * 0.18, sin(ang) * rad)
	if _ring_a != null:
		_ring_a.rotate_y(delta * 3.5)
		_ring_a.rotate_x(delta * 1.4)
	if _ring_b != null:
		_ring_b.rotate_z(-delta * 2.8)
