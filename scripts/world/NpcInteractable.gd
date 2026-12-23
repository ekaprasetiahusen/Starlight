extends Node3D
class_name NpcInteractable

@export var npc_name: String = "Pemandu Hutan"
@export var npc_role: String = "Pemandu Starlight"
@export var dialogue_line: String = "Selamat datang di Dunia Starlight! Ikuti jalan setapak ini menuju Kota SunnyHarbor."
@export var model_path: String = "res://assets/models/npcs/npc_forest_guide.glb"
@export var model_scale: float = 1.0
@export var interact_radius: float = 3.6

var _anim: AnimationPlayer


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("npcs")
	_build_npc()


func _build_npc() -> void:
	if ResourceLoader.exists(model_path):
		var packed: Resource = load(model_path)
		if packed is PackedScene:
			var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE * model_scale
				add_child(inst)
				_anim = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
				_play_anim("Idle")

	var lbl: Label3D = Label3D.new()
	lbl.text = "%s\n<%s>" % [npc_name, npc_role]
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 2.05, 0.0)
	lbl.font_size = 24
	lbl.outline_size = 5
	lbl.modulate = Color("#FFE98A")
	lbl.outline_modulate = Color("#1B1609")
	add_child(lbl)


func _play_anim(kw: String) -> void:
	if _anim == null:
		return
	for an: String in _anim.get_animation_list():
		if an.to_lower().contains(kw.to_lower()):
			var a: Animation = _anim.get_animation(an)
			a.loop_mode = Animation.LOOP_LINEAR
			_anim.play(an)
			return


func can_interact() -> bool:
	return true


func get_interact_prompt() -> String:
	return "[F] Bicara dengan %s" % npc_name


func interact(player: Node3D) -> void:
	AudioManager.play_ui_click()
	if is_instance_valid(player):
		var dir: Vector3 = player.global_position - global_position
		dir.y = 0.0
		if dir.length() > 0.1:
			rotation.y = atan2(dir.x, dir.z)
	_play_anim("Wave")
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if is_instance_valid(self):
			_play_anim("Idle")
	)
	EventBus.ui_toast_requested.emit("%s: \"%s\"" % [npc_name, dialogue_line])
	var combined: String = (npc_name + " " + npc_role).to_lower()
	if "blacksmith" in combined or "pandai" in combined or "shop" in combined or "toko" in combined or "merchant" in combined or "pedagang" in combined or "armor" in combined or "equipment" in combined or "senjata" in combined:
		EventBus.equipment_shop_requested.emit(npc_name)
