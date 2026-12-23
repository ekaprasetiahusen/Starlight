extends Node3D
class_name MainController

const PLAYER_SCENE: PackedScene = preload("res://scenes/entities/Player.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/Hud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/PauseModal.tscn")
const FLOATING_DMG_SCENE: PackedScene = preload("res://scenes/vfx/FloatingDamage.tscn")
const LEVELUP_FX_SCENE: PackedScene = preload("res://scenes/vfx/LevelUpFx.tscn")
const LOOT_BEAM_SCENE: PackedScene = preload("res://scenes/vfx/LootBeam.tscn")
const PROLOGUE_SCRIPT: String = "res://scripts/ui/PrologueOverlay.gd"

const ITEM_RARITY_MAP: Dictionary = {
	"food_apple": "common",
	"food_carrot": "common",
	"food_berries": "common",
	"potion_s": "common",
	"potion_m": "uncommon",
	"food_pumpkin": "uncommon",
	"monster_essence": "uncommon",
	"potion_l": "rare",
	"starlight_stone": "rare",
	"dungeon_key": "rare",
	"gem_topaz": "rare",
	"gem_emerald": "rare",
	"starlight_core": "epic",
	"protection_scroll": "epic",
	"gem_ruby": "epic",
	"gem_sapphire": "epic",
	"egg_bird": "epic",
	"egg_bat": "epic",
	"gem_diamond": "legendary",
	"egg_pegasus": "legendary",
	"egg_dragon": "legendary",
	"starlight_crown": "legendary",
}

var _player: PlayerController
var _hud: HudController
var _current_zone_node: WorldZoneScene
var _active_drops: Array[Dictionary] = []
var _nearest_interactable: Node3D = null


func _ready() -> void:
	# Spawn Player once (persists cleanly across all 12 world maps!)
	_player = PLAYER_SCENE.instantiate() as PlayerController
	add_child(_player)

	# Persistent UI CanvasLayer
	var ui_layer: CanvasLayer = CanvasLayer.new()
	ui_layer.name = "UiLayer"
	add_child(ui_layer)

	_hud = HUD_SCENE.instantiate() as HudController
	ui_layer.add_child(_hud)
	_hud.bind_player(_player)

	var pause_modal: PauseModalController = PAUSE_SCENE.instantiate() as PauseModalController
	ui_layer.add_child(pause_modal)

	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.player_leveled_up.connect(_on_player_leveled_up)
	EventBus.player_job_changed.connect(_on_player_job_changed)
	EventBus.zone_change_requested.connect(_on_zone_change_requested)

	var start_zone: String = GameState.current_zone if not GameState.current_zone.is_empty() else "StarlightForest"
	QuestManager.on_game_loaded()
	load_zone(start_zone, "default")

	# Game baru: Prolog 4 slide (bisa dilewati) lalu otomatis menerima mq_01_arrival_forest.
	if not bool(GameState.quest_meta.get("prologue_seen", true)):
		var prologue: Control = (load(PROLOGUE_SCRIPT) as GDScript).new() as Control
		prologue.name = "PrologueOverlay"
		ui_layer.add_child(prologue)


func load_zone(zone_id: String, spawn_tag: String = "default") -> void:
	# Clear active floor loot drops from previous zone
	for drop: Dictionary in _active_drops:
		var dn: Node3D = drop.get("node") as Node3D
		if is_instance_valid(dn):
			dn.queue_free()
	_active_drops.clear()
	_nearest_interactable = null
	if _hud != null:
		_hud.set_interact_prompt("")

	# Remove previous map scene cleanly
	if is_instance_valid(_current_zone_node):
		remove_child(_current_zone_node)
		_current_zone_node.queue_free()
		_current_zone_node = null

	var map_path: String = "res://scenes/maps/%s.tscn" % zone_id
	if not ResourceLoader.exists(map_path):
		zone_id = "StarlightForest"
		map_path = "res://scenes/maps/StarlightForest.tscn"

	var packed: Resource = load(map_path)
	if packed is PackedScene:
		_current_zone_node = (packed as PackedScene).instantiate() as WorldZoneScene
		add_child(_current_zone_node)
		move_child(_current_zone_node, 0)
		for mob: TrainingMonster in _current_zone_node.spawned_monsters:
			if is_instance_valid(mob) and not mob.monster_defeated.is_connected(_on_monster_defeated):
				mob.monster_defeated.connect(_on_monster_defeated)

	GameState.current_zone = zone_id
	if is_instance_valid(_player) and is_instance_valid(_current_zone_node):
		_player.global_position = _current_zone_node.get_spawn_position(spawn_tag)
		_player.velocity = Vector3.ZERO

	var meta: Dictionary = WorldMapBuilder.get_zone_meta(zone_id)
	if _hud != null:
		_hud.set_zone_info(zone_id, String(meta["name"]), String(meta["lv"]))
	AudioManager.play_zone_bgm(String(meta.get("bgm", zone_id)))
	EventBus.zone_loaded.emit(zone_id)


func _on_zone_change_requested(target_zone: String, spawn_tag: String) -> void:
	load_zone(target_zone, spawn_tag)


func _process(delta: float) -> void:
	_update_active_drops(delta)
	_update_interactable_prompt()


func _update_interactable_prompt() -> void:
	if not is_instance_valid(_player):
		return
	var best: Node3D = null
	var best_dist: float = 9999.0
	for n: Node in get_tree().get_nodes_in_group("interactables"):
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		if n.has_method("can_interact") and not bool(n.call("can_interact")):
			continue
		var rad: float = float(n.get("interact_radius")) if n.get("interact_radius") != null else 3.2
		var d: float = _player.global_position.distance_to((n as Node3D).global_position)
		if d <= rad and d < best_dist:
			best_dist = d
			best = n as Node3D

	_nearest_interactable = best
	if _hud != null:
		if best != null and best.has_method("get_interact_prompt"):
			_hud.set_interact_prompt(String(best.call("get_interact_prompt")))
		else:
			_hud.set_interact_prompt("")

	if best != null and Input.is_action_just_pressed("interact"):
		if best.has_method("interact"):
			best.call("interact", _player)


func _update_active_drops(delta: float) -> void:
	if _active_drops.is_empty():
		return
	for i: int in range(_active_drops.size() - 1, -1, -1):
		var drop: Dictionary = _active_drops[i]
		var node: Node3D = drop["node"] as Node3D
		if not is_instance_valid(node):
			_active_drops.remove_at(i)
			continue
		node.rotate_y(delta * 2.2)
		drop["ttl"] = float(drop["ttl"]) - delta
		var collected: bool = is_instance_valid(_player) and _player.global_position.distance_to(node.global_position) <= 2.5
		if collected:
			var rarity: String = String(drop["rarity"])
			var item_id: String = String(drop["item_id"])
			var qty: int = maxi(1, int(drop.get("qty", 1)))
			var bonus_gold: int = int(drop["gold"])
			if bool(drop.get("is_equipment", false)):
				var eq_enh: int = int(drop.get("enhance", 0))
				GameState.add_equipment_to_bag(item_id, eq_enh)
				if bonus_gold > 0:
					GameState.player["gold"] = int(GameState.player.get("gold", 0)) + bonus_gold
				AudioManager.play_sfx_id("loot_legendary" if rarity in ["epic", "legendary"] else "coin")
				EventBus.loot_collected.emit(item_id, 1, bonus_gold)
				# HUD shows an icon loot card + icon line in the combat log via EventBus.loot_collected
			else:
				GameState.add_item(item_id, qty)
				if bonus_gold > 0:
					GameState.player["gold"] = int(GameState.player.get("gold", 0)) + bonus_gold
				AudioManager.play_sfx_id("loot_legendary" if rarity in ["epic", "legendary"] else "coin")
				EventBus.loot_collected.emit(item_id, qty, bonus_gold)
				# HUD shows an icon loot card + icon line in the combat log via EventBus.loot_collected
			node.queue_free()
			_active_drops.remove_at(i)
		elif float(drop["ttl"]) <= 0.0:
			node.queue_free()
			_active_drops.remove_at(i)


static func get_item_rarity(item_id: String) -> String:
	return String(ITEM_RARITY_MAP.get(item_id, "common"))


static func roll_monster_drops(mdata: MonsterData, is_pack_leader: bool, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if mdata == null or mdata.drops.is_empty():
		return results
	var main_loop: MainLoop = Engine.get_main_loop()
	var reg: Node = (main_loop as SceneTree).root.get_node_or_null("DataRegistry") if main_loop is SceneTree else null
	var gs: Node = (main_loop as SceneTree).root.get_node_or_null("GameState") if main_loop is SceneTree else null
	if reg == null:
		return results

	var r: RandomNumberGenerator = rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var is_boss_tier: bool = mdata.is_boss or mdata.is_mini_boss
	var chance_mult: float = 1.35 if (is_pack_leader and not is_boss_tier) else 1.0
	var rolled_ids: Dictionary = {}

	# 1. Honest per-entry roll strictly from MonsterData.drops
	for entry: Dictionary in mdata.drops:
		var item_id: String = String(entry.get("item_id", ""))
		if item_id.is_empty():
			continue
		var item: ItemData = reg.call("get_item", item_id) as ItemData
		if item == null:
			continue
		var eff_chance: float = clampf(float(entry.get("chance", 0.0)) * chance_mult, 0.0, 1.0)
		if r.randf() <= eff_chance:
			var min_q: int = maxi(1, int(entry.get("min_qty", 1)))
			var max_q: int = maxi(min_q, int(entry.get("max_qty", min_q)))
			var qty: int = r.randi_range(min_q, max_q)
			results.append({
				"item_id": item_id,
				"qty": qty,
				"rarity": get_item_rarity(item_id),
				"label": item.display_name,
				"model": item.model_path,
				"gold": 0,
			})
			rolled_ids[item_id] = true

	# 2. Pack King (non-boss leader): guaranteed >= 1 drop + 1 bonus roll strictly from this species' drops
	if is_pack_leader and not is_boss_tier:
		var non_egg_pool: Array[Dictionary] = []
		for entry: Dictionary in mdata.drops:
			var iid: String = String(entry.get("item_id", ""))
			if not iid.begins_with("egg_") and reg.call("get_item", iid) != null:
				non_egg_pool.append(entry)
		if non_egg_pool.is_empty():
			non_egg_pool = mdata.drops.duplicate()
		if results.is_empty() and not non_egg_pool.is_empty():
			var pick: Dictionary = non_egg_pool[r.randi_range(0, non_egg_pool.size() - 1)]
			var iid: String = String(pick["item_id"])
			var item: ItemData = reg.call("get_item", iid) as ItemData
			if item != null:
				results.append({
					"item_id": iid,
					"qty": maxi(1, int(pick.get("min_qty", 1))),
					"rarity": get_item_rarity(iid),
					"label": "Raja Drop: %s" % item.display_name,
					"model": item.model_path,
					"gold": maxi(10, int(round(float(mdata.gold_reward) * 0.6))),
				})
		elif not non_egg_pool.is_empty():
			var bonus_pick: Dictionary = non_egg_pool[r.randi_range(0, non_egg_pool.size() - 1)]
			var biid: String = String(bonus_pick["item_id"])
			if r.randf() <= clampf(float(bonus_pick.get("chance", 0.25)) * 1.35, 0.25, 0.85):
				var bitem: ItemData = reg.call("get_item", biid) as ItemData
				if bitem != null:
					results.append({
						"item_id": biid,
						"qty": maxi(1, int(bonus_pick.get("min_qty", 1))),
						"rarity": get_item_rarity(biid),
						"label": "Raja Drop: %s" % bitem.display_name,
						"model": bitem.model_path,
						"gold": maxi(10, int(round(float(mdata.gold_reward) * 0.5))),
					})

	# 3. Zone / Dungeon / Raid Boss & Mini-Boss: guarantee meaningful multi-loot strictly from mdata.drops
	if is_boss_tier:
		var min_beams: int = 3 if mdata.is_boss else 2
		min_beams = mini(min_beams, mdata.drops.size())
		if results.size() < min_beams:
			var sorted_drops: Array[Dictionary] = mdata.drops.duplicate()
			sorted_drops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("chance", 0.0)) > float(b.get("chance", 0.0)))
			for entry: Dictionary in sorted_drops:
				if results.size() >= min_beams:
					break
				var iid: String = String(entry.get("item_id", ""))
				if rolled_ids.has(iid):
					continue
				var item: ItemData = reg.call("get_item", iid) as ItemData
				if item == null:
					continue
				results.append({
					"item_id": iid,
					"qty": maxi(1, int(entry.get("min_qty", 1))),
					"rarity": get_item_rarity(iid),
					"label": "Boss Drop: %s" % item.display_name,
					"model": item.model_path,
					"gold": 0,
				})
				rolled_ids[iid] = true

	# 4. Level-appropriate Equipment Drop (35% regular mob, 100% guaranteed for Pack Leader & Boss!)
	if reg.has_method("get_equipment_for_level_range"):
		var eq_chance: float = 1.0 if (is_boss_tier or is_pack_leader) else 0.35
		if r.randf() <= eq_chance:
			var min_lv: int = maxi(1, mdata.level - 5)
			var max_lv: int = mini(100, mdata.level + 5)
			var base_job: String = String(gs.call("get_base_job_id")) if (gs != null and gs.has_method("get_base_job_id")) else ""
			var pool: Array = reg.call("get_equipment_for_level_range", min_lv, max_lv, base_job) as Array
			if pool.is_empty():
				pool = reg.call("get_equipment_for_level_range", min_lv, max_lv, "") as Array
			if not pool.is_empty():
				var eq_pick: EquipmentData = pool[r.randi_range(0, pool.size() - 1)] as EquipmentData
				if eq_pick != null:
					var eq_enh: int = r.randi_range(1, 3) if is_boss_tier else (r.randi_range(0, 2) if is_pack_leader else 0)
					var drop_mesh: String = eq_pick.mesh_path if not eq_pick.mesh_path.is_empty() else "res://assets/models/items/starlight_core.glb"
					results.append({
						"item_id": eq_pick.id,
						"is_equipment": true,
						"enhance": eq_enh,
						"qty": 1,
						"rarity": eq_pick.rarity,
						"label": eq_pick.display_name,
						"model": drop_mesh,
						"gold": 0,
					})

	return results


func _on_monster_defeated(mob: TrainingMonster, world_pos: Vector3) -> void:
	if mob == null or mob.monster_data == null:
		return
	var mdata: MonsterData = mob.monster_data
	var is_boss_tier: bool = mdata.is_boss or mdata.is_mini_boss

	# Roll Starlight Coins reward for bosses/endgame elites
	if mdata.starlight_coins_reward > 0 and randf() <= mdata.starlight_coins_chance:
		GameState.player["starlight_coins"] = int(GameState.player.get("starlight_coins", 0)) + mdata.starlight_coins_reward
		EventBus.ui_toast_requested.emit("✦ +%d Starlight Coins diperoleh dari %s!" % [mdata.starlight_coins_reward, mdata.display_name])

	var drops: Array[Dictionary] = roll_monster_drops(mdata, mob.is_pack_leader)
	if drops.is_empty():
		return

	var count: int = drops.size()
	var ttl_val: float = 45.0 if is_boss_tier else (32.0 if mob.is_pack_leader else 22.0)
	for di: int in range(count):
		var entry: Dictionary = drops[di]
		var spread_r: float = 0.0 if count == 1 else (1.15 if is_boss_tier else 0.85)
		var ang: float = (TAU * float(di) / float(maxi(1, count))) + 0.35
		var drop_pos: Vector3 = Vector3(world_pos.x + cos(ang) * spread_r, world_pos.y + 0.12, world_pos.z + sin(ang) * spread_r)

		var drop_root: Node3D = Node3D.new()
		drop_root.position = drop_pos
		add_child(drop_root)

		var beam: LootBeam = LOOT_BEAM_SCENE.instantiate() as LootBeam
		drop_root.add_child(beam)
		beam.setup(String(entry["rarity"]))

		var mpath: String = String(entry["model"])
		if not mpath.is_empty() and ResourceLoader.exists(mpath):
			var packed: Resource = load(mpath)
			if packed is PackedScene:
				var mesh_inst: Node3D = (packed as PackedScene).instantiate() as Node3D
				if mesh_inst != null:
					mesh_inst.position = Vector3(0.0, 0.35, 0.0)
					mesh_inst.scale = Vector3.ONE * (0.85 if (is_boss_tier or mob.is_pack_leader) else 0.65)
					drop_root.add_child(mesh_inst)

		_active_drops.append({
			"node": drop_root,
			"rarity": String(entry["rarity"]),
			"label": String(entry["label"]),
			"item_id": String(entry["item_id"]),
			"is_equipment": bool(entry.get("is_equipment", false)),
			"enhance": int(entry.get("enhance", 0)),
			"qty": int(entry.get("qty", 1)),
			"gold": int(entry.get("gold", 0)),
			"ttl": ttl_val,
		})


func _on_damage_dealt(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool) -> void:
	var fd: FloatingDamage = FLOATING_DMG_SCENE.instantiate() as FloatingDamage
	add_child(fd)
	fd.setup(world_pos, amount, is_crit, is_heal)
	if not is_heal:
		AudioManager.play_sfx_id("crit" if is_crit else "hit")


func _on_player_job_changed(_new_job_id: String) -> void:
	# Naik Job (Job Master): efek cahaya LevelUpFx + SFX, sama seperti naik level.
	_on_player_leveled_up(int(GameState.player.get("level", 1)))


func _on_player_leveled_up(_new_level: int) -> void:
	AudioManager.play_sfx_id("levelup")
	if is_instance_valid(_player):
		var fx: LevelUpFx = LEVELUP_FX_SCENE.instantiate() as LevelUpFx
		add_child(fx)
		fx.global_position = _player.global_position
