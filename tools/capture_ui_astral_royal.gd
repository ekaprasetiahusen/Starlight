extends SceneTree

const OUT_DIR: String = "C:/Users/ADMIN/.gemini/antigravity/brain/f1836dfd-7f3d-4570-bc1d-fee5e704b983"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var gs: Node = root.get_node_or_null("GameState")

	# 1) Main Menu (Live SunnyHarbor 3D + Official Logo + Royal Crest Icon Menu!)
	var img_menu: Image = await _capture_scene("res://scenes/menus/MainMenu.tscn", 14)
	img_menu.save_png(OUT_DIR + "/ui_astral_royal_main_menu.png")

	# 2) Character Creation (Astral Sanctuary 3D + 7 Presets + Hair Crystal Orbs + Weapon Icons!)
	var img_cc: Image = await _capture_scene("res://scenes/menus/CharacterCreation.tscn", 16)
	img_cc.save_png(OUT_DIR + "/ui_astral_royal_char_create.png")

	# Prepare realistic Lv.80 Crusader state for Gameplay HUD & In-Game Modals
	if gs != null:
		gs.call("new_game", "Kael", "fighter", {"gender": "male", "preset_id": "vroid_chibi", "weapon_enhance": 5})
		var pl: Dictionary = gs.get("player") as Dictionary
		pl["level"] = 80
		pl["job_id"] = "crusader"
		pl["hp"] = 3120
		pl["mp"] = 840
		pl["exp"] = 74500
		pl["hotbar"] = ["f_slash", "f_guard", "k_bash", "p_holy", "cr_consecrate", "cr_judgment"]
		pl["gold"] = 12450
		pl["starlight_coins"] = 320
		pl["guild_rank"] = "A"

	# 3) Live Gameplay HUD + Top-Right RPG Icon Dock + Hotbar + Royal Save/Menu
	var img_hud: Image = await _capture_scene("res://scenes/main/Main.tscn", 18)
	img_hud.save_png(OUT_DIR + "/ui_astral_royal_hud_gameplay.png")

	# 4) Starlight Store Modal over Live SunnyHarbor Main Menu
	var img_store: Image = await _capture_modal_over("res://scenes/menus/MainMenu.tscn", "res://scenes/ui/StoreModal.tscn", 14, false)
	img_store.save_png(OUT_DIR + "/ui_astral_royal_store.png")

	# 5) Pause Menu [Esc] over Live Main Gameplay
	var img_pause: Image = await _capture_modal_over("res://scenes/main/Main.tscn", "res://scenes/ui/PauseModal.tscn", 14, true)
	img_pause.save_png(OUT_DIR + "/ui_astral_royal_pause.png")

	# 6) In-Game RPG Hub (Karakter / Tas / Quest / Pet / Tempa) over Live Main Gameplay
	var img_rpg: Image = await _capture_modal_over("res://scenes/main/Main.tscn", "res://scenes/ui/InGameMenuModal.tscn", 14, false)
	img_rpg.save_png(OUT_DIR + "/ui_astral_royal_rpg_hub.png")

	# 7) Tabbed Settings Modal over Live SunnyHarbor Main Menu
	var img_set: Image = await _capture_modal_over("res://scenes/menus/MainMenu.tscn", "res://scenes/ui/SettingsModal.tscn", 14, false)
	img_set.save_png(OUT_DIR + "/ui_astral_royal_settings.png")

	# Compose crisp 1800x920 3x2 Showcase Sheet (All 6 primary views!)
	var sheet: Image = Image.create(1800, 720, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#070E20"))
	var shots: Array[Image] = [img_menu, img_cc, img_hud, img_pause, img_rpg, img_store]
	for i: int in range(shots.size()):
		var im: Image = shots[i].duplicate() as Image
		im.resize(584, 329, Image.INTERPOLATE_LANCZOS)
		var col: int = i % 3
		var row: int = i / 3
		sheet.blit_rect(im, Rect2i(0, 0, 584, 329), Vector2i(14 + col * 594, 24 + row * 344))
	sheet.save_png(OUT_DIR + "/starlight_tales_astral_royal_ui_showcase.png")
	print("SAVED ROYAL CREST 6-SCREEN UI SHOWCASE:", OUT_DIR + "/starlight_tales_astral_royal_ui_showcase.png")

	var am: Node = root.get_node_or_null("AudioManager")
	if am != null and am.has_method("stop_all"):
		am.call("stop_all")
	quit(0)


func _capture_scene(scene_path: String, wait_frames: int) -> Image:
	var ps: PackedScene = load(scene_path) as PackedScene
	var inst: Node = ps.instantiate()
	root.add_child(inst)
	for _i: int in range(wait_frames):
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	root.remove_child(inst)
	inst.queue_free()
	await process_frame
	return img


func _capture_modal_over(bg_path: String, modal_path: String, wait_frames: int, force_visible: bool) -> Image:
	var bg_ps: PackedScene = load(bg_path) as PackedScene
	var m_ps: PackedScene = load(modal_path) as PackedScene
	var bg: Node = bg_ps.instantiate()
	var modal: Node = m_ps.instantiate()
	root.add_child(bg)
	var ui_layer: Node = bg.get_node_or_null("UiLayer")
	if ui_layer != null:
		ui_layer.add_child(modal)
	else:
		root.add_child(modal)
	if force_visible and modal is CanvasItem:
		(modal as CanvasItem).visible = true
	for _i: int in range(wait_frames):
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	if modal.get_parent() != null:
		modal.get_parent().remove_child(modal)
	root.remove_child(bg)
	modal.queue_free()
	bg.queue_free()
	await process_frame
	return img
