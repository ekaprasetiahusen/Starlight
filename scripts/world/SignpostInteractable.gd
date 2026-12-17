extends Node3D
class_name SignpostInteractable

@export var sign_title: String = "Papan Penunjuk Jalan"
@export var sign_message: String = "Utara: Kota SunnyHarbor | Timur: Padang Rumput"
@export var interact_radius: float = 3.2


func _ready() -> void:
	add_to_group("interactables")
	_build_signpost()


func _build_signpost() -> void:
	var wood_d: StandardMaterial3D = StandardMaterial3D.new()
	wood_d.albedo_color = Color("#7A4C26")
	wood_d.roughness = 0.72
	var wood_l: StandardMaterial3D = StandardMaterial3D.new()
	wood_l.albedo_color = Color("#C49052")
	wood_l.roughness = 0.65

	# Vertical post
	var post: MeshInstance3D = MeshInstance3D.new()
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 0.09
	pm.bottom_radius = 0.12
	pm.height = 2.05
	pm.material = wood_d
	post.mesh = pm
	post.position = Vector3(0.0, 1.02, 0.0)
	add_child(post)

	# Upper & lower sign planks
	for i: int in range(2):
		var plank: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(1.18, 0.28, 0.08)
		bm.material = wood_l
		plank.mesh = bm
		plank.position = Vector3(0.10 if i == 0 else -0.10, 1.72 - float(i) * 0.34, 0.08)
		plank.rotation_degrees.y = 12.0 if i == 0 else -14.0
		add_child(plank)

	var lbl: Label3D = Label3D.new()
	lbl.text = sign_title
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 2.32, 0.0)
	lbl.font_size = 22
	lbl.outline_size = 4
	lbl.modulate = Color("#FFF4D2")
	lbl.outline_modulate = Color("#2B1A08")
	add_child(lbl)


func can_interact() -> bool:
	return true


func get_interact_prompt() -> String:
	return "[F] Baca %s" % sign_title


func interact(_player: Node3D) -> void:
	AudioManager.play_ui_click()
	EventBus.ui_toast_requested.emit("[%s] %s" % [sign_title, sign_message])
