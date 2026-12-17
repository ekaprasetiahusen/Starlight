extends SceneTree

# Reusable per-map live Godot 4.7.2 showcase capturer (reads scratch/capture_cfg.json)
const CFG_PATH: String = "C:/Users/ADMIN/.gemini/antigravity/brain/c8ebae8f-a587-4490-8603-fb2dfc257ab9/scratch/capture_cfg.json"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var f: FileAccess = FileAccess.open(CFG_PATH, FileAccess.READ)
	if f == null:
		push_error("Missing capture_cfg.json")
		quit(1)
		return
	var cfg: Dictionary = JSON.parse_string(f.get_as_text()) as Dictionary
	f.close()

	var zone_id: String = String(cfg["zone"])
	var out_png: String = String(cfg["out_png"])
	var shots: Array = cfg["shots"]

	var ps: PackedScene = load("res://scenes/maps/%s.tscn" % zone_id) as PackedScene
	var z: Node3D = ps.instantiate() as Node3D
	root.add_child(z)

	var p_inst: Node3D = null
	if cfg.has("player_pos"):
		var player_ps: PackedScene = load("res://scenes/entities/Player.tscn") as PackedScene
		p_inst = player_ps.instantiate() as Node3D
		var pp: Array = cfg["player_pos"]
		p_inst.position = Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
		p_inst.rotation_degrees.y = float(cfg.get("player_rot", 180.0))
		z.add_child(p_inst)
		var pcam: Camera3D = p_inst.find_child("Camera3D", true, false) as Camera3D
		if pcam != null:
			pcam.current = false

	var cam: Camera3D = Camera3D.new()
	cam.fov = 58.0
	cam.far = 650.0
	z.add_child(cam)
	cam.current = true

	var imgs: Array[Image] = []
	for sh_v in shots:
		var sh: Dictionary = sh_v as Dictionary
		var cp: Array = sh["cam"]
		var lk: Array = sh["look"]
		cam.look_at_from_position(Vector3(float(cp[0]), float(cp[1]), float(cp[2])), Vector3(float(lk[0]), float(lk[1]), float(lk[2])), Vector3.UP)
		for _i: int in range(5):
			await process_frame
		var im: Image = root.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		imgs.append(im)

	# Compose 1600x900 3-panel layout: Left-Top (In-Game), Left-Bottom (Boundary/Gate), Right (Full Overview)
	var canvas: Image = Image.create(1600, 900, false, Image.FORMAT_RGBA8)
	canvas.fill(Color("#121826"))
	if imgs.size() >= 3:
		imgs[0].resize(784, 438, Image.INTERPOLATE_LANCZOS)
		imgs[1].resize(784, 438, Image.INTERPOLATE_LANCZOS)
		imgs[2].resize(784, 884, Image.INTERPOLATE_LANCZOS)
		canvas.blit_rect(imgs[0], Rect2i(0, 0, 784, 438), Vector2i(10, 8))
		canvas.blit_rect(imgs[1], Rect2i(0, 0, 784, 438), Vector2i(10, 454))
		canvas.blit_rect(imgs[2], Rect2i(0, 0, 784, 884), Vector2i(806, 8))
	elif imgs.size() == 2:
		imgs[0].resize(784, 884, Image.INTERPOLATE_LANCZOS)
		imgs[1].resize(784, 884, Image.INTERPOLATE_LANCZOS)
		canvas.blit_rect(imgs[0], Rect2i(0, 0, 784, 884), Vector2i(10, 8))
		canvas.blit_rect(imgs[1], Rect2i(0, 0, 784, 884), Vector2i(806, 8))

	canvas.save_png(out_png)
	print("SAVED SINGLE MAP SHOWCASE:", out_png)
	root.remove_child(z)
	z.queue_free()
	quit(0)
