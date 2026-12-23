extends Control
class_name InGameMenuController

signal closed()

var _active_tab: String = "character"
var _tab_buttons: Dictionary = {}
var _content_box: VBoxContainer
var _ribbon_lbl: Label
var _status_lbl: Label
var _quest_filter: String = "main"
var _use_protection: bool = true

const TAB_META: Array[Dictionary] = [
	{"id": "character", "label": "Karakter", "icon": "character", "title": "Status Karakter & Perlengkapan"},
	{"id": "bag",       "label": "Tas",      "icon": "bag",       "title": "Tas Petualang & Item"},
	{"id": "quest",     "label": "Quest",    "icon": "quest",     "title": "Buku Quest (Main • Side • Harian)"},
	{"id": "pet",       "label": "Pet",      "icon": "pet",       "title": "Pet & Mount Universal"},
	{"id": "forge",     "label": "Tempa",    "icon": "forge",     "title": "Tempa Senjata (+1 hingga +7)"},
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_view()


func open_tab(tab_id: String) -> void:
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

	match _active_tab:
		"character":
			_build_character_tab()
		"bag":
			_build_bag_tab()
		"quest":
			_build_quest_tab()
		"pet":
			_build_pet_tab()
		"forge":
			_build_forge_tab()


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
	go_forge.text = "Buka Tempa Senjata (+%d → +%d)" % [enh, mini(enh + 1, 7)]
	go_forge.custom_minimum_size = Vector2(0, 38)
	StarlightThemeHelper.style_game_button(go_forge, "hero", "forge", 22, 11)
	go_forge.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_active_tab = "forge"
		_refresh_view()
	)
	ev.add_child(go_forge)


func _build_bag_tab() -> void:
	var inv: Array = GameState.inventory
	if inv.is_empty():
		_content_box.add_child(_sub_text("Tas masih kosong. Kalahkan monster di Hutan Starlight untuk mendapatkan loot & batu tempa!"))
		return

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_content_box.add_child(grid)

	for entry_v: Variant in inv:
		var entry: Dictionary = entry_v as Dictionary
		var iid: String = String(entry.get("item_id", ""))
		var qty: int = int(entry.get("qty", 1))
		var idata: ItemData = DataRegistry.get_item(iid)
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(false, 11))
		grid.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		var nm: String = idata.display_name if idata != null else iid
		cv.add_child(_gold_title("%s  (×%d)" % [nm, qty]))
		cv.add_child(_sub_text(idata.description if idata != null else "Item petualang."))

		if idata != null and idata.category == "consumable":
			var use_b: Button = Button.new()
			use_b.text = "Gunakan"
			use_b.custom_minimum_size = Vector2(0, 32)
			StarlightThemeHelper.style_game_button(use_b, "royal", "check", 18, 9)
			use_b.pressed.connect(func() -> void:
				AudioManager.play_sfx_id("potion")
				GameState.remove_item(iid, 1)
				var cs_h: Dictionary = GameState.get_computed_stats()
				var cur_hp: int = int(GameState.player.get("hp", 100))
				var heal: int = int(idata.effects.get("hp", idata.effects.get("heal_hp", 80)))
				GameState.player["hp"] = mini(int(cs_h.get("max_hp", 250)), cur_hp + maxi(50, heal))
				EventBus.player_stats_changed.emit()
				_refresh_view()
			)
			cv.add_child(use_b)


func _build_quest_tab() -> void:
	var frow: HBoxContainer = HBoxContainer.new()
	frow.add_theme_constant_override("separation", 8)
	_content_box.add_child(frow)

	for qf: Array in [["main", "Main Quest (20)"], ["side", "Side Quest (18)"], ["daily", "Harian (12)"]]:
		var fb: Button = Button.new()
		fb.text = String(qf[1])
		fb.custom_minimum_size = Vector2(150, 34)
		StarlightThemeHelper.style_game_button(fb, "selected" if _quest_filter == String(qf[0]) else "royal", "quest", 18, 9)
		fb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_quest_filter = String(qf[0])
			_refresh_view()
		)
		frow.add_child(fb)

	var shown: int = 0
	for qres_v: Variant in DataRegistry.quests.values():
		var qd: QuestData = qres_v as QuestData
		if qd == null:
			continue
		var matches: bool = (_quest_filter == "main" and qd.quest_category == "main") \
			or (_quest_filter == "daily" and qd.quest_category == "daily") \
			or (_quest_filter == "side" and qd.quest_category != "main" and qd.quest_category != "daily")
		if not matches:
			continue
		shown += 1
		if shown > 8:
			break
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(_quest_filter == "main", 11))
		_content_box.add_child(card)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var qv: VBoxContainer = VBoxContainer.new()
		qv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qv.add_theme_constant_override("separation", 3)
		hb.add_child(qv)

		qv.add_child(_gold_title("[Lv.%d] %s" % [qd.recommended_level, qd.display_name]))
		qv.add_child(_sub_text("%s  •  Hadiah: +%d EXP, +%d G, +%d SC" % [qd.description, qd.reward_exp, qd.reward_gold, qd.reward_starlight_coins]))

		var track_b: Button = Button.new()
		track_b.text = "Lacak"
		track_b.custom_minimum_size = Vector2(96, 34)
		StarlightThemeHelper.style_game_button(track_b, "royal", "check", 18, 9)
		track_b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			EventBus.ui_toast_requested.emit("Melacak Quest: %s" % qd.display_name)
		)
		hb.add_child(track_b)


func _build_pet_tab() -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content_box.add_child(grid)

	var active_pd: PetData = GameState.get_active_pet_data()
	var active_pid: String = active_pd.id if active_pd != null else ""
	for pres_v: Variant in DataRegistry.pets.values():
		var pd: PetData = pres_v as PetData
		if pd == null:
			continue
		var is_act: bool = (pd.id == active_pid)
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(is_act, 13))
		grid.add_child(card)

		var pv: VBoxContainer = VBoxContainer.new()
		pv.add_theme_constant_override("separation", 6)
		card.add_child(pv)

		pv.add_child(_gold_title("%s%s" % [pd.display_name, "  [AKTIF]" if is_act else ""]))
		pv.add_child(_sub_text("Evolusi 3 Tahap • Mount siap di Stage %d+ (Lv.25+) dengan tombol [M]" % pd.mount_unlock_stage))

		var act_b: Button = Button.new()
		act_b.text = "Sedang Dipanggil" if is_act else "Panggil Pet Ini"
		act_b.disabled = is_act
		act_b.custom_minimum_size = Vector2(0, 36)
		StarlightThemeHelper.style_game_button(act_b, "hero" if not is_act else "subtle", "pet", 20, 10)
		act_b.pressed.connect(func() -> void:
			AudioManager.play_sfx_id("mount")
			var owned: Array = GameState.pets.get("owned", [])
			var found_idx: int = -1
			for idx: int in range(owned.size()):
				var st: Dictionary = owned[idx] as Dictionary
				if String(st.get("pet_id", "")) == pd.id:
					found_idx = idx
					break
			if found_idx < 0:
				owned.append({"pet_id": pd.id, "nickname": pd.display_name, "level": 25, "exp": 0, "stage": 2, "affinity": 80, "hunger": 100})
				GameState.pets["owned"] = owned
				found_idx = owned.size() - 1
			GameState.pets["active_index"] = found_idx
			EventBus.pet_updated.emit(GameState.get_active_pet_state())
			EventBus.ui_toast_requested.emit("Pet aktif: %s!" % pd.display_name)
			EventBus.player_stats_changed.emit()
			_refresh_view()
		)
		pv.add_child(act_b)


func _build_forge_tab() -> void:
	var app: Dictionary = GameState.player.get("appearance", {}) as Dictionary
	var enh: int = int(app.get("weapon_enhance", 0))
	var next_lv: int = mini(enh + 1, 7)
	var aura_names: Dictionary = {
		0: "Belum Ditempa", 1: "+1 Putih-Biru Lembut", 2: "+2 Putih-Biru Cerah",
		3: "+3 Biru Muda Berkilau", 4: "+4 Biru Kristal Menyala",
		5: "+5 Ungu Astral + Partikel", 6: "+6 Emas Bintang + Jejak", 7: "+7 Merah-Emas Kosmik!"
	}
	var chance: int = maxi(40, 100 - enh * 10)
	var gold_cost: int = (enh + 1) * 250

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(true, 16))
	_content_box.add_child(card)

	var fv: VBoxContainer = VBoxContainer.new()
	fv.add_theme_constant_override("separation", 10)
	card.add_child(fv)

	fv.add_child(_gold_title("Tempa Senjata Utama: +%d → +%d" % [enh, next_lv]))
	fv.add_child(_sub_text("Aura Saat Ini: %s\nAura Berikutnya: %s\nPeluang Sukses: %d%%  •  Biaya: %d Gold" % [
		String(aura_names.get(enh, "+%d" % enh)),
		String(aura_names.get(next_lv, "+%d" % next_lv)),
		chance, gold_cost
	]))

	var prot_b: Button = Button.new()
	prot_b.text = "Protection Scroll: %s" % ("AKTIF (Anti Turun)" if _use_protection else "NONAKTIF")
	prot_b.custom_minimum_size = Vector2(280, 36)
	StarlightThemeHelper.style_game_button(prot_b, "selected" if _use_protection else "royal", "character", 20, 10)
	prot_b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_use_protection = not _use_protection
		_refresh_view()
	)
	fv.add_child(prot_b)

	var forge_b: Button = Button.new()
	forge_b.text = "Senjata Sudah Maksimal (+7)" if enh >= 7 else "Tempa Senjata (+%d)" % next_lv
	forge_b.disabled = enh >= 7
	forge_b.custom_minimum_size = Vector2(0, 44)
	StarlightThemeHelper.style_game_button(forge_b, "hero", "forge", 24, 12)
	forge_b.pressed.connect(func() -> void:
		var g: int = int(GameState.player.get("gold", 0))
		if g < gold_cost:
			EventBus.ui_toast_requested.emit("Gold belum cukup (%d G dibutuhkan)!" % gold_cost)
			return
		GameState.player["gold"] = g - gold_cost
		var roll: int = randi() % 100
		if roll < chance:
			app["weapon_enhance"] = next_lv
			GameState.player["appearance"] = app
			AudioManager.play_sfx_id("enhance_ok")
			EventBus.ui_toast_requested.emit("BERHASIL! Senjata naik ke +%d!" % next_lv)
		else:
			AudioManager.play_sfx_id("enhance_fail")
			if not _use_protection and enh > 0:
				app["weapon_enhance"] = enh - 1
				GameState.player["appearance"] = app
			EventBus.ui_toast_requested.emit("Tempa gagal%s!" % (" (dilindungi Protection Scroll)" if _use_protection else ""))
		EventBus.player_stats_changed.emit()
		_refresh_view()
	)
	fv.add_child(forge_b)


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
