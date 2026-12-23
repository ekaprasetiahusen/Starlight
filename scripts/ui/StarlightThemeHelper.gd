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
