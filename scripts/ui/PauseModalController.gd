extends Control
class_name PauseModalController

const MAIN_MENU_SCENE: String = "res://scenes/menus/MainMenu.tscn"
const SETTINGS_MODAL_SCENE: String = "res://scenes/ui/SettingsModal.tscn"
const STORE_MODAL_SCENE: String = "res://scenes/ui/StoreModal.tscn"
const INGAME_MENU_SCENE: String = "res://scenes/ui/InGameMenuModal.tscn"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			toggle_pause()


func toggle_pause() -> void:
	visible = not visible
	get_tree().paused = visible
	AudioManager.play_sfx_id("ui_panel")


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.13, 0.68)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(16))
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	vbox.add_child(StarlightThemeHelper.make_ribbon_header("Menu Jeda", "menu", "[ESC]"))

	# 1 Primary Gold Resume CTA
	_add_btn(vbox, "Lanjutkan Main", "hero", "play", toggle_pause)

	# 2x2 Quick RPG Icon Grid
	var qgrid: GridContainer = GridContainer.new()
	qgrid.columns = 2
	qgrid.add_theme_constant_override("h_separation", 8)
	qgrid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(qgrid)
	for qt: Array in [
		["Karakter", "character", "character"],
		["Tas & Item", "bag", "bag"],
		["Quest", "quest", "quest"],
		["Pet & Mount", "pet", "pet"],
	]:
		var qb: Button = Button.new()
		qb.text = String(qt[0])
		qb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 40)
		qb.add_theme_font_size_override("font_size", 13)
		StarlightThemeHelper.style_game_button(qb, "royal", String(qt[1]), 22, 11)
		qb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_open_rpg_menu(String(qt[2]))
		)
		qgrid.add_child(qb)

	var div1: ColorRect = ColorRect.new()
	div1.custom_minimum_size = Vector2(0, 1)
	div1.color = Color(0.85, 0.69, 0.35, 0.35)
	vbox.add_child(div1)

	# Unified Royal System Buttons (Zero Rainbow)
	_add_btn(vbox, "Simpan Game", "royal", "save", func() -> void:
		if SaveManager.save_game():
			EventBus.ui_toast_requested.emit("Progress game berhasil disimpan!")
	)
	_add_btn(vbox, "Starlight Store", "royal", "store", func() -> void:
		var m: Node = (load(STORE_MODAL_SCENE) as PackedScene).instantiate()
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(m)
	)
	_add_btn(vbox, "Pengaturan", "royal", "settings", func() -> void:
		var m: Node = (load(SETTINGS_MODAL_SCENE) as PackedScene).instantiate()
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(m)
	)

	var div2: ColorRect = ColorRect.new()
	div2.custom_minimum_size = Vector2(0, 1)
	div2.color = Color(0.85, 0.69, 0.35, 0.28)
	vbox.add_child(div2)

	_add_btn(vbox, "Simpan & Kembali ke Menu", "exit", "exit", func() -> void:
		SaveManager.save_game()
		get_tree().paused = false
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	)


func _open_rpg_menu(tab_id: String) -> void:
	if not ResourceLoader.exists(INGAME_MENU_SCENE):
		return
	var m: InGameMenuController = (load(INGAME_MENU_SCENE) as PackedScene).instantiate() as InGameMenuController
	if m != null:
		m.open_tab(tab_id)
		add_child(m)


func _add_btn(parent: VBoxContainer, txt: String, variant: String, icon_id: String, cb: Callable) -> void:
	var b: Button = Button.new()
	b.text = txt
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 14)
	StarlightThemeHelper.style_game_button(b, variant, icon_id, 24, 12)
	b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		cb.call()
	)
	parent.add_child(b)
