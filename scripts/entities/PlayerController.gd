extends CharacterBody3D
class_name PlayerController

const GRAVITY: float = 24.0
const SLASH_VFX: PackedScene = preload("res://scenes/vfx/SlashArc.tscn")
const PROJ_VFX: PackedScene = preload("res://scenes/vfx/Projectile.tscn")

var visual_root: Node3D
var appearance_applier: CharacterAppearanceApplier
var camera_rig: CameraRig
var skill_executor: SkillExecutor
var target_ring: MeshInstance3D

var current_target: Node3D = null
var _had_target: bool = false
var _attack_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _regen_timer: float = 0.0
var _anim_lock_timer: float = 0.0
var _footstep_timer: float = 0.0
var _is_dead_respawning: bool = false


func _ready() -> void:
	collision_layer = 2 # Player
	collision_mask = 1  # World
	add_to_group("player")

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.45
	col.shape = cap
	col.position = Vector3(0.0, 0.725, 0.0)
	add_child(col)

	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	appearance_applier = CharacterAppearanceApplier.new()
	appearance_applier.name = "AppearanceApplier"
	add_child(appearance_applier)

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)

	skill_executor = SkillExecutor.new()
	skill_executor.name = "SkillExecutor"
	add_child(skill_executor)

	_build_target_ring()
	_refresh_appearance()

	EventBus.player_job_changed.connect(func(_jid: String) -> void: _refresh_appearance())
	EventBus.player_stats_changed.connect(_on_stats_changed)
	EventBus.player_leveled_up.connect(_on_leveled_up)


func _build_target_ring() -> void:
	target_ring = MeshInstance3D.new()
	target_ring.name = "TargetRingDecal"
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.78
	torus.outer_radius = 0.96
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color("#FF3B3B")
	mat.emission_enabled = true
	mat.emission = Color("#FF3B3B")
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = mat
	target_ring.mesh = torus
	target_ring.visible = false
	target_ring.top_level = true
	add_child(target_ring)


func _refresh_appearance() -> void:
	var jid: String = String(GameState.player.get("job_id", "fighter"))
	var app: Dictionary = GameState.player.get("appearance", {})
	appearance_applier.apply_to_root(visual_root, jid, app)
	appearance_applier.play_animation("Idle", true)


func _on_stats_changed() -> void:
	_refresh_appearance()


func _on_leveled_up(_new_level: int) -> void:
	_anim_lock_timer = 1.05
	appearance_applier.play_animation("Victory", false)


func _physics_process(delta: float) -> void:
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if _dash_cd > 0.0:
		_dash_cd -= delta
	if _dash_timer > 0.0:
		_dash_timer -= delta
	if _anim_lock_timer > 0.0:
		_anim_lock_timer -= delta

	_handle_passive_regen(delta)
	_validate_target()
	_update_target_ring()

	var stats: Dictionary = GameState.get_computed_stats()
	var move_speed: float = float(stats.get("move_speed", 6.0))
	var input_dir: Vector3 = _get_manual_move_dir()

	if _is_dead_respawning:
		return

	# Manual movement cancels Auto-Battle movement smoothly
	var is_moving: bool = false
	var walk_mod: bool = Input.is_key_pressed(KEY_ALT)
	if _dash_timer > 0.0:
		velocity.x = _dash_dir.x * move_speed * 2.5
		velocity.z = _dash_dir.z * move_speed * 2.5
	elif input_dir.length() > 0.05:
		var spd: float = move_speed * (0.48 if walk_mod else 1.0)
		velocity.x = input_dir.x * spd
		velocity.z = input_dir.z * spd
		_face_direction(input_dir, delta)
		is_moving = true
		if _anim_lock_timer <= 0.0:
			if GameState.is_mounted:
				appearance_applier.play_animation("Sit_Mount", true)
			else:
				appearance_applier.play_animation("Walk" if walk_mod else "Run", true)
	elif GameState.auto_battle_enabled:
		_run_auto_battle(delta, move_speed)
		is_moving = Vector2(velocity.x, velocity.z).length() > 0.5
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 10.0 * delta)
		if _anim_lock_timer <= 0.0:
			appearance_applier.play_animation("Sit_Mount" if GameState.is_mounted else "Idle", true)

	if is_moving and is_on_floor() and _dash_timer <= 0.0 and not GameState.is_mounted:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.52 if walk_mod else 0.34
			var step_sfx: String = "footstep_stone" if GameState.current_zone in ["SunnyHarbor", "StarlightRuins", "AstralSanctum"] else "footstep_grass"
			AudioManager.play_sfx_id(step_sfx)
	else:
		_footstep_timer = minf(_footstep_timer, 0.08)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
		var want_jump: bool = Input.is_action_just_pressed("jump") if InputMap.has_action("jump") else Input.is_key_pressed(KEY_V)
		if want_jump and _anim_lock_timer <= 0.0 and not GameState.is_mounted:
			velocity.y = 8.4
			_anim_lock_timer = 0.55
			appearance_applier.play_animation("Jump", false)
			AudioManager.play_sfx_id("jump")

	move_and_slide()
	_handle_combat_inputs()


func _get_manual_move_dir() -> Vector3:
	var f: float = Input.get_axis("move_forward", "move_back")
	var r: float = Input.get_axis("move_left", "move_right")
	var raw: Vector3 = Vector3(r, 0.0, f)
	if raw.length() < 0.05:
		return Vector3.ZERO
	return raw.normalized().rotated(Vector3.UP, camera_rig.get_yaw_rad())


func _face_direction(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.01:
		return
	var target_yaw: float = atan2(dir.x, dir.z)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, clampf(delta * 14.0, 0.0, 1.0))


func _handle_combat_inputs() -> void:
	if GameState.ui_modal_open:
		return
	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0:
		_trigger_dash()
	if Input.is_action_just_pressed("target_next"):
		_cycle_target()
	if Input.is_action_just_pressed("toggle_auto"):
		GameState.auto_battle_enabled = not GameState.auto_battle_enabled
		EventBus.ui_toast_requested.emit("Auto-Battle: %s" % ("AKTIF" if GameState.auto_battle_enabled else "NONAKTIF"))
	if Input.is_action_just_pressed("use_potion"):
		skill_executor.use_best_potion(global_position)
	if Input.is_action_just_pressed("mount_toggle"):
		if GameState.toggle_mount():
			AudioManager.play_sfx_id("mount")
		else:
			EventBus.ui_toast_requested.emit("Mount terbuka saat Pet mencapai Evolusi Stage 2 (Lv. 25)!")

	if Input.is_action_pressed("attack_basic"):
		_try_basic_attack()

	var skill_actions: Array[String] = ["skill_1", "skill_2", "skill_3", "skill_4", "skill_5", "skill_ult"]
	for idx: int in range(skill_actions.size()):
		if Input.is_action_just_pressed(skill_actions[idx]):
			_try_skill_slot(idx)


func _trigger_dash() -> void:
	_dash_cd = 3.0
	_dash_timer = 0.25
	var dir: Vector3 = _get_manual_move_dir()
	_dash_dir = dir if dir.length() > 0.05 else Vector3(sin(visual_root.rotation.y), 0.0, cos(visual_root.rotation.y))
	_anim_lock_timer = 0.25
	appearance_applier.play_animation("Dash", false)
	AudioManager.play_sfx_id("dash")


func _get_monsters() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n: Node in get_tree().get_nodes_in_group("monsters"):
		if n is Node3D and is_instance_valid(n) and bool(n.get("is_alive")):
			out.append(n as Node3D)
	return out


func _validate_target() -> void:
	# Objek yang sudah dibebaskan dianggap == null, jadi pakai is_instance_valid + penanda target lama.
	var alive: bool = is_instance_valid(current_target) and bool(current_target.get("is_alive"))
	if not alive and (_had_target or is_instance_valid(current_target)):
		EventBus.target_changed.emit(null)
	if not alive:
		current_target = null
		var nearest: Node3D = _find_nearest_monster(14.0)
		if nearest != null:
			_set_target(nearest)
	_had_target = is_instance_valid(current_target)


func _find_nearest_monster(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d: float = max_dist
	for m: Node3D in _get_monsters():
		var d: float = global_position.distance_to(m.global_position)
		if d < best_d:
			best_d = d
			best = m
	return best


func _cycle_target() -> void:
	var mobs: Array[Node3D] = _get_monsters()
	if mobs.is_empty():
		_set_target(null)
		return
	var idx: int = mobs.find(current_target)
	_set_target(mobs[(idx + 1) % mobs.size()])


func _set_target(mob: Node3D) -> void:
	current_target = mob
	EventBus.target_changed.emit(mob)


func _update_target_ring() -> void:
	if is_instance_valid(current_target) and bool(current_target.get("is_alive")):
		target_ring.visible = true
		target_ring.global_position = Vector3(current_target.global_position.x, current_target.global_position.y + 0.06, current_target.global_position.z)
	else:
		target_ring.visible = false


func _get_basic_attack_range() -> float:
	var jd: JobData = DataRegistry.get_job(String(GameState.player.get("job_id", "fighter")))
	if jd != null and jd.weapon_type in ["bow", "staff"]:
		return 10.0
	return 2.8


func _try_basic_attack() -> void:
	if _attack_timer > 0.0:
		return
	var stats: Dictionary = GameState.get_computed_stats()
	var aspd: float = maxf(0.5, float(stats.get("attack_speed", 1.0)))
	_attack_timer = 1.0 / aspd
	_anim_lock_timer = 0.35

	var jd: JobData = DataRegistry.get_job(String(GameState.player.get("job_id", "fighter")))
	var is_magic: bool = jd != null and jd.weapon_type == "staff"
	var is_ranged: bool = jd != null and jd.weapon_type in ["bow", "staff"]
	var atk_range: float = _get_basic_attack_range()

	if is_instance_valid(current_target):
		var to_t: Vector3 = current_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length() > 0.05:
			visual_root.rotation.y = atan2(to_t.x, to_t.z)

	if is_magic:
		appearance_applier.play_animation("Attack_Cast", false)
		AudioManager.play_sfx_id("magic")
	elif is_ranged:
		appearance_applier.play_animation("Attack_Bow", false)
		AudioManager.play_sfx_id("arrow")
	else:
		appearance_applier.play_animation("Attack_Melee", false)
		AudioManager.play_sfx_id("slash")

	if is_ranged:
		var proj: Projectile = PROJ_VFX.instantiate() as Projectile
		get_parent().add_child(proj)
		var fwd: Vector3 = Vector3(sin(visual_root.rotation.y), 0.0, cos(visual_root.rotation.y))
		var col: Color = Color("#5AB2E8") if is_magic else Color("#FFD859")
		var on_hit: Callable = func(mob: Node3D) -> void:
			if is_instance_valid(mob) and mob.has_method("take_damage"):
				var mdef: float = float(mob.get("defense_value")) if mob.get("defense_value") != null else 5.0
				var res: Dictionary = DamageSystem.compute_damage(stats, mdef, 1.0, is_magic)
				mob.call("take_damage", int(res["damage"]), bool(res["is_crit"]))
				EventBus.damage_dealt.emit(mob.global_position, int(res["damage"]), bool(res["is_crit"]), false)
		proj.launch(global_position + Vector3(0.0, 0.95, 0.0), _valid_target(), fwd, col, on_hit)
	else:
		var slash: SlashArc = SLASH_VFX.instantiate() as SlashArc
		get_parent().add_child(slash)
		slash.global_position = global_position + Vector3(0.0, 0.85, 0.0)
		slash.setup(Color("#FFD859"), 0.95)
		if is_instance_valid(current_target) and global_position.distance_to(current_target.global_position) <= atk_range + 0.6:
			var mdef: float = float(current_target.get("defense_value")) if current_target.get("defense_value") != null else 5.0
			var res: Dictionary = DamageSystem.compute_damage(stats, mdef, 1.0, false)
			current_target.call("take_damage", int(res["damage"]), bool(res["is_crit"]))
			EventBus.damage_dealt.emit(current_target.global_position, int(res["damage"]), bool(res["is_crit"]), false)


func _try_skill_slot(slot_idx: int) -> void:
	if is_instance_valid(current_target):
		var to_t: Vector3 = current_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length() > 0.05:
			visual_root.rotation.y = atan2(to_t.x, to_t.z)
	if skill_executor.execute_slot(slot_idx, self, _valid_target(), _get_monsters()):
		_anim_lock_timer = 0.42
		var jd: JobData = DataRegistry.get_job(String(GameState.player.get("job_id", "fighter")))
		if jd != null and jd.weapon_type == "staff":
			appearance_applier.play_animation("Attack_Cast", false)
		elif jd != null and jd.weapon_type == "bow":
			appearance_applier.play_animation("Attack_Bow", false)
		else:
			appearance_applier.play_animation("Attack_Melee", false)


func _run_auto_battle(delta: float, move_speed: float) -> void:
	var stats: Dictionary = GameState.get_computed_stats()
	if float(GameState.player["hp"]) < float(stats["max_hp"]) * 0.45:
		skill_executor.use_best_potion(global_position)

	if not is_instance_valid(current_target) or not bool(current_target.get("is_alive")):
		_set_target(_find_nearest_monster(28.0))
	if not is_instance_valid(current_target):
		velocity.x = 0.0
		velocity.z = 0.0
		appearance_applier.play_animation("Idle", true)
		return

	var to_t: Vector3 = current_target.global_position - global_position
	to_t.y = 0.0
	var dist: float = to_t.length()
	var atk_range: float = _get_basic_attack_range()

	if dist > atk_range - 0.35:
		var dir: Vector3 = to_t.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		_face_direction(dir, delta)
		if _anim_lock_timer <= 0.0:
			appearance_applier.play_animation("Run", true)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		_face_direction(to_t.normalized(), delta)
		var cast_done: bool = false
		for s_idx: int in range(6):
			var hotbar: Array = GameState.player.get("hotbar", [])
			if s_idx < hotbar.size():
				var sid: String = String(hotbar[s_idx])
				if not sid.is_empty() and skill_executor.is_skill_ready(sid):
					if skill_executor.execute_slot(s_idx, self, _valid_target(), _get_monsters()):
						cast_done = true
						break
		if not cast_done:
			_try_basic_attack()


func _handle_passive_regen(delta: float) -> void:
	_regen_timer += delta
	if _regen_timer < 1.0:
		return
	_regen_timer = 0.0
	var stats: Dictionary = GameState.get_computed_stats()
	var max_mp: int = int(stats["max_mp"])
	var max_hp: int = int(stats["max_hp"])
	var mp_regen: int = 2 + int(round(float(stats.get("passives", {}).get("mp_regen_per_sec", 0.0))))
	var cur_mp: int = int(GameState.player["mp"])
	if cur_mp < max_mp:
		GameState.player["mp"] = mini(max_mp, cur_mp + mp_regen)
		EventBus.player_hp_mp_changed.emit(int(GameState.player["hp"]), max_hp, int(GameState.player["mp"]), max_mp)


func take_damage(amount: int) -> void:
	if _dash_timer > 0.0 or _is_dead_respawning:
		return # Dash i-frames!
	var stats: Dictionary = GameState.get_computed_stats()
	var dmg_red: float = clampf(float(stats.get("passives", {}).get("damage_taken_reduction_pct", 0.0)), 0.0, 0.5)
	var final_dmg: int = maxi(1, int(round(float(amount) * (1.0 - dmg_red))))
	GameState.player["hp"] = maxi(0, int(GameState.player["hp"]) - final_dmg)
	EventBus.player_hp_mp_changed.emit(int(GameState.player["hp"]), int(stats["max_hp"]), int(GameState.player["mp"]), int(stats["max_mp"]))
	EventBus.damage_dealt.emit(global_position, final_dmg, false, false)
	AudioManager.play_sfx_id("player_hurt")

	if int(GameState.player["hp"]) <= 0:
		_is_dead_respawning = true
		_anim_lock_timer = 1.2
		appearance_applier.play_animation("Death", false)
		var t: SceneTreeTimer = get_tree().create_timer(1.1)
		t.timeout.connect(func() -> void:
			if not is_instance_valid(self):
				return
			_is_dead_respawning = false
			global_position = Vector3(0.0, 0.2, 0.0)
			GameState.player["hp"] = int(stats["max_hp"])
			GameState.player["mp"] = int(stats["max_mp"])
			EventBus.player_hp_mp_changed.emit(int(GameState.player["hp"]), int(stats["max_hp"]), int(GameState.player["mp"]), int(stats["max_mp"]))
			appearance_applier.play_animation("Idle", true)
			EventBus.ui_toast_requested.emit("Pulih kembali di titik aman Hutan Starlight!")
		)
	else:
		_anim_lock_timer = 0.35
		appearance_applier.play_animation("Hit_React", false)


# Monster bisa mati & dibebaskan di frame yang sama; argumen bertipe Node3D yang sudah dibebaskan
# memicu SCRIPT ERROR (debugger berhenti = game terlihat crash). Selalu kirim null bila target sudah hilang.
func _valid_target() -> Node3D:
	# Catatan: objek yang sudah dibebaskan dianggap == null, jadi cek dengan is_instance_valid saja.
	if not is_instance_valid(current_target):
		current_target = null
	return current_target
