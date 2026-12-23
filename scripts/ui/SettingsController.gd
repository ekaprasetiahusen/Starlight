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

const RESOLUTIONS: Array[String] = ["1280x720", "1600x900", "1920x1080"]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_load_into_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.08, 0.14, 0.65)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 480)
	panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style())
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title_bar: PanelContainer = PanelContainer.new()
	title_bar.add_theme_stylebox_override("panel", StarlightThemeHelper.make_header_style(8, 8))
	vbox.add_child(title_bar)

	var title: Label = Label.new()
	title.text = "Pengaturan — Starlight Tales"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	title_bar.add_child(title)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	_master_slider = _add_slider_row(grid, "Volume Master", 0.0, 1.0, 0.05)
	_bgm_slider = _add_slider_row(grid, "Volume BGM", 0.0, 1.0, 0.05)
	_sfx_slider = _add_slider_row(grid, "Volume SFX", 0.0, 1.0, 0.05)
	_fullscreen_check = _add_check_row(grid, "Layar Penuh (Fullscreen)")
	_vsync_check = _add_check_row(grid, "VSync")

	var res_lbl: Label = _make_label("Resolusi Layar")
	grid.add_child(res_lbl)
	_res_option = OptionButton.new()
	for r: String in RESOLUTIONS:
		_res_option.add_item(r)
	StarlightThemeHelper.style_option_button(_res_option, 7)
	grid.add_child(_res_option)

	_shadows_check = _add_check_row(grid, "Bayangan 3D (Shadows)")
	_glow_check = _add_check_row(grid, "Efek Cahaya (Glow)")
	_sens_slider = _add_slider_row(grid, "Sensitivitas Kamera", 0.3, 2.5, 0.1)
	_invert_check = _add_check_row(grid, "Balik Sumbu Y Kamera")

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	var save_btn: Button = Button.new()
	save_btn.text = "Simpan & Tutup"
	save_btn.custom_minimum_size = Vector2(180, 42)
	StarlightThemeHelper.style_button(save_btn, StarlightThemeHelper.CTA_GREEN, StarlightThemeHelper.CTA_GREEN_HOVER, Color("#2E8B45"))
	save_btn.pressed.connect(_on_save_pressed)
	btn_row.add_child(save_btn)

	var cancel_btn: Button = Button.new()
	cancel_btn.text = "Batal"
	cancel_btn.custom_minimum_size = Vector2(130, 42)
	StarlightThemeHelper.style_button(cancel_btn, Color("#8A95A5"), Color("#9EA9B8"), Color("#566070"))
	cancel_btn.pressed.connect(_on_cancel_pressed)
	btn_row.add_child(cancel_btn)


func _make_label(txt: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_LIGHT)
	lbl.add_theme_font_size_override("font_size", 15)
	return lbl


func _add_slider_row(grid: GridContainer, label_text: String, min_v: float, max_v: float, step_v: float) -> HSlider:
	grid.add_child(_make_label(label_text))
	var sl: HSlider = HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(220, 24)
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
