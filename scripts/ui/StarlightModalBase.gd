extends Control
class_name StarlightModalBase

# Kerangka modal mandiri bertema Astral Royal untuk Buku Quest, Status, Job Master, Pet & Dialog NPC.
# Modal-modal ini sengaja berdiri sendiri (tidak menyentuh InGameMenu) sampai rombakan Inventory/Equipment selesai.

signal modal_closed()

var modal_title: String = "Starlight"
var modal_icon: String = ""
var modal_hotkey: String = ""
var modal_size: Vector2 = Vector2(860, 560)
var use_scroll: bool = true

var _panel: PanelContainer
var _title_lbl: Label
var _right_lbl: Label
var content: VBoxContainer
var _refresh_queued: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_frame()
	_build_content()
	_connect_refresh_signals()
	_set_ui_modal_flag(true)
	refresh()


func _exit_tree() -> void:
	_set_ui_modal_flag(false)


# Selaras dengan flag GameState.ui_modal_open (bila tersedia) agar klik di modal tidak memicu serangan.
func _set_ui_modal_flag(open: bool) -> void:
	if GameState.get("ui_modal_open") != null:
		GameState.set("ui_modal_open", open)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()


func close_modal() -> void:
	AudioManager.play_ui_click()
	modal_closed.emit()
	queue_free()


func set_title(t: String, right_text: String = "") -> void:
	modal_title = t
	if _title_lbl != null:
		_title_lbl.text = t
	if _right_lbl != null and not right_text.is_empty():
		_right_lbl.text = right_text


func _build_frame() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.13, 0.62)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = modal_size
	_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(16))
	center.add_child(_panel)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	_panel.add_child(root_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", StarlightThemeHelper.make_header_style(14, 8))
	root_v.add_child(hdr)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hdr.add_child(hb)

	var tex: Texture2D = StarlightThemeHelper.load_menu_icon(modal_icon)
	if tex != null:
		var ic: TextureRect = TextureRect.new()
		ic.texture = tex
		ic.custom_minimum_size = Vector2(28, 28)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(ic)

	_title_lbl = Label.new()
	_title_lbl.text = modal_title
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 19)
	_title_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	hb.add_child(_title_lbl)

	_right_lbl = Label.new()
	_right_lbl.text = modal_hotkey
	_right_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_right_lbl.add_theme_font_size_override("font_size", 13)
	_right_lbl.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	hb.add_child(_right_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "Tutup"
	close_btn.custom_minimum_size = Vector2(92, 34)
	StarlightThemeHelper.style_game_button(close_btn, "exit", "exit", 18, 9)
	close_btn.pressed.connect(close_modal)
	hb.add_child(close_btn)

	if use_scroll:
		var scroll: ScrollContainer = ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.custom_minimum_size = Vector2(0, modal_size.y - 90.0)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		root_v.add_child(scroll)
		content = VBoxContainer.new()
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_theme_constant_override("separation", 8)
		scroll.add_child(content)
	else:
		content = VBoxContainer.new()
		content.size_flags_vertical = Control.SIZE_EXPAND_FILL
		content.add_theme_constant_override("separation", 8)
		root_v.add_child(content)


# --- Hooks untuk subclass ---
func _build_content() -> void:
	pass


func _refresh() -> void:
	pass


func _connect_refresh_signals() -> void:
	EventBus.player_stats_changed.connect(queue_refresh)
	EventBus.inventory_changed.connect(queue_refresh)
	EventBus.quest_updated.connect(_on_quest_updated_refresh)
	EventBus.pet_updated.connect(_on_pet_updated_refresh)


func _on_quest_updated_refresh(_qid: String) -> void:
	queue_refresh()


func _on_pet_updated_refresh(_st: Dictionary) -> void:
	queue_refresh()


func refresh() -> void:
	_refresh_queued = false
	if is_instance_valid(content):
		_refresh()


func queue_refresh() -> void:
	if _refresh_queued or not is_inside_tree():
		return
	_refresh_queued = true
	call_deferred("refresh")


# --- Helper UI ---
static func clear_children(node: Node) -> void:
	if node == null:
		return
	for ch: Node in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


static func make_label(text: String, font_size: int = 13, color: Color = StarlightThemeHelper.TEXT_LIGHT, wrap: bool = true) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func make_button(text: String, variant: String = "royal", icon_id: String = "", min_w: float = 0.0) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 34)
	b.add_theme_font_size_override("font_size", 13)
	StarlightThemeHelper.style_game_button(b, variant, icon_id, 18, 9)
	return b


static func make_card(gold_accent: bool = false) -> PanelContainer:
	var c: PanelContainer = PanelContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(gold_accent, 10))
	return c


static func make_bar(value: float, max_value: float, fill: Color, text: String, height: float = 16.0) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	bar.max_value = maxf(1.0, max_value)
	bar.value = clampf(value, 0.0, bar.max_value)
	StarlightThemeHelper.style_progress_bar(bar, fill)
	var l: Label = Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text = text
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color.WHITE)
	bar.add_child(l)
	return bar


func toast(msg: String) -> void:
	EventBus.ui_toast_requested.emit(msg)


func get_player_node() -> Node3D:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("player") as Node3D


func spawn_fx_at_player(scene_path: String) -> void:
	var p: Node3D = get_player_node()
	if p == null or not ResourceLoader.exists(scene_path):
		return
	var fx: Node3D = (load(scene_path) as PackedScene).instantiate() as Node3D
	if fx == null:
		return
	p.get_parent().add_child(fx)
	fx.global_position = p.global_position
