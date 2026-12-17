extends SceneTree

const OUT_DIR: String = "C:/Users/ADMIN/.gemini/antigravity/brain/c8ebae8f-a587-4490-8603-fb2dfc257ab9"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	# Ensure crisp 1280x720 window for clean real-time Godot 4.7.2 capture
	root.size = Vector2i(1280, 720)
	var player_ps: PackedScene = load("res://scenes/entities/Player.tscn") as PackedScene

	# 1) Capture 4 close-up IN-GAME 3RD-PERSON SHOTS (800x480 each -> 1600x960 2x2 showcase!)
	var hero_shots: Array[Dictionary] = [
		{
			"zone": "StarlightForest",
			"cam_pos": Vector3(-5.0, 5.2, 30.0),
			"look_at": Vector3(2.0, 1.5, 4.0),
			"player_pos": Vector3(-2.0, 0.2, 20.0),
			"player_rot": 170.0,
		},
		{
			"zone": "SunnyHarbor",
			"cam_pos": Vector3(0.0, 11.5, 29.0),
			"look_at": Vector3(0.0, 2.5, -18.0),
			"player_pos": Vector3(0.0, 0.2, 16.0),
			"player_rot": 180.0,
		},
		{
			"zone": "ShroomForest",
			"cam_pos": Vector3(-34.0, 6.2, -5.0),
			"look_at": Vector3(4.0, 2.2, 10.0),
			"player_pos": Vector3(-22.0, 0.2, -4.0),
			"player_rot": -75.0,
		},
		{
			"zone": "AstralSanctum",
			"cam_pos": Vector3(0.0, 9.5, 34.0),
			"look_at": Vector3(0.0, 3.5, -24.0),
			"player_pos": Vector3(0.0, 0.2, 20.0),
			"player_rot": 180.0,
		},
	]

	var sheet1: Image = Image.create(1600, 960, false, Image.FORMAT_RGBA8)
	sheet1.fill(Color("#121826"))
	for idx: int in range(hero_shots.size()):
		var sh: Dictionary = hero_shots[idx]
		var img: Image = await _capture_zone(String(sh["zone"]), sh["cam_pos"] as Vector3, sh["look_at"] as Vector3, player_ps, sh["player_pos"] as Vector3, float(sh["player_rot"]))
		img.resize(784, 464, Image.INTERPOLATE_LANCZOS)
		var col: int = idx % 2
		var row: int = idx / 2
		sheet1.blit_rect(img, Rect2i(0, 0, 784, 464), Vector2i(10 + col * 796, 10 + row * 476))
	sheet1.save_png(OUT_DIR + "/world_maps_ingame_showcase.png")
	print("SAVED IN-GAME SHOWCASE:", OUT_DIR + "/world_maps_ingame_showcase.png")

	# 2) Capture ALL 12 REVISED MAPS elevated scenic views (388x332 each -> 1600x1040 4x3 grid!)
	var all_shots: Array[Dictionary] = [
		{"zone": "StarlightForest",  "cam": Vector3(-18.0, 24.0, 44.0),  "look": Vector3(0.0, 0.0, -6.0)},
		{"zone": "SunnyHarbor",      "cam": Vector3(0.0, 34.0, 56.0),    "look": Vector3(0.0, 0.0, -8.0)},
		{"zone": "SunnyMeadow",      "cam": Vector3(-34.0, 24.0, 32.0),  "look": Vector3(4.0, 0.0, -14.0)},
		{"zone": "ShroomForest",     "cam": Vector3(-38.0, 22.0, 30.0),  "look": Vector3(4.0, 1.0, 8.0)},
		{"zone": "StarlightRuins",   "cam": Vector3(16.0, 24.0, 46.0),   "look": Vector3(0.0, 1.0, -16.0)},
		{"zone": "AstralSanctum",    "cam": Vector3(14.0, 24.0, 44.0),   "look": Vector3(0.0, 2.0, -14.0)},
		{"zone": "SuncoastOasis",    "cam": Vector3(36.0, 24.0, 34.0),   "look": Vector3(-2.0, 0.0, -6.0)},
		{"zone": "AmberGrove",       "cam": Vector3(18.0, 24.0, 46.0),   "look": Vector3(0.0, 1.0, -8.0)},
		{"zone": "FrostpeakPass",    "cam": Vector3(38.0, 24.0, 32.0),   "look": Vector3(-4.0, 1.0, 0.0)},
		{"zone": "SlimeCavern",      "cam": Vector3(14.0, 22.0, 36.0),   "look": Vector3(0.0, 0.0, -12.0)},
		{"zone": "ViperCrypt",       "cam": Vector3(16.0, 22.0, 36.0),   "look": Vector3(0.0, 0.0, -10.0)},
		{"zone": "CelestialCitadel", "cam": Vector3(14.0, 24.0, 40.0),   "look": Vector3(0.0, 2.0, -14.0)},
	]

	var sheet2: Image = Image.create(1600, 1040, false, Image.FORMAT_RGBA8)
	sheet2.fill(Color("#121826"))
	for i: int in range(all_shots.size()):
		var sh: Dictionary = all_shots[i]
		var img: Image = await _capture_zone(String(sh["zone"]), sh["cam"] as Vector3, sh["look"] as Vector3, null, Vector3.ZERO, 0.0)
		img.resize(386, 330, Image.INTERPOLATE_LANCZOS)
		var col: int = i % 4
		var row: int = i / 4
		sheet2.blit_rect(img, Rect2i(0, 0, 386, 330), Vector2i(14 + col * 394, 16 + row * 340))
	sheet2.save_png(OUT_DIR + "/world_maps_all_12_overview.png")
	print("SAVED 12-MAP OVERVIEW:", OUT_DIR + "/world_maps_all_12_overview.png")

	quit(0)


func _capture_zone(zone_id: String, cam_pos: Vector3, look_at: Vector3, player_ps: PackedScene, player_pos: Vector3, player_rot: float) -> Image:
	var ps: PackedScene = load("res://scenes/maps/%s.tscn" % zone_id) as PackedScene
	var z: Node3D = ps.instantiate() as Node3D
	root.add_child(z)

	var p_inst: Node3D = null
	if player_ps != null:
		p_inst = player_ps.instantiate() as Node3D
		p_inst.position = player_pos
		p_inst.rotation_degrees.y = player_rot
		z.add_child(p_inst)
		# Disable player's own camera so our showcase camera renders cleanly
		var pcam: Camera3D = p_inst.find_child("Camera3D", true, false) as Camera3D
		if pcam != null:
			pcam.current = false

	var cam: Camera3D = Camera3D.new()
	cam.fov = 58.0
	cam.far = 350.0
	z.add_child(cam)
	cam.look_at_from_position(cam_pos, look_at, Vector3.UP)
	cam.current = true

	for _f: int in range(5):
		await process_frame

	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)

	root.remove_child(z)
	z.queue_free()
	await process_frame
	return img
