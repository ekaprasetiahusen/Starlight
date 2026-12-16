extends Node
class_name SkillExecutor

const SLASH_VFX: PackedScene = preload("res://scenes/vfx/SlashArc.tscn")
const PROJ_VFX: PackedScene = preload("res://scenes/vfx/Projectile.tscn")
const AOE_VFX: PackedScene = preload("res://scenes/vfx/AoERing.tscn")

var cooldowns: Dictionary = {} # skill_id -> remaining seconds
var potion_cooldown: float = 0.0
var active_buffs: Dictionary = {} # buff_key -> {"value": float, "remaining": float}


func _process(delta: float) -> void:
	for sid: String in cooldowns.keys():
		var rem: float = float(cooldowns[sid]) - delta
		if rem <= 0.0:
			cooldowns.erase(sid)
		else:
			cooldowns[sid] = rem

	if potion_cooldown > 0.0:
		potion_cooldown = maxf(0.0, potion_cooldown - delta)

	for bk: String in active_buffs.keys():
		var b: Dictionary = active_buffs[bk]
		b["remaining"] = float(b["remaining"]) - delta
		if float(b["remaining"]) <= 0.0:
			active_buffs.erase(bk)


func get_cooldown_remaining(skill_id: String) -> float:
	return float(cooldowns.get(skill_id, 0.0))


func is_skill_ready(skill_id: String) -> bool:
	return get_cooldown_remaining(skill_id) <= 0.0


func execute_slot(slot_idx: int, caster: Node3D, target: Node3D, all_monsters: Array[Node3D]) -> bool:
	var hotbar: Array = GameState.player.get("hotbar", [])
	if slot_idx < 0 or slot_idx >= hotbar.size():
		return false
	var sid: String = String(hotbar[slot_idx])
	if sid.is_empty():
		return false
	return execute_skill(sid, caster, target, all_monsters)


func execute_skill(skill_id: String, caster: Node3D, target: Node3D, all_monsters: Array[Node3D]) -> bool:
	var sd: SkillData = DataRegistry.get_skill(skill_id)
	if sd == null or not is_skill_ready(skill_id):
		return false

	var stats: Dictionary = GameState.get_computed_stats()
	var passives: Dictionary = stats.get("passives", {})
	var mp_red: float = clampf(float(passives.get("mp_cost_reduction_pct", 0.0)), 0.0, 0.5)
	var cd_red: float = clampf(float(passives.get("cooldown_reduction_pct", 0.0)), 0.0, 0.5)

	var req_mp: int = maxi(0, int(round(float(sd.mp_cost) * (1.0 - mp_red))))
	var cur_mp: int = int(GameState.player.get("mp", 0))
	if cur_mp < req_mp:
		EventBus.ui_toast_requested.emit("MP tidak cukup untuk %s!" % sd.display_name)
		return false

	# Deduct MP and start cooldown
	GameState.player["mp"] = cur_mp - req_mp
	cooldowns[skill_id] = maxf(0.5, sd.cooldown * (1.0 - cd_red))
	EventBus.player_hp_mp_changed.emit(int(GameState.player["hp"]), int(stats["max_hp"]), int(GameState.player["mp"]), int(stats["max_mp"]))

	var skill_lv: int = int(GameState.player.get("skill_levels", {}).get(skill_id, 1))
	var eff_mult: float = sd.get_effective_multiplier(skill_lv)
	var world_parent: Node = caster.get_parent()

	# Self buffs / shields / heals
	if sd.skill_type in ["self_buff", "self_shield", "party_buff", "heal"]:
		if sd.skill_type == "heal":
			var heal_amt: int = DamageSystem.compute_heal(float(stats["matk"]), eff_mult, float(passives.get("heal_power_pct", 0.0)))
			_heal_player(heal_amt, stats, caster.global_position)
		else:
			var dur: float = float(sd.effects.get("duration", 8.0))
			active_buffs[skill_id] = {"effects": sd.effects, "remaining": dur}
			EventBus.ui_toast_requested.emit("%s aktif (%.0fs)!" % [sd.display_name, dur])
		_spawn_aoe_vfx(world_parent, caster.global_position, 2.2, Color("#4EC96B") if sd.skill_type == "heal" else Color("#FFD859"))
		AudioManager.play_sfx_id("magic")
		return true

	# Offensive skills: AoE vs Ranged Projectile vs Melee
	if sd.aoe_radius > 0.0 and sd.skill_type in ["melee_aoe", "magic_aoe", "ranged_aoe", "ground_aoe"]:
		var center: Vector3 = caster.global_position
		if sd.range_m > 0.0 and is_instance_valid(target):
			center = target.global_position
		var aoe_bonus: float = 1.0 + float(passives.get("aoe_radius_pct", 0.0))
		var eff_radius: float = sd.aoe_radius * aoe_bonus
		_spawn_aoe_vfx(world_parent, center, eff_radius, Color("#5AB2E8") if sd.is_magic else Color("#FFD859"))
		AudioManager.play_sfx_id("magic" if sd.is_magic else "slash")

		for mob: Node3D in all_monsters:
			if is_instance_valid(mob) and mob.has_method("take_damage") and mob.global_position.distance_to(center) <= eff_radius + 0.8:
				_apply_hit_to_monster(mob, stats, eff_mult, sd.is_magic, sd.effects)

		if sd.effects.has("heal_max_hp_pct"):
			var h: int = int(round(float(stats["max_hp"]) * float(sd.effects["heal_max_hp_pct"])))
			_heal_player(h, stats, caster.global_position)
		return true

	# Ranged projectile / line skills
	if sd.skill_type in ["ranged_single", "magic_ranged", "ranged_line", "backstep_shot", "magic_chain", "debuff"]:
		var fwd: Vector3 = -caster.global_transform.basis.z
		if is_instance_valid(target):
			fwd = (target.global_position - caster.global_position).normalized()
		var proj: Projectile = PROJ_VFX.instantiate() as Projectile
		world_parent.add_child(proj)
		var col: Color = Color("#5AB2E8") if sd.is_magic else Color("#FFD859")
		var on_hit: Callable = func(hit_mob: Node3D) -> void:
			if is_instance_valid(hit_mob) and hit_mob.has_method("take_damage"):
				_apply_hit_to_monster(hit_mob, stats, eff_mult, sd.is_magic, sd.effects)
		proj.launch(caster.global_position + Vector3(0.0, 1.0, 0.0), target, fwd, col, on_hit)
		AudioManager.play_sfx_id("magic" if sd.is_magic else "arrow")
		return true

	# Melee / Dash / Blink burst skills
	var slash: SlashArc = SLASH_VFX.instantiate() as SlashArc
	world_parent.add_child(slash)
	slash.global_position = caster.global_position + Vector3(0.0, 0.9, 0.0)
	slash.setup(Color("#FFD859") if not sd.is_ultimate else Color("#FF7B54"), 1.35 if sd.is_ultimate else 1.0)
	AudioManager.play_sfx_id("slash")

	if is_instance_valid(target) and target.has_method("take_damage"):
		var reach: float = maxf(3.2, sd.range_m + 1.2)
		if caster.global_position.distance_to(target.global_position) <= reach:
			_apply_hit_to_monster(target, stats, eff_mult, sd.is_magic, sd.effects)
	return true


func _apply_hit_to_monster(mob: Node3D, stats: Dictionary, mult: float, is_magic: bool, fx: Dictionary) -> void:
	var mob_def: float = float(mob.get("defense_value")) if mob.get("defense_value") != null else 5.0
	var extra_crit: float = float(fx.get("extra_crit_rate", 0.0))
	var res: Dictionary = DamageSystem.compute_damage(stats, mob_def, mult, is_magic, extra_crit)
	var dmg: int = int(res["damage"])
	var is_crit: bool = bool(res["is_crit"])
	mob.call("take_damage", dmg, is_crit)
	EventBus.damage_dealt.emit(mob.global_position, dmg, is_crit, false)


func _heal_player(amount: int, stats: Dictionary, pos: Vector3) -> void:
	var max_hp: int = int(stats["max_hp"])
	GameState.player["hp"] = mini(max_hp, int(GameState.player["hp"]) + amount)
	EventBus.player_hp_mp_changed.emit(int(GameState.player["hp"]), max_hp, int(GameState.player["mp"]), int(stats["max_mp"]))
	EventBus.damage_dealt.emit(pos, amount, false, true)


func _spawn_aoe_vfx(parent: Node, pos: Vector3, radius: float, col: Color) -> void:
	var ring: AoERing = AOE_VFX.instantiate() as AoERing
	parent.add_child(ring)
	ring.global_position = Vector3(pos.x, pos.y + 0.08, pos.z)
	ring.setup(radius, col)


func use_best_potion(caster_pos: Vector3) -> bool:
	if potion_cooldown > 0.0:
		return false
	for pid: String in ["potion_s", "potion_m", "potion_l"]:
		if GameState.get_item_qty(pid) > 0:
			var it: ItemData = DataRegistry.get_item(pid)
			if it != null and GameState.remove_item(pid, 1):
				var stats: Dictionary = GameState.get_computed_stats()
				var heal: int = int(it.effects.get("heal_hp", 120))
				potion_cooldown = float(it.effects.get("cooldown", 5.0))
				_heal_player(heal, stats, caster_pos)
				AudioManager.play_sfx_id("potion")
				EventBus.ui_toast_requested.emit("Memakai %s (+%d HP)" % [it.display_name, heal])
				return true
	EventBus.ui_toast_requested.emit("HP Potion habis!")
	return false
