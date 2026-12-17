extends Node3D
class_name ZonePortal

@export var target_zone_id: String = "SunnyHarbor"
@export var target_display_name: String = "Kota SunnyHarbor (Safe)"
@export var spawn_tag: String = "default"
@export var portal_color: Color = Color("#45D8FF")
@export var interact_radius: float = 4.2

var _ring: MeshInstance3D
var _core: MeshInstance3D


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("portals")
	_build_portal()


func _build_portal() -> void:
	var stone_m: StandardMaterial3D = StandardMaterial3D.new()
	stone_m.albedo_color = Color("#B8C4D4")
	stone_m.roughness = 0.62
	var gold_m: StandardMaterial3D = StandardMaterial3D.new()
	gold_m.albedo_color = Color("#FFD654")
	gold_m.metallic = 0.78
	gold_m.roughness = 0.25

	# Twin portal arch pillars
	for sx: float in [-1.85, 1.85]:
		var pil: MeshInstance3D = MeshInstance3D.new()
		var pm: CylinderMesh = CylinderMesh.new()
		pm.top_radius = 0.28
		pm.bottom_radius = 0.36
		pm.height = 3.8
		pm.material = stone_m
		pil.mesh = pm
		pil.position = Vector3(sx, 1.9, 0.0)
		add_child(pil)

		var cap: MeshInstance3D = MeshInstance3D.new()
		var cm: SphereMesh = SphereMesh.new()
		cm.radius = 0.36
		cm.height = 0.55
		cm.material = gold_m
		cap.mesh = cm
		cap.position = Vector3(sx, 3.9, 0.0)
		add_child(cap)

	# Glowing spinning rune ring
	_ring = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.35
	tm.outer_radius = 1.62
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = portal_color
	rmat.emission_enabled = true
	rmat.emission = portal_color
	rmat.emission_energy_multiplier = 2.8
	tm.material = rmat
	_ring.mesh = tm
	_ring.position = Vector3(0.0, 2.05, 0.0)
	_ring.rotation_degrees.x = 90.0
	add_child(_ring)

	# Translucent swirling portal vortex disk
	_core = MeshInstance3D.new()
	var dm: CylinderMesh = CylinderMesh.new()
	dm.top_radius = 1.35
	dm.bottom_radius = 1.35
	dm.height = 0.06
	var dmat: StandardMaterial3D = StandardMaterial3D.new()
	dmat.albedo_color = Color(portal_color.r, portal_color.g, portal_color.b, 0.38)
	dmat.emission_enabled = true
	dmat.emission = portal_color
	dmat.emission_energy_multiplier = 1.6
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.material = dmat
	_core.mesh = dm
	_core.position = Vector3(0.0, 2.05, 0.0)
	_core.rotation_degrees.x = 90.0
	add_child(_core)

	# Portal glow light
	var lgt: OmniLight3D = OmniLight3D.new()
	lgt.position = Vector3(0.0, 2.1, 0.0)
	lgt.light_color = portal_color
	lgt.light_energy = 2.8
	lgt.omni_range = 9.0
	add_child(lgt)

	# Floating destination sign
	var lbl: Label3D = Label3D.new()
	lbl.text = "Portal -> %s" % target_display_name
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 4.45, 0.0)
	lbl.font_size = 32
	lbl.outline_size = 6
	lbl.modulate = Color("#D8F6FF")
	lbl.outline_modulate = Color("#081C30")
	add_child(lbl)


func _process(delta: float) -> void:
	if _ring != null:
		_ring.rotate_z(delta * 1.1)


func can_interact() -> bool:
	return true


func get_interact_prompt() -> String:
	return "[F] Pindah ke %s" % target_display_name


func interact(_player: Node3D) -> void:
	AudioManager.play_sfx_id("portal_warp")
	EventBus.zone_change_requested.emit(target_zone_id, spawn_tag)
