extends Node3D
class_name NpcInteractable

# ID NPC untuk quest (QuestData.issuer_npc_id & objective "talk"), mis. "npc_quest_receptionist".
@export var npc_id: String = ""
@export var npc_name: String = "Pemandu Hutan"
@export var npc_role: String = "Pemandu Starlight"
@export var dialogue_line: String = "Selamat datang di Dunia Starlight! Ikuti jalan setapak ini menuju Kota SunnyHarbor."
@export var model_path: String = "res://assets/models/npcs/npc_forest_guide.glb"
@export var model_scale: float = 1.0
@export var interact_radius: float = 3.6

var _anim: AnimationPlayer
var _quest_marker: Label3D


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("npcs")
	_build_npc()
	EventBus.quest_updated.connect(_on_quest_state_changed)
	EventBus.player_leveled_up.connect(_on_player_level_changed)
	_refresh_quest_marker()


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

	_quest_marker = Label3D.new()
	_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_quest_marker.position = Vector3(0.0, 2.75, 0.0)
	_quest_marker.font_size = 64
	_quest_marker.outline_size = 10
	_quest_marker.outline_modulate = Color("#1B1609")
	_quest_marker.visible = false
	add_child(_quest_marker)


func _on_quest_state_changed(_qid: String) -> void:
	_refresh_quest_marker()


func _on_player_level_changed(_lv: int) -> void:
	_refresh_quest_marker()


# "?" hijau = ada quest siap diserahkan, "!" emas = ada quest yang bisa diambil.
func _refresh_quest_marker() -> void:
	if _quest_marker == null or npc_id.is_empty():
		return
	var groups: Dictionary = QuestManager.get_quests_for_npc(npc_id)
	if not (groups["ready"] as Array).is_empty():
		_quest_marker.text = "?"
		_quest_marker.modulate = Color("#5CF08F")
		_quest_marker.visible = true
	elif not (groups["available"] as Array).is_empty():
		_quest_marker.text = "!"
		_quest_marker.modulate = Color("#FFD859")
		_quest_marker.visible = true
	else:
		_quest_marker.visible = false


func is_shop_npc() -> bool:
	var combined: String = (npc_name + " " + npc_role).to_lower()
	for kw: String in ["blacksmith", "pandai", "shop", "toko", "merchant", "pedagang", "armor", "equipment", "senjata"]:
		if kw in combined:
			return true
	return false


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
	# Objective "talk" dihitung dulu, lalu panel dialog menampilkan status quest terbaru.
	if not npc_id.is_empty():
		EventBus.npc_talked.emit(npc_id)
	EventBus.npc_dialog_requested.emit(npc_id, npc_name, npc_role, dialogue_line, is_shop_npc())
