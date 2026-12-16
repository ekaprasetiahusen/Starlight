extends CharacterBody3D
class_name TrainingMonster

signal died_at(world_pos: Vector3, mdata: MonsterData)

var monster_data: MonsterData
var model_override_path: String = ""
var display_name_override: String = ""
var current_hp: int = 85
var defense_value: float = 3.0
var is_alive: bool = true

var _spawn_pos: Vector3 = Vector3.ZERO
var _model_root: Node3D
var _anim_player: AnimationPlayer
var _nameplate: Label3D
var _aggro_target: Node3D = null
var _attack_cd: float = 0.0
var _respawn_timer: float = 0.0
var _wander_timer: float = 0.0
var _wander_dir: Vector3 = Vector3.ZERO


func setup(mdata: MonsterData, spawn_at: Vector3, model_override: String = "", name_override: String = "") -> void:
	monster_data = mdata
	model_override_path = model_override
	display_name_override = name_override
	_spawn_pos = spawn_at
	position = spawn_at
	current_hp = mdata.max_hp
	defense_value = float(mdata.def)
	is_alive = true


func _ready() -> void:
	collision_layer = 4 # Monster
	collision_mask = 1  # World
	add_to_group("monsters")

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.55
	cap.height = 1.1
	col.shape = cap
	col.position = Vector3(0.0, 0.55, 0.0)
	add_child(col)

	_model_root = Node3D.new()
	add_child(_model_root)

	var resolved_model: String = model_override_path if not model_override_path.is_empty() else (monster_data.model_path if monster_data != null else "")
	if not resolved_model.is_empty() and ResourceLoader.exists(resolved_model):
		var packed: Resource = load(resolved_model)
		if packed is PackedScene:
			var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
			var sc: float = monster_data.model_scale if monster_data != null else 1.0
			inst.scale = Vector3.ONE * sc
			_model_root.add_child(inst)
			_anim_player = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
			_play_anim_matching("Idle")

	_nameplate = Label3D.new()
	_nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nameplate.position = Vector3(0.0, 1.55, 0.0)
	_nameplate.font_size = 28
	_nameplate.outline_size = 5
	_nameplate.modulate = Color("#FFE7E7")
	_nameplate.outline_modulate = Color("#2C1212")
	add_child(_nameplate)
	_update_nameplate()


func _physics_process(delta: float) -> void:
	if not is_alive:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
		return

	if _attack_cd > 0.0:
		_attack_cd -= delta

	if is_instance_valid(_aggro_target):
		var dist_home: float = global_position.distance_to(_spawn_pos)
		if dist_home > (monster_data.leash_radius if monster_data != null else 18.0):
			_aggro_target = null
			current_hp = monster_data.max_hp if monster_data != null else 85
			_update_nameplate()
		else:
			var to_p: Vector3 = _aggro_target.global_position - global_position
			to_p.y = 0.0
			var dist: float = to_p.length()
			if dist > 1.85:
				var dir: Vector3 = to_p.normalized()
				velocity.x = dir.x * 3.1
				velocity.z = dir.z * 3.1
				_model_root.rotation.y = atan2(dir.x, dir.z)
				_play_anim_matching("Walk")
			else:
				velocity.x = 0.0
				velocity.z = 0.0
				_model_root.rotation.y = atan2(to_p.x, to_p.z)
				if _attack_cd <= 0.0:
					_attack_cd = 1.65
					_play_anim_matching("Attack", false)
					if _aggro_target.has_method("take_damage"):
						var p_stats: Dictionary = GameState.get_computed_stats()
						var mit: float = 150.0 / (150.0 + float(p_stats["def"]))
						var atk_v: float = float(monster_data.atk if monster_data != null else 10)
						var dmg: int = maxi(1, int(round(atk_v * mit)))
						_aggro_target.call("take_damage", dmg)
	else:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(2.0, 4.5)
			if global_position.distance_to(_spawn_pos) > 5.0:
				var back: Vector3 = _spawn_pos - global_position
				back.y = 0.0
				_wander_dir = back.normalized()
			elif randf() < 0.5:
				_wander_dir = Vector3.ZERO
			else:
				var ang: float = randf() * TAU
				_wander_dir = Vector3(cos(ang), 0.0, sin(ang))
		velocity.x = _wander_dir.x * 1.4
		velocity.z = _wander_dir.z * 1.4
		if _wander_dir.length() > 0.1:
			_model_root.rotation.y = atan2(_wander_dir.x, _wander_dir.z)
			_play_anim_matching("Walk")
		else:
			_play_anim_matching("Idle")

	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()


func take_damage(amount: int, _is_crit: bool = false) -> void:
	if not is_alive:
		return
	current_hp = maxi(0, current_hp - amount)
	if _aggro_target == null:
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_aggro_target = players[0] as Node3D
	_update_nameplate()
	if current_hp <= 0:
		_die()


func _die() -> void:
	is_alive = false
	_aggro_target = null
	visible = false
	collision_layer = 0
	_respawn_timer = monster_data.respawn_time if monster_data != null else 8.0
	if monster_data != null:
		GameState.add_exp(monster_data.exp_reward)
		GameState.player["gold"] = int(GameState.player.get("gold", 0)) + monster_data.gold_reward
		AudioManager.play_sfx_id("monster_slime" if "slime" in monster_data.id else "monster_beast")
		AudioManager.play_sfx_id("coin")
		died_at.emit(global_position, monster_data)
		EventBus.monster_killed.emit(monster_data.id, monster_data.exp_reward, monster_data.gold_reward)


func _respawn() -> void:
	global_position = _spawn_pos
	current_hp = monster_data.max_hp if monster_data != null else 85
	is_alive = true
	visible = true
	collision_layer = 4
	_update_nameplate()
	_play_anim_matching("Idle")


func _update_nameplate() -> void:
	if _nameplate == null or monster_data == null:
		return
	var shown_name: String = display_name_override if not display_name_override.is_empty() else monster_data.display_name
	_nameplate.text = "[Lv.%d] %s\n%d / %d" % [monster_data.level, shown_name, current_hp, monster_data.max_hp]


func _play_anim_matching(keyword: String, loop: bool = true) -> void:
	if _anim_player == null:
		return
	for aname: String in _anim_player.get_animation_list():
		if keyword.to_lower() in aname.to_lower():
			var anim: Animation = _anim_player.get_animation(aname)
			anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
			if _anim_player.current_animation != aname or not loop:
				_anim_player.play(aname)
			return
