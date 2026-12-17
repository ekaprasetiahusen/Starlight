extends Node3D
class_name MainController

const PLAYER_SCENE: PackedScene = preload("res://scenes/entities/Player.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/Hud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/PauseModal.tscn")
const FLOATING_DMG_SCENE: PackedScene = preload("res://scenes/vfx/FloatingDamage.tscn")
const LEVELUP_FX_SCENE: PackedScene = preload("res://scenes/vfx/LevelUpFx.tscn")
const LOOT_BEAM_SCENE: PackedScene = preload("res://scenes/vfx/LootBeam.tscn")

const LOOT_VISUAL_TABLE: Array[Dictionary] = [
	{"rarity": "uncommon", "label": "Starlight Stone", "model": "res://assets/models/items/starlight_stone.glb", "item_id": "potion_s", "gold": 15},
	{"rarity": "rare", "label": "Sapphire Gem", "model": "res://assets/models/items/gem_sapphire.glb", "item_id": "food_apple", "gold": 35},
	{"rarity": "epic", "label": "Ruby Gem", "model": "res://assets/models/items/gem_ruby.glb", "item_id": "potion_m", "gold": 75},
	{"rarity": "legendary", "label": "Starlight Egg", "model": "res://assets/models/items/pet_egg.glb", "item_id": "egg_bird", "gold": 150},
]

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
	EventBus.zone_change_requested.connect(_on_zone_change_requested)

	var start_zone: String = GameState.current_zone if not GameState.current_zone.is_empty() else "StarlightForest"
	load_zone(start_zone, "default")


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
			if is_instance_valid(mob) and not mob.died_at.is_connected(_on_monster_died_at):
				mob.died_at.connect(_on_monster_died_at)

	GameState.current_zone = zone_id
	if is_instance_valid(_player) and is_instance_valid(_current_zone_node):
		_player.global_position = _current_zone_node.get_spawn_position(spawn_tag)
		_player.velocity = Vector3.ZERO

	var meta: Dictionary = WorldMapBuilder.get_zone_meta(zone_id)
	if _hud != null:
		_hud.set_zone_info(zone_id, String(meta["name"]), String(meta["lv"]))
	AudioManager.play_zone_bgm(String(meta.get("bgm", zone_id)))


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
			var bonus_gold: int = int(drop["gold"])
			GameState.add_item(item_id, 1)
			GameState.player["gold"] = int(GameState.player.get("gold", 0)) + bonus_gold
			AudioManager.play_sfx_id("loot_legendary" if rarity in ["epic", "legendary"] else "coin")
			EventBus.loot_collected.emit(item_id, 1, bonus_gold)
			EventBus.ui_toast_requested.emit("Loot [%s]: %s (+%d G)!" % [rarity.to_upper(), String(drop["label"]), bonus_gold])
			node.queue_free()
			_active_drops.remove_at(i)
		elif float(drop["ttl"]) <= 0.0:
			node.queue_free()
			_active_drops.remove_at(i)


func _on_monster_died_at(world_pos: Vector3, _mdata: MonsterData) -> void:
	var roll: float = randf()
	var pick_idx: int = 0
	if roll > 0.90:
		pick_idx = 3 # Legendary
	elif roll > 0.72:
		pick_idx = 2 # Epic
	elif roll > 0.42:
		pick_idx = 1 # Rare
	var entry: Dictionary = LOOT_VISUAL_TABLE[pick_idx]

	var drop_root: Node3D = Node3D.new()
	drop_root.position = Vector3(world_pos.x, world_pos.y + 0.12, world_pos.z)
	add_child(drop_root)

	var beam: LootBeam = LOOT_BEAM_SCENE.instantiate() as LootBeam
	drop_root.add_child(beam)
	beam.setup(String(entry["rarity"]))

	var mpath: String = String(entry["model"])
	if ResourceLoader.exists(mpath):
		var packed: Resource = load(mpath)
		if packed is PackedScene:
			var mesh_inst: Node3D = (packed as PackedScene).instantiate() as Node3D
			if mesh_inst != null:
				mesh_inst.position = Vector3(0.0, 0.35, 0.0)
				mesh_inst.scale = Vector3.ONE * 0.65
				drop_root.add_child(mesh_inst)

	_active_drops.append({
		"node": drop_root,
		"rarity": entry["rarity"],
		"label": entry["label"],
		"item_id": entry["item_id"],
		"gold": entry["gold"],
		"ttl": 18.0,
	})


func _on_damage_dealt(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool) -> void:
	var fd: FloatingDamage = FLOATING_DMG_SCENE.instantiate() as FloatingDamage
	add_child(fd)
	fd.setup(world_pos, amount, is_crit, is_heal)
	if not is_heal:
		AudioManager.play_sfx_id("crit" if is_crit else "hit")


func _on_player_leveled_up(_new_level: int) -> void:
	AudioManager.play_sfx_id("levelup")
	if is_instance_valid(_player):
		var fx: LevelUpFx = LEVELUP_FX_SCENE.instantiate() as LevelUpFx
		add_child(fx)
		fx.global_position = _player.global_position
