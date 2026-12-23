class_name StarlightThemeHelper
extends RefCounted

# Official Theme: Starlight Royal Crest (Sculpted Celestial Sapphire + Starlight Gold + Crystal Sky)
# Unified, tactile Fantasy RPG menu system — NO rainbow button clutter, crisp custom medallion icons!
const SKY_PRIMARY: Color = Color("#244985")
const SKY_DARK: Color = Color("#142A54")
const CRYSTAL_CYAN: Color = Color("#74DCFF")
const ROYAL_SURFACE: Color = Color(0.055, 0.106, 0.220, 0.95)
const ROYAL_CARD: Color = Color(0.082, 0.155, 0.305, 0.94)
const ROYAL_HEADER: Color = Color(0.120, 0.235, 0.455, 0.97)
const CREAM_SURFACE: Color = ROYAL_SURFACE
const CREAM_CARD: Color = ROYAL_CARD
const GOLD_BORDER: Color = Color("#D9AE54")
const GOLD_BRIGHT: Color = Color("#FFE082")
const GOLD_DEEP_BEVEL: Color = Color("#875E15")
const INK_DARK: Color = Color("#171005")
const TEXT_LIGHT: Color = Color("#F4F8FF")
const TEXT_SUB: Color = Color("#A8C2E6")
const HP_RED: Color = Color("#E84A5F")
const MP_BLUE: Color = Color("#3FA9FF")
const EXP_GOLD: Color = Color("#F6C344")
const CTA_GREEN: Color = Color("#2FA866")
const CTA_GREEN_HOVER: Color = Color("#3EC67A")
const BOSS_PURPLE: Color = Color("#8B5CF6")
const DARK_GLASS: Color = Color(0.045, 0.088, 0.188, 0.88)

# 4 Standardized Non-Rainbow Game Button Palettes
const BTN_HERO_BG: Color = Color("#E7BD55")
const BTN_HERO_HOVER: Color = Color("#F7D47A")
const BTN_ROYAL_BG: Color = Color("#1D3769")
const BTN_ROYAL_HOVER: Color = Color("#2A4E91")
const BTN_SELECTED_BG: Color = Color("#2B5299")
const BTN_SUBTLE_BG: Color = Color("#142340")
const BTN_SUBTLE_HOVER: Color = Color("#1E345E")
const BTN_EXIT_BG: Color = Color("#291C32")
const BTN_EXIT_HOVER: Color = Color("#542437")
const BTN_EXIT_BORDER: Color = Color("#C9687C")
const BTN_EXIT_TEXT: Color = Color("#F4BCC8")


static func load_menu_icon(icon_id: String) -> Texture2D:
	if icon_id.is_empty():
		return null
	var p: String = "res://assets/ui/icons/menu_%s.png" % icon_id
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


static func load_hair_orb(orb_id: String) -> Texture2D:
	if orb_id.is_empty():
		return null
	var p: String = "res://assets/ui/icons/orb_%s.png" % orb_id
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


static func make_panel_style(
	bg: Color = ROYAL_SURFACE,
	border: Color = GOLD_BORDER,
	radius: int = 14,
	border_w: int = 2,
	pad: int = 14
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_bottom = border_w + 1
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0.01, 0.025, 0.08, 0.56)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 5)
	return sb


static func make_rpg_window_style(pad: int = 16) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = ROYAL_SURFACE
	sb.border_color = GOLD_BORDER
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0.01, 0.025, 0.08, 0.68)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 6)
	return sb


static func make_rpg_card_style(gold_accent: bool = false, pad: int = 11) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.050, 0.098, 0.205, 0.92)
	sb.border_color = Color(0.85, 0.68, 0.33, 0.72) if gold_accent else Color(0.45, 0.62, 0.88, 0.36)
	sb.set_border_width_all(1 if not gold_accent else 2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(pad)
	return sb


static func make_header_style(radius: int = 14, pad: int = 10) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = ROYAL_HEADER
	sb.border_color = GOLD_BRIGHT
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0.01, 0.03, 0.09, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func make_ribbon_header(title_text: String, icon_id: String = "", right_text: String = "") -> PanelContainer:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", make_header_style(14, 8))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	bar.add_child(hb)

	var tex: Texture2D = load_menu_icon(icon_id)
	if tex != null:
		var ic: TextureRect = TextureRect.new()
		ic.texture = tex
		ic.custom_minimum_size = Vector2(28, 28)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(ic)

	var lbl: Label = Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", GOLD_BRIGHT)
	hb.add_child(lbl)

	if not right_text.is_empty():
		var rlbl: Label = Label.new()
		rlbl.text = right_text
		rlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rlbl.add_theme_font_size_override("font_size", 13)
		rlbl.add_theme_color_override("font_color", CRYSTAL_CYAN)
		hb.add_child(rlbl)
	return bar


static func make_bevel_style(
	bg: Color,
	border: Color,
	radius: int = 12,
	pad_h: int = 12,
	pad_v: int = 8,
	bottom_bevel: int = 4
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = bottom_bevel
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0.01, 0.025, 0.08, 0.42)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func style_game_button(
	btn: Button,
	variant: String = "royal",
	icon_id: String = "",
	icon_px: int = 26,
	radius: int = 12
) -> void:
	var bg: Color = BTN_ROYAL_BG
	var hov: Color = BTN_ROYAL_HOVER
	var bdr: Color = Color(0.55, 0.72, 0.95, 0.58)
	var bdr_hov: Color = GOLD_BRIGHT
	var txt: Color = TEXT_LIGHT
	var txt_hov: Color = Color.WHITE

	match variant:
		"hero":
			bg = BTN_HERO_BG
			hov = BTN_HERO_HOVER
			bdr = Color("#FFF0BC")
			bdr_hov = Color("#FFF7D6")
			txt = INK_DARK
			txt_hov = INK_DARK
		"selected":
			bg = BTN_SELECTED_BG
			hov = BTN_SELECTED_BG.lightened(0.08)
			bdr = GOLD_BRIGHT
			bdr_hov = GOLD_BRIGHT
			txt = GOLD_BRIGHT
			txt_hov = Color("#FFF4C2")
		"subtle":
			bg = BTN_SUBTLE_BG
			hov = BTN_SUBTLE_HOVER
			bdr = Color(0.44, 0.56, 0.76, 0.42)
			bdr_hov = Color(0.76, 0.85, 0.98, 0.85)
			txt = TEXT_SUB
			txt_hov = Color.WHITE
		"exit":
			bg = BTN_EXIT_BG
			hov = BTN_EXIT_HOVER
			bdr = BTN_EXIT_BORDER
			bdr_hov = Color("#F596A8")
			txt = BTN_EXIT_TEXT
			txt_hov = Color.WHITE
		_:
			pass

	var n: StyleBoxFlat = make_bevel_style(bg, bdr, radius, 12, 7, 4)
	var h: StyleBoxFlat = make_bevel_style(hov, bdr_hov, radius, 12, 7, 4)
	var p: StyleBoxFlat = make_bevel_style(bg.darkened(0.14), CRYSTAL_CYAN, radius, 12, 8, 2)
	var d: StyleBoxFlat = make_bevel_style(Color(0.12, 0.16, 0.24, 0.72), Color(0.28, 0.34, 0.46), radius, 12, 7, 2)

	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", txt)
	btn.add_theme_color_override("font_hover_color", txt_hov)
	btn.add_theme_color_override("font_pressed_color", txt_hov)
	btn.add_theme_color_override("font_disabled_color", Color(0.56, 0.63, 0.74, 0.82))

	if not icon_id.is_empty():
		var tex: Texture2D = load_menu_icon(icon_id)
		if tex != null:
			btn.icon = tex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", icon_px)
			btn.add_theme_constant_override("h_separation", 10)


static func style_icon_dock_button(btn: Button, icon_id: String, label_text: String, selected: bool = false) -> void:
	btn.text = label_text
	btn.custom_minimum_size = Vector2(64, 54)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn.add_theme_font_size_override("font_size", 10)
	style_game_button(btn, "selected" if selected else "royal", icon_id, 26, 12)
	var n: StyleBoxFlat = btn.get_theme_stylebox("normal") as StyleBoxFlat
	if n != null:
		n.content_margin_left = 4
		n.content_margin_right = 4
		n.content_margin_top = 5
		n.content_margin_bottom = 4
	var h: StyleBoxFlat = btn.get_theme_stylebox("hover") as StyleBoxFlat
	if h != null:
		h.content_margin_left = 4
		h.content_margin_right = 4
		h.content_margin_top = 5
		h.content_margin_bottom = 4


static func style_button(
	btn: Button,
	bg: Color = BTN_ROYAL_BG,
	hover: Color = BTN_ROYAL_HOVER,
	border: Color = GOLD_BORDER,
	text_col: Color = TEXT_LIGHT,
	radius: int = 11
) -> void:
	var n: StyleBoxFlat = make_bevel_style(bg, border, radius, 10, 7, 3)
	var h: StyleBoxFlat = make_bevel_style(hover, GOLD_BRIGHT, radius, 10, 7, 3)
	var p: StyleBoxFlat = make_bevel_style(bg.darkened(0.16), CRYSTAL_CYAN, radius, 10, 8, 2)
	var d: StyleBoxFlat = make_bevel_style(Color(0.16, 0.20, 0.28, 0.72), Color(0.32, 0.36, 0.46), radius, 10, 7, 2)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.68, 0.78, 0.85))


static func style_progress_bar(bar: ProgressBar, fill_color: Color, bg_color: Color = Color(0.04, 0.07, 0.15, 0.92)) -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.border_color = GOLD_BORDER
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(6)

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(5)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false


static func style_line_edit(le: LineEdit) -> void:
	var n: StyleBoxFlat = make_panel_style(Color(0.04, 0.08, 0.17, 0.96), GOLD_BORDER, 10, 2, 7)
	var f: StyleBoxFlat = make_panel_style(Color(0.06, 0.12, 0.25, 0.98), CRYSTAL_CYAN, 10, 2, 7)
	le.add_theme_stylebox_override("normal", n)
	le.add_theme_stylebox_override("focus", f)
	le.add_theme_color_override("font_color", TEXT_LIGHT)
	le.add_theme_color_override("font_placeholder_color", TEXT_SUB)
	le.add_theme_color_override("caret_color", GOLD_BRIGHT)


static func style_option_button(ob: OptionButton, radius: int = 10) -> void:
	style_game_button(ob, "royal", "", 20, radius)
	var pop: PopupMenu = ob.get_popup()
	if pop != null:
		pop.add_theme_stylebox_override("panel", make_panel_style(ROYAL_SURFACE, GOLD_BORDER, 10, 2, 6))
		pop.add_theme_stylebox_override("hover", make_panel_style(BTN_ROYAL_HOVER, GOLD_BRIGHT, 6, 1, 4))
		pop.add_theme_color_override("font_color", TEXT_LIGHT)
		pop.add_theme_color_override("font_hover_color", GOLD_BRIGHT)


static func style_slider(sl: HSlider) -> void:
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color(0.04, 0.07, 0.16, 0.95)
	track.border_color = GOLD_BORDER
	track.set_border_width_all(1)
	track.set_corner_radius_all(5)
	track.content_margin_top = 4
	track.content_margin_bottom = 4

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = CRYSTAL_CYAN
	fill.set_corner_radius_all(5)

	var fill_hi: StyleBoxFlat = StyleBoxFlat.new()
	fill_hi.bg_color = GOLD_BRIGHT
	fill_hi.set_corner_radius_all(5)

	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill_hi)


static func style_check_button(cb: CheckButton) -> void:
	cb.add_theme_color_override("font_color", TEXT_LIGHT)
	cb.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	cb.add_theme_color_override("font_pressed_color", CRYSTAL_CYAN)


static func make_left_vignette(width: int = 560) -> TextureRect:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.025, 0.055, 0.140, 0.78))
	grad.set_color(1, Color(0.025, 0.055, 0.140, 0.0))
	var gt: GradientTexture2D = GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 8
	gt.fill_from = Vector2(0.0, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)

	var tr: TextureRect = TextureRect.new()
	tr.texture = gt
	tr.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	tr.offset_right = width
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
