class_name StarlightThemeHelper
extends RefCounted

# Official Theme: Starlight Astral Royal (Midnight Sapphire + Starlight Gold + Crystal Cyan)
# Matches the official Starlight Tales crescent-moon & blue star-crystal logo!
const SKY_PRIMARY: Color = Color("#2A6DB8")
const SKY_DARK: Color = Color("#16396B")
const CRYSTAL_CYAN: Color = Color("#57D7FF")
const ROYAL_SURFACE: Color = Color(0.055, 0.106, 0.216, 0.94)
const ROYAL_CARD: Color = Color(0.094, 0.173, 0.333, 0.95)
const ROYAL_HEADER: Color = Color(0.114, 0.227, 0.435, 0.96)
const CREAM_SURFACE: Color = ROYAL_SURFACE
const CREAM_CARD: Color = ROYAL_CARD
const GOLD_BORDER: Color = Color("#D9B058")
const GOLD_BRIGHT: Color = Color("#FFD859")
const INK_DARK: Color = Color("#1B140A")
const TEXT_LIGHT: Color = Color("#F4F8FF")
const TEXT_SUB: Color = Color("#B8D2F2")
const HP_RED: Color = Color("#E84A5F")
const MP_BLUE: Color = Color("#3FA9FF")
const EXP_GOLD: Color = Color("#F6C344")
const CTA_GREEN: Color = Color("#2FA866")
const CTA_GREEN_HOVER: Color = Color("#3EC67A")
const BOSS_PURPLE: Color = Color("#8B5CF6")
const DARK_GLASS: Color = Color(0.045, 0.085, 0.180, 0.86)


static func make_panel_style(
	bg: Color = ROYAL_SURFACE,
	border: Color = GOLD_BORDER,
	radius: int = 12,
	border_w: int = 2,
	pad: int = 14
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0.01, 0.03, 0.09, 0.48)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func make_header_style(radius: int = 10, pad: int = 10) -> StyleBoxFlat:
	return make_panel_style(ROYAL_HEADER, GOLD_BORDER, radius, 2, pad)


static func style_button(
	btn: Button,
	bg: Color = SKY_PRIMARY,
	hover: Color = Color("#3C88DB"),
	border: Color = GOLD_BORDER,
	text_col: Color = TEXT_LIGHT,
	radius: int = 10
) -> void:
	var n: StyleBoxFlat = make_panel_style(bg, border, radius, 2, 9)
	var h: StyleBoxFlat = make_panel_style(hover, GOLD_BRIGHT, radius, 2, 9)
	var p: StyleBoxFlat = make_panel_style(bg.darkened(0.18), CRYSTAL_CYAN, radius, 2, 9)
	var d: StyleBoxFlat = make_panel_style(Color(0.18, 0.22, 0.30, 0.72), Color(0.32, 0.36, 0.46), radius, 2, 9)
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
	var n: StyleBoxFlat = make_panel_style(Color(0.04, 0.08, 0.17, 0.96), GOLD_BORDER, 8, 2, 7)
	var f: StyleBoxFlat = make_panel_style(Color(0.06, 0.12, 0.25, 0.98), CRYSTAL_CYAN, 8, 2, 7)
	le.add_theme_stylebox_override("normal", n)
	le.add_theme_stylebox_override("focus", f)
	le.add_theme_color_override("font_color", TEXT_LIGHT)
	le.add_theme_color_override("font_placeholder_color", TEXT_SUB)
	le.add_theme_color_override("caret_color", GOLD_BRIGHT)


static func style_option_button(ob: OptionButton, radius: int = 8) -> void:
	style_button(ob, ROYAL_CARD, Color("#243F78"), GOLD_BORDER, TEXT_LIGHT, radius)
	var pop: PopupMenu = ob.get_popup()
	if pop != null:
		pop.add_theme_stylebox_override("panel", make_panel_style(ROYAL_SURFACE, GOLD_BORDER, 8, 2, 6))
		pop.add_theme_stylebox_override("hover", make_panel_style(SKY_PRIMARY, CRYSTAL_CYAN, 6, 1, 4))
		pop.add_theme_color_override("font_color", TEXT_LIGHT)
		pop.add_theme_color_override("font_hover_color", GOLD_BRIGHT)


static func style_slider(sl: HSlider) -> void:
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color(0.04, 0.07, 0.16, 0.95)
	track.border_color = GOLD_BORDER
	track.set_border_width_all(1)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = CRYSTAL_CYAN
	fill.set_corner_radius_all(4)

	var fill_hi: StyleBoxFlat = StyleBoxFlat.new()
	fill_hi.bg_color = GOLD_BRIGHT
	fill_hi.set_corner_radius_all(4)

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
