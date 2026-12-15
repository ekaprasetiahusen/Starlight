class_name StarlightThemeHelper
extends RefCounted

# Celestia Luna pastel color tokens (04_UI_UX_AND_FIGMA_SPEC.md Section 1.1)
const SKY_PRIMARY: Color = Color("#5AB2E8")
const SKY_DARK: Color = Color("#2B6EA3")
const CREAM_SURFACE: Color = Color("#FDF6E3")
const CREAM_CARD: Color = Color("#F4E8CC")
const GOLD_BORDER: Color = Color("#D4A54A")
const GOLD_BRIGHT: Color = Color("#FFD859")
const INK_DARK: Color = Color("#3A2E25")
const HP_RED: Color = Color("#E64C4C")
const MP_BLUE: Color = Color("#3B9EFF")
const EXP_GOLD: Color = Color("#F2B830")
const CTA_GREEN: Color = Color("#4EC96B")
const CTA_GREEN_HOVER: Color = Color("#62DC7E")
const BOSS_PURPLE: Color = Color("#6F42C1")
const DARK_GLASS: Color = Color(0.08, 0.11, 0.18, 0.78)


static func make_panel_style(
	bg: Color = CREAM_SURFACE,
	border: Color = GOLD_BORDER,
	radius: int = 12,
	border_w: int = 3,
	pad: int = 14
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.25)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func style_button(
	btn: Button,
	bg: Color = SKY_PRIMARY,
	hover: Color = Color("#72C4F5"),
	border: Color = SKY_DARK,
	text_col: Color = Color.WHITE,
	radius: int = 10
) -> void:
	var n: StyleBoxFlat = make_panel_style(bg, border, radius, 2, 10)
	var h: StyleBoxFlat = make_panel_style(hover, GOLD_BRIGHT, radius, 2, 10)
	var p: StyleBoxFlat = make_panel_style(bg.darkened(0.15), border, radius, 2, 10)
	var d: StyleBoxFlat = make_panel_style(Color(0.55, 0.58, 0.62, 0.75), Color(0.4, 0.42, 0.45), radius, 2, 10)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.88, 0.88, 0.90, 0.8))


static func style_progress_bar(bar: ProgressBar, fill_color: Color, bg_color: Color = Color(0.12, 0.14, 0.20, 0.9)) -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.border_color = GOLD_BORDER
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(5)

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(4)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false
