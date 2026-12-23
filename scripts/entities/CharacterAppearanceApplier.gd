class_name CharacterAppearanceApplier
extends Node

const ENHANCE_AURA_SCENE: PackedScene = preload("res://scenes/vfx/EnhanceAuraFx.tscn")

const PRESET_PATHS: Dictionary = {
	"vanguard_m": "res://assets/models/characters/player_vanguard_m.glb",
	"sage_f": "res://assets/models/characters/player_sage_f.glb",
	"styled_hero": "res://assets/models/characters/player_starlight_styled.glb",
	"elf_m": "res://assets/models/characters/player_elf_m.glb",
	"elf_f": "res://assets/models/characters/player_elf_f.glb",
	"orc_m": "res://assets/models/npcs/Orc_Male.glb",
	"orc_f": "res://assets/models/npcs/Orc_Female.glb",
}

var _model_instance: Node3D
var _anim_player: AnimationPlayer
var _current_model_path: String = ""


static func resolve_model_path(base_job: String, appearance: Dictionary) -> String:
	var preset_id: String = String(appearance.get("preset_id", "vroid_chibi"))
	if PRESET_PATHS.has(preset_id):
		var direct_path: String = String(PRESET_PATHS[preset_id])
		if ResourceLoader.exists(direct_path):
			return direct_path
	var safe_job: String = base_job if not base_job.is_empty() else "fighter"
	var gender: String = String(appearance.get("gender", "male"))
	var suffix: String = "f" if gender == "female" else "m"
	var model_path: String = "res://assets/models/characters/player_%s_%s.glb" % [safe_job, suffix]
	if not ResourceLoader.exists(model_path):
		model_path = "res://assets/models/characters/player_fighter_m.glb"
	return model_path


func apply_to_root(visual_root: Node3D, job_id: String, appearance: Dictionary) -> void:
	if visual_root == null:
		return
	var jd: JobData = DataRegistry.get_job(job_id)
	var base_job: String = jd.base_job_id if jd != null else "fighter"
	var model_path: String = resolve_model_path(base_job, appearance)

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
	# Reset previous armor/hair tint overrides so unequipping body armor restores the base outfit colors
	_clear_surface_overrides()

	# Resolve equipped 3D weapon, offhand, helmet, back wing/cape, and body armor tier tint!
	var eq_map: Dictionary = GameState.player.get("equipment", {}) if GameState != null else {}
	var eq_weapon: EquipmentData = _get_equipped_res(eq_map, "weapon")
	var eq_offhand: EquipmentData = _get_equipped_res(eq_map, "offhand")
	var eq_head: EquipmentData = _get_equipped_res(eq_map, "head")
	var eq_body: EquipmentData = _get_equipped_res(eq_map, "body")
	var eq_acc2: EquipmentData = _get_equipped_res(eq_map, "accessory_2")

	# Equip primary weapon on RightHandSocket & offhand on LeftHandSocket (+ EnhanceAuraFx if +4..+10!)
	var resolved_weapon_mesh: String = eq_weapon.mesh_path if (eq_weapon != null and not eq_weapon.mesh_path.is_empty()) else (jd.weapon_mesh_path if jd != null else "")
	var resolved_offhand_mesh: String = eq_offhand.mesh_path if (eq_offhand != null and not eq_offhand.mesh_path.is_empty()) else (jd.offhand_mesh_path if jd != null else "")
	_attach_to_socket("RightHandSocket", resolved_weapon_mesh, Vector3.ONE * 0.52)
	_attach_to_socket("LeftHandSocket", resolved_offhand_mesh, Vector3.ONE * 0.52)
	var w_entry: Dictionary = eq_map.get("weapon", {}) as Dictionary
	var enh_lv: int = maxi(int(appearance.get("weapon_enhance", 0)), int(w_entry.get("enhance", 0)))
	if enh_lv < 4 and jd != null and jd.weapon_has_starlight_glow:
		enh_lv = 7
	_apply_weapon_enhance_fx(enh_lv)

	# Equip normalized Head Accessory (cosmetic override > equipped helmet mesh) & Back Accessory (cosmetic override > equipped cape/wing)
	var head_acc: String = String(appearance.get("head_accessory", ""))
	if head_acc.is_empty() and eq_head != null:
		head_acc = eq_head.mesh_path
	_attach_to_socket("HeadAccessorySocket", head_acc, Vector3.ONE)

	var back_acc: String = String(appearance.get("back_accessory", ""))
	if back_acc.is_empty() and eq_acc2 != null:
		back_acc = eq_acc2.mesh_path
	_attach_to_socket("BackAccessorySocket", back_acc, Vector3.ONE)

	# Apply armor tier color tint to outfit cloth meshes if body armor is equipped
	if eq_body != null and eq_body.armor_tint != Color.WHITE:
		_tint_outfit_meshes(eq_body.armor_tint)

	# Apply optional hair tint across VRoid, Elf, Orc, Vanguard, & Sage hair meshes
	var hair_hex: String = String(appearance.get("hair_color", ""))
	if not hair_hex.is_empty() and hair_hex != "default":
		_tint_hair_meshes(Color(hair_hex))


func _clear_surface_overrides() -> void:
	var stack: Array[Node] = [_model_instance]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D and (cur as MeshInstance3D).mesh != null:
			var mi: MeshInstance3D = cur as MeshInstance3D
			for idx: int in range(mi.mesh.get_surface_count()):
				var ov: Material = mi.get_surface_override_material(idx)
				if ov != null and ov.has_meta("st_tint"):
					mi.set_surface_override_material(idx, null)
		for ch: Node in cur.get_children():
			if not (ch.name.ends_with("Socket")):
				stack.append(ch)


func _get_equipped_res(eq_map: Dictionary, slot_name: String) -> EquipmentData:
	var entry: Variant = eq_map.get(slot_name, null)
	if entry is Dictionary:
		var eid: String = String((entry as Dictionary).get("eq_id", ""))
		if not eid.is_empty():
			return DataRegistry.get_equipment(eid)
	return null


func _tint_outfit_meshes(tint: Color) -> void:
	if _model_instance == null:
		return
	var stack: Array[Node] = [_model_instance]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			var msh: Mesh = mi.mesh
			if msh != null:
				for surf_idx: int in range(msh.get_surface_count()):
					var mat: Material = mi.get_active_material(surf_idx)
					if mat == null:
						continue
					var mname: String = mat.resource_name.to_lower()
					if ("tops" in mname or "bottoms" in mname or "cloth" in mname or "armor" in mname) and not ("skin" in mname or "face" in mname or "eye" in mname):
						if mat is StandardMaterial3D:
							var dup: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
							dup.albedo_color = Color.WHITE.lerp(tint, 0.42)
							dup.set_meta("st_tint", true)
							mi.set_surface_override_material(surf_idx, dup)
		for ch: Node in cur.get_children():
			stack.append(ch)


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


func _apply_weapon_enhance_fx(enhance_level: int) -> void:
	if _model_instance == null:
		return
	var socket: Node3D = _model_instance.find_child("RightHandSocket", true, false) as Node3D
	if socket == null:
		return
	var old_fx: Node = socket.get_node_or_null("EnhanceAuraFx")
	if old_fx != null:
		old_fx.queue_free()
	if enhance_level < 4:
		return
	var fx: EnhanceAuraFx = ENHANCE_AURA_SCENE.instantiate() as EnhanceAuraFx
	if fx != null:
		fx.name = "EnhanceAuraFx"
		fx.enhance_level = enhance_level
		socket.add_child(fx)


func _tint_hair_meshes(tint: Color) -> void:
	if _model_instance == null:
		return
	var stack: Array[Node] = [_model_instance]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for ch: Node in cur.get_children():
			stack.append(ch)
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			if mi.mesh == null:
				continue
			var name_has_hair: bool = mi.name.to_lower().contains("hair")
			for idx: int in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(idx)
				var mat_has_hair: bool = mat != null and mat.resource_name.to_lower().contains("hair")
				if (name_has_hair or mat_has_hair) and mat is StandardMaterial3D:
					var dup: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.albedo_color = Color.WHITE.lerp(tint, 0.58)
					dup.set_meta("st_tint", true)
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
		_anim_player.play(resolved, 0.14, speed)


func get_animation_player() -> AnimationPlayer:
	return _anim_player
