extends Control
class_name InGameMenuController

signal closed()

var _active_tab: String = "character"
var _tab_buttons: Dictionary = {}
var _content_box: VBoxContainer
var _ribbon_lbl: Label
var _status_lbl: Label
var _use_protection: bool = true
# Tab Quest & Pet kini membuka modal mandiri (QuestLogModal / PetModal) lewat HUD.
const TAB_MODAL_REDIRECT: Dictionary = {"quest": "quest_log", "pet": "pet", "stats": "stats"}

const TAB_META: Array[Dictionary] = [
	{"id": "character", "label": "Karakter", "icon": "character", "title": "Status Karakter & Perlengkapan"},
	{"id": "quest",     "label": "Quest",    "icon": "quest",     "title": "Buku Quest (Main • Side • Harian)"},
	{"id": "pet",       "label": "Pet",      "icon": "pet",       "title": "Pet & Mount Universal"},
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_view()


func open_tab(tab_id: String) -> void:
	# Bag & forge moved to the unified "Karakter & Tas" window (EquipmentModalController)
	if tab_id in ["bag", "forge"]:
		EventBus.character_bag_requested.emit(2 if tab_id == "forge" else 0)
		tab_id = "character"
	_active_tab = tab_id
	if _content_box != null:
		_refresh_view()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			_close()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.13, 0.68)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(880, 560)
	panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(16))
	center.add_child(panel)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	# Ribbon Header + Close
	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", StarlightThemeHelper.make_header_style(14, 8))
	root_v.add_child(hdr)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hdr.add_child(hb)

	_ribbon_lbl = Label.new()
	_ribbon_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ribbon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ribbon_lbl.add_theme_font_size_override("font_size", 19)
	_ribbon_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	hb.add_child(_ribbon_lbl)

	var close_top: Button = Button.new()
	close_top.text = "Tutup"
	close_top.custom_minimum_size = Vector2(96, 34)
	close_top.add_theme_font_size_override("font_size", 12)
	StarlightThemeHelper.style_game_button(close_top, "subtle", "exit", 18, 10)
	close_top.pressed.connect(_close)
	hb.add_child(close_top)

	# 5 Tactile Icon Tabs
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_v.add_child(tab_row)

	for tm: Dictionary in TAB_META:
		var tb: Button = Button.new()
		tb.text = String(tm["label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 42)
		tb.add_theme_font_size_override("font_size", 13)
		tb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_active_tab = String(tm["id"])
			_refresh_view()
		)
		tab_row.add_child(tb)
		_tab_buttons[String(tm["id"])] = tb

	# Scrollable Content Card
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_box)

	# Footer status strip
	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 12)
	_status_lbl.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	root_v.add_child(_status_lbl)


func _refresh_view() -> void:
	for tm: Dictionary in TAB_META:
		var tid: String = String(tm["id"])
		var tb: Button = _tab_buttons[tid] as Button
		var active: bool = (tid == _active_tab)
		StarlightThemeHelper.style_game_button(tb, "selected" if active else "royal", String(tm["icon"]), 24, 11)
		if active:
			_ribbon_lbl.text = String(tm["title"])

	for ch: Node in _content_box.get_children():
		ch.queue_free()

	var p: Dictionary = GameState.player
	_status_lbl.text = "%s • Lv.%d • Gold: %d G • Starlight Coins: %d SC • Guild Rank %s" % [
		String(p.get("name", "Hero")), int(p.get("level", 1)),
		int(p.get("gold", 0)), int(p.get("starlight_coins", 0)), String(p.get("guild_rank", "F"))
	]

	if TAB_MODAL_REDIRECT.has(_active_tab):
		_redirect_to_modal(String(TAB_MODAL_REDIRECT[_active_tab]))
		return
	_build_character_tab()


# Buka modal progres mandiri lewat HUD lalu tutup menu ini (juga melepas Menu Jeda bila dibuka dari sana).
func _redirect_to_modal(modal_id: String) -> void:
	var parent_node: Node = get_parent()
	if parent_node is PauseModalController and (parent_node as PauseModalController).visible:
		(parent_node as PauseModalController).toggle_pause()
	EventBus.call_deferred("emit_signal", "ui_modal_requested", modal_id)
	_close()


func _build_character_tab() -> void:
	var p: Dictionary = GameState.player
	var jid: String = String(p.get("job_id", "fighter"))
	var jd: JobData = DataRegistry.get_job(jid)
	var jname: String = jd.display_name if jd != null else jid.capitalize()
	var app: Dictionary = p.get("appearance", {}) as Dictionary
	var enh: int = int(app.get("weapon_enhance", 0))

	var cols: HBoxContainer = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	_content_box.add_child(cols)

	# Left: Identity & Stats Card
	var stats_card: PanelContainer = PanelContainer.new()
	stats_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(true, 14))
	cols.add_child(stats_card)

	var sv: VBoxContainer = VBoxContainer.new()
	sv.add_theme_constant_override("separation", 7)
	stats_card.add_child(sv)

	sv.add_child(_gold_title("%s — Lv.%d %s" % [String(p.get("name", "Hero")), int(p.get("level", 1)), jname]))
	if jd != null:
		sv.add_child(_sub_text("Passive: %s — %s" % [jd.passive_name, jd.role_summary]))

	var stat_grid: GridContainer = GridContainer.new()
	stat_grid.columns = 2
	stat_grid.add_theme_constant_override("h_separation", 14)
	stat_grid.add_theme_constant_override("v_separation", 6)
	sv.add_child(stat_grid)

	var cs: Dictionary = GameState.get_computed_stats()
	var stat_rows: Array[Array] = [
		["HP Maksimum", "%d / %d" % [int(p.get("hp", 100)), int(cs.get("max_hp", 250))]],
		["MP Maksimum", "%d / %d" % [int(p.get("mp", 50)), int(cs.get("max_mp", 130))]],
		["STR (Fisik)", str(int(cs.get("str", p.get("stats", {}).get("str", 5))))],
		["AGI (Cepat)", str(int(cs.get("agi", p.get("stats", {}).get("agi", 5))))],
		["INT (Sihir)", str(int(cs.get("int", p.get("stats", {}).get("int", 5))))],
		["VIT (Tahan)", str(int(cs.get("vit", p.get("stats", {}).get("vit", 5))))],
	]
	for sr: Array in stat_rows:
		var k_l: Label = Label.new()
		k_l.text = String(sr[0])
		k_l.add_theme_font_size_override("font_size", 13)
		k_l.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
		stat_grid.add_child(k_l)
		var v_l: Label = Label.new()
		v_l.text = String(sr[1])
		v_l.add_theme_font_size_override("font_size", 14)
		v_l.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
		stat_grid.add_child(v_l)

	# Right: Equipment & Hotbar Skills Card
	var eq_card: PanelContainer = PanelContainer.new()
	eq_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eq_card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(false, 14))
	cols.add_child(eq_card)

	var ev: VBoxContainer = VBoxContainer.new()
	ev.add_theme_constant_override("separation", 8)
	eq_card.add_child(ev)

	ev.add_child(_gold_title("Perlengkapan & Skill Aktif"))
	var w_lbl: String = "%s +%d" % [jd.weapon_type.capitalize() if jd != null else "Senjata", enh]
	ev.add_child(_sub_text("Senjata: %s\nKepala: %s\nPunggung: %s" % [
		w_lbl,
		String(app.get("head_accessory", "")).get_file().get_basename() if not String(app.get("head_accessory", "")).is_empty() else "Tanpa Topi",
		String(app.get("back_accessory", "")).get_file().get_basename() if not String(app.get("back_accessory", "")).is_empty() else "Tanpa Sayap",
	]))

	var sk_row: HBoxContainer = HBoxContainer.new()
	sk_row.add_theme_constant_override("separation", 8)
	ev.add_child(sk_row)
	var hb_ids: Array = p.get("hotbar", []) as Array
	for sid_v: Variant in hb_ids:
		var sd: SkillData = DataRegistry.get_skill(String(sid_v))
		if sd != null:
			var ic_frame: PanelContainer = PanelContainer.new()
			ic_frame.custom_minimum_size = Vector2(46, 46)
			ic_frame.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(true, 3))
			var tr: TextureRect = TextureRect.new()
			tr.texture = sd.get_icon_texture()
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.tooltip_text = "%s (MP %d)" % [sd.display_name, sd.mp_cost]
			ic_frame.add_child(tr)
			sk_row.add_child(ic_frame)

	var go_forge: Button = Button.new()
	go_forge.text = "Buka Karakter & Tas / Tempa"
	go_forge.custom_minimum_size = Vector2(0, 38)
	StarlightThemeHelper.style_game_button(go_forge, "hero", "forge", 22, 11)
	go_forge.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		EventBus.character_bag_requested.emit(2)
		_close()
	)
	ev.add_child(go_forge)

	var free_pts: int = int(p.get("stat_points", 0))
	var go_stats: Button = Button.new()
	go_stats.text = "Bagi Stat & Naik Job [K]" + (" (%d poin)" % free_pts if free_pts > 0 else "")
	go_stats.custom_minimum_size = Vector2(0, 38)
	StarlightThemeHelper.style_game_button(go_stats, "royal", "skill", 22, 11)
	go_stats.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_redirect_to_modal("stats")
	)
	ev.add_child(go_stats)


func _gold_title(txt: String) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	return l


func _sub_text(txt: String) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
	return l


func _close() -> void:
	AudioManager.play_ui_click()
	closed.emit()
	queue_free()
