extends Node3D
class_name MonsterPack

## Coordinates a grouped monster hunting spot led by 1 Pack King (or Zone Boss) and 2-5 members.
## Features:
## - Subtle visual territory ring marking the hunting spot
## - Formation patrol around the Pack Leader / Boss
## - Shared pack aggro call when the leader or any member is attacked
## - Leader Rally Aura (+20% ATK, +15% Move Speed) while leader is alive nearby
## - Morale Break debuff (-20% ATK, -15% DEF for 8s) on remaining members when leader falls

const PACK_ALERT_RADIUS: float = 17.5
const LEADER_AURA_RADIUS: float = 15.0
const MORALE_BREAK_DURATION: float = 8.0

var pack_id: String = ""
var species_id: String = ""
var pack_name: String = ""
var spot_name: String = ""
var is_boss_squad: bool = false
var home_center: Vector3 = Vector3.ZERO

var leader: TrainingMonster = null
var members: Array[TrainingMonster] = []

var _sync_timer: float = 0.0
var _territory_ring: MeshInstance3D = null


func setup(p_id: String, p_species: String, p_name: String, center: Vector3, p_spot_name: String = "", p_boss_squad: bool = false) -> void:
	pack_id = p_id
	species_id = p_species
	pack_name = p_name
	spot_name = p_spot_name if not p_spot_name.is_empty() else ("Spot %s" % p_name)
	is_boss_squad = p_boss_squad
	home_center = center
	name = "Pack_%s" % p_id


func _ready() -> void:
	_build_territory_marker()


func _build_territory_marker() -> void:
	if _territory_ring != null:
		return
	var ring_r: float = 8.6 if is_boss_squad else 5.8
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	if is_boss_squad:
		mat.albedo_color = Color(1.0, 0.42, 0.25, 0.24)
		mat.emission = Color("#FF6A3D")
	else:
		mat.albedo_color = Color(1.0, 0.85, 0.42, 0.18)
		mat.emission = Color("#FFD666")
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 0.75
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = ring_r - 0.10
	tor.outer_radius = ring_r + 0.10
	tor.rings = 32
	tor.ring_segments = 8
	tor.material = mat

	_territory_ring = MeshInstance3D.new()
	_territory_ring.name = "SpotTerritoryRing"
	_territory_ring.mesh = tor
	_territory_ring.position = Vector3(home_center.x, home_center.y + 0.06, home_center.z)
	add_child(_territory_ring)


func register_monster(mob: TrainingMonster, as_leader: bool, form_offset: Vector3 = Vector3.ZERO) -> void:
	if mob == null:
		return
	mob.bind_to_pack(self, as_leader, form_offset)
	if as_leader:
		leader = mob
	if not members.has(mob):
		members.append(mob)


func is_leader_alive() -> bool:
	return is_instance_valid(leader) and leader.is_alive


func get_alive_members() -> Array[TrainingMonster]:
	var alive: Array[TrainingMonster] = []
	for m: TrainingMonster in members:
		if is_instance_valid(m) and m.is_alive:
			alive.append(m)
	return alive


func get_leader_position() -> Vector3:
	if is_leader_alive():
		return leader.global_position
	return home_center


func alert_pack(target: Node3D, caller: TrainingMonster) -> void:
	if not is_instance_valid(target):
		return
	var origin: Vector3 = caller.global_position if is_instance_valid(caller) else home_center
	for m: TrainingMonster in members:
		if not is_instance_valid(m) or not m.is_alive or m == caller:
			continue
		if m.global_position.distance_to(origin) <= PACK_ALERT_RADIUS:
			m.receive_pack_aggro(target)


func notify_leader_died() -> void:
	var affected: int = 0
	for m: TrainingMonster in members:
		if not is_instance_valid(m) or not m.is_alive or m == leader:
			continue
		m.apply_morale_break(MORALE_BREAK_DURATION)
		affected += 1
	var title: String = pack_name if not pack_name.is_empty() else species_id
	if is_boss_squad:
		EventBus.ui_toast_requested.emit("♛ Raja Arena %s tumbang! Pengawal elit melemah & harta jatuh!" % title)
	elif affected > 0:
		EventBus.ui_toast_requested.emit("★ Raja %s dikalahkan! %d anggota kelompok goyah & melemah!" % [title, affected])
	else:
		EventBus.ui_toast_requested.emit("★ Raja %s dikalahkan! Bonus EXP & Loot diperoleh!" % title)


func notify_leader_respawned() -> void:
	_refresh_member_aura_states()


func _process(delta: float) -> void:
	_sync_timer -= delta
	if _sync_timer <= 0.0:
		_sync_timer = 0.35
		_refresh_member_aura_states()


func _refresh_member_aura_states() -> void:
	var leader_up: bool = is_leader_alive()
	var leader_pos: Vector3 = leader.global_position if leader_up else home_center
	for m: TrainingMonster in members:
		if not is_instance_valid(m) or not m.is_alive:
			continue
		if m == leader:
			m.set_leader_aura_buff(false)
			continue
		var in_aura: bool = leader_up and m.global_position.distance_to(leader_pos) <= LEADER_AURA_RADIUS
		m.set_leader_aura_buff(in_aura)
