class_name CharacterAppearanceApplier
extends Node

var _model_instance: Node3D
var _anim_player: AnimationPlayer
var _current_model_path: String = ""


func apply_to_root(visual_root: Node3D, job_id: String, appearance: Dictionary) -> void:
	if visual_root == null:
		return
	var jd: JobData = DataRegistry.get_job(job_id)
	var base_job: String = jd.base_job_id if jd != null else "fighter"
	var gender: String = String(appearance.get("gender", "male"))
	var suffix: String = "f" if gender == "female" else "m"
	var model_path: String = "res://assets/models/characters/player_%s_%s.glb" % [base_job, suffix]
	if not ResourceLoader.exists(model_path):
		model_path = "res://assets/models/characters/player_fighter_m.glb"

	if _model_instance == null or _current_model_path != model_path:
		if _model_instance != null:
			_model_instance.queue_free()
			_model_instance = null
		var packed: Resource = load(model_path)
		if packed is PackedScene:
			_model_instance = (packed as PackedScene).instantiate() as Node3D
			_model_instance.name = "CharacterModel"
			visual_root.add_child(_model_instance)
			_current_model_path = model_path
			_anim_player = _model_instance.find_child("AnimationPlayer", true, false) as AnimationPlayer

	if _model_instance == null:
		return

	# Equip primary weapon on RightHandSocket & offhand on LeftHandSocket
	if jd != null:
		_attach_to_socket("RightHandSocket", jd.weapon_mesh_path, Vector3.ONE * 0.55)
		_attach_to_socket("LeftHandSocket", jd.offhand_mesh_path, Vector3.ONE * 0.55)

	# Equip Head Accessory (Store / Character Creation)
	var head_acc: String = String(appearance.get("head_accessory", ""))
	_attach_to_socket("HeadAccessorySocket", head_acc, Vector3.ONE * 0.65)

	# Apply optional hair/outfit color tint
	var hair_hex: String = String(appearance.get("hair_color", ""))
	if not hair_hex.is_empty() and hair_hex != "default":
		_tint_mesh_by_name("Hair", Color(hair_hex))


func _attach_to_socket(socket_name: String, mesh_path: String, item_scale: Vector3) -> void:
	if _model_instance == null:
		return
	var socket: Node3D = _model_instance.find_child(socket_name, true, false) as Node3D
	if socket == null:
		return
	for ch: Node in socket.get_children():
		ch.queue_free()
	if mesh_path.is_empty() or not ResourceLoader.exists(mesh_path):
		return
	var packed: Resource = load(mesh_path)
	if packed is PackedScene:
		var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
		if inst != null:
			inst.scale = item_scale
			socket.add_child(inst)


func _tint_mesh_by_name(mesh_node_name: String, tint: Color) -> void:
	if _model_instance == null:
		return
	var mi: MeshInstance3D = _model_instance.find_child(mesh_node_name, true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	for idx: int in range(mi.mesh.get_surface_count()):
		var mat: Material = mi.get_active_material(idx)
		if mat is StandardMaterial3D:
			var dup: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			dup.albedo_color = Color.WHITE.lerp(tint, 0.55)
			mi.set_surface_override_material(idx, dup)


func play_animation(anim_name: String, loop: bool = true, speed: float = 1.0) -> void:
	if _anim_player == null:
		return
	var resolved: String = anim_name
	if not _anim_player.has_animation(resolved):
		if _anim_player.has_animation("Idle"):
			resolved = "Idle"
		else:
			return
	var anim: Animation = _anim_player.get_animation(resolved)
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	if _anim_player.current_animation != resolved or not loop:
		_anim_player.play(resolved, 0.15, speed)


func get_animation_player() -> AnimationPlayer:
	return _anim_player
