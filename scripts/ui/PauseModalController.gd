extends Control
class_name PauseModalController

const MAIN_MENU_SCENE: String = "res://scenes/menus/MainMenu.tscn"
const SETTINGS_MODAL_SCENE: String = "res://scenes/ui/SettingsModal.tscn"
const STORE_MODAL_SCENE: String = "res://scenes/ui/StoreModal.tscn"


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
	dim.color = Color(0.04, 0.06, 0.12, 0.65)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 340)
	panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style())
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "Jeda — Starlight Tales"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	vbox.add_child(title)

	_add_btn(vbox, "Lanjutkan Main", StarlightThemeHelper.CTA_GREEN, StarlightThemeHelper.CTA_GREEN_HOVER, toggle_pause)
	_add_btn(vbox, "Simpan Game", StarlightThemeHelper.SKY_PRIMARY, Color("#3C88DB"), func() -> void:
		if SaveManager.save_game():
			EventBus.ui_toast_requested.emit("Progress game berhasil disimpan!")
	)
	_add_btn(vbox, "Starlight Store", StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.GOLD_BRIGHT, func() -> void:
		var m: Node = (load(STORE_MODAL_SCENE) as PackedScene).instantiate()
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(m)
	, StarlightThemeHelper.INK_DARK)
	_add_btn(vbox, "Pengaturan", StarlightThemeHelper.ROYAL_CARD, Color("#243E73"), func() -> void:
		var m: Node = (load(SETTINGS_MODAL_SCENE) as PackedScene).instantiate()
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(m)
	)
	_add_btn(vbox, "Simpan & Kembali ke Menu", Color("#8E2C3B"), Color("#B33A4D"), func() -> void:
		SaveManager.save_game()
		get_tree().paused = false
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	)


func _add_btn(parent: VBoxContainer, txt: String, bg: Color, hov: Color, cb: Callable, txt_col: Color = StarlightThemeHelper.TEXT_LIGHT) -> void:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 42)
	StarlightThemeHelper.style_button(b, bg, hov, StarlightThemeHelper.GOLD_BORDER, txt_col)
	b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		cb.call()
	)
	parent.add_child(b)
