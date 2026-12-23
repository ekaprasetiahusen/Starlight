extends CharacterBody3D
class_name TrainingMonster

signal died_at(world_pos: Vector3, mdata: MonsterData)
signal pack_leader_died_at(world_pos: Vector3, mdata: MonsterData)
signal monster_defeated(mob: TrainingMonster, world_pos: Vector3)

const LEADER_HP_MULT: float = 2.10
const LEADER_ATK_MULT: float = 1.35
const LEADER_DEF_MULT: float = 1.25
const LEADER_EXP_MULT: float = 2.20
const LEADER_GOLD_MULT: float = 2.50
const LEADER_SCALE_MULT: float = 1.32
const LEADER_RESPAWN_MULT: float = 2.40

var monster_data: MonsterData
var model_override_path: String = ""
var display_name_override: String = ""
var level_override: int = 0
var effective_level: int = 1
var max_hp_value: int = 85
var current_hp: int = 85
var atk_value: float = 10.0
var base_defense_value: float = 3.0
var defense_value: float = 3.0
var exp_reward_value: int = 42
var gold_reward_value: int = 12
var respawn_duration_value: float = 8.5
var is_alive: bool = true

# Pack & Leader System fields
var pack_ref: MonsterPack = null
var is_pack_leader: bool = false
var formation_offset: Vector3 = Vector3.ZERO
var pack_buff_active: bool = false
var morale_broken_timer: float = 0.0

var _spawn_pos: Vector3 = Vector3.ZERO
var _model_root: Node3D
var _anim_player: AnimationPlayer
var _nameplate: Label3D
var _leader_crown: Node3D = null
var _leader_aura_ring: MeshInstance3D = null
var _aggro_target: Node3D = null
var _attack_cd: float = 0.0
var _warcry_cd: float = 5.0
var _respawn_timer: float = 0.0
var _wander_timer: float = 0.0
var _wander_dir: Vector3 = Vector3.ZERO
var _proximity_scan_cd: float = 0.4
var _crown_bob_t: float = 0.0


func setup(mdata: MonsterData, spawn_at: Vector3, model_override: String = "", name_override: String = "", lv_override: int = 0) -> void:
	monster_data = mdata
	model_override_path = model_override
	display_name_override = name_override
	level_override = lv_override
	_spawn_pos = spawn_at
	position = spawn_at
	_recompute_effective_stats()
	current_hp = max_hp_value
	is_alive = true


func get_effective_level() -> int:
	return effective_level


func get_effective_respawn_time() -> float:
	return respawn_duration_value


func bind_to_pack(pack: MonsterPack, as_leader: bool, form_offset: Vector3 = Vector3.ZERO) -> void:
	pack_ref = pack
	is_pack_leader = as_leader
	formation_offset = form_offset
	_recompute_effective_stats()
	current_hp = max_hp_value
	if is_inside_tree():
		_refresh_leader_visuals()
		_update_nameplate()


func _recompute_effective_stats() -> void:
	var base_lv: int = monster_data.level if monster_data != null else 1
	effective_level = level_override if level_override > 0 else base_lv
	var ratio: float = float(effective_level) / float(maxi(1, base_lv))
	var scaled_override: bool = level_override > 0 and level_override != base_lv

	var base_hp: int = monster_data.max_hp if monster_data != null else 85
	var base_atk: float = float(monster_data.atk if monster_data != null else 10)
	var base_def: float = float(monster_data.def if monster_data != null else 3)
	var base_exp: int = monster_data.exp_reward if monster_data != null else 42
	var base_gold: int = monster_data.gold_reward if monster_data != null else 12
	var base_respawn: float = monster_data.respawn_time if monster_data != null else 8.5
	var already_boss: bool = monster_data != null and (monster_data.is_boss or monster_data.is_mini_boss)

	if scaled_override:
		base_hp = maxi(20, int(round(float(base_hp) * pow(ratio, 1.35))))
		base_atk = maxf(4.0, base_atk * pow(ratio, 1.15))
		base_def = maxf(1.0, base_def * pow(ratio, 1.15))
		base_exp = maxi(15, int(round(float(base_exp) * pow(ratio, 1.42))))
		base_gold = maxi(8, int(round(float(base_gold) * pow(ratio, 1.25))))
		if already_boss:
			base_respawn = clampf(base_respawn * pow(ratio, 0.35), 75.0, 360.0)
		else:
			base_respawn = clampf(7.5 + float(effective_level) * 0.38, 8.5, 45.0)

	if is_pack_leader and not already_boss:
		max_hp_value = int(round(float(base_hp) * LEADER_HP_MULT))
		atk_value = base_atk * LEADER_ATK_MULT
		base_defense_value = base_def * LEADER_DEF_MULT
		exp_reward_value = int(round(float(base_exp) * LEADER_EXP_MULT))
		gold_reward_value = int(round(float(base_gold) * LEADER_GOLD_MULT))
		respawn_duration_value = round(base_respawn * LEADER_RESPAWN_MULT * 10.0) * 0.1
	else:
		max_hp_value = base_hp
		atk_value = base_atk
		base_defense_value = base_def
		exp_reward_value = base_exp
		gold_reward_value = base_gold
		respawn_duration_value = round(base_respawn * 10.0) * 0.1
	defense_value = base_defense_value * (0.85 if morale_broken_timer > 0.0 else 1.0)


func _ready() -> void:
	collision_layer = 4 # Monster
	collision_mask = 1  # World
	add_to_group("monsters")
	if is_pack_leader:
		add_to_group("pack_leaders")

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	var leader_scale: float = _get_effective_leader_scale()
	cap.radius = 0.55 * leader_scale
	cap.height = 1.1 * leader_scale
	col.shape = cap
	col.position = Vector3(0.0, 0.55 * leader_scale, 0.0)
	add_child(col)

	_model_root = Node3D.new()
	add_child(_model_root)

	var resolved_model: String = model_override_path if not model_override_path.is_empty() else (monster_data.model_path if monster_data != null else "")
	if not resolved_model.is_empty() and ResourceLoader.exists(resolved_model):
		var packed: Resource = load(resolved_model)
		if packed is PackedScene:
			var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
			var sc: float = (monster_data.model_scale if monster_data != null else 1.0) * leader_scale
			inst.scale = Vector3.ONE * sc
			_model_root.add_child(inst)
			_anim_player = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
			_play_anim_matching("Idle")

	_nameplate = Label3D.new()
	_nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nameplate.position = Vector3(0.0, 1.55 * leader_scale + (0.35 if is_pack_leader else 0.0), 0.0)
	_nameplate.font_size = 32 if is_pack_leader else 28
	_nameplate.outline_size = 6 if is_pack_leader else 5
	add_child(_nameplate)

	_refresh_leader_visuals()
	_update_nameplate()


func _get_effective_leader_scale() -> float:
	if not is_pack_leader:
		return 1.0
	if monster_data != null and (monster_data.is_boss or monster_data.is_mini_boss):
		return 1.08
	return LEADER_SCALE_MULT


func _refresh_leader_visuals() -> void:
	if not is_pack_leader:
		return
	var leader_scale: float = _get_effective_leader_scale()
	var sc: float = (monster_data.model_scale if monster_data != null else 1.0) * leader_scale

	# Build glowing golden floating Crown above Pack Leader's head
	if _leader_crown == null:
		_leader_crown = Node3D.new()
		_leader_crown.name = "LeaderCrown"
		_leader_crown.position = Vector3(0.0, maxf(1.55, 1.35 * sc), 0.0)
		add_child(_leader_crown)

		var crown_mat: StandardMaterial3D = StandardMaterial3D.new()
		crown_mat.albedo_color = Color("#FFE15A")
		crown_mat.metallic = 0.7
		crown_mat.roughness = 0.25
		crown_mat.emission_enabled = true
		crown_mat.emission = Color("#FFB82E")
		crown_mat.emission_energy_multiplier = 1.6

		var band: MeshInstance3D = MeshInstance3D.new()
		var tor: TorusMesh = TorusMesh.new()
		tor.inner_radius = 0.16
		tor.outer_radius = 0.23
		tor.material = crown_mat
		band.mesh = tor
		_leader_crown.add_child(band)

		for i: int in range(4):
			var ang: float = float(i) * (TAU * 0.25)
			var spike: MeshInstance3D = MeshInstance3D.new()
			var cone: CylinderMesh = CylinderMesh.new()
			cone.top_radius = 0.015
			cone.bottom_radius = 0.06
			cone.height = 0.22
			cone.material = crown_mat
			spike.mesh = cone
			spike.position = Vector3(cos(ang) * 0.19, 0.11, sin(ang) * 0.19)
			_leader_crown.add_child(spike)

	# Build glowing golden Aura Ring on the ground beneath the Pack Leader
	if _leader_aura_ring == null:
		var aura_mat: StandardMaterial3D = StandardMaterial3D.new()
		aura_mat.albedo_color = Color(1.0, 0.82, 0.25, 0.62)
		aura_mat.emission_enabled = true
		aura_mat.emission = Color("#FFBF2F")
		aura_mat.emission_energy_multiplier = 1.9
		aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_leader_aura_ring = MeshInstance3D.new()
		_leader_aura_ring.name = "LeaderAuraRing"
		var r_tor: TorusMesh = TorusMesh.new()
		r_tor.inner_radius = 0.92 * leader_scale
		r_tor.outer_radius = 1.06 * leader_scale
		r_tor.material = aura_mat
		_leader_aura_ring.mesh = r_tor
		_leader_aura_ring.position = Vector3(0.0, 0.07, 0.0)
		add_child(_leader_aura_ring)


func set_leader_aura_buff(active: bool) -> void:
	if is_pack_leader:
		pack_buff_active = false
		return
	var effective: bool = active and morale_broken_timer <= 0.0
	if pack_buff_active != effective:
		pack_buff_active = effective
		_update_nameplate()


func apply_morale_break(duration: float) -> void:
	if is_pack_leader or not is_alive:
		return
	morale_broken_timer = maxf(morale_broken_timer, duration)
	pack_buff_active = false
	defense_value = base_defense_value * 0.85
	_update_nameplate()


func receive_pack_aggro(target: Node3D) -> void:
	if not is_alive or not is_instance_valid(target):
		return
	if _aggro_target == null:
		_aggro_target = target


func get_effective_atk() -> float:
	var val: float = atk_value
	if pack_buff_active:
		val *= 1.20
	elif morale_broken_timer > 0.0:
		val *= 0.80
	return val


func _physics_process(delta: float) -> void:
	if not is_alive:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
		return

	if morale_broken_timer > 0.0:
		morale_broken_timer = maxf(0.0, morale_broken_timer - delta)
		if morale_broken_timer <= 0.0:
			defense_value = base_defense_value
			_update_nameplate()

	if _leader_crown != null:
		_crown_bob_t += delta
		_leader_crown.rotate_y(delta * 1.65)
		var base_y: float = maxf(1.55, 1.35 * (monster_data.model_scale if monster_data != null else 1.0) * _get_effective_leader_scale())
		_leader_crown.position.y = base_y + sin(_crown_bob_t * 2.8) * 0.08
	if _leader_aura_ring != null:
		_leader_aura_ring.rotate_y(delta * 0.7)

	if _attack_cd > 0.0:
		_attack_cd -= delta
	if _warcry_cd > 0.0:
		_warcry_cd -= delta

	# Pack Leader proximity awareness (if player walks right into the pack's camp!)
	if _aggro_target == null and is_pack_leader:
		_proximity_scan_cd -= delta
		if _proximity_scan_cd <= 0.0:
			_proximity_scan_cd = 0.45
			var players: Array[Node] = get_tree().get_nodes_in_group("player")
			if not players.is_empty():
				var pnode: Node3D = players[0] as Node3D
				var prox_r: float = minf(5.5, (monster_data.aggro_radius if monster_data != null else 6.0) * 0.85)
				if is_instance_valid(pnode) and global_position.distance_to(pnode.global_position) <= prox_r:
					_aggro_target = pnode
					if pack_ref != null:
						pack_ref.alert_pack(pnode, self)

	if is_instance_valid(_aggro_target):
		var home_anchor: Vector3 = pack_ref.home_center if pack_ref != null else _spawn_pos
		var dist_home: float = global_position.distance_to(home_anchor)
		var leash_r: float = (monster_data.leash_radius if monster_data != null else 18.0) + (4.0 if pack_ref != null else 0.0)
		if dist_home > leash_r:
			_aggro_target = null
			current_hp = max_hp_value
			_update_nameplate()
		else:
			var to_p: Vector3 = _aggro_target.global_position - global_position
			to_p.y = 0.0
			var dist: float = to_p.length()
			var move_spd: float = 3.1 * (1.15 if pack_buff_active else (1.06 if is_pack_leader else 1.0))
			var melee_range: float = 2.15 if is_pack_leader else 1.85

			# Pack Leader periodic Warcry Slam AoE (gives tactical dodge gameplay!)
			if is_pack_leader and _warcry_cd <= 0.0 and dist <= 4.5:
				_trigger_leader_warcry_aoe()

			if dist > melee_range:
				var dir: Vector3 = to_p.normalized()
				velocity.x = dir.x * move_spd
				velocity.z = dir.z * move_spd
				_model_root.rotation.y = atan2(dir.x, dir.z)
				_play_anim_matching("Walk")
			else:
				velocity.x = 0.0
				velocity.z = 0.0
				_model_root.rotation.y = atan2(to_p.x, to_p.z)
				if _attack_cd <= 0.0:
					_attack_cd = 1.55 if is_pack_leader else 1.65
					_play_anim_matching("Attack", false)
					if _aggro_target.has_method("take_damage"):
						var p_stats: Dictionary = GameState.get_computed_stats()
						var mit: float = 150.0 / (150.0 + float(p_stats["def"]))
						var dmg: int = maxi(1, int(round(get_effective_atk() * mit)))
						_aggro_target.call("take_damage", dmg)
	else:
		# Coordinated Pack Patrol: Members follow natural formation around living Pack Leader!
		if pack_ref != null and not is_pack_leader and pack_ref.is_leader_alive():
			var desired_pos: Vector3 = pack_ref.get_leader_position() + formation_offset
			var to_slot: Vector3 = desired_pos - global_position
			to_slot.y = 0.0
			var slot_dist: float = to_slot.length()
			if slot_dist > 1.35:
				var fdir: Vector3 = to_slot.normalized()
				var follow_spd: float = 2.45 if slot_dist > 3.5 else 1.65
				velocity.x = fdir.x * follow_spd
				velocity.z = fdir.z * follow_spd
				_model_root.rotation.y = atan2(fdir.x, fdir.z)
				_play_anim_matching("Walk")
			else:
				velocity.x = 0.0
				velocity.z = 0.0
				_play_anim_matching("Idle")
		else:
			_wander_timer -= delta
			if _wander_timer <= 0.0:
				_wander_timer = randf_range(2.2, 4.6)
				var patrol_center: Vector3 = pack_ref.home_center if (pack_ref != null and is_pack_leader) else _spawn_pos
				var patrol_rad: float = 6.5 if is_pack_leader else 4.8
				if global_position.distance_to(patrol_center) > patrol_rad:
					var back: Vector3 = patrol_center - global_position
					back.y = 0.0
					_wander_dir = back.normalized()
				elif randf() < 0.48:
					_wander_dir = Vector3.ZERO
				else:
					var ang: float = randf() * TAU
					_wander_dir = Vector3(cos(ang), 0.0, sin(ang))
			var roam_spd: float = 1.55 if is_pack_leader else 1.4
			velocity.x = _wander_dir.x * roam_spd
			velocity.z = _wander_dir.z * roam_spd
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


func _trigger_leader_warcry_aoe() -> void:
	_warcry_cd = 9.0
	if pack_ref != null and is_instance_valid(_aggro_target):
		pack_ref.alert_pack(_aggro_target, self)
	if get_parent() == null:
		return
	var tele: AoETelegraph = AoETelegraph.new()
	tele.position = Vector3(global_position.x, global_position.y + 0.04, global_position.z)
	get_parent().add_child(tele)
	tele.setup(3.6, 1.45)
	tele.detonated.connect(_on_warcry_detonated)
	AudioManager.play_sfx_id("monster_beast")


func _on_warcry_detonated(world_pos: Vector3, radius: float) -> void:
	if not is_alive:
		return
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var pnode: Node3D = players[0] as Node3D
	if not is_instance_valid(pnode):
		return
	var flat_dist: float = Vector2(pnode.global_position.x - world_pos.x, pnode.global_position.z - world_pos.z).length()
	if flat_dist <= radius and pnode.has_method("take_damage"):
		var p_stats: Dictionary = GameState.get_computed_stats()
		var mit: float = 150.0 / (150.0 + float(p_stats["def"]))
		var dmg: int = maxi(2, int(round(get_effective_atk() * 1.55 * mit)))
		pnode.call("take_damage", dmg)
		EventBus.damage_dealt.emit(pnode.global_position + Vector3(0.0, 1.2, 0.0), dmg, true, false)


func take_damage(amount: int, _is_crit: bool = false) -> void:
	if not is_alive:
		return
	current_hp = maxi(0, current_hp - amount)
	if _aggro_target == null:
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_aggro_target = players[0] as Node3D
	# Alert entire same-species pack when ANY member or the leader takes damage!
	if pack_ref != null and is_instance_valid(_aggro_target):
		pack_ref.alert_pack(_aggro_target, self)
	_update_nameplate()
	if current_hp <= 0:
		_die()


func _die() -> void:
	is_alive = false
	_aggro_target = null
	pack_buff_active = false
	morale_broken_timer = 0.0
	defense_value = base_defense_value
	visible = false
	collision_layer = 0
	_respawn_timer = respawn_duration_value
	if monster_data != null:
		GameState.add_exp(exp_reward_value)
		GameState.player["gold"] = int(GameState.player.get("gold", 0)) + gold_reward_value
		AudioManager.play_sfx_id("monster_slime" if "slime" in monster_data.id else "monster_beast")
		AudioManager.play_sfx_id("coin")
		if is_pack_leader:
			if pack_ref != null:
				pack_ref.notify_leader_died()
			pack_leader_died_at.emit(global_position, monster_data)
		monster_defeated.emit(self, global_position)
		died_at.emit(global_position, monster_data)
		EventBus.monster_killed.emit(monster_data.id, exp_reward_value, gold_reward_value)


func _respawn() -> void:
	global_position = _spawn_pos
	current_hp = max_hp_value
	morale_broken_timer = 0.0
	defense_value = base_defense_value
	is_alive = true
	visible = true
	collision_layer = 4
	if is_pack_leader and pack_ref != null:
		pack_ref.notify_leader_respawned()
	_update_nameplate()
	_play_anim_matching("Idle")
	_play_summon_vfx()
	var is_major_boss: bool = monster_data != null and (monster_data.is_boss or monster_data.is_mini_boss or respawn_duration_value >= 90.0)
	if is_major_boss:
		var shown_name: String = display_name_override if not display_name_override.is_empty() else (monster_data.display_name if monster_data != null else "Boss")
		AudioManager.play_sfx_id("magic")
		EventBus.ui_toast_requested.emit("♛ %s [Lv.%d] telah bangkit kembali di arena!" % [shown_name, effective_level])


func _play_summon_vfx() -> void:
	if _model_root != null and is_inside_tree():
		_model_root.scale = Vector3.ONE * 0.15
		var tw: Tween = create_tween()
		tw.tween_property(_model_root, "scale", Vector3.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if get_parent() == null or not is_inside_tree():
		return
	var ring_mat: StandardMaterial3D = StandardMaterial3D.new()
	var is_royal: bool = is_pack_leader or (monster_data != null and (monster_data.is_boss or monster_data.is_mini_boss))
	ring_mat.albedo_color = Color("#FFE066") if is_royal else Color("#6CE6FF")
	ring_mat.emission_enabled = true
	ring_mat.emission = Color("#FFB82E") if is_royal else Color("#40D4FF")
	ring_mat.emission_energy_multiplier = 2.0
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 0.65
	tor.outer_radius = 0.88
	tor.material = ring_mat
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = tor
	ring.position = Vector3(global_position.x, global_position.y + 0.12, global_position.z)
	get_parent().add_child(ring)
	var rtw: Tween = ring.create_tween()
	rtw.set_parallel(true)
	rtw.tween_property(ring, "scale", Vector3.ONE * (2.2 if is_royal else 1.55), 0.55)
	rtw.tween_property(ring, "position:y", global_position.y + 1.15, 0.55)
	rtw.tween_property(ring_mat, "albedo_color:a", 0.0, 0.55)
	rtw.chain().tween_callback(ring.queue_free)


func _update_nameplate() -> void:
	if _nameplate == null or monster_data == null:
		return
	var shown_name: String = display_name_override if not display_name_override.is_empty() else monster_data.display_name
	var is_boss_entity: bool = monster_data.is_boss or monster_data.is_mini_boss
	if is_boss_entity:
		var btag: String = "BOSS" if monster_data.is_boss else "MINI-BOSS"
		_nameplate.modulate = Color("#FFCA57")
		_nameplate.outline_modulate = Color("#421406")
		_nameplate.text = "♛ [Lv.%d] %s %s\n%d / %d" % [effective_level, btag, shown_name, current_hp, max_hp_value]
	elif is_pack_leader:
		var prefix: String = monster_data.leader_title_prefix if not monster_data.leader_title_prefix.is_empty() else "Raja"
		var leader_label: String = shown_name if (prefix.to_lower() in shown_name.to_lower() or "boss" in shown_name.to_lower() or "raja" in shown_name.to_lower() or "ratu" in shown_name.to_lower()) else ("%s %s" % [prefix, shown_name])
		_nameplate.modulate = Color("#FFE46B")
		_nameplate.outline_modulate = Color("#3A2204")
		_nameplate.text = "★ [Lv.%d] %s\n%d / %d" % [effective_level, leader_label, current_hp, max_hp_value]
	elif morale_broken_timer > 0.0:
		_nameplate.modulate = Color("#B8D4F8")
		_nameplate.outline_modulate = Color("#1A263D")
		_nameplate.text = "[Lv.%d] %s [Goyah!]\n%d / %d" % [effective_level, shown_name, current_hp, max_hp_value]
	elif pack_buff_active:
		_nameplate.modulate = Color("#FFD6A5")
		_nameplate.outline_modulate = Color("#381D0A")
		_nameplate.text = "[Lv.%d] %s [Aura +20%%]\n%d / %d" % [effective_level, shown_name, current_hp, max_hp_value]
	else:
		_nameplate.modulate = Color("#FFE7E7")
		_nameplate.outline_modulate = Color("#2C1212")
		_nameplate.text = "[Lv.%d] %s\n%d / %d" % [effective_level, shown_name, current_hp, max_hp_value]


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
