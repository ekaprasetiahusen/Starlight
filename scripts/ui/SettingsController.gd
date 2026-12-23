extends Control
class_name SettingsController

signal closed()

var _master_slider: HSlider
var _bgm_slider: HSlider
var _sfx_slider: HSlider
var _fullscreen_check: CheckButton
var _vsync_check: CheckButton
var _res_option: OptionButton
var _shadows_check: CheckButton
var _glow_check: CheckButton
var _sens_slider: HSlider
var _invert_check: CheckButton

var _active_tab: String = "audio"
var _tab_buttons: Dictionary = {}
var _tab_panels: Dictionary = {}

const RESOLUTIONS: Array[String] = ["1280x720", "1600x900", "1920x1080"]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_load_into_ui()
	_switch_tab("audio")


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.13, 0.68)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(580, 460)
	panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(16))
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	vbox.add_child(StarlightThemeHelper.make_ribbon_header("Pengaturan Game", "settings", "Starlight Tales"))

	# 3 Icon Category Tabs (Audio / Grafis / Kontrol)
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vbox.add_child(tabs)

	for td: Array in [["audio", "Audio", "audio"], ["grafis", "Grafis & Layar", "graphics"], ["kontrol", "Kamera & Kontrol", "controls"]]:
		var tb: Button = Button.new()
		tb.text = String(td[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 40)
		tb.add_theme_font_size_override("font_size", 13)
		tb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_switch_tab(String(td[0]))
		)
		tabs.add_child(tb)
		_tab_buttons[String(td[0])] = tb

	# --- TAB 1: AUDIO ---
	var audio_card: PanelContainer = _make_tab_card("audio")
	vbox.add_child(audio_card)
	var ag: GridContainer = _make_grid(audio_card)
	_master_slider = _add_slider_row(ag, "Volume Master", 0.0, 1.0, 0.05)
	_bgm_slider = _add_slider_row(ag, "Musik Latar (BGM)", 0.0, 1.0, 0.05)
	_sfx_slider = _add_slider_row(ag, "Efek Skill & UI (SFX)", 0.0, 1.0, 0.05)

	# --- TAB 2: GRAFIS ---
	var gfx_card: PanelContainer = _make_tab_card("grafis")
	vbox.add_child(gfx_card)
	var gg: GridContainer = _make_grid(gfx_card)
	gg.add_child(_make_label("Resolusi Layar"))
	_res_option = OptionButton.new()
	for r: String in RESOLUTIONS:
		_res_option.add_item(r)
	StarlightThemeHelper.style_option_button(_res_option, 9)
	gg.add_child(_res_option)
	_fullscreen_check = _add_check_row(gg, "Layar Penuh (Fullscreen)")
	_vsync_check = _add_check_row(gg, "VSync")
	_shadows_check = _add_check_row(gg, "Bayangan 3D (Shadows)")
	_glow_check = _add_check_row(gg, "Efek Cahaya & Aura (Glow)")

	# --- TAB 3: KONTROL ---
	var ctrl_card: PanelContainer = _make_tab_card("kontrol")
	vbox.add_child(ctrl_card)
	var cg: GridContainer = _make_grid(ctrl_card)
	_sens_slider = _add_slider_row(cg, "Sensitivitas Kamera", 0.3, 2.5, 0.1)
	_invert_check = _add_check_row(cg, "Balik Sumbu Y Kamera")
	cg.add_child(_make_label("Pintasan Menu RPG"))
	var hint: Label = Label.new()
	hint.text = "[C] Karakter • [I] Tas • [J] Quest • [P] Pet • [B] Tempa"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	cg.add_child(hint)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Reset Default"
	reset_btn.custom_minimum_size = Vector2(130, 40)
	reset_btn.add_theme_font_size_override("font_size", 13)
	StarlightThemeHelper.style_game_button(reset_btn, "subtle", "settings", 18, 10)
	reset_btn.pressed.connect(_on_reset_defaults)
	btn_row.add_child(reset_btn)

	var sp2: Control = Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(sp2)

	var cancel_btn: Button = Button.new()
	cancel_btn.text = "Batal"
	cancel_btn.custom_minimum_size = Vector2(110, 40)
	cancel_btn.add_theme_font_size_override("font_size", 13)
	StarlightThemeHelper.style_game_button(cancel_btn, "subtle", "", 18, 10)
	cancel_btn.pressed.connect(_on_cancel_pressed)
	btn_row.add_child(cancel_btn)

	var save_btn: Button = Button.new()
	save_btn.text = "Simpan & Tutup"
	save_btn.custom_minimum_size = Vector2(180, 42)
	save_btn.add_theme_font_size_override("font_size", 14)
	StarlightThemeHelper.style_game_button(save_btn, "hero", "check", 22, 11)
	save_btn.pressed.connect(_on_save_pressed)
	btn_row.add_child(save_btn)


func _make_tab_card(tid: String) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(false, 16))
	_tab_panels[tid] = pc
	return pc


func _make_grid(parent: PanelContainer) -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	parent.add_child(grid)
	return grid


func _switch_tab(tid: String) -> void:
	_active_tab = tid
	var icon_map: Dictionary = {"audio": "audio", "grafis": "graphics", "kontrol": "controls"}
	for k: String in _tab_buttons.keys():
		var b: Button = _tab_buttons[k] as Button
		StarlightThemeHelper.style_game_button(b, "selected" if k == _active_tab else "royal", String(icon_map.get(k, "")), 22, 11)
	for k: String in _tab_panels.keys():
		var p: Control = _tab_panels[k] as Control
		p.visible = (k == _active_tab)


func _make_label(txt: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_LIGHT)
	lbl.add_theme_font_size_override("font_size", 14)
	return lbl


func _add_slider_row(grid: GridContainer, label_text: String, min_v: float, max_v: float, step_v: float) -> HSlider:
	grid.add_child(_make_label(label_text))
	var sl: HSlider = HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(240, 24)
	StarlightThemeHelper.style_slider(sl)
	grid.add_child(sl)
	return sl


func _add_check_row(grid: GridContainer, label_text: String) -> CheckButton:
	grid.add_child(_make_label(label_text))
	var cb: CheckButton = CheckButton.new()
	StarlightThemeHelper.style_check_button(cb)
	grid.add_child(cb)
	return cb


func _load_into_ui() -> void:
	var s: Dictionary = SaveManager.current_settings
	var audio: Dictionary = s.get("audio", {})
	var disp: Dictionary = s.get("display", {})
	var gfx: Dictionary = s.get("graphics", {})
	var ctrl: Dictionary = s.get("controls", {})

	_master_slider.value = float(audio.get("master", 0.9))
	_bgm_slider.value = float(audio.get("bgm", 0.75))
	_sfx_slider.value = float(audio.get("sfx", 0.85))
	_fullscreen_check.button_pressed = bool(disp.get("fullscreen", false))
	_vsync_check.button_pressed = bool(disp.get("vsync", true))

	var cur_res: String = String(disp.get("resolution", "1280x720"))
	var res_idx: int = RESOLUTIONS.find(cur_res)
	_res_option.selected = res_idx if res_idx >= 0 else 0

	_shadows_check.button_pressed = bool(gfx.get("shadows", true))
	_glow_check.button_pressed = bool(gfx.get("glow", true))
	_sens_slider.value = float(ctrl.get("camera_sensitivity", 1.0))
	_invert_check.button_pressed = bool(ctrl.get("invert_y", false))


func _on_reset_defaults() -> void:
	AudioManager.play_ui_click()
	_master_slider.value = 0.9
	_bgm_slider.value = 0.75
	_sfx_slider.value = 0.85
	_fullscreen_check.button_pressed = false
	_vsync_check.button_pressed = true
	_res_option.selected = 0
	_shadows_check.button_pressed = true
	_glow_check.button_pressed = true
	_sens_slider.value = 1.0
	_invert_check.button_pressed = false


func _on_save_pressed() -> void:
	AudioManager.play_ui_click()
	var res_str: String = RESOLUTIONS[_res_option.selected] if _res_option.selected >= 0 else "1280x720"
	var new_settings: Dictionary = {
		"audio": {"master": _master_slider.value, "bgm": _bgm_slider.value, "sfx": _sfx_slider.value},
		"display": {"fullscreen": _fullscreen_check.button_pressed, "resolution": res_str, "vsync": _vsync_check.button_pressed},
		"graphics": {"shadows": _shadows_check.button_pressed, "glow": _glow_check.button_pressed},
		"controls": {"camera_sensitivity": _sens_slider.value, "invert_y": _invert_check.button_pressed},
	}
	SaveManager.save_settings(new_settings)
	_apply_display(new_settings)
	closed.emit()
	queue_free()


func _apply_display(settings: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var disp: Dictionary = settings.get("display", {})
	var fs: bool = bool(disp.get("fullscreen", false))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(disp.get("vsync", true)) else DisplayServer.VSYNC_DISABLED)


func _on_cancel_pressed() -> void:
	AudioManager.play_ui_click()
	closed.emit()
	queue_free()
