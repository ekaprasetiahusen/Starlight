extends Control
class_name EquipmentModalController

const SLOT_ORDER: Array[Dictionary] = [
	{"slot": "weapon",      "label": "Senjata"},
	{"slot": "offhand",     "label": "Offhand"},
	{"slot": "head",        "label": "Kepala"},
	{"slot": "body",        "label": "Badan"},
	{"slot": "pants",       "label": "Celana"},
	{"slot": "hands",       "label": "Tangan"},
	{"slot": "accessory_1", "label": "Aksesori 1"},
	{"slot": "accessory_2", "label": "Aksesori 2"},
]

const TIER_LEVELS: Array[int] = [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100]

var _active_tab: int = 0 # 0=Equipped, 1=Bag, 2=Shop
var _tab_buttons: Array[Button] = []
var _content_box: VBoxContainer
var _stats_lbl: Label
var _sets_lbl: Label
var _resources_lbl: Label
var _shop_tier_picker: OptionButton
var _shop_job_only: CheckBox
var _use_protect_cb: CheckBox
var _selected_shop_level: int = 1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	EventBus.equipment_changed.connect(_refresh_if_visible)
	EventBus.inventory_changed.connect(_refresh_if_visible)
	EventBus.player_stats_changed.connect(_refresh_if_visible)
	EventBus.equipment_shop_requested.connect(func(_npc_name: String) -> void:
		open_modal(2)
	)


func open_modal(tab_idx: int = 0) -> void:
	visible = true
	var plv: int = int(GameState.player.get("level", 1))
	_selected_shop_level = 1 if plv < 5 else mini(100, (plv / 5) * 5)
	if _shop_tier_picker != null:
		for i: int in range(_shop_tier_picker.item_count):
			if int(_shop_tier_picker.get_item_id(i)) == _selected_shop_level:
				_shop_tier_picker.select(i)
				break
	_switch_tab(tab_idx)


func toggle_modal() -> void:
	if visible:
		visible = false
	else:
		open_modal(0)


func _refresh_if_visible() -> void:
	if visible:
		_refresh_all()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.14, 0.68)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 560)
	panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color(0.07, 0.12, 0.24, 0.96), StarlightThemeHelper.GOLD_BRIGHT, 16, 3, 18))
	center.add_child(panel)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	panel.add_child(root_v)

	# Header Row
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_v.add_child(header)

	var title: Label = Label.new()
	title.text = "⚔ Karakter, Equipment (8 Slot) & Toko Gear Lv. 1–100"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	header.add_child(title)

	var close_btn: Button = Button.new()
	close_btn.text = "Tutup [E]"
	close_btn.custom_minimum_size = Vector2(96, 32)
	StarlightThemeHelper.style_button(close_btn, Color("#A83B45"), Color("#C94A56"), Color("#F5A6AE"), Color.WHITE, 8)
	close_btn.pressed.connect(func() -> void: visible = false)
	header.add_child(close_btn)

	# Resource & Summary Strip
	_resources_lbl = Label.new()
	_resources_lbl.add_theme_font_size_override("font_size", 12)
	_resources_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
	root_v.add_child(_resources_lbl)

	# Tabs + Controls
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_v.add_child(tab_row)

	var tab_titles: Array[String] = ["1. Equipment Aktif (8 Slot)", "2. Tas Equipment", "3. Toko Gear (21 Tier Lv.1–100)"]
	for idx: int in range(tab_titles.size()):
		var tb: Button = Button.new()
		tb.text = tab_titles[idx]
		tb.custom_minimum_size = Vector2(210, 34)
		var captured_idx: int = idx
		tb.pressed.connect(func() -> void: _switch_tab(captured_idx))
		tab_row.add_child(tb)
		_tab_buttons.append(tb)

	_use_protect_cb = CheckBox.new()
	_use_protect_cb.text = "Pakai Protection Scroll"
	_use_protect_cb.add_theme_font_size_override("font_size", 12)
	_use_protect_cb.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	tab_row.add_child(_use_protect_cb)

	# Shop Filter Bar (visible only in Tab 2)
	var shop_bar: HBoxContainer = HBoxContainer.new()
	shop_bar.name = "ShopFilterBar"
	shop_bar.add_theme_constant_override("separation", 10)
	shop_bar.visible = false
	root_v.add_child(shop_bar)

	var tier_lbl: Label = Label.new()
	tier_lbl.text = "Pilih Tingkat Level:"
	tier_lbl.add_theme_font_size_override("font_size", 12)
	tier_lbl.add_theme_color_override("font_color", Color.WHITE)
	shop_bar.add_child(tier_lbl)

	_shop_tier_picker = OptionButton.new()
	_shop_tier_picker.custom_minimum_size = Vector2(210, 30)
	for lv: int in TIER_LEVELS:
		_shop_tier_picker.add_item("Tingkat Lv. %d" % lv, lv)
	_shop_tier_picker.item_selected.connect(func(idx: int) -> void:
		_selected_shop_level = int(_shop_tier_picker.get_item_id(idx))
		_refresh_all()
	)
	shop_bar.add_child(_shop_tier_picker)

	_shop_job_only = CheckBox.new()
	_shop_job_only.text = "Filter Sesuai Jobku"
	_shop_job_only.button_pressed = true
	_shop_job_only.add_theme_font_size_override("font_size", 12)
	_shop_job_only.toggled.connect(func(_v: bool) -> void: _refresh_all())
	shop_bar.add_child(_shop_job_only)

	# Body Split: Scroll List + Right Stats & Set Bonus Panel
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root_v.add_child(body)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_content_box)

	var side: PanelContainer = PanelContainer.new()
	side.custom_minimum_size = Vector2(245, 0)
	side.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color(0.05, 0.09, 0.18, 0.92), StarlightThemeHelper.GOLD_BORDER, 10, 2, 12))
	body.add_child(side)

	var side_v: VBoxContainer = VBoxContainer.new()
	side_v.add_theme_constant_override("separation", 8)
	side.add_child(side_v)

	var st_title: Label = Label.new()
	st_title.text = "Stat Total & Set Bonus"
	st_title.add_theme_font_size_override("font_size", 14)
	st_title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	side_v.add_child(st_title)

	_stats_lbl = Label.new()
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_lbl.add_theme_font_size_override("font_size", 12)
	_stats_lbl.add_theme_color_override("font_color", Color.WHITE)
	side_v.add_child(_stats_lbl)

	var sep: ColorRect = ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.9, 0.75, 0.35, 0.45)
	side_v.add_child(sep)

	_sets_lbl = Label.new()
	_sets_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sets_lbl.add_theme_font_size_override("font_size", 12)
	_sets_lbl.add_theme_color_override("font_color", Color("#86EFAC"))
	side_v.add_child(_sets_lbl)


func _switch_tab(idx: int) -> void:
	_active_tab = idx
	for i: int in range(_tab_buttons.size()):
		if i == idx:
			StarlightThemeHelper.style_button(_tab_buttons[i], StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.INK_DARK, 8)
		else:
			StarlightThemeHelper.style_button(_tab_buttons[i], Color("#1C2F52"), Color("#294474"), StarlightThemeHelper.SKY_PRIMARY, Color.WHITE, 8)
	var shop_bar: Node = find_child("ShopFilterBar", true, false)
	if shop_bar is Control:
		(shop_bar as Control).visible = (idx == 2)
	_refresh_all()


func _refresh_all() -> void:
	var p: Dictionary = GameState.player
	var stats: Dictionary = GameState.get_computed_stats()
	var stones: int = GameState.get_item_qty("starlight_stone")
	var protects: int = GameState.get_item_qty("protection_scroll")
	var bag_cnt: int = (p.get("equipment_bag", []) as Array).size()
	_resources_lbl.text = "Lv.%d %s  |  Gold: %d G  |  Starlight Stone: %d  |  Protection Scroll: %d  |  Tas Gear: %d" % [
		int(p.get("level", 1)), GameState.get_base_job_id().to_upper(), int(p.get("gold", 0)), stones, protects, bag_cnt
	]

	_stats_lbl.text = "HP: %d  |  MP: %d\nP.ATK: %d  |  M.ATK: %d\nDEF: %d  |  CRIT: %.1f%%\nSTR %d • AGI %d • INT %d • VIT %d\nASPD: %.2fx  |  SPD: %.1f" % [
		int(stats["max_hp"]), int(stats["max_mp"]),
		int(stats["patk"]), int(stats["matk"]),
		int(stats["def"]), float(stats["crit_rate"]),
		int(stats["str"]), int(stats["agi"]), int(stats["int"]), int(stats["vit"]),
		float(stats["attack_speed"]), float(stats["move_speed"])
	]

	var active_sets: Array = stats.get("active_sets", []) as Array
	if active_sets.is_empty():
		_sets_lbl.text = "Set Bonus: Belum ada (pasang 2/4 atau 4/4 armor set yang sama)."
	else:
		var lines: Array[String] = ["Set Bonus Aktif:"]
		for s: Variant in active_sets:
			if s is Dictionary:
				var sd: Dictionary = s as Dictionary
				var c: int = int(sd["count"])
				lines.append("• %s (%d/4)" % [String(sd["display_name"]), c])
				if bool(sd["bonus_2pc_active"]):
					lines.append("  [2/4] %s" % String(sd["bonus_2pc_desc"]))
				if bool(sd["bonus_4pc_active"]):
					lines.append("  [4/4] %s" % String(sd["bonus_4pc_desc"]))
		_sets_lbl.text = "\n".join(lines)

	for ch: Node in _content_box.get_children():
		ch.queue_free()

	if _active_tab == 0:
		_render_equipped_tab()
	elif _active_tab == 1:
		_render_bag_tab()
	else:
		_render_shop_tab()


func _render_equipped_tab() -> void:
	var eq_map: Dictionary = GameState.player.get("equipment", {})
	for s_info: Dictionary in SLOT_ORDER:
		var slot_key: String = String(s_info["slot"])
		var slot_lbl: String = String(s_info["label"])
		var entry: Dictionary = eq_map.get(slot_key, {"eq_id": "", "enhance": 0}) as Dictionary
		var eq_id: String = String(entry.get("eq_id", ""))
		var enh: int = int(entry.get("enhance", 0))
		var eq: EquipmentData = DataRegistry.get_equipment(eq_id)

		var border_col: Color = eq.get_rarity_color() if eq != null else Color("#475569")
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color(0.10, 0.16, 0.30, 0.90), border_col, 8, 2, 8))
		_content_box.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 12)
		info.add_theme_color_override("font_color", border_col if eq != null else Color("#94A3B8"))
		if eq != null:
			var sc: Dictionary = eq.get_scaled_stats(enh)
			var enh_tag: String = (" +%d" % enh) if enh > 0 else ""
			info.text = "[%s] %s%s  (Lv.%d • %s)\n%s" % [slot_lbl, eq.display_name, enh_tag, eq.required_level, eq.rarity.to_upper(), _format_stat_line(sc)]
		else:
			info.text = "[%s] — Kosong —" % slot_lbl
		row.add_child(info)

		if eq != null:
			var enh_btn: Button = Button.new()
			enh_btn.text = "Enhance (+%d)" % mini(10, enh + 1)
			enh_btn.custom_minimum_size = Vector2(110, 30)
			enh_btn.disabled = (enh >= 10)
			StarlightThemeHelper.style_button(enh_btn, Color("#CA8A04"), Color("#EAB308"), Color("#FEF08A"), Color("#1E1B08"), 6)
			enh_btn.pressed.connect(func() -> void:
				var res: Dictionary = GameState.enhance_equipped_slot(slot_key, _use_protect_cb.button_pressed)
				EventBus.ui_toast_requested.emit(String(res.get("reason", "")))
				_refresh_all()
			)
			row.add_child(enh_btn)

			var un_btn: Button = Button.new()
			un_btn.text = "Lepas"
			un_btn.custom_minimum_size = Vector2(68, 30)
			StarlightThemeHelper.style_button(un_btn, Color("#475569"), Color("#64748B"), Color("#CBD5E1"), Color.WHITE, 6)
			un_btn.pressed.connect(func() -> void:
				GameState.unequip_slot(slot_key)
				_refresh_all()
			)
			row.add_child(un_btn)


func _render_bag_tab() -> void:
	var bag: Array = GameState.player.get("equipment_bag", []) as Array
	if bag.is_empty():
		var empty: Label = Label.new()
		empty.text = "Tas Equipment kosong. Kalahkan monster / Pack Leader atau beli gear di tab Toko Gear!"
		empty.add_theme_font_size_override("font_size", 13)
		empty.add_theme_color_override("font_color", Color("#CBD5E1"))
		_content_box.add_child(empty)
		return

	for i: int in range(bag.size()):
		var entry: Dictionary = bag[i] as Dictionary
		var eq_id: String = String(entry.get("eq_id", ""))
		var enh: int = int(entry.get("enhance", 0))
		var eq: EquipmentData = DataRegistry.get_equipment(eq_id)
		if eq == null:
			continue

		var check: Dictionary = GameState.can_equip_equipment(eq_id)
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color(0.10, 0.16, 0.30, 0.90), eq.get_rarity_color(), 8, 2, 8))
		_content_box.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var sc: Dictionary = eq.get_scaled_stats(enh)
		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 12)
		info.add_theme_color_override("font_color", eq.get_rarity_color())
		var enh_tag: String = (" +%d" % enh) if enh > 0 else ""
		info.text = "[%s] %s%s (Lv.%d • %s)\n%s" % [eq.slot.to_upper(), eq.display_name, enh_tag, eq.required_level, eq.rarity.to_upper(), _format_stat_line(sc)]
		row.add_child(info)

		var eq_btn: Button = Button.new()
		eq_btn.text = "Pasang" if bool(check["ok"]) else String(check["reason"])
		eq_btn.custom_minimum_size = Vector2(128, 30)
		eq_btn.disabled = not bool(check["ok"])
		StarlightThemeHelper.style_button(eq_btn, Color("#16A34A"), Color("#22C55E"), Color("#BBF7D0"), Color.WHITE, 6)
		var captured_i: int = i
		eq_btn.pressed.connect(func() -> void:
			var res: Dictionary = GameState.equip_from_bag(captured_i)
			if bool(res["ok"]):
				AudioManager.play_sfx_id("ui_click")
				EventBus.ui_toast_requested.emit("Memasang %s!" % eq.display_name)
			_refresh_all()
		)
		row.add_child(eq_btn)


func _render_shop_tab() -> void:
	var filter_job: String = GameState.get_base_job_id() if (_shop_job_only != null and _shop_job_only.button_pressed) else ""
	var items: Array[EquipmentData] = DataRegistry.get_equipment_for_level_range(_selected_shop_level, _selected_shop_level, filter_job)
	for eq: EquipmentData in items:
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color(0.10, 0.16, 0.30, 0.90), eq.get_rarity_color(), 8, 2, 8))
		_content_box.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var sc: Dictionary = eq.get_scaled_stats(0)
		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 12)
		info.add_theme_color_override("font_color", eq.get_rarity_color())
		info.text = "[%s] %s (Lv.%d • %s) — %d G\n%s" % [eq.slot.to_upper(), eq.display_name, eq.required_level, eq.rarity.to_upper(), eq.price_gold, _format_stat_line(sc)]
		row.add_child(info)

		var buy_btn: Button = Button.new()
		buy_btn.text = "Beli (%d G)" % eq.price_gold
		buy_btn.custom_minimum_size = Vector2(118, 30)
		buy_btn.disabled = int(GameState.player.get("gold", 0)) < eq.price_gold
		StarlightThemeHelper.style_button(buy_btn, Color("#2563EB"), Color("#3B82F6"), Color("#BAE6FD"), Color.WHITE, 6)
		var captured_id: String = eq.id
		buy_btn.pressed.connect(func() -> void:
			var res: Dictionary = GameState.buy_equipment(captured_id, true)
			EventBus.ui_toast_requested.emit(String(res.get("reason", "")))
			_refresh_all()
		)
		row.add_child(buy_btn)


func _format_stat_line(sc: Dictionary) -> String:
	var parts: Array[String] = []
	if int(sc["patk"]) > 0: parts.append("P.ATK +%d" % int(sc["patk"]))
	if int(sc["matk"]) > 0: parts.append("M.ATK +%d" % int(sc["matk"]))
	if int(sc["def"]) > 0: parts.append("DEF +%d" % int(sc["def"]))
	if int(sc["max_hp"]) > 0: parts.append("HP +%d" % int(sc["max_hp"]))
	if int(sc["max_mp"]) > 0: parts.append("MP +%d" % int(sc["max_mp"]))
	if int(sc["str"]) > 0: parts.append("STR +%d" % int(sc["str"]))
	if int(sc["agi"]) > 0: parts.append("AGI +%d" % int(sc["agi"]))
	if int(sc["int"]) > 0: parts.append("INT +%d" % int(sc["int"]))
	if int(sc["vit"]) > 0: parts.append("VIT +%d" % int(sc["vit"]))
	if float(sc["crit_rate"]) > 0.05: parts.append("CRIT +%.1f%%" % float(sc["crit_rate"]))
	if float(sc["attack_speed_pct"]) > 0.005: parts.append("ASPD +%d%%" % int(round(float(sc["attack_speed_pct"]) * 100.0)))
	if float(sc["move_speed_pct"]) > 0.005: parts.append("SPD +%d%%" % int(round(float(sc["move_speed_pct"]) * 100.0)))
	return " • ".join(parts)
