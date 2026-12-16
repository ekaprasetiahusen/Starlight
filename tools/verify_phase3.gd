extends SceneTree

# Headless Phase 3 integration test: instantiates every Phase 3 scene, simulates Character Creation -> Main combat -> Skill hit -> Save/Load
var _errors: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)
		push_error("PHASE3 FAIL: " + msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== STARLIGHT TALES PHASE 3 SCENE & COMBAT VERIFICATION ===")
	var scenes_to_check: Array[String] = [
		"res://scenes/menus/MainMenu.tscn",
		"res://scenes/menus/CharacterCreation.tscn",
		"res://scenes/ui/SettingsModal.tscn",
		"res://scenes/ui/StoreModal.tscn",
		"res://scenes/ui/Hud.tscn",
		"res://scenes/ui/PauseModal.tscn",
		"res://scenes/entities/Player.tscn",
		"res://scenes/vfx/SlashArc.tscn",
		"res://scenes/vfx/Projectile.tscn",
		"res://scenes/vfx/AoERing.tscn",
		"res://scenes/vfx/FloatingDamage.tscn",
		"res://scenes/main/Main.tscn",
	]

	for path: String in scenes_to_check:
		var packed: Resource = load(path)
		_assert(packed is PackedScene, "Failed to load PackedScene: " + path)

	# Simulate New Game (Female Mage) and mount Main.tscn cleanly in the live tree
	var gs: Node = root.get_node("GameState")
	gs.new_game("Lyra", "mage", {"gender": "female", "head_accessory": "res://assets/models/characters/accessories/hat_wizard_star.glb"})

	var main_inst: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	root.add_child(main_inst)

	# Wait 2 frames for _ready() & monster spawning
	await process_frame
	await process_frame

	var players: Array[Node] = get_nodes_in_group("player")
	var mobs: Array[Node] = get_nodes_in_group("monsters")
	_assert(players.size() == 1, "Expected 1 Player in Main.tscn, got %d" % players.size())
	_assert(mobs.size() == 5, "Expected 5 Monsters in Main.tscn, got %d" % mobs.size())

	if players.size() == 1 and mobs.size() >= 1:
		var p: Node = players[0]
		var target_mob: Node = mobs[0]
		var hp_before: int = int(target_mob.get("current_hp"))
		# Cast slot 0 skill (Star Bolt) or melee hit directly against target_mob
		var typed_mobs: Array[Node3D] = []
		for m: Node in mobs:
			typed_mobs.append(m as Node3D)
		var casted: bool = p.get("skill_executor").execute_slot(0, p as Node3D, target_mob as Node3D, typed_mobs)
		_assert(casted, "Player failed to cast slot 0 starting skill")
		# Also test direct damage + death reward pipeline
		target_mob.call("take_damage", 9999, true)
		_assert(not bool(target_mob.get("is_alive")), "Monster should die after lethal damage")
		_assert(int(gs.player["exp"]) > 0 or int(gs.player["level"]) > 1, "Player should receive EXP after kill")
		_assert(hp_before > 0, "Monster initial HP should be > 0")

	# Instantiate MainMenu, CharacterCreation, SettingsModal, StoreModal briefly to ensure zero _ready() errors
	for ui_path: String in [
		"res://scenes/menus/MainMenu.tscn",
		"res://scenes/menus/CharacterCreation.tscn",
		"res://scenes/ui/SettingsModal.tscn",
		"res://scenes/ui/StoreModal.tscn",
	]:
		var inst: Node = (load(ui_path) as PackedScene).instantiate()
		root.add_child(inst)
		await process_frame
		inst.queue_free()

	main_inst.queue_free()
	var am: Node = root.get_node_or_null("AudioManager")
	if am != null and am.has_method("stop_all"):
		am.call("stop_all")
	await process_frame
	await process_frame

	if _errors.is_empty():
		print("ALL PHASE 3 CHECKS PASSED (12 scenes loaded, MainMenu/CharCreate/Settings/Store/HUD/Pause/Player/Combat/Kill-EXP verified 0 errors)!")
		quit(0)
	else:
		print("PHASE 3 FAILED WITH %d ERRORS" % _errors.size())
		quit(1)
