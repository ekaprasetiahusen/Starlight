extends Node3D
class_name MainController

const PLAYER_SCENE: PackedScene = preload("res://scenes/entities/Player.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/Hud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/PauseModal.tscn")
const FLOATING_DMG_SCENE: PackedScene = preload("res://scenes/vfx/FloatingDamage.tscn")


func _ready() -> void:
	_build_starlight_forest_arena()

	# Spawn Player
	var player: PlayerController = PLAYER_SCENE.instantiate() as PlayerController
	player.position = Vector3(0.0, 0.2, 0.0)
	add_child(player)

	# Spawn 5 live monsters in StarlightForest clearing (3 Blue Slime + 2 Forest Frog)
	var spawns: Array[Dictionary] = [
		{"id": "slime_blue", "pos": Vector3(6.0, 0.2, -5.0)},
		{"id": "slime_blue", "pos": Vector3(-6.5, 0.2, -6.5)},
		{"id": "slime_blue", "pos": Vector3(8.5, 0.2, 4.0)},
		{"id": "frog_forest", "pos": Vector3(-8.0, 0.2, 5.5)},
		{"id": "frog_forest", "pos": Vector3(1.5, 0.2, -10.5)},
	]
	for sp: Dictionary in spawns:
		var md: MonsterData = DataRegistry.get_monster(String(sp["id"]))
		if md != null:
			var mob: TrainingMonster = TrainingMonster.new()
			mob.setup(md, sp["pos"] as Vector3)
			add_child(mob)

	# Persistent UI CanvasLayer
	var ui_layer: CanvasLayer = CanvasLayer.new()
	ui_layer.name = "UiLayer"
	add_child(ui_layer)

	var hud: HudController = HUD_SCENE.instantiate() as HudController
	ui_layer.add_child(hud)
	hud.bind_player(player)

	var pause_modal: PauseModalController = PAUSE_SCENE.instantiate() as PauseModalController
	ui_layer.add_child(pause_modal)

	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.player_leveled_up.connect(_on_player_leveled_up)
	AudioManager.play_zone_bgm("StarlightForest")


func _on_damage_dealt(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool) -> void:
	var fd: FloatingDamage = FLOATING_DMG_SCENE.instantiate() as FloatingDamage
	add_child(fd)
	fd.setup(world_pos, amount, is_crit, is_heal)
	if not is_heal:
		AudioManager.play_sfx_id("crit" if is_crit else "hit")


func _on_player_leveled_up(_new_level: int) -> void:
	AudioManager.play_sfx_id("levelup")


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

	# Decorate StarlightForest clearing perimeter with real nature GLBs
	var prop_defs: Array[Dictionary] = [
		{"p": "res://assets/models/env_nature/commontree_1.glb", "pos": Vector3(-14.0, 0.0, -12.0), "s": 1.3},
		{"p": "res://assets/models/env_nature/commontree_2.glb", "pos": Vector3(13.0, 0.0, -14.0), "s": 1.35},
		{"p": "res://assets/models/env_nature/birchtree_1.glb", "pos": Vector3(-15.0, 0.0, 8.0), "s": 1.25},
		{"p": "res://assets/models/env_nature/birchtree_2.glb", "pos": Vector3(14.5, 0.0, 10.0), "s": 1.3},
		{"p": "res://assets/models/env_nature/pinetree_1.glb", "pos": Vector3(0.0, 0.0, -18.0), "s": 1.4},
		{"p": "res://assets/models/env_nature/rock_1.glb", "pos": Vector3(-9.0, 0.0, -2.0), "s": 1.1},
		{"p": "res://assets/models/env_nature/flowers.glb", "pos": Vector3(3.2, 0.0, 2.5), "s": 1.2},
		{"p": "res://assets/models/env_nature/flowers.glb", "pos": Vector3(-3.8, 0.0, -3.0), "s": 1.15},
		{"p": "res://assets/models/env_nature/bush_1.glb", "pos": Vector3(11.0, 0.0, -4.0), "s": 1.2},
		{"p": "res://assets/models/env_nature/mushroom_1.glb", "pos": Vector3(-11.0, 0.0, 3.0), "s": 1.5},
	]
	for pd: Dictionary in prop_defs:
		if ResourceLoader.exists(String(pd["p"])):
			var packed: Resource = load(String(pd["p"]))
			if packed is PackedScene:
				var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
				if inst != null:
					inst.position = pd["pos"] as Vector3
					inst.scale = Vector3.ONE * float(pd["s"])
					add_child(inst)
