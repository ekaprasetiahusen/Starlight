extends Control
class_name EquipmentModalController

## "Karakter & Tas" — the single Character / Equipment / Bag window of Starlight Tales.
## [I] and [E] open this same window (the old InGameMenu "Tas" tab now routes here too).
## Tabs: Perlengkapan (3D paperdoll + 60-cell bag grid + detail), Toko Gear (icon card grid),
## Tempa (enhance forge using GameState.enhance_equipped_slot as the only enhance system).
## Theme: Starlight Royal Crest (StarlightThemeHelper) + item icons from tools/build_item_icons.py.

const TAB_GEAR: int = 0
const TAB_SHOP: int = 1
const TAB_FORGE: int = 2

const WINDOW_SIZE: Vector2 = Vector2(1180, 640)
const BAG_CELL: int = 64
const DOLL_CELL: int = 72

const SLOT_LABELS: Dictionary = {
	"weapon": "Senjata", "offhand": "Offhand", "head": "Kepala", "body": "Badan",
	"pants": "Celana", "hands": "Tangan", "accessory_1": "Aksesori 1", "accessory_2": "Aksesori 2",
}
const LEFT_SLOTS: Array[String] = ["head", "body", "pants", "hands"]
const RIGHT_SLOTS: Array[String] = ["weapon", "offhand", "accessory_1", "accessory_2"]
const FORGE_ORDER: Array[String] = ["weapon", "offhand", "head", "body", "pants", "hands", "accessory_1", "accessory_2"]
const TIER_LEVELS: Array[int] = [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100]
const RARITY_RANK: Dictionary = {"common": 0, "uncommon": 1, "rare": 2, "epic": 3, "legendary": 4}
const RARITY_LABEL: Dictionary = {"common": "Common", "uncommon": "Uncommon", "rare": "Rare", "epic": "Epic", "legendary": "Legendary"}
const JOB_LABEL: Dictionary = {"fighter": "Fighter", "mage": "Mage", "rogue": "Rogue", "all": "Semua Job"}
const FILTERS: Array = [
	["all", "Semua", "filter_all"],
	["weapon", "Senjata", "filter_weapon"],
	["armor", "Armor", "filter_armor"],
	["accessory", "Aksesori", "filter_accessory"],
	["material", "Material", "filter_material"],
	["consumable", "Konsumsi", "filter_consumable"],
]
const SORT_LABELS: Array[String] = ["Rarity", "Level", "Baru"]
# key, label, is_percent
const GEAR_STATS: Array = [
	["patk", "P.ATK", false], ["matk", "M.ATK", false], ["def", "DEF", false],
	["max_hp", "HP", false], ["max_mp", "MP", false],
	["str", "STR", false], ["agi", "AGI", false], ["int", "INT", false], ["vit", "VIT", false],
	["crit_rate", "CRIT", true], ["attack_speed_pct", "ASPD", true], ["move_speed_pct", "SPD", true],
]
const TOTAL_STATS: Array = [
	["max_hp", "HP Maks"], ["max_mp", "MP Maks"], ["patk", "P.ATK"], ["matk", "M.ATK"],
	["def", "DEF"], ["crit_rate", "Kritikal"], ["str", "STR"], ["agi", "AGI"],
	["int", "INT"], ["vit", "VIT"], ["attack_speed", "Kec. Serang"], ["move_speed", "Kec. Gerak"],
]
const GREEN: Color = Color("#4ADE80")
const RED: Color = Color("#F87171")
const ENHANCE_SHADER_PATH: String = "res://assets/materials/weapon_enhance_aura.gdshader"
const AURA_SCENE_PATH: String = "res://scenes/vfx/EnhanceAuraFx.tscn"

var _tab: int = TAB_GEAR
var _filter: String = "all"
var _sort_mode: int = 0
var _selected: Dictionary = {}
var _detail_mode: String = "detail"
var _forge_slot: String = "weapon"
var _forge_use_scroll: bool = false
var _shop_level: int = 1
var _shop_job_only: bool = true
var _last_stats: Dictionary = {}
var _last_power: int = -1
var _drag_payload: Dictionary = {}
var _refresh_pending: bool = false
var _equip_signature: String = ""
var _forge_signature: String = ""

# --- widgets ---
var _window: PanelContainer
var _pages: Array[Control] = []
var _tab_buttons: Array[Button] = []
var _chip_gold: Label
var _chip_stone: Label
var _chip_scroll: Label
var _doll_cells: Dictionary = {}
var _doll_turntable: Node3D
var _doll_applier: CharacterAppearanceApplier
var _doll_dragging: bool = false
var _power_lbl: Label
var _set_icon: TextureRect
var _set_title: Label
var _set_segments: Array[Panel] = []
var _set_2pc: Label
var _set_4pc: Label
var _filter_buttons: Dictionary = {}
var _sort_ob: OptionButton
var _bag_title: Label
var _cap_lbl: Label
var _bag_panel: PanelContainer
var _bag_scroll: ScrollContainer
var _bag_grid: GridContainer
var _bag_cells: Array[Dictionary] = []
var _detail_tab_buttons: Array[Button] = []
var _detail_scroll: ScrollContainer
var _detail_box: VBoxContainer
var _stats_page: VBoxContainer
var _stat_value_lbls: Dictionary = {}
var _stats_sets_lbl: Label
var _btn_primary: Button
var _btn_forge: Button
var _btn_sell: Button
var _tooltip: PanelContainer
var _tooltip_box: VBoxContainer
var _hover_cell: Dictionary = {}
# shop
var _shop_title: Label
var _shop_chips: Array[Button] = []
var _shop_job_btn: Button
var _shop_grid: GridContainer
# forge
var _forge_cells: Dictionary = {}
var _forge_pivot: Node3D
var _forge_flash: ColorRect
var _forge_main_cell: Dictionary = {}
var _forge_aura_panel: Panel
var _forge_aura_tween: Tween
var _forge_stone_cell: Dictionary = {}
var _forge_stone_lbl: Label
var _forge_scroll_cell: Dictionary = {}
var _forge_scroll_lbl: Label
var _forge_rate_lbl: Label
var _forge_cost_lbl: Label
var _forge_btn: Button
var _forge_result_lbl: Label
var _forge_info_box: VBoxContainer
var _forge_shader_mats: Array[ShaderMaterial] = []
var _forge_aura_fx: Node3D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	EventBus.equipment_changed.connect(_queue_refresh)
	EventBus.inventory_changed.connect(_queue_refresh)
	EventBus.player_stats_changed.connect(_queue_refresh)
	EventBus.equipment_shop_requested.connect(func(_npc_name: String) -> void: open_modal(TAB_SHOP))


# ============================================================================== public API
func open_modal(tab_idx: int = TAB_GEAR) -> void:
	var was_visible: bool = visible
	visible = true
	GameState.ui_modal_open = true
	if not was_visible:
		AudioManager.play_sfx_id("ui_panel")
		var plv: int = int(GameState.player.get("level", 1))
		_shop_level = 1 if plv < 5 else mini(100, (plv / 5) * 5)
		_last_stats = {}
		_last_power = -1
		_equip_signature = ""
		_forge_signature = ""
		_window.pivot_offset = WINDOW_SIZE * 0.5
		_window.scale = Vector2(0.96, 0.96)
		_window.modulate.a = 0.0
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(_window, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_window, "modulate:a", 1.0, 0.12)
	_switch_tab(tab_idx)


func close_modal() -> void:
	if not visible:
		return
	visible = false
	GameState.ui_modal_open = false
	_hide_tooltip()
	AudioManager.play_ui_click()


func toggle_modal(tab_idx: int = TAB_GEAR) -> void:
	if visible and _tab == tab_idx:
		close_modal()
	else:
		open_modal(tab_idx)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_drag_payload = {}
		_set_drop_highlights()


func _process(delta: float) -> void:
	if not visible:
		return
	if _tooltip != null and _tooltip.visible:
		_position_tooltip()
	if _tab == TAB_FORGE and _forge_pivot != null:
		_forge_pivot.rotate_y(delta * 0.9)


# ============================================================================== skeleton
func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.10, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_window = PanelContainer.new()
	_window.custom_minimum_size = WINDOW_SIZE
	_window.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(14))
	center.add_child(_window)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	_window.add_child(root_v)

	root_v.add_child(_build_header())
	root_v.add_child(_build_tab_row())

	var body: Control = Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.clip_contents = true
	root_v.add_child(body)

	for builder: Callable in [_build_gear_page, _build_shop_page, _build_forge_page]:
		var page: Control = builder.call() as Control
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.visible = false
		body.add_child(page)
		_pages.append(page)

	_tooltip = PanelContainer.new()
	_tooltip.top_level = true
	_tooltip.z_index = 100
	_tooltip.visible = false
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color(0.035, 0.07, 0.16, 0.97), StarlightThemeHelper.GOLD_BRIGHT, 10, 2, 10))
	add_child(_tooltip)
	_tooltip_box = VBoxContainer.new()
	_tooltip_box.add_theme_constant_override("separation", 5)
	_tooltip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.add_child(_tooltip_box)


func _build_header() -> Control:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", StarlightThemeHelper.make_header_style(14, 7))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	bar.add_child(hb)

	hb.add_child(_icon_rect(StarlightThemeHelper.load_menu_icon("bag"), 32))
	var title: Label = Label.new()
	title.text = "Karakter & Tas"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	hb.add_child(title)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)

	var gold_chip: Dictionary = _make_chip(_ui_icon("coin"), "Gold")
	_chip_gold = gold_chip["label"] as Label
	hb.add_child(gold_chip["root"] as Control)
	var stone_chip: Dictionary = _make_chip(_item_icon("starlight_stone"), "Starlight Stone")
	_chip_stone = stone_chip["label"] as Label
	hb.add_child(stone_chip["root"] as Control)
	var scroll_chip: Dictionary = _make_chip(_item_icon("protection_scroll"), "Protection Scroll")
	_chip_scroll = scroll_chip["label"] as Label
	hb.add_child(scroll_chip["root"] as Control)

	var close_btn: Button = Button.new()
	close_btn.text = "Tutup"
	close_btn.custom_minimum_size = Vector2(98, 34)
	close_btn.add_theme_font_size_override("font_size", 12)
	StarlightThemeHelper.style_game_button(close_btn, "exit", "exit", 18, 10)
	close_btn.pressed.connect(close_modal)
	hb.add_child(close_btn)
	return bar


func _make_chip(tex: Texture2D, tip: String) -> Dictionary:
	var chip: PanelContainer = PanelContainer.new()
	chip.tooltip_text = tip
	chip.add_theme_stylebox_override("panel", StarlightThemeHelper.make_bevel_style(Color(0.04, 0.08, 0.17, 0.95), Color(0.85, 0.68, 0.33, 0.85), 16, 10, 3, 2))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	chip.add_child(hb)
	hb.add_child(_icon_rect(tex, 24))
	var lbl: Label = Label.new()
	lbl.custom_minimum_size = Vector2(40, 0)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_LIGHT)
	hb.add_child(lbl)
	return {"root": chip, "label": lbl}


func _build_tab_row() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var meta: Array = [["Perlengkapan", "character"], ["Toko Gear", "store"], ["Tempa", "forge"]]
	for i: int in range(meta.size()):
		var b: Button = Button.new()
		b.text = String(meta[i][0])
		b.custom_minimum_size = Vector2(176, 38)
		b.add_theme_font_size_override("font_size", 14)
		b.set_meta("icon_id", String(meta[i][1]))
		var idx: int = i
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_switch_tab(idx)
		)
		row.add_child(b)
		_tab_buttons.append(b)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var hint: Label = Label.new()
	hint.text = "[I] / [E] buka-tutup  •  [Esc] tutup"
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
	row.add_child(hint)
	return row


func _switch_tab(idx: int) -> void:
	_tab = clampi(idx, 0, 2)
	for i: int in range(_tab_buttons.size()):
		var b: Button = _tab_buttons[i]
		StarlightThemeHelper.style_game_button(b, "selected" if i == _tab else "royal", String(b.get_meta("icon_id")), 24, 11)
	for i: int in range(_pages.size()):
		_pages[i].visible = (i == _tab)
	_hide_tooltip()
	_refresh_pending = false
	_do_refresh()


func _queue_refresh() -> void:
	if not visible or _refresh_pending:
		return
	_refresh_pending = true
	call_deferred("_do_refresh")


func _do_refresh() -> void:
	_refresh_pending = false
	if not visible:
		return
	_refresh_header()
	match _tab:
		TAB_GEAR:
			_refresh_doll()
			_refresh_bag()
			_refresh_detail()
			_refresh_stats()
		TAB_SHOP:
			_refresh_shop()
		TAB_FORGE:
			_refresh_forge()


func _refresh_header() -> void:
	_chip_gold.text = _fmt_int(int(GameState.player.get("gold", 0)))
	_chip_stone.text = _fmt_int(GameState.get_item_qty("starlight_stone"))
	_chip_scroll.text = _fmt_int(GameState.get_item_qty("protection_scroll"))


# ============================================================================== PAGE 1: Perlengkapan
func _build_gear_page() -> Control:
	var page: HBoxContainer = HBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.add_child(_build_paperdoll())
	page.add_child(_build_bag_panel())
	page.add_child(_build_detail_panel())
	return page


func _build_paperdoll() -> Control:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(372, 0)
	card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(true, 10))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)

	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 10)
	row.add_child(left_col)

	var stage_wrap: PanelContainer = PanelContainer.new()
	stage_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sw_sb: StyleBoxFlat = StarlightThemeHelper.make_panel_style(Color(0.03, 0.06, 0.14, 0.9), Color(0.45, 0.62, 0.88, 0.35), 12, 1, 0)
	sw_sb.shadow_size = 0
	stage_wrap.add_theme_stylebox_override("panel", sw_sb)
	row.add_child(stage_wrap)
	stage_wrap.add_child(_build_doll_stage())

	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 10)
	row.add_child(right_col)

	for s: String in LEFT_SLOTS:
		left_col.add_child(_make_doll_slot(s))
	for s: String in RIGHT_SLOTS:
		right_col.add_child(_make_doll_slot(s))

	# Power Score
	var pw: PanelContainer = PanelContainer.new()
	pw.add_theme_stylebox_override("panel", StarlightThemeHelper.make_bevel_style(Color(0.09, 0.16, 0.32, 0.95), StarlightThemeHelper.GOLD_BORDER, 12, 12, 4, 3))
	v.add_child(pw)
	var pwh: HBoxContainer = HBoxContainer.new()
	pwh.add_theme_constant_override("separation", 8)
	pw.add_child(pwh)
	pwh.add_child(_icon_rect(_ui_icon("power"), 30))
	var pw_t: Label = Label.new()
	pw_t.text = "Power Score"
	pw_t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pw_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pw_t.add_theme_font_size_override("font_size", 14)
	pw_t.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
	pwh.add_child(pw_t)
	_power_lbl = Label.new()
	_power_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_power_lbl.add_theme_font_size_override("font_size", 26)
	_power_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	_power_lbl.add_theme_color_override("font_outline_color", Color("#2A1A04"))
	_power_lbl.add_theme_constant_override("outline_size", 4)
	pwh.add_child(_power_lbl)

	# Set Bonus
	var sb_box: VBoxContainer = VBoxContainer.new()
	sb_box.add_theme_constant_override("separation", 4)
	v.add_child(sb_box)
	var sh: HBoxContainer = HBoxContainer.new()
	sh.add_theme_constant_override("separation", 6)
	sb_box.add_child(sh)
	_set_icon = _icon_rect(_ui_icon("set_bonus"), 22)
	sh.add_child(_set_icon)
	_set_title = Label.new()
	_set_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_set_title.add_theme_font_size_override("font_size", 12)
	_set_title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	sh.add_child(_set_title)

	var seg_row: HBoxContainer = HBoxContainer.new()
	seg_row.add_theme_constant_override("separation", 3)
	sb_box.add_child(seg_row)
	for i: int in range(4):
		var seg: Panel = Panel.new()
		seg.custom_minimum_size = Vector2(0, 9)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg_row.add_child(seg)
		_set_segments.append(seg)
		if i == 1:
			seg_row.add_child(_tiny_marker("2/4"))
	seg_row.add_child(_tiny_marker("4/4"))

	_set_2pc = _wrap_label("", 11, StarlightThemeHelper.TEXT_SUB, 350)
	sb_box.add_child(_set_2pc)
	_set_4pc = _wrap_label("", 11, StarlightThemeHelper.TEXT_SUB, 350)
	sb_box.add_child(_set_4pc)
	return card


func _tiny_marker(txt: String) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	return l


func _build_doll_stage() -> Control:
	var svc: SubViewportContainer = SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(0, DOLL_CELL * 4 + 30)
	svc.mouse_default_cursor_shape = Control.CURSOR_DRAG
	svc.tooltip_text = "Seret untuk memutar karakter"
	svc.gui_input.connect(_on_doll_stage_input)

	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	svc.add_child(vp)

	var stage: Node3D = Node3D.new()
	vp.add_child(stage)
	_add_studio_lights(stage, true)

	var ped: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.62
	cyl.bottom_radius = 0.72
	cyl.height = 0.10
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Color("#172C59")
	pmat.metallic = 0.4
	pmat.roughness = 0.35
	cyl.material = pmat
	ped.mesh = cyl
	ped.position = Vector3(0, -0.05, 0)
	stage.add_child(ped)

	var ring: MeshInstance3D = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 0.60
	tor.outer_radius = 0.66
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color("#FFE082")
	rmat.emission_enabled = true
	rmat.emission = Color("#FFD36B")
	rmat.emission_energy_multiplier = 1.6
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tor.material = rmat
	ring.mesh = tor
	ring.position = Vector3(0, 0.005, 0)
	stage.add_child(ring)

	_doll_turntable = Node3D.new()
	_doll_turntable.name = "PaperdollTurntable"
	_doll_turntable.rotation_degrees = Vector3(0, 18, 0)
	stage.add_child(_doll_turntable)

	_doll_applier = CharacterAppearanceApplier.new()
	add_child(_doll_applier)

	var cam: Camera3D = Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0.0, 0.98, 3.55)
	stage.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.70, 0.0), Vector3.UP)
	return svc


func _add_studio_lights(stage: Node3D, with_env: bool) -> void:
	if with_env:
		var env_node: WorldEnvironment = WorldEnvironment.new()
		var e: Environment = Environment.new()
		e.background_mode = Environment.BG_CLEAR_COLOR
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("#CFE4FF")
		e.ambient_light_energy = 0.7
		e.glow_enabled = true
		e.glow_intensity = 0.6
		env_node.environment = e
		stage.add_child(env_node)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30.0, 28.0, 0.0)
	key.light_energy = 1.35
	key.light_color = Color("#FFF4E2")
	stage.add_child(key)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20.0, -150.0, 0.0)
	rim.light_energy = 0.95
	rim.light_color = Color("#57D7FF")
	stage.add_child(rim)
	var fill: OmniLight3D = OmniLight3D.new()
	fill.position = Vector3(-1.4, 1.3, 1.6)
	fill.light_energy = 0.6
	fill.light_color = Color("#C2DCFF")
	stage.add_child(fill)


func _on_doll_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_doll_dragging = mb.pressed
	elif event is InputEventMouseMotion and _doll_dragging and _doll_turntable != null:
		_doll_turntable.rotate_y((event as InputEventMouseMotion).relative.x * 0.012)


func _make_doll_slot(slot: String) -> Control:
	var cell: Dictionary = _make_cell(DOLL_CELL)
	var root: Panel = cell["root"] as Panel
	var payload: Dictionary = {"kind": "equipped", "slot": slot}
	_wire_cell(cell, payload)
	_doll_cells[slot] = cell
	return root


func _refresh_doll() -> void:
	var eq_map: Dictionary = GameState.player.get("equipment", {}) as Dictionary
	for slot: String in _doll_cells.keys():
		var cell: Dictionary = _doll_cells[slot] as Dictionary
		var entry: Dictionary = eq_map.get(slot, {}) as Dictionary
		var eq: EquipmentData = DataRegistry.get_equipment(String(entry.get("eq_id", "")))
		if eq != null:
			_cell_apply(cell, {"icon": eq.get_icon_texture(), "rarity": eq.rarity, "enh": int(entry.get("enhance", 0))})
		else:
			_cell_apply(cell, {"icon": EquipmentData.get_slot_icon(slot), "empty_label": String(SLOT_LABELS[slot])})
		_set_cell_selected(cell, String(_selected.get("kind", "")) == "equipped" and String(_selected.get("slot", "")) == slot)

	# 3D model only rebuilds when gear really changed
	var sig: String = JSON.stringify(eq_map) + String(GameState.player.get("job_id", ""))
	if sig != _equip_signature:
		_equip_signature = sig
		var app: Dictionary = GameState.player.get("appearance", {}) as Dictionary
		_doll_applier.apply_to_root(_doll_turntable, String(GameState.player.get("job_id", "fighter")), app)
		_doll_applier.play_animation("Idle", true)

	# Set Bonus (armor set with most equipped pieces)
	var counts: Dictionary = {}
	for s: String in ["head", "body", "pants", "hands"]:
		var e: EquipmentData = DataRegistry.get_equipment(String((eq_map.get(s, {}) as Dictionary).get("eq_id", "")))
		if e != null and not e.set_id.is_empty():
			counts[e.set_id] = int(counts.get(e.set_id, 0)) + 1
	var best_id: String = ""
	var best_n: int = 0
	for sid: String in counts.keys():
		if int(counts[sid]) > best_n:
			best_n = int(counts[sid])
			best_id = sid
	var sdata: EquipmentSetData = DataRegistry.get_equipment_set(best_id) if not best_id.is_empty() else null
	for i: int in range(4):
		var on: bool = i < best_n
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.set_corner_radius_all(4)
		sb.bg_color = (GREEN if best_n >= 4 else StarlightThemeHelper.GOLD_BRIGHT) if on else Color(0.12, 0.18, 0.30, 0.9)
		sb.border_color = Color(0.85, 0.68, 0.33, 0.6)
		sb.set_border_width_all(1)
		_set_segments[i].add_theme_stylebox_override("panel", sb)
	if sdata == null:
		_set_title.text = "Set Bonus — pasang armor set yang sama"
		_set_2pc.text = "2/4  Kepala • Badan • Celana • Tangan dari satu set"
		_set_4pc.text = "4/4  Bonus set penuh terbuka"
		_set_2pc.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
		_set_4pc.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
	else:
		_set_title.text = "%s  (%d/4)" % [sdata.display_name, best_n]
		_set_2pc.text = "2/4  %s" % sdata.bonus_2pc_desc
		_set_4pc.text = "4/4  %s" % sdata.bonus_4pc_desc
		_set_2pc.add_theme_color_override("font_color", GREEN if best_n >= 2 else StarlightThemeHelper.TEXT_SUB)
		_set_4pc.add_theme_color_override("font_color", GREEN if best_n >= 4 else StarlightThemeHelper.TEXT_SUB)


# ------------------------------------------------------------------------------ bag
func _build_bag_panel() -> Control:
	_bag_panel = PanelContainer.new()
	_bag_panel.custom_minimum_size = Vector2(432, 0)
	_bag_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(false, 8))
	_bag_panel.set_drag_forwarding(Callable(), _can_drop_on_bag, _drop_on_bag)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_bag_panel.add_child(v)

	var r1: HBoxContainer = HBoxContainer.new()
	r1.add_theme_constant_override("separation", 4)
	v.add_child(r1)
	for f: Array in FILTERS:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(40, 34)
		b.tooltip_text = "Filter: %s" % String(f[1])
		b.set_meta("glyph", String(f[2]))
		var fid: String = String(f[0])
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_filter = fid
			_refresh_bag()
		)
		r1.add_child(b)
		_filter_buttons[fid] = b
	var sp: Control = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(sp)
	r1.add_child(_icon_rect(_ui_icon("sort"), 18))
	_sort_ob = OptionButton.new()
	_sort_ob.custom_minimum_size = Vector2(104, 34)
	_sort_ob.add_theme_font_size_override("font_size", 12)
	for i: int in range(SORT_LABELS.size()):
		_sort_ob.add_item(SORT_LABELS[i], i)
	StarlightThemeHelper.style_option_button(_sort_ob, 9)
	_sort_ob.item_selected.connect(func(idx: int) -> void:
		_sort_mode = idx
		_refresh_bag()
	)
	r1.add_child(_sort_ob)

	var r2: HBoxContainer = HBoxContainer.new()
	r2.add_theme_constant_override("separation", 6)
	v.add_child(r2)
	_bag_title = Label.new()
	_bag_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_title.add_theme_font_size_override("font_size", 14)
	_bag_title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	r2.add_child(_bag_title)
	r2.add_child(_icon_rect(StarlightThemeHelper.load_menu_icon("bag"), 18))
	_cap_lbl = Label.new()
	_cap_lbl.add_theme_font_size_override("font_size", 13)
	_cap_lbl.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	r2.add_child(_cap_lbl)

	_bag_scroll = ScrollContainer.new()
	_bag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_scrollbar(_bag_scroll)
	v.add_child(_bag_scroll)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 6
	_bag_grid.add_theme_constant_override("h_separation", 4)
	_bag_grid.add_theme_constant_override("v_separation", 4)
	_bag_scroll.add_child(_bag_grid)

	var hint: Label = _wrap_label("Klik: detail  •  Klik ganda / kanan: pakai  •  Seret ke slot karakter", 10, StarlightThemeHelper.TEXT_SUB, 400)
	v.add_child(hint)
	return _bag_panel


func _collect_bag_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var bag: Array = GameState.player.get("equipment_bag", []) as Array
	for i: int in range(bag.size()):
		var entry: Dictionary = bag[i] as Dictionary
		var eq: EquipmentData = DataRegistry.get_equipment(String(entry.get("eq_id", "")))
		if eq == null:
			continue
		var group: String = "weapon" if eq.slot in ["weapon", "offhand"] else ("accessory" if eq.slot.begins_with("accessory") else "armor")
		out.append({"kind": "gear_bag", "bag_index": i, "entry": entry, "eq": eq, "group": group,
			"rarity": eq.rarity, "level": eq.required_level, "order": 1000 + i})
	for j: int in range(GameState.inventory.size()):
		var ie: Dictionary = GameState.inventory[j]
		var it: ItemData = DataRegistry.get_item(String(ie.get("item_id", "")))
		if it == null:
			continue
		out.append({"kind": "item", "item_id": it.id, "entry": ie, "item": it, "group": it.get_bag_group(),
			"rarity": it.rarity, "level": 0, "order": j})
	return out


func _refresh_bag() -> void:
	for fid: String in _filter_buttons.keys():
		var b: Button = _filter_buttons[fid] as Button
		StarlightThemeHelper.style_game_button(b, "selected" if fid == _filter else "subtle", "", 20, 9)
		b.icon = _ui_icon(String(b.get_meta("glyph")))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 22)
		for st: String in ["normal", "hover", "pressed"]:
			var s: StyleBoxFlat = b.get_theme_stylebox(st) as StyleBoxFlat
			if s != null:
				s.content_margin_left = 4
				s.content_margin_right = 4

	var all_entries: Array[Dictionary] = _collect_bag_entries()
	var shown: Array[Dictionary] = []
	for e: Dictionary in all_entries:
		if _filter == "all" or String(e["group"]) == _filter:
			shown.append(e)
	shown.sort_custom(_bag_sort)

	var fname: String = "Semua"
	for f: Array in FILTERS:
		if String(f[0]) == _filter:
			fname = String(f[1])
	_bag_title.text = "Tas  •  %s (%d)" % [fname, shown.size()]
	var used: int = GameState.get_bag_used()
	_cap_lbl.text = "%d / %d" % [used, GameState.BAG_CAPACITY]
	_cap_lbl.add_theme_color_override("font_color", RED if used >= GameState.BAG_CAPACITY else StarlightThemeHelper.CRYSTAL_CYAN)

	for ch: Node in _bag_grid.get_children():
		ch.queue_free()
	_bag_cells.clear()
	_hover_cell = {}

	var total_cells: int = GameState.BAG_CAPACITY if _filter == "all" else maxi(36, int(ceil(float(shown.size()) / 6.0)) * 6)
	total_cells = maxi(total_cells, int(ceil(float(shown.size()) / 6.0)) * 6)
	for idx: int in range(total_cells):
		var cell: Dictionary = _make_cell(BAG_CELL)
		_bag_grid.add_child(cell["root"] as Control)
		var payload: Dictionary = {"kind": "empty_bag"}
		if idx < shown.size():
			payload = shown[idx]
			if String(payload["kind"]) == "gear_bag":
				var eq: EquipmentData = payload["eq"] as EquipmentData
				var entry: Dictionary = payload["entry"] as Dictionary
				var ok: bool = bool(GameState.can_equip_equipment(eq.id)["ok"])
				_cell_apply(cell, {"icon": eq.get_icon_texture(), "rarity": eq.rarity, "enh": int(entry.get("enhance", 0)),
					"locked": not ok, "new": bool(entry.get("new", false))})
				_set_cell_selected(cell, String(_selected.get("kind", "")) == "gear_bag" and int(_selected.get("bag_index", -1)) == int(payload["bag_index"]))
			else:
				var it: ItemData = payload["item"] as ItemData
				var ie: Dictionary = payload["entry"] as Dictionary
				_cell_apply(cell, {"icon": it.get_icon_texture(), "rarity": it.rarity, "qty": int(ie.get("qty", 1)),
					"new": bool(ie.get("new", false))})
				_set_cell_selected(cell, String(_selected.get("kind", "")) == "item" and String(_selected.get("item_id", "")) == it.id)
		else:
			_cell_apply(cell, {})
		_wire_cell(cell, payload)
		cell["payload"] = payload
		_bag_cells.append(cell)


func _bag_sort(a: Dictionary, b: Dictionary) -> bool:
	var ra: int = int(RARITY_RANK.get(String(a["rarity"]), 0))
	var rb: int = int(RARITY_RANK.get(String(b["rarity"]), 0))
	var ka: bool = String(a["kind"]) == "gear_bag"
	var kb: bool = String(b["kind"]) == "gear_bag"
	match _sort_mode:
		1:
			if int(a["level"]) != int(b["level"]):
				return int(a["level"]) > int(b["level"])
			if ra != rb:
				return ra > rb
		2:
			var na: bool = bool((a["entry"] as Dictionary).get("new", false))
			var nb: bool = bool((b["entry"] as Dictionary).get("new", false))
			if na != nb:
				return na
			return int(a["order"]) > int(b["order"])
		_:
			if ka != kb:
				return ka
			if ra != rb:
				return ra > rb
			if int(a["level"]) != int(b["level"]):
				return int(a["level"]) > int(b["level"])
	return int(a["order"]) < int(b["order"])


# ------------------------------------------------------------------------------ detail panel
func _build_detail_panel() -> Control:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(true, 12))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	for pair: Array in [["detail", "Detail Item"], ["stats", "Stat Total"]]:
		var b: Button = Button.new()
		b.text = String(pair[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 30)
		b.add_theme_font_size_override("font_size", 12)
		var mode: String = String(pair[0])
		b.set_meta("mode", mode)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_detail_mode = mode
			_refresh_detail()
		)
		tabs.add_child(b)
		_detail_tab_buttons.append(b)

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_scrollbar(_detail_scroll)
	v.add_child(_detail_scroll)
	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_theme_constant_override("separation", 6)
	_detail_scroll.add_child(_detail_box)

	_stats_page = VBoxContainer.new()
	_stats_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stats_page.add_theme_constant_override("separation", 4)
	v.add_child(_stats_page)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	_stats_page.add_child(grid)
	for row: Array in TOTAL_STATS:
		var k: Label = Label.new()
		k.text = String(row[1])
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.add_theme_font_size_override("font_size", 13)
		k.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
		grid.add_child(k)
		var val: Label = Label.new()
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.custom_minimum_size = Vector2(90, 0)
		val.add_theme_font_size_override("font_size", 14)
		val.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
		grid.add_child(val)
		_stat_value_lbls[String(row[0])] = val
	var sep: ColorRect = ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.9, 0.75, 0.35, 0.4)
	_stats_page.add_child(sep)
	_stats_sets_lbl = _wrap_label("", 11, GREEN, 290)
	_stats_page.add_child(_stats_sets_lbl)

	var btns: HBoxContainer = HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	v.add_child(btns)
	_btn_primary = Button.new()
	_btn_forge = Button.new()
	_btn_sell = Button.new()
	for b: Button in [_btn_primary, _btn_forge, _btn_sell]:
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		btns.add_child(b)
	_btn_primary.size_flags_stretch_ratio = 1.3
	_btn_primary.text = "Pakai"
	_btn_forge.text = "Tempa"
	_btn_sell.text = "Jual"
	StarlightThemeHelper.style_game_button(_btn_primary, "hero", "check", 18, 10)
	StarlightThemeHelper.style_game_button(_btn_forge, "royal", "forge", 18, 10)
	StarlightThemeHelper.style_game_button(_btn_sell, "exit", "", 18, 10)
	_btn_sell.icon = _ui_icon("coin")
	_btn_sell.expand_icon = true
	_btn_sell.add_theme_constant_override("icon_max_width", 16)
	_btn_primary.pressed.connect(_on_primary_pressed)
	_btn_forge.pressed.connect(_on_forge_btn_pressed)
	_btn_sell.pressed.connect(_on_sell_pressed)
	return card


func _refresh_detail() -> void:
	for b: Button in _detail_tab_buttons:
		var mode: String = String(b.get_meta("mode"))
		StarlightThemeHelper.style_game_button(b, "selected" if mode == _detail_mode else "subtle", "", 16, 9)
	_detail_scroll.visible = (_detail_mode == "detail")
	_stats_page.visible = (_detail_mode == "stats")

	for ch: Node in _detail_box.get_children():
		ch.queue_free()
	var p: Dictionary = _resolve_selection()
	if p.is_empty():
		_selected = {}
		var hint_box: VBoxContainer = VBoxContainer.new()
		hint_box.add_theme_constant_override("separation", 8)
		_detail_box.add_child(hint_box)
		var cell: Dictionary = _make_cell(96)
		(cell["root"] as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cell_apply(cell, {"icon": StarlightThemeHelper.load_menu_icon("bag")})
		var c: CenterContainer = CenterContainer.new()
		c.add_child(cell["root"] as Control)
		hint_box.add_child(c)
		hint_box.add_child(_wrap_label("Pilih item di tas atau slot perlengkapan untuk melihat detail & perbandingan stat.", 12, StarlightThemeHelper.TEXT_SUB, 290))
		_btn_primary.disabled = true
		_btn_forge.disabled = true
		_btn_sell.disabled = true
		_btn_primary.text = "Pakai"
		return
	_fill_info(_detail_box, p, false)

	var kind: String = String(p["kind"])
	_btn_primary.disabled = false
	_btn_forge.disabled = false
	_btn_sell.disabled = false
	_btn_forge.tooltip_text = ""
	_btn_sell.tooltip_text = ""
	_btn_primary.tooltip_text = ""
	if kind == "equipped":
		_btn_primary.text = "Lepas"
		_btn_sell.disabled = true
		_btn_sell.tooltip_text = "Lepas dulu sebelum menjual."
	elif kind == "gear_bag":
		_btn_primary.text = "Pakai"
		var chk: Dictionary = GameState.can_equip_equipment((p["eq"] as EquipmentData).id)
		_btn_primary.disabled = not bool(chk["ok"])
		_btn_primary.tooltip_text = String(chk["reason"])
		_btn_forge.disabled = true
		_btn_forge.tooltip_text = "Pakai dulu untuk menempa gear ini."
	else:
		var it: ItemData = p["item"] as ItemData
		_btn_primary.text = "Gunakan"
		_btn_primary.disabled = not (it.category in ["potion", "consumable", "pet_food", "pet_egg"])
		_btn_forge.disabled = true
		_btn_forge.tooltip_text = "Hanya perlengkapan yang bisa ditempa."


func _resolve_selection() -> Dictionary:
	var kind: String = String(_selected.get("kind", ""))
	if kind == "equipped":
		var slot: String = String(_selected["slot"])
		var entry: Dictionary = (GameState.player.get("equipment", {}) as Dictionary).get(slot, {}) as Dictionary
		var eq: EquipmentData = DataRegistry.get_equipment(String(entry.get("eq_id", "")))
		if eq != null:
			return {"kind": "equipped", "slot": slot, "eq": eq, "entry": entry}
	elif kind == "gear_bag":
		var bag: Array = GameState.player.get("equipment_bag", []) as Array
		var bi: int = int(_selected.get("bag_index", -1))
		if bi >= 0 and bi < bag.size():
			var be: Dictionary = bag[bi] as Dictionary
			var beq: EquipmentData = DataRegistry.get_equipment(String(be.get("eq_id", "")))
			if beq != null and beq.id == String(_selected.get("eq_id", beq.id)):
				return {"kind": "gear_bag", "bag_index": bi, "eq": beq, "entry": be}
	elif kind == "item":
		var iid: String = String(_selected.get("item_id", ""))
		if GameState.get_item_qty(iid) > 0:
			for ie: Dictionary in GameState.inventory:
				if String(ie.get("item_id", "")) == iid:
					return {"kind": "item", "item_id": iid, "item": DataRegistry.get_item(iid), "entry": ie}
	return {}


## Shared item card used by the detail panel (compact=false) and the floating tooltip (compact=true).
func _fill_info(box: VBoxContainer, p: Dictionary, compact: bool) -> void:
	var wrap_w: int = 250 if compact else 290
	var kind: String = String(p.get("kind", ""))
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var icon_px: int = 52 if compact else 96
	var cell: Dictionary = _make_cell(icon_px)
	(cell["root"] as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(cell["root"] as Control)
	var tv: VBoxContainer = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 2)
	head.add_child(tv)
	var name_w: int = wrap_w - icon_px - 10

	if kind == "item":
		var it: ItemData = p["item"] as ItemData
		var qty: int = int((p.get("entry", {}) as Dictionary).get("qty", 1))
		_cell_apply(cell, {"icon": it.get_icon_texture(), "rarity": it.rarity, "qty": qty})
		tv.add_child(_wrap_label(it.display_name, 15 if compact else 17, it.get_rarity_color(), name_w))
		tv.add_child(_wrap_label("%s  •  x%d" % [_item_category_label(it), qty], 11, StarlightThemeHelper.TEXT_SUB, name_w))
		tv.add_child(_wrap_label(String(RARITY_LABEL.get(it.rarity, "Common")), 11, it.get_rarity_color(), name_w))
		box.add_child(_wrap_label(it.description, 12, StarlightThemeHelper.TEXT_LIGHT, wrap_w))
		if not compact:
			box.add_child(_price_row("Harga jual", maxi(1, it.sell_gold)))
		return

	var eq: EquipmentData = p["eq"] as EquipmentData
	var entry: Dictionary = p.get("entry", {}) as Dictionary
	var enh: int = int(entry.get("enhance", 0))
	_cell_apply(cell, {"icon": eq.get_icon_texture(), "rarity": eq.rarity, "enh": enh})
	tv.add_child(_wrap_label(eq.display_name + ((" +%d" % enh) if enh > 0 else ""), 15 if compact else 17, eq.get_rarity_color(), name_w))
	var job_txt: String = "Semua Job" if ("all" in eq.allowed_base_jobs) else ", ".join(eq.allowed_base_jobs.map(func(j: String) -> String: return String(JOB_LABEL.get(j, j.capitalize()))))
	tv.add_child(_wrap_label("%s  •  Lv.%d  •  %s" % [String(SLOT_LABELS.get(eq.slot, eq.slot)), eq.required_level, job_txt], 11, StarlightThemeHelper.TEXT_SUB, name_w))
	tv.add_child(_wrap_label("%s  •  Tier %d" % [String(RARITY_LABEL.get(eq.rarity, "Common")), eq.tier_index], 11, eq.get_rarity_color(), name_w))

	# comparison baseline: the gear currently worn in the same slot
	var sc: Dictionary = eq.get_scaled_stats(enh)
	var has_cmp: bool = kind in ["gear_bag", "shop"]
	var cmp: Dictionary = {}
	var cmp_name: String = ""
	if has_cmp:
		var cur: Dictionary = (GameState.player.get("equipment", {}) as Dictionary).get(eq.slot, {}) as Dictionary
		var cur_eq: EquipmentData = DataRegistry.get_equipment(String(cur.get("eq_id", "")))
		if cur_eq != null:
			cmp = cur_eq.get_scaled_stats(int(cur.get("enhance", 0)))
			cmp_name = cur_eq.display_name + ((" +%d" % int(cur.get("enhance", 0))) if int(cur.get("enhance", 0)) > 0 else "")
	var cap: Label = _wrap_label(("Dibanding: %s" % cmp_name) if not cmp_name.is_empty() else ("Slot %s masih kosong" % String(SLOT_LABELS.get(eq.slot, ""))) if has_cmp else "Sedang dipakai", 10, StarlightThemeHelper.CRYSTAL_CYAN, wrap_w)
	box.add_child(cap)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	box.add_child(grid)
	for row: Array in GEAR_STATS:
		var key: String = String(row[0])
		var nv: float = float(sc.get(key, 0))
		var cv: float = float(cmp.get(key, 0))
		if absf(nv) < 0.001 and absf(cv) < 0.001:
			continue
		var kl: Label = Label.new()
		kl.text = String(row[1])
		kl.custom_minimum_size = Vector2(58, 0)
		kl.add_theme_font_size_override("font_size", 12)
		kl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
		grid.add_child(kl)
		var vl: Label = Label.new()
		vl.text = _fmt_stat(key, nv, true)
		vl.custom_minimum_size = Vector2(70, 0)
		vl.add_theme_font_size_override("font_size", 12)
		vl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_LIGHT)
		grid.add_child(vl)
		var dh: HBoxContainer = HBoxContainer.new()
		dh.add_theme_constant_override("separation", 3)
		grid.add_child(dh)
		if has_cmp:
			var d: float = nv - cv
			if absf(d) < 0.001:
				var eqv: Label = Label.new()
				eqv.text = "="
				eqv.add_theme_font_size_override("font_size", 12)
				eqv.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
				dh.add_child(eqv)
			else:
				dh.add_child(_icon_rect(_ui_icon("stat_up" if d > 0 else "stat_down"), 11))
				var dl: Label = Label.new()
				dl.text = _fmt_stat(key, absf(d), false)
				dl.add_theme_font_size_override("font_size", 12)
				dl.add_theme_color_override("font_color", GREEN if d > 0 else RED)
				dh.add_child(dl)

	if not eq.set_id.is_empty():
		var sdata: EquipmentSetData = DataRegistry.get_equipment_set(eq.set_id)
		if sdata != null:
			var n: int = 0
			for s: String in ["head", "body", "pants", "hands"]:
				var e2: EquipmentData = DataRegistry.get_equipment(String(((GameState.player.get("equipment", {}) as Dictionary).get(s, {}) as Dictionary).get("eq_id", "")))
				if e2 != null and e2.set_id == eq.set_id:
					n += 1
			var sh: HBoxContainer = HBoxContainer.new()
			sh.add_theme_constant_override("separation", 6)
			box.add_child(sh)
			sh.add_child(_icon_rect(_ui_icon("set_bonus"), 16))
			sh.add_child(_wrap_label("%s  (%d/4)" % [sdata.display_name, n], 11, StarlightThemeHelper.GOLD_BRIGHT, wrap_w - 24))
			box.add_child(_wrap_label("2/4  %s" % sdata.bonus_2pc_desc, 11, GREEN if n >= 2 else StarlightThemeHelper.TEXT_SUB, wrap_w))
			box.add_child(_wrap_label("4/4  %s" % sdata.bonus_4pc_desc, 11, GREEN if n >= 4 else StarlightThemeHelper.TEXT_SUB, wrap_w))

	var chk: Dictionary = GameState.can_equip_equipment(eq.id)
	if not bool(chk["ok"]):
		var lh: HBoxContainer = HBoxContainer.new()
		lh.add_theme_constant_override("separation", 6)
		box.add_child(lh)
		lh.add_child(_icon_rect(_ui_icon("lock"), 16))
		lh.add_child(_wrap_label(String(chk["reason"]), 12, RED, wrap_w - 24))
	if not compact:
		if not eq.description.is_empty():
			box.add_child(_wrap_label(eq.description, 11, StarlightThemeHelper.TEXT_SUB, wrap_w))
		box.add_child(_price_row("Harga jual", int(round(float(eq.sell_gold) * (1.0 + 0.15 * float(enh))))))


func _price_row(caption: String, amount: int) -> Control:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l: Label = Label.new()
	l.text = caption
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
	h.add_child(l)
	h.add_child(_icon_rect(_ui_icon("coin"), 16))
	var v: Label = Label.new()
	v.text = "%s G" % _fmt_int(amount)
	v.add_theme_font_size_override("font_size", 12)
	v.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	h.add_child(v)
	return h


func _item_category_label(it: ItemData) -> String:
	match it.category:
		"potion", "consumable":
			return "Ramuan"
		"pet_food":
			return "Makanan Pet"
		"pet_egg":
			return "Telur Pet"
		"gem":
			return "Permata"
		"scroll":
			return "Gulungan"
		"key":
			return "Kunci Dungeon"
		"cosmetic":
			return "Kosmetik"
	return "Material"


func _refresh_stats() -> void:
	var stats: Dictionary = GameState.get_computed_stats()
	var animate: bool = not _last_stats.is_empty()
	for row: Array in TOTAL_STATS:
		var key: String = String(row[0])
		var lbl: Label = _stat_value_lbls[key] as Label
		var nv: float = float(stats.get(key, 0))
		var ov: float = float(_last_stats.get(key, nv))
		_set_number(lbl, ov, nv, key, animate)
	var power: int = GameState.compute_power_score(stats)
	if _last_power < 0:
		_power_lbl.text = _fmt_int(power)
	elif power != _last_power:
		_tween_label_number(_power_lbl, float(_last_power), float(power), func(v: float) -> String: return _fmt_int(int(round(v))), StarlightThemeHelper.GOLD_BRIGHT)
	_last_power = power
	_last_stats = stats.duplicate(true)

	var active_sets: Array = stats.get("active_sets", []) as Array
	var lines: Array[String] = []
	for s: Variant in active_sets:
		if s is Dictionary:
			var sd: Dictionary = s as Dictionary
			lines.append("%s (%d/4)" % [String(sd["display_name"]), int(sd["count"])])
			if bool(sd["bonus_2pc_active"]):
				lines.append("  2/4  %s" % String(sd["bonus_2pc_desc"]))
			if bool(sd["bonus_4pc_active"]):
				lines.append("  4/4  %s" % String(sd["bonus_4pc_desc"]))
	_stats_sets_lbl.text = "Set Bonus aktif:\n" + "\n".join(lines) if not lines.is_empty() else "Belum ada Set Bonus aktif (pasang 2/4 atau 4/4 armor dari set yang sama)."


func _stat_text(key: String, v: float) -> String:
	match key:
		"crit_rate":
			return "%.1f%%" % v
		"attack_speed":
			return "%.2fx" % v
		"move_speed":
			return "%.1f" % v
	return _fmt_int(int(round(v)))


func _set_number(lbl: Label, ov: float, nv: float, key: String, animate: bool) -> void:
	if not animate or absf(nv - ov) < 0.0001:
		lbl.text = _stat_text(key, nv)
		return
	_tween_label_number(lbl, ov, nv, func(v: float) -> String: return _stat_text(key, v), StarlightThemeHelper.GOLD_BRIGHT)


## Animated number roll (green when rising, red when falling) used for stats & Power Score.
func _tween_label_number(lbl: Label, from_v: float, to_v: float, fmt: Callable, rest_color: Color) -> void:
	var col: Color = GREEN if to_v > from_v else RED
	lbl.add_theme_color_override("font_color", col)
	lbl.pivot_offset = lbl.size * 0.5
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float) -> void: lbl.text = String(fmt.call(v)), from_v, to_v, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "scale", Vector2(1.18, 1.18), 0.18)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.2)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void: lbl.add_theme_color_override("font_color", rest_color))


# ============================================================================== cells, hover, drag & drop
func _make_cell(px: int) -> Dictionary:
	var root: Panel = Panel.new()
	root.custom_minimum_size = Vector2(px, px)
	root.size = Vector2(px, px)
	root.pivot_offset = Vector2(px, px) * 0.5
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.07, 0.15, 0.95)
	sb.border_color = Color(0.30, 0.40, 0.60, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(maxi(7, px / 7))
	root.add_theme_stylebox_override("panel", sb)

	var icon: TextureRect = TextureRect.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset: int = maxi(3, px / 16)
	icon.offset_left = inset
	icon.offset_top = inset
	icon.offset_right = -inset
	icon.offset_bottom = -inset
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(icon)

	var empty_lbl: Label = Label.new()
	empty_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	empty_lbl.offset_top = -16
	empty_lbl.offset_bottom = -3
	empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_lbl.add_theme_font_size_override("font_size", 9)
	empty_lbl.add_theme_color_override("font_color", Color("#B9C8E4"))
	empty_lbl.add_theme_color_override("font_outline_color", Color("#050A16"))
	empty_lbl.add_theme_constant_override("outline_size", 3)
	empty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(empty_lbl)

	var lock: Control = Control.new()
	lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.visible = false
	root.add_child(lock)
	var red: ColorRect = ColorRect.new()
	red.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	red.offset_left = 2
	red.offset_top = 2
	red.offset_right = -2
	red.offset_bottom = -2
	red.color = Color(0.75, 0.10, 0.16, 0.42)
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.add_child(red)
	var lk: TextureRect = _icon_rect(_ui_icon("lock"), maxi(16, px / 3))
	lk.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	var lsz: int = maxi(16, px / 3)
	lk.offset_left = -lsz - 3
	lk.offset_top = -lsz - 3
	lk.offset_right = -3
	lk.offset_bottom = -3
	lock.add_child(lk)

	var badge: Label = Label.new()
	badge.position = Vector2(5, 2)
	badge.add_theme_font_size_override("font_size", 12 if px >= 64 else 11)
	badge.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	badge.add_theme_color_override("font_outline_color", Color("#1A0F02"))
	badge.add_theme_constant_override("outline_size", 4)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(badge)

	var qty: Label = Label.new()
	qty.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	qty.offset_left = -44
	qty.offset_top = -18
	qty.offset_right = -5
	qty.offset_bottom = -2
	qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qty.add_theme_font_size_override("font_size", 12)
	qty.add_theme_color_override("font_color", Color.WHITE)
	qty.add_theme_color_override("font_outline_color", Color("#050A16"))
	qty.add_theme_constant_override("outline_size", 4)
	qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(qty)

	var new_pill: Label = Label.new()
	new_pill.text = "BARU"
	new_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	new_pill.offset_left = -31
	new_pill.offset_top = 3
	new_pill.offset_right = -3
	new_pill.offset_bottom = 15
	new_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	new_pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	new_pill.add_theme_font_size_override("font_size", 8)
	new_pill.add_theme_color_override("font_color", Color.WHITE)
	var pill_sb: StyleBoxFlat = StyleBoxFlat.new()
	pill_sb.bg_color = Color("#FF4D6D")
	pill_sb.border_color = Color("#FFE0E6")
	pill_sb.set_border_width_all(1)
	pill_sb.set_corner_radius_all(6)
	new_pill.add_theme_stylebox_override("normal", pill_sb)
	new_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	new_pill.visible = false
	root.add_child(new_pill)

	var hover: Panel = Panel.new()
	hover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hsb: StyleBoxFlat = StyleBoxFlat.new()
	hsb.draw_center = false
	hsb.border_color = StarlightThemeHelper.GOLD_BRIGHT
	hsb.set_border_width_all(3)
	hsb.set_corner_radius_all(maxi(7, px / 7))
	hsb.shadow_color = Color(1.0, 0.82, 0.35, 0.55)
	hsb.shadow_size = 8
	hover.add_theme_stylebox_override("panel", hsb)
	hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover.visible = false
	root.add_child(hover)

	var target: Panel = Panel.new()
	target.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tsb: StyleBoxFlat = hsb.duplicate() as StyleBoxFlat
	tsb.border_color = StarlightThemeHelper.CRYSTAL_CYAN
	tsb.shadow_color = Color(0.45, 0.86, 1.0, 0.7)
	tsb.shadow_size = 10
	target.add_theme_stylebox_override("panel", tsb)
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.visible = false
	root.add_child(target)

	var flash: ColorRect = ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1, 1, 1, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)

	return {"root": root, "sb": sb, "icon": icon, "empty": empty_lbl, "lock": lock, "badge": badge, "qty": qty,
		"new": new_pill, "hover": hover, "target": target, "flash": flash, "px": px}


## data keys: icon, rarity, enh, qty, locked, new, empty_label
func _cell_apply(cell: Dictionary, data: Dictionary) -> void:
	var sb: StyleBoxFlat = cell["sb"] as StyleBoxFlat
	var rarity: String = String(data.get("rarity", ""))
	if rarity.is_empty():
		sb.border_color = Color(0.30, 0.40, 0.60, 0.75)
		sb.bg_color = Color(0.035, 0.07, 0.15, 0.95)
	else:
		var rc: Color = EquipmentData.RARITY_COLORS.get(rarity, EquipmentData.RARITY_COLORS["common"]) as Color
		sb.border_color = rc
		sb.bg_color = Color(0.035, 0.07, 0.15, 0.95).lerp(rc, 0.10)
	var icon: TextureRect = cell["icon"] as TextureRect
	icon.texture = data.get("icon", null) as Texture2D
	icon.modulate = Color(1, 1, 1, 0.55) if not String(data.get("empty_label", "")).is_empty() else Color.WHITE
	(cell["empty"] as Label).text = String(data.get("empty_label", ""))
	var enh: int = int(data.get("enh", 0))
	(cell["badge"] as Label).text = ("+%d" % enh) if enh > 0 else ""
	var qty: int = int(data.get("qty", 0))
	(cell["qty"] as Label).text = ("x%d" % qty) if qty > 1 else ""
	(cell["lock"] as Control).visible = bool(data.get("locked", false))
	(cell["new"] as Control).visible = bool(data.get("new", false))


func _set_cell_selected(cell: Dictionary, on: bool) -> void:
	var sb: StyleBoxFlat = cell["sb"] as StyleBoxFlat
	sb.set_border_width_all(3 if on else 2)
	if on:
		sb.border_color = StarlightThemeHelper.GOLD_BRIGHT


func _wire_cell(cell: Dictionary, payload: Dictionary) -> void:
	var root: Control = cell["root"] as Control
	root.mouse_entered.connect(_on_cell_hover.bind(cell, payload))
	root.mouse_exited.connect(_on_cell_unhover.bind(cell))
	root.gui_input.connect(_on_cell_input.bind(cell, payload))
	root.set_drag_forwarding(_drag_get.bind(cell, payload), _drag_can.bind(payload), _drag_drop.bind(payload))


func _payload_for_info(payload: Dictionary) -> Dictionary:
	var kind: String = String(payload.get("kind", ""))
	if kind == "equipped":
		var slot: String = String(payload["slot"])
		var entry: Dictionary = (GameState.player.get("equipment", {}) as Dictionary).get(slot, {}) as Dictionary
		var eq: EquipmentData = DataRegistry.get_equipment(String(entry.get("eq_id", "")))
		if eq == null:
			return {}
		return {"kind": "equipped", "slot": slot, "eq": eq, "entry": entry}
	if kind in ["gear_bag", "item", "shop"]:
		return payload
	return {}


func _on_cell_hover(cell: Dictionary, payload: Dictionary) -> void:
	(cell["hover"] as Control).visible = true
	_hover_cell = cell
	var entry: Variant = payload.get("entry", null)
	if entry is Dictionary and bool((entry as Dictionary).get("new", false)):
		(entry as Dictionary)["new"] = false
		(cell["new"] as Control).visible = false
	var info: Dictionary = _payload_for_info(payload)
	if info.is_empty():
		if String(payload.get("kind", "")) == "equipped":
			_show_tooltip_text("Slot %s kosong" % String(SLOT_LABELS.get(String(payload["slot"]), "")), "Seret gear dari tas ke sini.")
		return
	_show_tooltip(info)


func _on_cell_unhover(cell: Dictionary) -> void:
	if is_instance_valid(cell["hover"] as Object):
		(cell["hover"] as Control).visible = false
	_hide_tooltip()


func _on_cell_input(event: InputEvent, cell: Dictionary, payload: Dictionary) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed:
		return
	var kind: String = String(payload.get("kind", ""))
	if kind in ["empty_bag", "shop"]:
		return
	if mb.button_index == MOUSE_BUTTON_RIGHT or (mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click):
		_quick_action(cell, payload)
	elif mb.button_index == MOUSE_BUTTON_LEFT:
		_select(payload)


func _select(payload: Dictionary) -> void:
	var kind: String = String(payload.get("kind", ""))
	if kind == "equipped" and _payload_for_info(payload).is_empty():
		return
	AudioManager.play_ui_click()
	match kind:
		"equipped":
			_selected = {"kind": "equipped", "slot": String(payload["slot"])}
		"gear_bag":
			_selected = {"kind": "gear_bag", "bag_index": int(payload["bag_index"]), "eq_id": (payload["eq"] as EquipmentData).id}
		"item":
			_selected = {"kind": "item", "item_id": String(payload["item_id"])}
	_detail_mode = "detail"
	_refresh_doll()
	_refresh_bag()
	_refresh_detail()


func _quick_action(cell: Dictionary, payload: Dictionary) -> void:
	match String(payload.get("kind", "")):
		"gear_bag":
			_equip_bag_index(int(payload["bag_index"]), cell)
		"equipped":
			_unequip(String(payload["slot"]))
		"item":
			_use_item(String(payload["item_id"]))


func _equip_bag_index(bag_index: int, cell: Dictionary = {}) -> void:
	var bag: Array = GameState.player.get("equipment_bag", []) as Array
	if bag_index < 0 or bag_index >= bag.size():
		return
	var eq: EquipmentData = DataRegistry.get_equipment(String((bag[bag_index] as Dictionary).get("eq_id", "")))
	if eq == null:
		return
	var res: Dictionary = GameState.equip_from_bag(bag_index)
	if not bool(res["ok"]):
		AudioManager.play_sfx_id("ui_error")
		EventBus.ui_toast_requested.emit(String(res["reason"]))
		if not cell.is_empty():
			_shake(cell["root"] as Control)
		return
	_hide_tooltip()
	AudioManager.play_sfx_id("equip")
	EventBus.ui_toast_requested.emit("Memakai %s!" % eq.display_name)
	_selected = {"kind": "equipped", "slot": eq.slot}
	_refresh_pending = false
	_do_refresh()
	_flash_cell(_doll_cells.get(eq.slot, {}) as Dictionary, StarlightThemeHelper.GOLD_BRIGHT)


func _unequip(slot: String) -> void:
	var entry: Dictionary = (GameState.player.get("equipment", {}) as Dictionary).get(slot, {}) as Dictionary
	var eq: EquipmentData = DataRegistry.get_equipment(String(entry.get("eq_id", "")))
	if eq == null:
		return
	if GameState.get_bag_used() >= GameState.BAG_CAPACITY:
		EventBus.ui_toast_requested.emit("Tas penuh (%d/%d)!" % [GameState.BAG_CAPACITY, GameState.BAG_CAPACITY])
		return
	_hide_tooltip()
	GameState.unequip_slot(slot)
	AudioManager.play_sfx_id("equip")
	EventBus.ui_toast_requested.emit("Melepas %s." % eq.display_name)
	_selected = {}
	_refresh_pending = false
	_do_refresh()
	_flash_cell(_doll_cells.get(slot, {}) as Dictionary, Color("#9FB4D8"))


func _use_item(item_id: String) -> void:
	var res: Dictionary = GameState.use_item(item_id)
	EventBus.ui_toast_requested.emit(String(res["reason"]))
	if not bool(res["ok"]):
		AudioManager.play_sfx_id("ui_error")


func _on_primary_pressed() -> void:
	var p: Dictionary = _resolve_selection()
	match String(p.get("kind", "")):
		"equipped":
			_unequip(String(p["slot"]))
		"gear_bag":
			_equip_bag_index(int(p["bag_index"]))
		"item":
			_use_item(String(p["item_id"]))


func _on_forge_btn_pressed() -> void:
	var p: Dictionary = _resolve_selection()
	if String(p.get("kind", "")) == "equipped":
		_forge_slot = String(p["slot"])
		AudioManager.play_ui_click()
		_switch_tab(TAB_FORGE)


func _on_sell_pressed() -> void:
	var p: Dictionary = _resolve_selection()
	var res: Dictionary = {}
	match String(p.get("kind", "")):
		"gear_bag":
			res = GameState.sell_bag_equipment(int(p["bag_index"]))
			_selected = {}
		"item":
			res = GameState.sell_item(String(p["item_id"]), 1)
	if not res.is_empty():
		EventBus.ui_toast_requested.emit(String(res["reason"]))


func _drag_get(_at: Vector2, cell: Dictionary, payload: Dictionary) -> Variant:
	var kind: String = String(payload.get("kind", ""))
	var tex: Texture2D = null
	if kind == "gear_bag":
		tex = (payload["eq"] as EquipmentData).get_icon_texture()
	elif kind == "equipped":
		var info: Dictionary = _payload_for_info(payload)
		if info.is_empty():
			return null
		tex = (info["eq"] as EquipmentData).get_icon_texture()
	else:
		return null
	_hide_tooltip()
	var prev: TextureRect = TextureRect.new()
	prev.texture = tex
	prev.custom_minimum_size = Vector2(60, 60)
	prev.size = Vector2(60, 60)
	prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev.modulate = Color(1, 1, 1, 0.9)
	var holder: Control = Control.new()
	holder.add_child(prev)
	prev.position = Vector2(-30, -30)
	(cell["root"] as Control).set_drag_preview(holder)
	_drag_payload = payload
	_set_drop_highlights()
	return {"starlight_drag": true, "payload": payload}


func _drag_can(_at: Vector2, data: Variant, target: Dictionary) -> bool:
	if not (data is Dictionary) or not bool((data as Dictionary).get("starlight_drag", false)):
		return false
	var src: Dictionary = (data as Dictionary)["payload"] as Dictionary
	var sk: String = String(src.get("kind", ""))
	var tk: String = String(target.get("kind", ""))
	if sk == "gear_bag" and tk == "equipped":
		var eq: EquipmentData = src["eq"] as EquipmentData
		return eq.slot == String(target["slot"]) and bool(GameState.can_equip_equipment(eq.id)["ok"])
	if sk == "equipped" and tk in ["gear_bag", "item", "empty_bag"]:
		return true
	return false


func _drag_drop(_at: Vector2, data: Variant, target: Dictionary) -> void:
	var src: Dictionary = (data as Dictionary)["payload"] as Dictionary
	if String(src.get("kind", "")) == "gear_bag":
		_equip_bag_index(int(src["bag_index"]))
	elif String(src.get("kind", "")) == "equipped":
		_unequip(String(src["slot"]))
	_drag_payload = {}
	_set_drop_highlights()


func _can_drop_on_bag(at: Vector2, data: Variant) -> bool:
	return _drag_can(at, data, {"kind": "empty_bag"})


func _drop_on_bag(at: Vector2, data: Variant) -> void:
	_drag_drop(at, data, {"kind": "empty_bag"})


## While dragging: matching paperdoll slots (or the whole bag) glow crystal-cyan.
func _set_drop_highlights() -> void:
	var sk: String = String(_drag_payload.get("kind", ""))
	for slot: String in _doll_cells.keys():
		var c: Dictionary = _doll_cells[slot] as Dictionary
		var on: bool = false
		if sk == "gear_bag":
			var eq: EquipmentData = _drag_payload["eq"] as EquipmentData
			on = eq.slot == slot
		(c["target"] as Control).visible = on
		if on:
			_pulse(c["target"] as Control)
	var bag_on: bool = sk == "equipped"
	if _bag_panel != null:
		var sb: StyleBoxFlat = StarlightThemeHelper.make_rpg_card_style(bag_on, 8)
		if bag_on:
			sb.border_color = StarlightThemeHelper.CRYSTAL_CYAN
			sb.set_border_width_all(3)
		_bag_panel.add_theme_stylebox_override("panel", sb)


func _pulse(ctrl: Control) -> void:
	var tw: Tween = create_tween().set_loops(3)
	tw.tween_property(ctrl, "modulate:a", 0.35, 0.25)
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.25)


func _flash_cell(cell: Dictionary, col: Color) -> void:
	if cell.is_empty():
		return
	var flash: ColorRect = cell["flash"] as ColorRect
	var root: Control = cell["root"] as Control
	flash.color = Color(col.r, col.g, col.b, 0.9)
	root.pivot_offset = root.size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(root, "scale", Vector2(1.16, 1.16), 0.09)
	tw.parallel().tween_property(flash, "color:a", 0.0, 0.55)
	tw.tween_property(root, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	# second blink
	tw.tween_property(flash, "color:a", 0.55, 0.08)
	tw.tween_property(flash, "color:a", 0.0, 0.3)


func _shake(ctrl: Control) -> void:
	var base: Vector2 = ctrl.position
	var tw: Tween = create_tween()
	for off: float in [6.0, -6.0, 4.0, -4.0, 0.0]:
		tw.tween_property(ctrl, "position:x", base.x + off, 0.04)


# ------------------------------------------------------------------------------ tooltip
func _show_tooltip(info: Dictionary) -> void:
	for ch: Node in _tooltip_box.get_children():
		ch.queue_free()
	_tooltip_box.custom_minimum_size = Vector2(250, 0)
	_fill_info(_tooltip_box, info, true)
	_set_mouse_ignore(_tooltip_box)
	_tooltip.visible = true
	_tooltip.reset_size()
	_position_tooltip()


func _show_tooltip_text(title: String, body: String) -> void:
	for ch: Node in _tooltip_box.get_children():
		ch.queue_free()
	_tooltip_box.custom_minimum_size = Vector2(200, 0)
	_tooltip_box.add_child(_wrap_label(title, 14, StarlightThemeHelper.GOLD_BRIGHT, 200))
	_tooltip_box.add_child(_wrap_label(body, 11, StarlightThemeHelper.TEXT_SUB, 200))
	_set_mouse_ignore(_tooltip_box)
	_tooltip.visible = true
	_tooltip.reset_size()
	_position_tooltip()


func _hide_tooltip() -> void:
	if _tooltip != null:
		_tooltip.visible = false


func _position_tooltip() -> void:
	var mp: Vector2 = get_viewport().get_mouse_position()
	var vs: Vector2 = get_viewport_rect().size
	var ts: Vector2 = _tooltip.get_combined_minimum_size()
	_tooltip.size = ts
	var pos: Vector2 = mp + Vector2(20, 18)
	if pos.x + ts.x > vs.x - 8.0:
		pos.x = mp.x - ts.x - 16.0
	if pos.y + ts.y > vs.y - 8.0:
		pos.y = vs.y - ts.y - 8.0
	_tooltip.position = Vector2(maxf(8.0, pos.x), maxf(8.0, pos.y))


func _set_mouse_ignore(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch: Node in n.get_children():
		_set_mouse_ignore(ch)


## Test/capture hook: show the comparison tooltip for a bag cell index as if hovered.
## Screenshot/test hook: index of the bag cell that shows the given gear id (-1 when not shown).
func debug_bag_cell_index(eq_id: String) -> int:
	for i: int in range(_bag_cells.size()):
		var pl: Dictionary = (_bag_cells[i] as Dictionary).get("payload", {}) as Dictionary
		if String(pl.get("kind", "")) == "gear_bag" and (pl["eq"] as EquipmentData).id == eq_id:
			return i
	return -1


func debug_hover_bag_cell(idx: int) -> void:
	if idx < 0 or idx >= _bag_cells.size():
		return
	var cell: Dictionary = _bag_cells[idx]
	var root: Control = cell["root"] as Control
	Input.warp_mouse(root.get_global_rect().get_center())
	root.mouse_entered.emit()


# ============================================================================== PAGE 2: Toko Gear
func _build_shop_page() -> Control:
	var page: VBoxContainer = VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)

	var r1: HBoxContainer = HBoxContainer.new()
	r1.add_theme_constant_override("separation", 10)
	page.add_child(r1)
	r1.add_child(_icon_rect(StarlightThemeHelper.load_menu_icon("store"), 30))
	_shop_title = Label.new()
	_shop_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shop_title.add_theme_font_size_override("font_size", 16)
	_shop_title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	r1.add_child(_shop_title)
	_shop_job_btn = Button.new()
	_shop_job_btn.text = "Sesuai Job"
	_shop_job_btn.custom_minimum_size = Vector2(150, 34)
	_shop_job_btn.add_theme_font_size_override("font_size", 13)
	_shop_job_btn.tooltip_text = "Hanya tampilkan gear yang bisa dipakai job-mu"
	_shop_job_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_shop_job_only = not _shop_job_only
		_refresh_shop()
	)
	r1.add_child(_shop_job_btn)

	var r2: HBoxContainer = HBoxContainer.new()
	r2.add_theme_constant_override("separation", 4)
	page.add_child(r2)
	for lv: int in TIER_LEVELS:
		var chip: Button = Button.new()
		chip.text = ("Lv.%d" % lv) if lv == 1 else str(lv)
		chip.custom_minimum_size = Vector2(44 if lv == 1 else 40, 30)
		chip.add_theme_font_size_override("font_size", 12)
		chip.set_meta("lv", lv)
		var cap_lv: int = lv
		chip.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_shop_level = cap_lv
			_refresh_shop()
		)
		r2.add_child(chip)
		_shop_chips.append(chip)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_scrollbar(scroll)
	page.add_child(scroll)
	_shop_grid = GridContainer.new()
	_shop_grid.columns = 4
	_shop_grid.add_theme_constant_override("h_separation", 10)
	_shop_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_shop_grid)
	return page


func _refresh_shop() -> void:
	var plv: int = int(GameState.player.get("level", 1))
	var tier: int = TIER_LEVELS.find(_shop_level) + 1
	_shop_title.text = "Toko Gear  •  Tingkat Lv.%d (Tier %d)  •  Level-mu Lv.%d" % [_shop_level, tier, plv]
	StarlightThemeHelper.style_game_button(_shop_job_btn, "selected" if _shop_job_only else "subtle", "", 22, 10)
	_shop_job_btn.icon = _ui_icon("job_match")
	_shop_job_btn.expand_icon = true
	_shop_job_btn.add_theme_constant_override("icon_max_width", 22)
	for chip: Button in _shop_chips:
		var lv: int = int(chip.get_meta("lv"))
		_style_chip(chip, lv == _shop_level, lv > plv)

	for ch: Node in _shop_grid.get_children():
		ch.queue_free()
	_hover_cell = {}
	var filter_job: String = GameState.get_base_job_id() if _shop_job_only else ""
	var items: Array[EquipmentData] = DataRegistry.get_equipment_for_level_range(_shop_level, _shop_level, filter_job)
	var order: Dictionary = {"weapon": 0, "offhand": 1, "head": 2, "body": 3, "pants": 4, "hands": 5, "accessory_1": 6, "accessory_2": 7}
	items.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool:
		if a.allowed_base_jobs != b.allowed_base_jobs:
			return String(a.allowed_base_jobs[0]) < String(b.allowed_base_jobs[0])
		return int(order.get(a.slot, 9)) < int(order.get(b.slot, 9))
	)
	var gold: int = int(GameState.player.get("gold", 0))
	for eq: EquipmentData in items:
		_shop_grid.add_child(_make_shop_card(eq, plv, gold))


func _style_chip(chip: Button, selected: bool, locked: bool) -> void:
	var bg: Color = StarlightThemeHelper.BTN_SELECTED_BG if selected else StarlightThemeHelper.BTN_SUBTLE_BG
	var bd: Color = StarlightThemeHelper.GOLD_BRIGHT if selected else Color(0.44, 0.56, 0.76, 0.42)
	var n: StyleBoxFlat = StarlightThemeHelper.make_bevel_style(bg, bd, 14, 6, 4, 2)
	var h: StyleBoxFlat = StarlightThemeHelper.make_bevel_style(bg.lightened(0.12), StarlightThemeHelper.GOLD_BRIGHT, 14, 6, 4, 2)
	chip.add_theme_stylebox_override("normal", n)
	chip.add_theme_stylebox_override("hover", h)
	chip.add_theme_stylebox_override("pressed", h)
	var txt: Color = StarlightThemeHelper.GOLD_BRIGHT if selected else (Color(0.55, 0.62, 0.74) if locked else StarlightThemeHelper.TEXT_LIGHT)
	chip.add_theme_color_override("font_color", txt)
	chip.add_theme_color_override("font_hover_color", Color.WHITE)


func _make_shop_card(eq: EquipmentData, plv: int, gold: int) -> Control:
	var locked: bool = plv < eq.required_level
	var job_ok: bool = eq.is_allowed_for_base_job(GameState.get_base_job_id())
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(268, 112)
	var sb: StyleBoxFlat = StarlightThemeHelper.make_panel_style(Color(0.06, 0.11, 0.23, 0.95), eq.get_rarity_color().darkened(0.15), 12, 2, 10)
	sb.shadow_size = 4
	card.add_theme_stylebox_override("panel", sb)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	card.add_child(h)

	var cell: Dictionary = _make_cell(64)
	_cell_apply(cell, {"icon": eq.get_icon_texture(), "rarity": eq.rarity, "locked": locked or not job_ok})
	var payload: Dictionary = {"kind": "shop", "eq": eq, "entry": {"enhance": 0}}
	_wire_cell(cell, payload)
	var cc: VBoxContainer = VBoxContainer.new()
	cc.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(cell["root"] as Control)
	h.add_child(cc)

	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	v.add_child(_wrap_label(eq.display_name, 13, eq.get_rarity_color(), 170))
	var job_txt: String = "Semua" if ("all" in eq.allowed_base_jobs) else String(JOB_LABEL.get(eq.allowed_base_jobs[0], eq.allowed_base_jobs[0]))
	v.add_child(_wrap_label("%s • Lv.%d • %s" % [String(SLOT_LABELS.get(eq.slot, eq.slot)), eq.required_level, job_txt], 11, StarlightThemeHelper.TEXT_SUB, 170))
	var sp: Control = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var pr: HBoxContainer = HBoxContainer.new()
	pr.add_theme_constant_override("separation", 4)
	v.add_child(pr)
	pr.add_child(_icon_rect(_ui_icon("coin"), 18))
	var price: Label = Label.new()
	price.text = _fmt_int(eq.price_gold)
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price.add_theme_font_size_override("font_size", 13)
	price.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT if gold >= eq.price_gold else RED)
	pr.add_child(price)
	var buy: Button = Button.new()
	buy.custom_minimum_size = Vector2(76, 30)
	buy.add_theme_font_size_override("font_size", 12)
	StarlightThemeHelper.style_game_button(buy, "hero", "", 16, 9)
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBoxFlat = buy.get_theme_stylebox(st) as StyleBoxFlat
		if s != null:
			s.content_margin_top = 4
			s.content_margin_bottom = 4
	if locked:
		buy.text = "Lv.%d" % eq.required_level
		buy.disabled = true
		card.modulate = Color(0.62, 0.64, 0.72, 0.9)
	else:
		buy.text = "Beli"
		buy.disabled = gold < eq.price_gold
	var eq_id: String = eq.id
	buy.pressed.connect(func() -> void:
		if GameState.get_bag_used() >= GameState.BAG_CAPACITY:
			EventBus.ui_toast_requested.emit("Tas penuh! Jual atau pakai item dulu.")
			return
		var res: Dictionary = GameState.buy_equipment(eq_id, false)
		EventBus.ui_toast_requested.emit(String(res.get("reason", "")))
		if bool(res.get("ok", false)):
			_flash_cell(cell, StarlightThemeHelper.GOLD_BRIGHT)
	)
	pr.add_child(buy)
	return card


# ============================================================================== PAGE 3: Tempa
func _build_forge_page() -> Control:
	var page: HBoxContainer = HBoxContainer.new()
	page.add_theme_constant_override("separation", 10)

	# Left: choose equipped piece
	var left: PanelContainer = PanelContainer.new()
	left.custom_minimum_size = Vector2(212, 0)
	left.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(false, 10))
	page.add_child(left)
	var lv: VBoxContainer = VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	lv.add_child(_wrap_label("Pilih Perlengkapan", 14, StarlightThemeHelper.GOLD_BRIGHT, 190))
	var lg: GridContainer = GridContainer.new()
	lg.columns = 2
	lg.add_theme_constant_override("h_separation", 12)
	lg.add_theme_constant_override("v_separation", 6)
	lv.add_child(lg)
	for s: String in FORGE_ORDER:
		var col: VBoxContainer = VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		var cell: Dictionary = _make_cell(60)
		var slot_key: String = s
		(cell["root"] as Control).gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				AudioManager.play_ui_click()
				_forge_slot = slot_key
				_forge_signature = ""
				_refresh_forge()
		)
		(cell["root"] as Control).mouse_entered.connect(func() -> void: (cell["hover"] as Control).visible = true)
		(cell["root"] as Control).mouse_exited.connect(func() -> void: (cell["hover"] as Control).visible = false)
		col.add_child(cell["root"] as Control)
		var l: Label = Label.new()
		l.text = String(SLOT_LABELS[s])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 10)
		l.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
		col.add_child(l)
		lg.add_child(col)
		_forge_cells[s] = cell
	lv.add_child(_wrap_label("Batas tempa +10. Bahan: Starlight Stone + Gold.", 10, StarlightThemeHelper.TEXT_SUB, 190))

	# Center: aura stage + 96 slot + materials + Tempa
	var center: PanelContainer = PanelContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(true, 10))
	page.add_child(center)
	var cv: VBoxContainer = VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	center.add_child(cv)

	var stage_wrap: Control = Control.new()
	stage_wrap.custom_minimum_size = Vector2(0, 150)
	stage_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(stage_wrap)
	stage_wrap.add_child(_build_forge_stage())
	_forge_flash = ColorRect.new()
	_forge_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_forge_flash.color = Color(1, 0.85, 0.4, 0.0)
	_forge_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_wrap.add_child(_forge_flash)

	var slot_row: CenterContainer = CenterContainer.new()
	cv.add_child(slot_row)
	var aura_holder: Control = Control.new()
	aura_holder.custom_minimum_size = Vector2(96, 96)
	slot_row.add_child(aura_holder)
	_forge_aura_panel = Panel.new()
	_forge_aura_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_forge_aura_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aura_holder.add_child(_forge_aura_panel)
	_forge_main_cell = _make_cell(96)
	aura_holder.add_child(_forge_main_cell["root"] as Control)
	var main_payload_holder: Control = _forge_main_cell["root"] as Control
	main_payload_holder.mouse_entered.connect(func() -> void:
		var info: Dictionary = _payload_for_info({"kind": "equipped", "slot": _forge_slot})
		if not info.is_empty():
			_show_tooltip(info)
	)
	main_payload_holder.mouse_exited.connect(_hide_tooltip)

	var mats: HBoxContainer = HBoxContainer.new()
	mats.alignment = BoxContainer.ALIGNMENT_CENTER
	mats.add_theme_constant_override("separation", 12)
	cv.add_child(mats)
	_forge_stone_cell = _make_cell(52)
	_cell_apply(_forge_stone_cell, {"icon": _item_icon("starlight_stone"), "rarity": "rare"})
	(_forge_stone_cell["root"] as Control).tooltip_text = "Starlight Stone — bahan wajib setiap tempa"
	mats.add_child(_forge_stone_cell["root"] as Control)
	_forge_stone_lbl = _wrap_label("", 11, StarlightThemeHelper.TEXT_LIGHT, 128)
	mats.add_child(_forge_stone_lbl)
	_forge_scroll_cell = _make_cell(52)
	_cell_apply(_forge_scroll_cell, {"icon": _item_icon("protection_scroll"), "rarity": "epic"})
	var scroll_root: Control = _forge_scroll_cell["root"] as Control
	scroll_root.tooltip_text = "Klik untuk memakai / melepas Protection Scroll (mencegah turun tingkat saat gagal)"
	scroll_root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	scroll_root.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			AudioManager.play_ui_click()
			_forge_use_scroll = not _forge_use_scroll and GameState.get_item_qty("protection_scroll") > 0
			_refresh_forge()
	)
	mats.add_child(scroll_root)
	_forge_scroll_lbl = _wrap_label("", 11, StarlightThemeHelper.TEXT_LIGHT, 128)
	mats.add_child(_forge_scroll_lbl)

	var rate_row: HBoxContainer = HBoxContainer.new()
	rate_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rate_row.add_theme_constant_override("separation", 14)
	cv.add_child(rate_row)
	_forge_rate_lbl = Label.new()
	_forge_rate_lbl.add_theme_font_size_override("font_size", 17)
	_forge_rate_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	rate_row.add_child(_forge_rate_lbl)
	rate_row.add_child(_icon_rect(_ui_icon("coin"), 20))
	_forge_cost_lbl = Label.new()
	_forge_cost_lbl.add_theme_font_size_override("font_size", 15)
	rate_row.add_child(_forge_cost_lbl)

	var btn_row: CenterContainer = CenterContainer.new()
	cv.add_child(btn_row)
	_forge_btn = Button.new()
	_forge_btn.custom_minimum_size = Vector2(300, 48)
	_forge_btn.add_theme_font_size_override("font_size", 17)
	StarlightThemeHelper.style_game_button(_forge_btn, "hero", "forge", 28, 14)
	_forge_btn.pressed.connect(_on_forge_pressed)
	btn_row.add_child(_forge_btn)

	_forge_result_lbl = Label.new()
	_forge_result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_forge_result_lbl.custom_minimum_size = Vector2(0, 22)
	_forge_result_lbl.add_theme_font_size_override("font_size", 16)
	_forge_result_lbl.add_theme_color_override("font_outline_color", Color("#050A16"))
	_forge_result_lbl.add_theme_constant_override("outline_size", 4)
	cv.add_child(_forge_result_lbl)

	# Right: info & stat preview
	var right: PanelContainer = PanelContainer.new()
	right.custom_minimum_size = Vector2(330, 0)
	right.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(false, 12))
	page.add_child(right)
	var rscroll: ScrollContainer = ScrollContainer.new()
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_scrollbar(rscroll)
	right.add_child(rscroll)
	_forge_info_box = VBoxContainer.new()
	_forge_info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_forge_info_box.add_theme_constant_override("separation", 6)
	rscroll.add_child(_forge_info_box)
	return page


func _build_forge_stage() -> Control:
	var svc: SubViewportContainer = SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	svc.add_child(vp)
	var stage: Node3D = Node3D.new()
	vp.add_child(stage)
	_add_studio_lights(stage, true)
	_forge_pivot = Node3D.new()
	stage.add_child(_forge_pivot)
	var cam: Camera3D = Camera3D.new()
	cam.fov = 36.0
	cam.position = Vector3(0, 0.05, 2.5)
	stage.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 0.0, 0), Vector3.UP)
	return svc


func _refresh_forge() -> void:
	var eq_map: Dictionary = GameState.player.get("equipment", {}) as Dictionary
	# pick an equipped piece if the chosen slot is empty
	var chosen: EquipmentData = DataRegistry.get_equipment(String((eq_map.get(_forge_slot, {}) as Dictionary).get("eq_id", "")))
	if chosen == null:
		for s: String in FORGE_ORDER:
			if DataRegistry.get_equipment(String((eq_map.get(s, {}) as Dictionary).get("eq_id", ""))) != null:
				_forge_slot = s
				break
	for s: String in _forge_cells.keys():
		var cell: Dictionary = _forge_cells[s] as Dictionary
		var entry: Dictionary = eq_map.get(s, {}) as Dictionary
		var eq: EquipmentData = DataRegistry.get_equipment(String(entry.get("eq_id", "")))
		if eq != null:
			_cell_apply(cell, {"icon": eq.get_icon_texture(), "rarity": eq.rarity, "enh": int(entry.get("enhance", 0))})
		else:
			_cell_apply(cell, {"icon": EquipmentData.get_slot_icon(s), "empty_label": String(SLOT_LABELS[s])})
		_set_cell_selected(cell, s == _forge_slot)

	var pv: Dictionary = GameState.get_enhance_preview(_forge_slot)
	var eq_sel: EquipmentData = pv["eq"] as EquipmentData
	var cur: int = int(pv["current"])
	var aura_col: Color = EnhanceAuraFx.get_color_for_level(maxi(1, cur))
	var stones: int = GameState.get_item_qty("starlight_stone")
	var scrolls: int = GameState.get_item_qty("protection_scroll")
	if scrolls <= 0:
		_forge_use_scroll = false

	if eq_sel == null:
		_cell_apply(_forge_main_cell, {"icon": EquipmentData.get_slot_icon(_forge_slot), "empty_label": "Kosong"})
		_forge_rate_lbl.text = "Pasang perlengkapan dulu"
		_forge_cost_lbl.text = "-"
		_forge_btn.text = "Tempa"
		_forge_btn.disabled = true
		_forge_stone_lbl.text = "Starlight Stone\nPunya %d" % stones
		_forge_scroll_lbl.text = "Protection Scroll\nPunya %d" % scrolls
		_rebuild_forge_stage(null, 0)
		for ch: Node in _forge_info_box.get_children():
			ch.queue_free()
		_forge_info_box.add_child(_wrap_label("Belum ada perlengkapan yang bisa ditempa.", 12, StarlightThemeHelper.TEXT_SUB, 300))
		return

	_cell_apply(_forge_main_cell, {"icon": eq_sel.get_icon_texture(), "rarity": eq_sel.rarity, "enh": cur})
	var asb: StyleBoxFlat = StyleBoxFlat.new()
	asb.bg_color = Color(aura_col.r, aura_col.g, aura_col.b, 0.25 if cur > 0 else 0.0)
	asb.set_corner_radius_all(16)
	asb.shadow_color = Color(aura_col.r, aura_col.g, aura_col.b, clampf(0.25 + 0.07 * float(cur), 0.0, 0.95))
	asb.shadow_size = 6 + cur * 2
	_forge_aura_panel.add_theme_stylebox_override("panel", asb)
	if _forge_aura_tween != null and _forge_aura_tween.is_valid():
		_forge_aura_tween.kill()
	_forge_aura_panel.modulate.a = 1.0
	if cur > 0:
		_forge_aura_tween = create_tween().set_loops()
		_forge_aura_tween.tween_property(_forge_aura_panel, "modulate:a", 0.45, 0.8).set_trans(Tween.TRANS_SINE)
		_forge_aura_tween.tween_property(_forge_aura_panel, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)

	var need: int = int(pv["stone_cost"])
	var gold_cost: int = int(pv["gold_cost"])
	var gold: int = int(GameState.player.get("gold", 0))
	_cell_apply(_forge_stone_cell, {"icon": _item_icon("starlight_stone"), "rarity": "rare", "qty": stones, "locked": stones < need})
	_forge_stone_lbl.text = "Starlight Stone\nButuh %d • Punya %d" % [need, stones]
	_forge_stone_lbl.add_theme_color_override("font_color", RED if stones < need else StarlightThemeHelper.TEXT_LIGHT)
	_cell_apply(_forge_scroll_cell, {"icon": _item_icon("protection_scroll"), "rarity": "epic", "qty": scrolls})
	_set_cell_selected(_forge_scroll_cell, _forge_use_scroll)
	_forge_scroll_lbl.text = "Protection Scroll\n%s • Punya %d" % ["DIPAKAI" if _forge_use_scroll else "Tidak dipakai", scrolls]
	_forge_scroll_lbl.add_theme_color_override("font_color", GREEN if _forge_use_scroll else StarlightThemeHelper.TEXT_SUB)

	if bool(pv["maxed"]):
		_forge_rate_lbl.text = "Sudah maksimal +10"
		_forge_cost_lbl.text = "-"
		_forge_btn.text = "Maksimal (+10)"
		_forge_btn.disabled = true
	else:
		_forge_rate_lbl.text = "Peluang Sukses %d%%" % int(round(float(pv["rate"]) * 100.0))
		_forge_cost_lbl.text = "%s G" % _fmt_int(gold_cost)
		_forge_cost_lbl.add_theme_color_override("font_color", RED if gold < gold_cost else StarlightThemeHelper.GOLD_BRIGHT)
		_forge_btn.text = "Tempa  +%d → +%d" % [cur, cur + 1]
		_forge_btn.disabled = stones < need or gold < gold_cost

	var sig: String = "%s|%d" % [eq_sel.id, cur]
	if sig != _forge_signature:
		_forge_signature = sig
		_rebuild_forge_stage(eq_sel, cur)

	# right column info
	for ch: Node in _forge_info_box.get_children():
		ch.queue_free()
	_forge_info_box.add_child(_wrap_label(eq_sel.display_name + ((" +%d" % cur) if cur > 0 else ""), 16, eq_sel.get_rarity_color(), 300))
	_forge_info_box.add_child(_wrap_label("%s • Lv.%d • Tier %d" % [String(SLOT_LABELS.get(eq_sel.slot, "")), eq_sel.required_level, eq_sel.tier_index], 11, StarlightThemeHelper.TEXT_SUB, 300))
	var nxt: int = mini(10, cur + 1)
	_forge_info_box.add_child(_wrap_label("Stat saat ini → setelah +%d" % nxt, 12, StarlightThemeHelper.CRYSTAL_CYAN, 300))
	var now_sc: Dictionary = eq_sel.get_scaled_stats(cur)
	var nxt_sc: Dictionary = eq_sel.get_scaled_stats(nxt)
	var g: GridContainer = GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 2)
	_forge_info_box.add_child(g)
	for row: Array in GEAR_STATS:
		var key: String = String(row[0])
		var a: float = float(now_sc.get(key, 0))
		var b: float = float(nxt_sc.get(key, 0))
		if absf(a) < 0.001 and absf(b) < 0.001:
			continue
		for t: Array in [[String(row[1]), StarlightThemeHelper.TEXT_SUB], [_fmt_stat(key, a, true), StarlightThemeHelper.TEXT_LIGHT]]:
			var l: Label = Label.new()
			l.text = String(t[0])
			l.custom_minimum_size = Vector2(54, 0)
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", t[1] as Color)
			g.add_child(l)
		g.add_child(_icon_rect(_ui_icon("stat_up"), 11))
		var lb: Label = Label.new()
		lb.text = _fmt_stat(key, b, true)
		lb.add_theme_font_size_override("font_size", 12)
		lb.add_theme_color_override("font_color", GREEN if b > a else StarlightThemeHelper.TEXT_LIGHT)
		g.add_child(lb)
	var sep: ColorRect = ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.9, 0.75, 0.35, 0.4)
	_forge_info_box.add_child(sep)
	_forge_info_box.add_child(_wrap_label("Peluang: +1–+3 100% • +4 85% • +5 75% • +6 65% • +7 55% • +8 45% • +9 35% • +10 25%", 11, StarlightThemeHelper.TEXT_SUB, 300))
	_forge_info_box.add_child(_wrap_label("Gagal di +5 ke atas tanpa Protection Scroll: turun 1 tingkat. Setiap +1 menambah stat gear sebesar 8%.", 11, StarlightThemeHelper.TEXT_SUB, 300))
	_forge_info_box.add_child(_wrap_label("Aura senjata: +4 biru kristal • +5 ungu astral • +6 emas • +7 ke atas kosmik.", 11, aura_col, 300))


func _rebuild_forge_stage(eq: EquipmentData, enh: int) -> void:
	if _forge_pivot == null:
		return
	for ch: Node in _forge_pivot.get_children():
		ch.queue_free()
	_forge_shader_mats.clear()
	_forge_aura_fx = null
	if eq == null:
		return
	var holder: Node3D = Node3D.new()
	_forge_pivot.add_child(holder)
	if not eq.mesh_path.is_empty() and ResourceLoader.exists(eq.mesh_path):
		var ps: PackedScene = load(eq.mesh_path) as PackedScene
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			holder.add_child(inst)
			_apply_enhance_shader(inst, enh)
			_fit_node(holder, inst, 1.55)
			holder.rotation_degrees = Vector3(0, 0, -28)
	else:
		var spr: Sprite3D = Sprite3D.new()
		spr.texture = eq.get_icon_texture()
		spr.pixel_size = 1.05 / 128.0
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.shaded = false
		holder.add_child(spr)
	if enh >= 4 and ResourceLoader.exists(AURA_SCENE_PATH):
		var fx: Node3D = (load(AURA_SCENE_PATH) as PackedScene).instantiate() as Node3D
		if fx != null:
			fx.set("enhance_level", enh)
			fx.scale = Vector3.ONE * 1.6
			_forge_pivot.add_child(fx)
			_forge_aura_fx = fx


func _apply_enhance_shader(root: Node, enh: int) -> void:
	var sh: Shader = load(ENHANCE_SHADER_PATH) as Shader
	if sh == null:
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch: Node in n.get_children():
			stack.append(ch)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi: MeshInstance3D = n as MeshInstance3D
			for idx: int in range(mi.mesh.get_surface_count()):
				var src: Material = mi.get_active_material(idx)
				var m: ShaderMaterial = ShaderMaterial.new()
				m.shader = sh
				m.set_shader_parameter("enhance_level", maxi(1, enh))
				if src is BaseMaterial3D:
					var bm: BaseMaterial3D = src as BaseMaterial3D
					m.set_shader_parameter("base_albedo", bm.albedo_color)
					if bm.albedo_texture != null:
						m.set_shader_parameter("albedo_tex", bm.albedo_texture)
				mi.set_surface_override_material(idx, m)
				_forge_shader_mats.append(m)


func _fit_node(holder: Node3D, inst: Node3D, target: float) -> void:
	var box: AABB = AABB()
	var first: bool = true
	var stack: Array[Node] = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch: Node in n.get_children():
			stack.append(ch)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi: MeshInstance3D = n as MeshInstance3D
			var xf: Transform3D = Transform3D.IDENTITY
			var cur: Node = mi
			while cur != null and cur != holder:
				if cur is Node3D:
					xf = (cur as Node3D).transform * xf
				cur = cur.get_parent()
			var b: AABB = xf * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
	if first:
		return
	var longest: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	if longest <= 0.0001:
		return
	var k: float = target / longest
	inst.scale = inst.scale * k
	inst.position = -(box.get_center() * k)


func _on_forge_pressed() -> void:
	var pv: Dictionary = GameState.get_enhance_preview(_forge_slot)
	if pv["eq"] == null:
		return
	var res: Dictionary = GameState.enhance_equipped_slot(_forge_slot, _forge_use_scroll)
	if not bool(res.get("ok", false)):
		AudioManager.play_sfx_id("ui_error")
		EventBus.ui_toast_requested.emit(String(res.get("reason", "")))
		_shake(_forge_btn)
		return
	EventBus.ui_toast_requested.emit(String(res.get("reason", "")))
	_play_forge_result(bool(res.get("success", false)), int(res.get("new_enhance", 0)))


func _play_forge_result(success: bool, new_lv: int) -> void:
	var col: Color = Color("#FFE082") if success else Color("#FF4D6D")
	_forge_flash.color = Color(col.r, col.g, col.b, 0.75)
	var tw: Tween = create_tween()
	tw.tween_property(_forge_flash, "color:a", 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var root: Control = _forge_main_cell["root"] as Control
	root.pivot_offset = root.size * 0.5
	var tw2: Tween = create_tween()
	if success:
		tw2.tween_property(root, "scale", Vector2(1.28, 1.28), 0.12)
		tw2.tween_property(root, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_forge_result_lbl.text = "BERHASIL!  Naik ke +%d" % new_lv
		_flash_cell(_forge_main_cell, col)
	else:
		_shake(root)
		_forge_result_lbl.text = "GAGAL...  sekarang +%d" % new_lv
	_forge_result_lbl.add_theme_color_override("font_color", GREEN if success else RED)
	_forge_result_lbl.modulate.a = 1.0
	var tw3: Tween = create_tween()
	tw3.tween_interval(2.2)
	tw3.tween_property(_forge_result_lbl, "modulate:a", 0.0, 0.6)


# ============================================================================== helpers
func _icon_rect(tex: Texture2D, px: int) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _wrap_label(txt: String, font_px: int, col: Color, min_w: int) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(min_w, 0)
	l.add_theme_font_size_override("font_size", font_px)
	l.add_theme_color_override("font_color", col)
	return l


func _style_scrollbar(sc: ScrollContainer) -> void:
	var vs: VScrollBar = sc.get_v_scroll_bar()
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color(0.03, 0.06, 0.13, 0.8)
	track.set_corner_radius_all(4)
	track.content_margin_left = 3
	track.content_margin_right = 3
	var grab: StyleBoxFlat = StyleBoxFlat.new()
	grab.bg_color = Color(0.85, 0.68, 0.33, 0.85)
	grab.set_corner_radius_all(4)
	var grab_h: StyleBoxFlat = grab.duplicate() as StyleBoxFlat
	grab_h.bg_color = StarlightThemeHelper.GOLD_BRIGHT
	vs.add_theme_stylebox_override("scroll", track)
	vs.add_theme_stylebox_override("grabber", grab)
	vs.add_theme_stylebox_override("grabber_highlight", grab_h)
	vs.add_theme_stylebox_override("grabber_pressed", grab_h)
	vs.custom_minimum_size = Vector2(8, 0)


static func _ui_icon(glyph: String) -> Texture2D:
	return EquipmentData._load_cached("res://assets/ui/icons/ui/%s.png" % glyph)


static func _item_icon(item_id: String) -> Texture2D:
	var it: ItemData = DataRegistry.get_item(item_id)
	if it != null:
		return it.get_icon_texture()
	return EquipmentData._load_cached("res://assets/ui/icons/items/%s.png" % item_id)


static func _fmt_int(n: int) -> String:
	var s: String = str(absi(n))
	var out: String = ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _fmt_stat(key: String, v: float, signed: bool) -> String:
	var pre: String = "+" if signed and v > 0 else ""
	match key:
		"crit_rate":
			return "%s%.1f%%" % [pre, v]
		"attack_speed_pct", "move_speed_pct":
			return "%s%d%%" % [pre, int(round(v * 100.0))]
	return "%s%s" % [pre, _fmt_int(int(round(v)))]


## Icon reward strip shared by Buku Quest / NPC dialogs: EXP, Gold, SC and item/gear icons.
static func build_reward_row(qd: QuestData, font_px: int = 12) -> HFlowContainer:
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var head: Label = Label.new()
	head.text = "Hadiah:"
	head.add_theme_font_size_override("font_size", font_px)
	head.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
	row.add_child(head)
	if qd == null:
		return row
	var chips: Array = []
	if qd.reward_exp > 0:
		chips.append([_ui_icon("power"), "%s EXP" % _fmt_int(qd.reward_exp), StarlightThemeHelper.CRYSTAL_CYAN, ""])
	if qd.reward_gold > 0:
		chips.append([_ui_icon("coin"), "%s Gold" % _fmt_int(qd.reward_gold), StarlightThemeHelper.GOLD_BRIGHT, ""])
	if qd.reward_starlight_coins > 0:
		chips.append([_item_icon("starlight_stone"), "%d SC" % qd.reward_starlight_coins, Color("#C4B5FD"), ""])
	for rw: Dictionary in qd.reward_items:
		var rid: String = String(rw.get("item_id", rw.get("id", "")))
		var qty: int = int(rw.get("qty", 1))
		var eq: EquipmentData = DataRegistry.get_equipment(rid)
		if eq != null:
			chips.append([eq.get_icon_texture(), eq.display_name, eq.get_rarity_color(), eq.display_name])
			continue
		var it: ItemData = DataRegistry.get_item(rid)
		var nm: String = it.display_name if it != null else rid
		chips.append([_item_icon(rid), "%s x%d" % [nm, qty], it.get_rarity_color() if it != null else StarlightThemeHelper.TEXT_LIGHT, it.description if it != null else ""])
	for c: Array in chips:
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 4)
		hb.tooltip_text = String(c[3])
		var ic: TextureRect = TextureRect.new()
		ic.texture = c[0] as Texture2D
		ic.custom_minimum_size = Vector2(font_px + 10, font_px + 10)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(ic)
		var l: Label = Label.new()
		l.text = String(c[1])
		l.add_theme_font_size_override("font_size", font_px)
		l.add_theme_color_override("font_color", c[2] as Color)
		hb.add_child(l)
		row.add_child(hb)
	return row
