extends SceneTree
## Tangkapan layar modal progres (Vulkan, 1280x720): Buku Quest [J], Status [K] (+ bagian Skill),
## Job Master, Pet [P], dan dialog NPC. Folder keluaran diberikan setelah "--" (default user://progress_shots).
## Jalankan (non-headless): godot --path . --resolution 1280x720 --script res://tools/capture_progress_modals.gd -- <folder>

var _out_dir: String = ""


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() > 0 else ProjectSettings.globalize_path("user://progress_shots")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	root.size = Vector2i(1280, 720)
	var gs: Node = root.get_node("GameState")
	var qm: Node = root.get_node("QuestManager")
	gs.call("new_game", "Kael", "mage", {"gender": "male", "preset_id": "vroid_chibi"})
	(gs.get("quest_meta") as Dictionary)["prologue_seen"] = true
	while int((gs.get("player") as Dictionary)["level"]) < 22:
		gs.call("add_exp", 6000)
	var pl: Dictionary = gs.get("player") as Dictionary
	pl["gold"] = 25400
	gs.call("add_item", "egg_slime", 1)
	gs.call("add_item", "food_apple", 6)
	gs.call("add_item", "scroll_stat_reset", 1)
	gs.call("add_item", "egg_bird", 1)
	gs.call("hatch_pet_egg", "egg_bird", "")
	var pst: Dictionary = gs.call("get_active_pet_state") as Dictionary
	pst["level"] = 27
	pst["exp"] = 140
	pst["hunger"] = 72
	for qid: String in ["mq_01_arrival_forest", "mq_02_citizen_register"]:
		if root.get_node("DataRegistry").call("get_quest", qid) != null:
			qm.call("accept_quest", qid, "")
	var main: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(40)
	var hud: Node = _find_hud(main)
	if hud == null:
		push_error("HUD tidak ditemukan")
		quit(1)
		return
	for pair: Array in [["quest_log", "j_buku_quest"], ["stats", "k_status"], ["job_master", "job_master"], ["pet", "p_pet"]]:
		var m: Node = hud.call("open_progress_modal", String(pair[0]), false) as Node
		await _frames(30)
		await _shot(String(pair[1]))
		if String(pair[0]) == "stats" and m != null:
			var sc: ScrollContainer = _find_scroll(m)
			if sc != null:
				sc.scroll_vertical = 100000
				await _frames(10)
				await _shot("k_status_skill")
	root.get_node("EventBus").emit_signal("npc_dialog_requested", "npc_forest_guide", "Lina", "Pemandu Hutan", "Hati-hati di hutan, petualang.", false)
	await _frames(30)
	await _shot("npc_dialog")
	print("PROGRESS MODAL CAPTURE DONE -> ", _out_dir)
	quit(0)


func _frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("%s/%s.png" % [_out_dir, shot_name])
	print("saved ", shot_name)


func _find_hud(n: Node) -> Node:
	if n.has_method("open_progress_modal"):
		return n
	for c: Node in n.get_children():
		var r: Node = _find_hud(c)
		if r != null:
			return r
	return null


func _find_scroll(n: Node) -> ScrollContainer:
	if n is ScrollContainer:
		return n as ScrollContainer
	for c: Node in n.get_children():
		var r: ScrollContainer = _find_scroll(c)
		if r != null:
			return r
	return null
