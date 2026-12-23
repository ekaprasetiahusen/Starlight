extends Control
class_name HudController

var _name_job_lbl: Label
var _job_emblem: TextureRect
var _pet_status_lbl: Label
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _mp_bar: ProgressBar
var _mp_lbl: Label
var _exp_bar: ProgressBar
var _exp_lbl: Label
var _gold_lbl: Label

var _target_panel: PanelContainer
var _target_name_lbl: Label
var _target_hp_bar: ProgressBar

var _zone_lbl: Label
var _zone_picker: OptionButton
var _interact_panel: PanelContainer
var _interact_lbl: Label
var _log_lbl: RichTextLabel
var _loot_feed: VBoxContainer
var _log_lines: Array[String] = []

var _skill_buttons: Array[Button] = []
var _skill_icons: Array[TextureRect] = []
var _skill_cd_shades: Array[ColorRect] = []
var _skill_cd_lbls: Array[Label] = []
var _skill_mp_lbls: Array[Label] = []
var _skill_last_ids: Array[String] = ["", "", "", "", "", ""]
var _potion_btn: Button
var _potion_qty_lbl: Label
var _auto_btn: Button
var _auto_state_lbl: Label

var _player_ref: PlayerController
var _active_target: Node3D
var _equip_modal: EquipmentModalController

# Phase 4: modal mandiri (Buku Quest [J], Status [K], Job Master, Pet [P], Dialog NPC) + pelacak quest & badge stat point.
const PROGRESS_MODAL_SCENES: Dictionary = {
	"quest_log": "res://scenes/ui/QuestLogModal.tscn",
	"stats": "res://scenes/ui/StatsModal.tscn",
	"job_master": "res://scenes/ui/JobMasterModal.tscn",
	"pet": "res://scenes/ui/PetModal.tscn",
	"npc_dialog": "res://scenes/ui/NpcDialogModal.tscn",
}
const PROGRESS_MODAL_NODE: String = "ProgressModal"
var _quest_tracker_lbl: Label
var _stat_point_lbl: Label
var _status_badge: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_equip_modal = EquipmentModalController.new()
	add_child(_equip_modal)
	_connect_events()
	_refresh_player_panel()
	_refresh_quest_tracker()
	_push_log("Selamat datang di Hutan Starlight! WASD gerak, LMB/1-5 serang, I Tas & Gear, T Auto-Battle.")


func bind_player(p: PlayerController) -> void:
	_player_ref = p


func _connect_events() -> void:
	EventBus.player_stats_changed.connect(_refresh_player_panel)
	EventBus.player_hp_mp_changed.connect(func(_hp: int, _mhp: int, _mp: int, _mmp: int) -> void: _refresh_player_panel())
	EventBus.player_exp_changed.connect(func(_e: int, _req: int, _lv: int) -> void: _refresh_player_panel())
	EventBus.player_leveled_up.connect(func(lv: int) -> void: _push_log("LEVEL UP! Sekarang Lv. %d (+3 Stat, +1 Skill)!" % lv))
	EventBus.target_changed.connect(_on_target_changed)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.monster_killed.connect(func(mid: String, exp_r: int, gold_r: int) -> void:
		var md: MonsterData = DataRegistry.get_monster(mid)
		var mname: String = md.display_name if md != null else mid
		_push_log("Kalahkan %s (+%d EXP, +%d Gold)" % [mname, exp_r, gold_r])
		_refresh_player_panel()
	)
	EventBus.ui_toast_requested.connect(func(msg: String) -> void: _push_log(msg))
	EventBus.inventory_changed.connect(_refresh_hotbar)
	EventBus.loot_collected.connect(_on_loot_collected)
	EventBus.character_bag_requested.connect(func(tab_idx: int) -> void:
		if _equip_modal != null:
			_equip_modal.open_modal(tab_idx)
	)
	EventBus.quest_updated.connect(_on_quest_changed_for_tracker)
	EventBus.quest_tracking_changed.connect(_on_quest_changed_for_tracker)
	EventBus.inventory_changed.connect(_refresh_quest_tracker)
	EventBus.npc_dialog_requested.connect(_on_npc_dialog_requested)
	EventBus.ui_modal_requested.connect(_on_ui_modal_requested)


func _on_quest_changed_for_tracker(_qid: String) -> void:
	_refresh_quest_tracker()


func _on_ui_modal_requested(modal_id: String) -> void:
	open_progress_modal(modal_id, false)


func _build_hud() -> void:
	# --- TOP-LEFT: Player Status Frame (Starlight Astral Royal + Job Emblem + Pet/Mount Row) ---
	var tl: PanelContainer = PanelContainer.new()
	tl.position = Vector2(16, 16)
	tl.custom_minimum_size = Vector2(332, 136)
	tl.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.DARK_GLASS, StarlightThemeHelper.GOLD_BORDER, 12, 2, 10))
	add_child(tl)

	var tl_root: VBoxContainer = VBoxContainer.new()
	tl_root.add_theme_constant_override("separation", 5)
	tl.add_child(tl_root)

	var tl_top: HBoxContainer = HBoxContainer.new()
	tl_top.add_theme_constant_override("separation", 10)
	tl_root.add_child(tl_top)

	var emb_frame: PanelContainer = PanelContainer.new()
	emb_frame.custom_minimum_size = Vector2(46, 46)
	emb_frame.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.ROYAL_CARD, StarlightThemeHelper.GOLD_BRIGHT, 10, 2, 3))
	tl_top.add_child(emb_frame)

	_job_emblem = TextureRect.new()
	_job_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_job_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emb_frame.add_child(_job_emblem)

	var tlv: VBoxContainer = VBoxContainer.new()
	tlv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tlv.add_theme_constant_override("separation", 4)
	tl_top.add_child(tlv)

	_name_job_lbl = Label.new()
	_name_job_lbl.add_theme_font_size_override("font_size", 15)
	_name_job_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	tlv.add_child(_name_job_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 17)
	StarlightThemeHelper.style_progress_bar(_hp_bar, StarlightThemeHelper.HP_RED)
	tlv.add_child(_hp_bar)
	_hp_lbl = _overlay_bar_label(_hp_bar)

	_mp_bar = ProgressBar.new()
	_mp_bar.custom_minimum_size = Vector2(0, 15)
	StarlightThemeHelper.style_progress_bar(_mp_bar, StarlightThemeHelper.MP_BLUE)
	tlv.add_child(_mp_bar)
	_mp_lbl = _overlay_bar_label(_mp_bar)

	_exp_bar = ProgressBar.new()
	_exp_bar.custom_minimum_size = Vector2(0, 13)
	StarlightThemeHelper.style_progress_bar(_exp_bar, StarlightThemeHelper.EXP_GOLD)
	tl_root.add_child(_exp_bar)
	_exp_lbl = _overlay_bar_label(_exp_bar)

	var div_line: ColorRect = ColorRect.new()
	div_line.custom_minimum_size = Vector2(0, 1)
	div_line.color = Color(0.85, 0.69, 0.35, 0.45)
	tl_root.add_child(div_line)

	_gold_lbl = Label.new()
	_gold_lbl.add_theme_font_size_override("font_size", 12)
	_gold_lbl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_LIGHT)
	tl_root.add_child(_gold_lbl)

	_stat_point_lbl = Label.new()
	_stat_point_lbl.add_theme_font_size_override("font_size", 11)
	_stat_point_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	_stat_point_lbl.visible = false
	tl_root.add_child(_stat_point_lbl)

	_pet_status_lbl = Label.new()
	_pet_status_lbl.add_theme_font_size_override("font_size", 11)
	_pet_status_lbl.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	tl_root.add_child(_pet_status_lbl)

	var gear_row: HBoxContainer = HBoxContainer.new()
	gear_row.add_theme_constant_override("separation", 6)
	tl_root.add_child(gear_row)

	var gear_btn: Button = Button.new()
	gear_btn.text = "Tas [I]"
	gear_btn.custom_minimum_size = Vector2(106, 30)
	gear_btn.add_theme_font_size_override("font_size", 12)
	StarlightThemeHelper.style_game_button(gear_btn, "royal", "bag", 18, 8)
	gear_btn.pressed.connect(func() -> void:
		if _equip_modal != null:
			_equip_modal.open_modal(EquipmentModalController.TAB_GEAR)
	)
	gear_row.add_child(gear_btn)

	var shop_btn: Button = Button.new()
	shop_btn.text = "Toko Gear"
	shop_btn.custom_minimum_size = Vector2(124, 30)
	shop_btn.add_theme_font_size_override("font_size", 12)
	StarlightThemeHelper.style_game_button(shop_btn, "royal", "store", 18, 8)
	shop_btn.pressed.connect(func() -> void:
		if _equip_modal != null:
			_equip_modal.open_modal(EquipmentModalController.TAB_SHOP)
	)
	gear_row.add_child(shop_btn)

	# --- TOP-CENTER: Target HP Bar ---
	_target_panel = PanelContainer.new()
	_target_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_target_panel.offset_left = -180
	_target_panel.offset_right = 180
	_target_panel.offset_top = 16
	_target_panel.offset_bottom = 70
	_target_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.DARK_GLASS, StarlightThemeHelper.HP_RED, 10, 2, 8))
	_target_panel.visible = false
	add_child(_target_panel)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	_target_panel.add_child(tv)

	_target_name_lbl = Label.new()
	_target_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_name_lbl.add_theme_font_size_override("font_size", 14)
	_target_name_lbl.add_theme_color_override("font_color", Color.WHITE)
	tv.add_child(_target_name_lbl)

	_target_hp_bar = ProgressBar.new()
	_target_hp_bar.custom_minimum_size = Vector2(0, 16)
	StarlightThemeHelper.style_progress_bar(_target_hp_bar, StarlightThemeHelper.HP_RED)
	tv.add_child(_target_hp_bar)

	# --- TOP-RIGHT: Zone, Quick-Travel Map Selector & Active Quest Tracker ---
	var tr: PanelContainer = PanelContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -316
	tr.offset_right = -16
	tr.offset_top = 16
	tr.offset_bottom = 176
	tr.custom_minimum_size = Vector2(300, 0)
	tr.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.DARK_GLASS, StarlightThemeHelper.GOLD_BORDER, 12, 2, 10))
	add_child(tr)

	var trv: VBoxContainer = VBoxContainer.new()
	trv.add_theme_constant_override("separation", 6)
	tr.add_child(trv)

	_zone_lbl = Label.new()
	_zone_lbl.text = "Hutan Starlight (Lv. 1–10)"
	_zone_lbl.clip_text = true
	_zone_lbl.add_theme_font_size_override("font_size", 14)
	_zone_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	trv.add_child(_zone_lbl)

	_zone_picker = OptionButton.new()
	_zone_picker.custom_minimum_size = Vector2(0, 28)
	_zone_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zone_picker.fit_to_longest_item = false
	_zone_picker.clip_text = true
	_zone_picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_zone_picker.add_theme_font_size_override("font_size", 12)
	var all_z: Array[String] = WorldMapBuilder.get_all_zone_ids()
	for i: int in range(all_z.size()):
		var zid: String = all_z[i]
		var zmeta: Dictionary = WorldMapBuilder.get_zone_meta(zid)
		_zone_picker.add_item("%d. %s (%s)" % [i + 1, String(zmeta["name"]), String(zmeta["lv"])], i)
		_zone_picker.set_item_metadata(i, zid)
	StarlightThemeHelper.style_option_button(_zone_picker, 7)
	_zone_picker.item_selected.connect(func(idx: int) -> void:
		var chosen_zone: String = String(_zone_picker.get_item_metadata(idx))
		if chosen_zone != GameState.current_zone:
			AudioManager.play_sfx_id("portal_warp")
			EventBus.zone_change_requested.emit(chosen_zone, "default")
	)
	trv.add_child(_zone_picker)
	# Teleport bebas 12 map hanya untuk debug; pemain biasa berpindah zona lewat ZonePortal.
	_zone_picker.visible = DataRegistry.is_feature_enabled("enable_debug_overlay")

	var q_box: PanelContainer = PanelContainer.new()
	q_box.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.ROYAL_CARD, Color(0.34, 0.84, 1.0, 0.55), 7, 1, 7))
	trv.add_child(q_box)

	_quest_tracker_lbl = Label.new()
	_quest_tracker_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_tracker_lbl.add_theme_font_size_override("font_size", 11)
	_quest_tracker_lbl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_LIGHT)
	q_box.add_child(_quest_tracker_lbl)

	# --- CENTER-BOTTOM (ABOVE HOTBAR): Floating [F] Interaction Prompt ---
	_interact_panel = PanelContainer.new()
	_interact_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_panel.offset_left = -210
	_interact_panel.offset_right = 210
	_interact_panel.offset_top = -124
	_interact_panel.offset_bottom = -86
	_interact_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color(0.08, 0.14, 0.24, 0.90), StarlightThemeHelper.GOLD_BRIGHT, 10, 2, 6))
	_interact_panel.visible = false
	add_child(_interact_panel)

	_interact_lbl = Label.new()
	_interact_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_interact_lbl.add_theme_font_size_override("font_size", 14)
	_interact_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	_interact_panel.add_child(_interact_lbl)

	# --- BOTTOM-LEFT: Compact Combat Log ---
	var bl: PanelContainer = PanelContainer.new()
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.offset_left = 16
	bl.offset_right = 304
	bl.offset_top = -112
	bl.offset_bottom = -16
	bl.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.DARK_GLASS, StarlightThemeHelper.GOLD_BORDER, 10, 1, 8))
	add_child(bl)

	_log_lbl = RichTextLabel.new()
	_log_lbl.bbcode_enabled = true
	_log_lbl.scroll_active = false
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_lbl.add_theme_font_size_override("normal_font_size", 11)
	_log_lbl.add_theme_color_override("default_color", Color("#E6F2FF"))
	bl.add_child(_log_lbl)

	# --- LEFT: Icon Loot Notification Feed (same item icons as the bag) ---
	_loot_feed = VBoxContainer.new()
	_loot_feed.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_loot_feed.offset_left = 16
	_loot_feed.offset_right = 300
	_loot_feed.offset_top = -330
	_loot_feed.offset_bottom = -124
	_loot_feed.alignment = BoxContainer.ALIGNMENT_END
	_loot_feed.add_theme_constant_override("separation", 4)
	_loot_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_loot_feed)

	# --- BOTTOM-CENTER: RPG Icon Action Hotbar ---
	var bc: PanelContainer = PanelContainer.new()
	bc.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bc.offset_left = -290
	bc.offset_right = 290
	bc.offset_top = -84
	bc.offset_bottom = -14
	bc.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.DARK_GLASS, StarlightThemeHelper.GOLD_BORDER, 12, 2, 7))
	add_child(bc)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	bc.add_child(hb)

	# [LMB] Basic Attack Icon Slot
	var hit_slot: Dictionary = _create_icon_slot("[LMB]", "res://assets/ui/icons/skills/basic_attack.png", false)
	var hit_btn: Button = hit_slot["btn"] as Button
	hit_btn.tooltip_text = "Basic Attack [LMB / Space]\nSerangan dasar real-time."
	hit_btn.pressed.connect(func() -> void:
		if _player_ref != null:
			_player_ref.call("_try_basic_attack")
	)
	hb.add_child(hit_btn)

	# [1..5] + [R] Ultimate Skill Icon Slots
	var key_tags: Array[String] = ["1", "2", "3", "4", "5", "R"]
	for i: int in range(6):
		var is_ult: bool = (i == 5)
		var slot: Dictionary = _create_icon_slot(key_tags[i], "", is_ult)
		var sb: Button = slot["btn"] as Button
		sb.pressed.connect(func() -> void:
			if _player_ref != null:
				_player_ref.call("_try_skill_slot", i)
		)
		hb.add_child(sb)
		_skill_buttons.append(sb)
		_skill_icons.append(slot["icon"] as TextureRect)
		_skill_cd_shades.append(slot["shade"] as ColorRect)
		_skill_cd_lbls.append(slot["cd"] as Label)
		_skill_mp_lbls.append(slot["sub"] as Label)

	# [Q] HP Potion Icon Slot
	var pot_slot: Dictionary = _create_icon_slot("Q", "res://assets/ui/icons/items/potion_s.png", false)
	_potion_btn = pot_slot["btn"] as Button
	_potion_btn.tooltip_text = "HP Potion [Q]\nMemulihkan HP secara instan."
	_potion_qty_lbl = pot_slot["sub"] as Label
	_potion_btn.pressed.connect(func() -> void:
		if _player_ref != null:
			_player_ref.skill_executor.use_best_potion(_player_ref.global_position)
	)
	hb.add_child(_potion_btn)

	# [T] AUTO Battle Icon Slot
	var auto_slot: Dictionary = _create_icon_slot("T", "res://assets/ui/icons/skills/auto_battle.png", false)
	_auto_btn = auto_slot["btn"] as Button
	_auto_btn.tooltip_text = "Auto-Battle [T]\nAktifkan / matikan mode bertarung otomatis."
	_auto_state_lbl = auto_slot["sub"] as Label
	_auto_state_lbl.text = "OFF"
	_auto_btn.pressed.connect(func() -> void:
		GameState.auto_battle_enabled = not GameState.auto_battle_enabled
		EventBus.ui_toast_requested.emit("Auto-Battle: %s" % ("AKTIF" if GameState.auto_battle_enabled else "NONAKTIF"))
	)
	hb.add_child(_auto_btn)

	# --- RIGHT DOCK (BELOW ZONE PANEL): Tactile RPG Icon Menu Dock (Karakter / Tas / Quest / Pet / Tempa) ---
	var dock: HBoxContainer = HBoxContainer.new()
	dock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dock.offset_left = -422
	dock.offset_right = -16
	dock.offset_top = 186
	dock.offset_bottom = 242
	dock.alignment = BoxContainer.ALIGNMENT_END
	dock.add_theme_constant_override("separation", 5)
	add_child(dock)

	for dm: Array in [
		["character", "character", "Karakter", "Buka Status Karakter [C]"],
		["stats",     "skill",     "Status",   "Bagi Stat Point & Naik Job [K]"],
		["bag",       "bag",       "Tas",      "Buka Tas & Item [I]"],
		["quest",     "quest",     "Quest",    "Buka Daftar Quest [J]"],
		["pet",       "pet",       "Pet",      "Buka Pet & Mount [P]"],
		["forge",     "forge",     "Tempa",    "Buka Tempa Senjata [B]"],
	]:
		var db: Button = Button.new()
		db.tooltip_text = String(dm[3])
		StarlightThemeHelper.style_icon_dock_button(db, String(dm[1]), String(dm[2]), false)
		var dock_id: String = String(dm[0])
		db.pressed.connect(func() -> void:
			if dock_id in ["stats", "quest", "pet"]:
				open_progress_modal("quest_log" if dock_id == "quest" else dock_id)
			else:
				_open_rpg_hub(dock_id)
		)
		dock.add_child(db)
		if dock_id == "stats":
			_status_badge = Label.new()
			_status_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			_status_badge.offset_left = -22
			_status_badge.offset_top = -4
			_status_badge.offset_right = 2
			_status_badge.offset_bottom = 16
			_status_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_status_badge.add_theme_font_size_override("font_size", 11)
			_status_badge.add_theme_color_override("font_color", Color.WHITE)
			var bsb: StyleBoxFlat = StyleBoxFlat.new()
			bsb.bg_color = StarlightThemeHelper.HP_RED
			bsb.set_corner_radius_all(9)
			bsb.border_color = StarlightThemeHelper.GOLD_BRIGHT
			bsb.set_border_width_all(1)
			_status_badge.add_theme_stylebox_override("normal", bsb)
			_status_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_status_badge.visible = false
			db.add_child(_status_badge)

	# --- BOTTOM-RIGHT: Save & Menu (Unified Royal Crest + Medallion Icons) ---
	var br: HBoxContainer = HBoxContainer.new()
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.offset_left = -246
	br.offset_right = -16
	br.offset_top = -60
	br.offset_bottom = -16
	br.add_theme_constant_override("separation", 8)
	add_child(br)

	var save_btn: Button = Button.new()
	save_btn.text = "Simpan"
	save_btn.custom_minimum_size = Vector2(108, 44)
	save_btn.add_theme_font_size_override("font_size", 13)
	StarlightThemeHelper.style_game_button(save_btn, "royal", "save", 22, 11)
	save_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if SaveManager.save_game():
			_push_log("Game tersimpan!")
	)
	br.add_child(save_btn)

	var esc_btn: Button = Button.new()
	esc_btn.text = "Menu [Esc]"
	esc_btn.custom_minimum_size = Vector2(114, 44)
	esc_btn.add_theme_font_size_override("font_size", 13)
	StarlightThemeHelper.style_game_button(esc_btn, "royal", "menu", 22, 11)
	esc_btn.pressed.connect(func() -> void:
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		Input.parse_input_event(ev)
	)
	br.add_child(esc_btn)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			match ke.keycode:
				KEY_C: _open_rpg_hub("character")
				KEY_E, KEY_I:
					# [I] and [E] open the SAME "Karakter & Tas" window
					if _equip_modal != null:
						_equip_modal.toggle_modal(EquipmentModalController.TAB_GEAR)
				KEY_B:
					if _equip_modal != null:
						_equip_modal.toggle_modal(EquipmentModalController.TAB_FORGE)
	if event.is_action_pressed("ui_quest_log"):
		open_progress_modal("quest_log")
	elif event.is_action_pressed("ui_stats"):
		open_progress_modal("stats")
	elif event.is_action_pressed("ui_pet"):
		open_progress_modal("pet")


# Buka modal progres mandiri. toggle=true: menekan hotkey yang sama menutup modal yang sedang terbuka.
func open_progress_modal(modal_id: String, toggle: bool = true) -> Node:
	var existing: Node = get_node_or_null(PROGRESS_MODAL_NODE)
	if existing != null:
		var same: bool = String(existing.get_meta("modal_id", "")) == modal_id
		remove_child(existing)
		existing.queue_free()
		if same and toggle:
			AudioManager.play_ui_click()
			return null
	var path: String = String(PROGRESS_MODAL_SCENES.get(modal_id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		# Modal belum tersedia: pakai tab InGameMenu lama.
		_open_rpg_hub({"quest_log": "quest", "stats": "character", "job_master": "character"}.get(modal_id, modal_id))
		return null
	AudioManager.play_sfx_id("ui_panel")
	var m: Node = (load(path) as PackedScene).instantiate()
	m.name = PROGRESS_MODAL_NODE
	m.set_meta("modal_id", modal_id)
	add_child(m)
	return m


func _on_npc_dialog_requested(npc_id: String, npc_name: String, npc_role: String, idle_line: String, is_shop: bool) -> void:
	var existing: Node = get_node_or_null(PROGRESS_MODAL_NODE)
	if existing != null:
		remove_child(existing)
		existing.queue_free()
	var path: String = String(PROGRESS_MODAL_SCENES["npc_dialog"])
	if not ResourceLoader.exists(path):
		EventBus.ui_toast_requested.emit("%s: \"%s\"" % [npc_name, idle_line])
		return
	var m: Node = (load(path) as PackedScene).instantiate()
	if m.has_method("setup"):
		m.call("setup", npc_id, npc_name, npc_role, idle_line, is_shop)
	m.name = PROGRESS_MODAL_NODE
	m.set_meta("modal_id", "npc_dialog")
	add_child(m)


func _refresh_quest_tracker() -> void:
	if _quest_tracker_lbl == null:
		return
	var qid: String = QuestManager.get_hud_quest_id()
	var qd: QuestData = DataRegistry.get_quest(qid)
	if qd == null:
		_quest_tracker_lbl.text = "Quest Aktif: -\nBuru monster untuk naik level, atau bicara dengan NPC bertanda [!].\n[J] Buku Quest • [K] Status • [P] Pet"
		return
	var lines: Array[String] = []
	var ready: bool = QuestManager.get_display_status(qid) == QuestManager.STATUS_READY
	lines.append(("★ " if QuestManager.get_tracked_quest_id() == qid else "") + qd.display_name)
	if ready:
		lines.append("✔ Siap diserahkan ke %s" % QuestManager.get_npc_name(qd.issuer_npc_id))
	else:
		for row: Dictionary in QuestManager.get_objective_rows(qid):
			lines.append("%s %s %d/%d" % ["✔" if bool(row["done"]) else "•", String(row["label"]), int(row["current"]), int(row["required"])])
	_quest_tracker_lbl.text = "\n".join(lines)


func _open_rpg_hub(tab_id: String) -> void:
	AudioManager.play_ui_click()
	# Bag & forge live in the unified "Karakter & Tas" window (no second bag/forge system)
	if tab_id in ["bag", "forge"] and _equip_modal != null:
		var stale: Node = get_node_or_null("InGameMenuModal")
		if stale != null:
			stale.queue_free()
		_equip_modal.open_modal(EquipmentModalController.TAB_FORGE if tab_id == "forge" else EquipmentModalController.TAB_GEAR)
		return
	var existing: Node = get_node_or_null("InGameMenuModal")
	if existing != null:
		existing.queue_free()
		return
	var p: String = "res://scenes/ui/InGameMenuModal.tscn"
	if ResourceLoader.exists(p):
		var m: InGameMenuController = (load(p) as PackedScene).instantiate() as InGameMenuController
		if m != null:
			m.name = "InGameMenuModal"
			m.open_tab(tab_id)
			add_child(m)


func _create_icon_slot(key_tag: String, default_icon_path: String, is_ult: bool) -> Dictionary:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(56, 56)
	btn.text = ""
	StarlightThemeHelper.style_button(
		btn,
		Color("#2A1B4D") if is_ult else Color("#0D1A36"),
		Color("#482D82") if is_ult else Color("#1A3466"),
		StarlightThemeHelper.GOLD_BRIGHT if is_ult else StarlightThemeHelper.GOLD_BORDER,
		StarlightThemeHelper.TEXT_LIGHT,
		8
	)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_rect.offset_left = 3
	icon_rect.offset_top = 3
	icon_rect.offset_right = -3
	icon_rect.offset_bottom = -3
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not default_icon_path.is_empty() and ResourceLoader.exists(default_icon_path):
		icon_rect.texture = load(default_icon_path) as Texture2D
	btn.add_child(icon_rect)

	var shade: ColorRect = ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = 3
	shade.offset_top = 3
	shade.offset_right = -3
	shade.offset_bottom = -3
	shade.color = Color(0.04, 0.06, 0.12, 0.72)
	shade.visible = false
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(shade)

	var cd_lbl: Label = Label.new()
	cd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cd_lbl.add_theme_font_size_override("font_size", 15)
	cd_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	cd_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	cd_lbl.add_theme_constant_override("outline_size", 3)
	cd_lbl.visible = false
	cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(cd_lbl)

	var key_lbl: Label = Label.new()
	key_lbl.position = Vector2(4, 2)
	key_lbl.text = key_tag
	key_lbl.add_theme_font_size_override("font_size", 10)
	key_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT if is_ult else Color.WHITE)
	key_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	key_lbl.add_theme_constant_override("outline_size", 3)
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(key_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub_lbl.offset_top = -15
	sub_lbl.offset_bottom = -2
	sub_lbl.offset_right = -4
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub_lbl.add_theme_font_size_override("font_size", 10)
	sub_lbl.add_theme_color_override("font_color", Color("#9BE4FF"))
	sub_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	sub_lbl.add_theme_constant_override("outline_size", 3)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(sub_lbl)

	return {"btn": btn, "icon": icon_rect, "shade": shade, "cd": cd_lbl, "sub": sub_lbl}


func _overlay_bar_label(bar: ProgressBar) -> Label:
	var l: Label = Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color.WHITE)
	bar.add_child(l)
	return l


func _process(_delta: float) -> void:
	_refresh_hotbar()
	_refresh_target_bar()


func _refresh_player_panel() -> void:
	var p: Dictionary = GameState.player
	var stats: Dictionary = GameState.get_computed_stats()
	var jd: JobData = DataRegistry.get_job(String(p.get("job_id", "fighter")))
	var jname: String = jd.display_name if jd != null else "Fighter"
	var lv: int = int(p.get("level", 1))
	_name_job_lbl.text = "%s  •  Lv.%d %s" % [String(p.get("name", "Hero")), lv, jname]

	var hp: int = int(p.get("hp", 100))
	var mhp: int = int(stats["max_hp"])
	_hp_bar.max_value = mhp
	_hp_bar.value = hp
	_hp_lbl.text = "HP %d / %d" % [hp, mhp]

	var mp: int = int(p.get("mp", 60))
	var mmp: int = int(stats["max_mp"])
	_mp_bar.max_value = mmp
	_mp_bar.value = mp
	_mp_lbl.text = "MP %d / %d" % [mp, mmp]

	var exp_v: int = int(p.get("exp", 0))
	var exp_req: int = StatCalculator.exp_required(lv)
	_exp_bar.max_value = exp_req
	_exp_bar.value = exp_v
	_exp_lbl.text = "EXP %d / %d" % [exp_v, exp_req]

	_gold_lbl.text = "Gold: %d G  |  SC: %d  |  Rank %s" % [int(p.get("gold", 0)), int(p.get("starlight_coins", 0)), String(p.get("guild_rank", "E"))]
	var free_pts: int = int(p.get("stat_points", 0))
	if _stat_point_lbl != null:
		_stat_point_lbl.visible = free_pts > 0
		_stat_point_lbl.text = "★ %d Stat Point belum dibagi — tekan [K]" % free_pts
	if _status_badge != null:
		_status_badge.visible = free_pts > 0
		_status_badge.text = str(free_pts) if free_pts < 100 else "99+"
	if _job_emblem != null and jd != null and not jd.unlocked_skill_ids.is_empty():
		var first_sd: SkillData = DataRegistry.get_skill(jd.unlocked_skill_ids[0])
		if first_sd != null:
			_job_emblem.texture = first_sd.get_icon_texture()
	if _pet_status_lbl != null:
		var pet_st: Dictionary = GameState.get_active_pet_state()
		if not pet_st.is_empty():
			var m_tag: String = "MOUNTED" if GameState.is_mounted else ("[M] Mount Siap" if int(pet_st.get("stage", 1)) >= 2 else "Companion")
			_pet_status_lbl.text = "Pet: %s Lv.%d • %s" % [String(pet_st.get("nickname", "Pet")), int(pet_st.get("level", 1)), m_tag]
		else:
			_pet_status_lbl.text = "Pet: Belum Aktif • [M] Mount (Lv.25+)"


func _refresh_hotbar() -> void:
	var hotbar: Array = GameState.player.get("hotbar", [])
	var key_tags: Array[String] = ["1", "2", "3", "4", "5", "R"]
	for i: int in range(mini(6, _skill_buttons.size())):
		var sid: String = String(hotbar[i]) if i < hotbar.size() else ""
		var sd: SkillData = DataRegistry.get_skill(sid)
		var sk_lv: int = GameState.get_skill_level(sid) if sd != null else 1
		var slot_key: String = "%s:%d" % [sid, sk_lv]
		if slot_key != _skill_last_ids[i]:
			_skill_last_ids[i] = slot_key
			if sd != null:
				var eff_mp: int = sd.get_effective_mp_cost(sk_lv)
				_skill_icons[i].texture = sd.get_icon_texture()
				_skill_icons[i].visible = true
				_skill_mp_lbls[i].text = "%d" % eff_mp if eff_mp > 0 else ""
				_skill_buttons[i].tooltip_text = "[%s] %s Lv.%d (MP %d | CD %.1fs)\n%s" % [key_tags[i], sd.display_name, sk_lv, eff_mp, sd.get_effective_cooldown(sk_lv), sd.description]
			else:
				_skill_icons[i].texture = null
				_skill_icons[i].visible = false
				_skill_mp_lbls[i].text = ""
				_skill_buttons[i].tooltip_text = "Slot [%s] kosong" % key_tags[i]
		if sd != null:
			var cd: float = _player_ref.skill_executor.get_cooldown_remaining(sid) if _player_ref != null else 0.0
			_skill_cd_shades[i].visible = cd > 0.0
			_skill_cd_lbls[i].visible = cd > 0.0
			if cd > 0.0:
				_skill_cd_lbls[i].text = "%.1f" % cd
		else:
			_skill_cd_shades[i].visible = false
			_skill_cd_lbls[i].visible = false

	var pots: int = GameState.get_item_qty("potion_s") + GameState.get_item_qty("potion_m") + GameState.get_item_qty("potion_l")
	if _potion_qty_lbl != null:
		_potion_qty_lbl.text = "x%d" % pots
	# [Q] shows the icon of the potion that will be drunk next (same icon as in the bag)
	var next_pot: String = "potion_s"
	for pid: String in ["potion_s", "potion_m", "potion_l"]:
		if GameState.get_item_qty(pid) > 0:
			next_pot = pid
			break
	if _potion_btn != null and String(_potion_btn.get_meta("pot_id", "")) != next_pot:
		_potion_btn.set_meta("pot_id", next_pot)
		var pit: ItemData = DataRegistry.get_item(next_pot)
		var pic: TextureRect = _potion_btn.get_child(0) as TextureRect
		if pit != null and pic != null:
			pic.texture = pit.get_icon_texture()
			_potion_btn.tooltip_text = "%s [Q]\n%s" % [pit.display_name, pit.description]

	if _auto_state_lbl != null:
		_auto_state_lbl.text = "ON" if GameState.auto_battle_enabled else "OFF"
		_auto_state_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT if GameState.auto_battle_enabled else Color("#CBD5E1"))
	if GameState.auto_battle_enabled:
		StarlightThemeHelper.style_button(_auto_btn, StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.INK_DARK, 8)
	else:
		StarlightThemeHelper.style_button(_auto_btn, Color("#1B2E48"), Color("#2D4F7A"), StarlightThemeHelper.SKY_PRIMARY, Color.WHITE, 8)


func _on_target_changed(mob: Node3D) -> void:
	_active_target = mob
	_refresh_target_bar()


func set_zone_info(zone_id: String, zone_name: String, level_range: String) -> void:
	if _zone_lbl != null:
		_zone_lbl.text = "%s (%s)" % [zone_name, level_range]
	if _zone_picker != null:
		for i: int in range(_zone_picker.item_count):
			if String(_zone_picker.get_item_metadata(i)) == zone_id:
				_zone_picker.select(i)
				break
	_push_log("Memasuki zona: %s (%s)" % [zone_name, level_range])


func set_interact_prompt(prompt_text: String) -> void:
	if _interact_panel == null or _interact_lbl == null:
		return
	if prompt_text.is_empty():
		_interact_panel.visible = false
	else:
		_interact_lbl.text = prompt_text
		_interact_panel.visible = true


func _refresh_target_bar() -> void:
	if is_instance_valid(_active_target) and bool(_active_target.get("is_alive")):
		_target_panel.visible = true
		var md: MonsterData = _active_target.get("monster_data") as MonsterData
		var cur_hp: int = int(_active_target.get("current_hp"))
		var max_hp: int = md.max_hp if md != null else maxi(1, cur_hp)
		var ov_name: String = String(_active_target.get("display_name_override")) if _active_target.get("display_name_override") != null else ""
		var dum_name: String = String(_active_target.get("dummy_name")) if _active_target.get("dummy_name") != null else ""
		var shown_name: String = ov_name if not ov_name.is_empty() else (dum_name if not dum_name.is_empty() else (md.display_name if md != null else "Target"))
		_target_name_lbl.text = "[Lv.%d] %s  (%d/%d)" % [md.level if md != null else 1, shown_name, cur_hp, max_hp]
		_target_hp_bar.max_value = max_hp
		_target_hp_bar.value = cur_hp
	else:
		_target_panel.visible = false


func _on_damage_dealt(_pos: Vector3, amount: int, is_crit: bool, is_heal: bool) -> void:
	if is_heal:
		_push_log("Pulih +%d HP" % amount)
	elif is_crit:
		_push_log("CRIT! %d damage!" % amount)


func _push_log(line: String) -> void:
	_push_log_bbcode(line.replace("[", "[lb]"))


func _push_log_bbcode(bb_line: String) -> void:
	_log_lines.append(bb_line)
	while _log_lines.size() > 4:
		_log_lines.pop_front()
	if _log_lbl != null:
		_log_lbl.text = "\n".join(_log_lines)


## Loot pickup: icon line in the combat log + floating icon card (same icons as the bag).
func _on_loot_collected(item_id: String, amount: int, gold: int) -> void:
	var tex_path: String = ""
	var label: String = item_id
	var col: Color = Color("#D9E2EC")
	var tex: Texture2D = null
	var eq: EquipmentData = DataRegistry.get_equipment(item_id)
	if eq != null:
		tex = eq.get_icon_texture()
		tex_path = eq.icon_path
		label = eq.display_name
		col = eq.get_rarity_color()
	else:
		var it: ItemData = DataRegistry.get_item(item_id)
		if it != null:
			tex = it.get_icon_texture()
			tex_path = it.icon_path
			label = it.display_name
			col = it.get_rarity_color()
	var qty_txt: String = (" x%d" % amount) if amount > 1 else ""
	var gold_txt: String = ("  [img=13x13]res://assets/ui/icons/ui/coin.png[/img] +%d" % gold) if gold > 0 else ""
	var img_tag: String = ("[img=16x16]%s[/img] " % tex_path) if (not tex_path.is_empty() and ResourceLoader.exists(tex_path)) else ""
	_push_log_bbcode("Loot: %s[color=#%s]%s[/color]%s%s" % [img_tag, col.to_html(false), label.replace("[", "[lb]"), qty_txt, gold_txt])

	if _loot_feed == null:
		return
	var card: PanelContainer = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.DARK_GLASS, col, 10, 2, 6))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	card.add_child(hb)
	var ic: TextureRect = TextureRect.new()
	ic.texture = tex
	ic.custom_minimum_size = Vector2(34, 34)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ic)
	var lv: VBoxContainer = VBoxContainer.new()
	lv.add_theme_constant_override("separation", 0)
	hb.add_child(lv)
	var nl: Label = Label.new()
	nl.text = label + qty_txt
	nl.add_theme_font_size_override("font_size", 13)
	nl.add_theme_color_override("font_color", col)
	lv.add_child(nl)
	var sl: Label = Label.new()
	sl.text = ("Masuk Tas [I]  •  +%d Gold" % gold) if gold > 0 else "Masuk Tas [I]"
	sl.add_theme_font_size_override("font_size", 10)
	sl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
	lv.add_child(sl)
	_loot_feed.add_child(card)
	while _loot_feed.get_child_count() > 4:
		var old: Node = _loot_feed.get_child(0)
		_loot_feed.remove_child(old)
		old.queue_free()
	card.modulate.a = 0.0
	var tw: Tween = card.create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.18)
	tw.tween_interval(3.2)
	tw.tween_property(card, "modulate:a", 0.0, 0.5)
	tw.tween_callback(card.queue_free)
