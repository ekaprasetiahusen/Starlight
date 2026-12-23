extends SceneTree

# Reproduksi crash saat simpan: muat save lama (v1) pemain, masuk ke scene game sungguhan,
# lalu simpan berulang (file tujuan sudah ada, .bak sudah ada). Path save memakai user://repro/
# agar save asli pemain tidak tersentuh. Argumen: -- <path save sumber (absolut)>
const MAIN_GAME_SCENE: String = "res://scenes/main/Main.tscn"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var src: String = args[0] if args.size() > 0 else ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://repro"))
	var dst: String = "user://repro/starlight_save.json"
	for p: String in [dst, dst + ".tmp", "user://repro/starlight_save.bak.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if not src.is_empty():
		DirAccess.copy_absolute(src, ProjectSettings.globalize_path(dst))
	var sm: Node = root.get_node("SaveManager")
	print("REPRO: load_game -> ", sm.call("load_game", dst))
	print("REPRO: save #1 -> ", sm.call("save_game", dst))
	print("REPRO: save #2 -> ", sm.call("save_game", dst))
	change_scene_to_file(MAIN_GAME_SCENE)
	for i: int in range(90):
		await process_frame
	print("REPRO: in-game save #3 -> ", sm.call("save_game", dst))
	root.get_node("GameState").call("add_exp", 500)
	for i: int in range(30):
		await process_frame
	print("REPRO: in-game save #4 -> ", sm.call("save_game", dst))
	# Serangan dasar mage (proyektil) ke target yang sudah dibebaskan: dulu SCRIPT ERROR di PlayerController:319
	var pl: Node = get_first_node_in_group("player")
	var mobs: Array[Node] = get_nodes_in_group("monsters")
	if pl != null and not mobs.is_empty():
		var victim: Node3D = mobs[0] as Node3D
		pl.set("current_target", victim)
		victim.free()
		pl.set("_attack_timer", 0.0)
		pl.call("_try_basic_attack")
		print("REPRO: basic attack on freed target survived, target now ", pl.get("current_target"))
		pl.set("current_target", null)
		for i: int in range(20):
			await process_frame
	# Tombol simpan sungguhan (HUD "Simpan" & Pause "Simpan Game") memakai path save asli:
	# save asli dicadangkan ke memori dulu, lalu dipulihkan.
	var real_path: String = "user://starlight_save.json"
	var real_bak: String = "user://starlight_save.bak.json"
	var keep_main: PackedByteArray = FileAccess.get_file_as_bytes(real_path) if FileAccess.file_exists(real_path) else PackedByteArray()
	var keep_bak: PackedByteArray = FileAccess.get_file_as_bytes(real_bak) if FileAccess.file_exists(real_bak) else PackedByteArray()
	var had_bak: bool = FileAccess.file_exists(real_bak)
	var pressed: Array[String] = []
	for btn_text: String in ["Simpan", "Simpan Game"]:
		for n: Node in root.find_children("*", "Button", true, false):
			if (n as Button).text == btn_text:
				(n as Button).pressed.emit()
				pressed.append(btn_text)
				break
		for i: int in range(10):
			await process_frame
	print("REPRO: pressed buttons ", pressed, " -> real save written: ", FileAccess.file_exists(real_path))
	var fm: FileAccess = FileAccess.open(real_path, FileAccess.WRITE)
	fm.store_buffer(keep_main)
	fm.close()
	if had_bak:
		var fb: FileAccess = FileAccess.open(real_bak, FileAccess.WRITE)
		fb.store_buffer(keep_bak)
		fb.close()
	elif FileAccess.file_exists(real_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(real_bak))
	print("REPRO: real save restored (%d bytes)" % keep_main.size())
	print("REPRO: load again -> ", sm.call("load_game", dst))
	print("REPRO: save #5 -> ", sm.call("save_game", dst))
	print("REPRO: files main=%s bak=%s tmp=%s" % [FileAccess.file_exists(dst), FileAccess.file_exists("user://repro/starlight_save.bak.json"), FileAccess.file_exists(dst + ".tmp")])
	print("REPRO DONE")
	quit(0)
