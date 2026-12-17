extends Node3D
class_name CampfireRest

@export var camp_name: String = "Api Unggun Peristirahatan"
@export var interact_radius: float = 3.6

var _flame: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("interactables")
	_build_campfire()


func _build_campfire() -> void:
	# Cozy stone ring
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color("#7A8494")
	stone_mat.roughness = 0.78
	for i: int in range(8):
		var ang: float = float(i) * TAU / 8.0
		var st: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.26
		sm.material = stone_mat
		st.mesh = sm
		st.position = Vector3(cos(ang) * 0.72, 0.11, sin(ang) * 0.72)
		add_child(st)

	# Crossed firewood logs
	var log_mat: StandardMaterial3D = StandardMaterial3D.new()
	log_mat.albedo_color = Color("#6B3E1E")
	log_mat.roughness = 0.85
	for j: int in range(3):
		var lg: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.08
		cm.bottom_radius = 0.09
		cm.height = 1.05
		cm.material = log_mat
		lg.mesh = cm
		lg.position = Vector3(0.0, 0.14, 0.0)
		lg.rotation_degrees = Vector3(72.0, float(j) * 60.0, 0.0)
		add_child(lg)

	# Warm layered stylized campfire flames (deep orange outer + golden mid + bright warm core)
	_flame = MeshInstance3D.new()
	var fm: SphereMesh = SphereMesh.new()
	fm.radius = 0.28
	fm.height = 0.72
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.albedo_color = Color("#FF7D24")
	fmat.emission_enabled = true
	fmat.emission = Color("#FF6A14")
	fmat.emission_energy_multiplier = 2.8
	fm.material = fmat
	_flame.mesh = fm
	_flame.position = Vector3(0.0, 0.36, 0.0)
	add_child(_flame)

	var inner_f: MeshInstance3D = MeshInstance3D.new()
	var im: SphereMesh = SphereMesh.new()
	im.radius = 0.17
	im.height = 0.50
	var imat: StandardMaterial3D = StandardMaterial3D.new()
	imat.albedo_color = Color("#FFE26A")
	imat.emission_enabled = true
	imat.emission = Color("#FFD24C")
	imat.emission_energy_multiplier = 3.4
	im.material = imat
	inner_f.mesh = im
	inner_f.position = Vector3(0.0, 0.05, 0.0)
	_flame.add_child(inner_f)

	# Rising glowing ember particles
	var embers: CPUParticles3D = CPUParticles3D.new()
	embers.position = Vector3(0.0, 0.45, 0.0)
	embers.amount = 14
	embers.lifetime = 1.6
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 22.0
	embers.initial_velocity_min = 0.6
	embers.initial_velocity_max = 1.4
	embers.gravity = Vector3(0.0, 0.3, 0.0)
	var em_mesh: SphereMesh = SphereMesh.new()
	em_mesh.radius = 0.045
	em_mesh.height = 0.09
	em_mesh.material = fmat
	embers.mesh = em_mesh
	add_child(embers)

	# Warm flickering campfire OmniLight3D
	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 0.95, 0.0)
	_light.light_color = Color("#FFB057")
	_light.light_energy = 2.6
	_light.omni_range = 10.5
	add_child(_light)

	var lbl: Label3D = Label3D.new()
	lbl.text = camp_name
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 1.55, 0.0)
	lbl.font_size = 22
	lbl.outline_size = 4
	lbl.modulate = Color("#FFD494")
	lbl.outline_modulate = Color("#2C1404")
	add_child(lbl)


func _process(_delta: float) -> void:
	var t: float = float(Time.get_ticks_msec()) * 0.008
	if _flame != null:
		_flame.scale = Vector3(1.0 + sin(t) * 0.08, 1.0 + cos(t * 1.3) * 0.14, 1.0 + sin(t) * 0.08)
	if _light != null:
		_light.light_energy = 2.4 + sin(t * 1.7) * 0.35


func can_interact() -> bool:
	return true


func get_interact_prompt() -> String:
	return "[F] Istirahat di %s (Pulihkan HP/MP)" % camp_name


func interact(_player: Node3D) -> void:
	var stats: Dictionary = GameState.get_computed_stats()
	var mhp: int = int(stats["max_hp"])
	var mmp: int = int(stats["max_mp"])
	GameState.player["hp"] = mhp
	GameState.player["mp"] = mmp
	EventBus.player_hp_mp_changed.emit(mhp, mhp, mmp, mmp)
	AudioManager.play_sfx_id("potion")
	EventBus.ui_toast_requested.emit("Beristirahat hangat di %s — HP & MP pulih 100%%!" % camp_name)
