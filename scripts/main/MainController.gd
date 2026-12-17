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
var _active_drops: Array[Dictionary] = []


func _ready() -> void:
	_build_starlight_forest_arena()

	# Spawn Player
	_player = PLAYER_SCENE.instantiate() as PlayerController
	_player.position = Vector3(0.0, 0.2, 0.0)
	add_child(_player)

	# Spawn 5 varied live monsters in StarlightForest clearing (using new ready monster models & variants!)
	var spawns: Array[Dictionary] = [
		{"id": "slime_blue", "pos": Vector3(6.0, 0.2, -5.0), "model": "res://assets/models/monsters/slime.glb", "name": "Blue Slime"},
		{"id": "slime_blue", "pos": Vector3(-6.5, 0.2, -6.5), "model": "res://assets/models/monsters/slime_crimson.glb", "name": "Crimson Slime"},
		{"id": "frog_forest", "pos": Vector3(8.5, 0.2, 4.0), "model": "res://assets/models/monsters/frog.glb", "name": "Forest Frog"},
		{"id": "frog_forest", "pos": Vector3(-8.0, 0.2, 5.5), "model": "res://assets/models/monsters/puglin.glb", "name": "Wild Puglin"},
		{"id": "frog_forest", "pos": Vector3(1.5, 0.2, -10.5), "model": "res://assets/models/monsters/imp.glb", "name": "Forest Imp"},
	]
	for sp: Dictionary in spawns:
		var md: MonsterData = DataRegistry.get_monster(String(sp["id"]))
		if md != null:
			var mob: TrainingMonster = TrainingMonster.new()
			mob.setup(md, sp["pos"] as Vector3, String(sp["model"]), String(sp["name"]))
			mob.died_at.connect(_on_monster_died_at)
			add_child(mob)

	# Persistent UI CanvasLayer
	var ui_layer: CanvasLayer = CanvasLayer.new()
	ui_layer.name = "UiLayer"
	add_child(ui_layer)

	var hud: HudController = HUD_SCENE.instantiate() as HudController
	ui_layer.add_child(hud)
	hud.bind_player(_player)

	var pause_modal: PauseModalController = PAUSE_SCENE.instantiate() as PauseModalController
	ui_layer.add_child(pause_modal)

	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.player_leveled_up.connect(_on_player_leveled_up)
	AudioManager.play_zone_bgm("StarlightForest")


func _process(delta: float) -> void:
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
	drop_root.position = Vector3(world_pos.x, 0.15, world_pos.z)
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


func _build_starlight_forest_arena() -> void:
	# Bright pastel StarlightForest sky & lighting
	var env: WorldEnvironment = WorldEnvironment.new()
	var e: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var smat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	smat.sky_top_color = Color("#3E9AE3")
	smat.sky_horizon_color = Color("#C2EAFF")
	smat.ground_bottom_color = Color("#589E5E")
	smat.ground_horizon_color = Color("#9FD89E")
	sky.sky_material = smat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.72
	env.environment = e
	add_child(env)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 34.0, 0.0)
	sun.light_energy = 1.35
	sun.light_color = Color("#FFF4DE")
	sun.shadow_enabled = true
	add_child(sun)

	# Ground collider + visual meadow
	var ground_body: StaticBody3D = StaticBody3D.new()
	ground_body.name = "Ground"
	ground_body.collision_layer = 1 # World
	add_child(ground_body)

	var gcol: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(80.0, 1.0, 80.0)
	gcol.shape = box
	gcol.position = Vector3(0.0, -0.5, 0.0)
	ground_body.add_child(gcol)

	var gmesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(80.0, 80.0)
	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	gmat.albedo_color = Color("#6EC46E")
	gmat.roughness = 0.88
	plane.material = gmat
	gmesh.mesh = plane
	ground_body.add_child(gmesh)

	# Decorate StarlightForest clearing + mini outpost camp + crops patch with ready 3D assets!
	var prop_defs: Array[Dictionary] = [
		# Nature Perimeter
		{"p": "res://assets/models/env_nature/commontree_1.glb", "pos": Vector3(-14.0, 0.0, -12.0), "rot": 0.0, "s": 1.3},
		{"p": "res://assets/models/env_nature/commontree_2.glb", "pos": Vector3(13.0, 0.0, -14.0), "rot": 40.0, "s": 1.35},
		{"p": "res://assets/models/env_nature/birchtree_1.glb", "pos": Vector3(-15.0, 0.0, 8.0), "rot": 15.0, "s": 1.25},
		{"p": "res://assets/models/env_nature/birchtree_2.glb", "pos": Vector3(14.5, 0.0, 10.0), "rot": -25.0, "s": 1.3},
		{"p": "res://assets/models/env_nature/pinetree_1.glb", "pos": Vector3(0.0, 0.0, -18.0), "rot": 0.0, "s": 1.4},
		{"p": "res://assets/models/env_nature/rock_1.glb", "pos": Vector3(-9.0, 0.0, -2.0), "rot": 20.0, "s": 1.1},
		{"p": "res://assets/models/env_nature/flowers.glb", "pos": Vector3(3.2, 0.0, 2.5), "rot": 0.0, "s": 1.2},
		{"p": "res://assets/models/env_nature/flowers.glb", "pos": Vector3(-3.8, 0.0, -3.0), "rot": 60.0, "s": 1.15},
		{"p": "res://assets/models/env_nature/bush_1.glb", "pos": Vector3(11.0, 0.0, -4.0), "rot": 0.0, "s": 1.2},
		{"p": "res://assets/models/env_nature/mushroom_1.glb", "pos": Vector3(-11.0, 0.0, 3.0), "rot": 0.0, "s": 1.5},
		# Outpost & Training Corner (new v3.0 fixed props!)
		{"p": "res://assets/models/env_town/town_well.glb", "pos": Vector3(-4.2, 0.0, 5.2), "rot": 0.0, "s": 0.9},
		{"p": "res://assets/models/env_town/training_dummy.glb", "pos": Vector3(4.8, 0.0, 6.2), "rot": -35.0, "s": 1.05},
		{"p": "res://assets/models/env_town/archery_target_arrows.glb", "pos": Vector3(6.8, 0.0, 6.8), "rot": -45.0, "s": 1.0},
		{"p": "res://assets/models/env_town/town_banner_2017.glb", "pos": Vector3(-2.5, 0.0, 7.5), "rot": 180.0, "s": 1.15},
		{"p": "res://assets/models/env_town/town_banner_2017.glb", "pos": Vector3(2.5, 0.0, 7.5), "rot": 180.0, "s": 1.15},
		{"p": "res://assets/models/env_town/town_bridge.glb", "pos": Vector3(0.0, 0.0, 12.5), "rot": 0.0, "s": 1.1},
		{"p": "res://assets/models/env_ruins/animated_chest.glb", "pos": Vector3(-5.8, 0.0, 4.0), "rot": 35.0, "s": 0.85},
		{"p": "res://assets/models/env_ruins/candelabrum_tall.glb", "pos": Vector3(-3.0, 0.0, 6.2), "rot": 0.0, "s": 0.9},
		# Mini Starlight Crop Patch (new env_crops!)
		{"p": "res://assets/models/env_crops/wheat_3.glb", "pos": Vector3(-8.5, 0.0, 9.5), "rot": 0.0, "s": 1.1},
		{"p": "res://assets/models/env_crops/corn_3.glb", "pos": Vector3(-10.2, 0.0, 9.5), "rot": 15.0, "s": 1.1},
		{"p": "res://assets/models/env_crops/pumpkin_crop.glb", "pos": Vector3(-8.5, 0.0, 11.2), "rot": 0.0, "s": 1.15},
		{"p": "res://assets/models/env_crops/watermelon_3.glb", "pos": Vector3(-10.2, 0.0, 11.2), "rot": 30.0, "s": 1.15},
	]
	for pd: Dictionary in prop_defs:
		_spawn_prop(String(pd["p"]), pd["pos"] as Vector3, float(pd["rot"]), float(pd["s"]))

	# Camp Guardian NPC (KayKit Knight) + cute Pet companions (Starlight Bird & Starlight Pegasus) idling near camp!
	_spawn_animated_prop("res://assets/models/characters/Knight.glb", Vector3(-1.8, 0.0, 6.4), 165.0, 0.95, "Idle")
	_spawn_animated_prop("res://assets/models/pets/pet_bird_t1.glb", Vector3(2.1, 0.0, 5.2), 195.0, 1.0, "Idle")
	_spawn_animated_prop("res://assets/models/pets/pet_pegasus_t2.glb", Vector3(-0.4, 0.0, 6.0), 175.0, 1.0, "Idle")


func _spawn_prop(path: String, pos: Vector3, rot_y_deg: float, s: float) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed: Resource = load(path)
	if packed is PackedScene:
		var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
		if inst != null:
			inst.position = pos
			inst.rotation_degrees.y = rot_y_deg
			inst.scale = Vector3.ONE * s
			add_child(inst)
			return inst
	return null


func _spawn_animated_prop(path: String, pos: Vector3, rot_y_deg: float, s: float, anim_kw: String) -> void:
	var inst: Node3D = _spawn_prop(path, pos, rot_y_deg, s)
	if inst == null:
		return
	var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:
		return
	for aname: String in ap.get_animation_list():
		if anim_kw.to_lower() in aname.to_lower():
			var anim: Animation = ap.get_animation(aname)
			anim.loop_mode = Animation.LOOP_LINEAR
			ap.play(aname)
			return
