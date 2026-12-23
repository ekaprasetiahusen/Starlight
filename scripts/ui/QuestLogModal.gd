extends "res://scripts/ui/StarlightModalBase.gd"
class_name QuestLogModal

# Buku Quest [J]: status Terkunci / Tersedia / Aktif x/y / Siap Diserahkan / Selesai, progres objective, & tombol Lacak.

const FILTERS: Array = [
	["active", "Berjalan"],
	["main", "Main"],
	["side", "Side"],
	["daily", "Harian"],
]

var _filter: String = "active"
var _filter_row: HBoxContainer
var _list: VBoxContainer


func _init() -> void:
	modal_title = "Buku Quest"
	modal_icon = "quest"
	modal_hotkey = "[J]"
	modal_size = Vector2(880, 580)


func _build_content() -> void:
	_filter_row = HBoxContainer.new()
	_filter_row.add_theme_constant_override("separation", 6)
	content.add_child(_filter_row)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	content.add_child(_list)


func _connect_refresh_signals() -> void:
	super._connect_refresh_signals()
	EventBus.quest_tracking_changed.connect(_on_quest_updated_refresh)


func _refresh() -> void:
	clear_children(_filter_row)
	for f: Array in FILTERS:
		var b: Button = make_button(String(f[1]), "selected" if _filter == String(f[0]) else "royal", "", 96)
		var fid: String = String(f[0])
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_filter = fid
			refresh()
		)
		_filter_row.add_child(b)
	var lv_lbl: Label = make_label("Lv.%d • Quest hanya wajib untuk ujian naik job; level naik dari berburu monster." % int(GameState.player.get("level", 1)), 11, StarlightThemeHelper.TEXT_SUB)
	_filter_row.add_child(lv_lbl)

	clear_children(_list)
	var quests: Array[QuestData] = _collect()
	if quests.is_empty():
		_list.add_child(make_label("Belum ada quest di kategori ini. Bicara dengan NPC bertanda quest atau buka kategori lain.", 13, StarlightThemeHelper.TEXT_SUB))
		return
	for qd: QuestData in quests:
		_list.add_child(_quest_card(qd))


func _collect() -> Array[QuestData]:
	var out: Array[QuestData] = []
	for qv: Variant in DataRegistry.quests.values():
		var qd: QuestData = qv as QuestData
		if qd == null:
			continue
		if _filter == "active":
			if QuestManager.is_active(qd.id):
				out.append(qd)
		elif qd.quest_category == _filter:
			out.append(qd)
	var order: Dictionary = {"ready": 0, "active": 1, "available": 2, "locked": 3, "completed": 4}
	out.sort_custom(func(a: QuestData, b: QuestData) -> bool:
		var sa: int = int(order.get(QuestManager.get_display_status(a.id), 9))
		var sb: int = int(order.get(QuestManager.get_display_status(b.id), 9))
		if sa != sb:
			return sa < sb
		if a.required_level != b.required_level:
			return a.required_level < b.required_level
		return a.id < b.id
	)
	return out


func _status_text(qd: QuestData, status: String) -> Array:
	match status:
		"locked":
			return ["Terkunci", Color("#94A3B8")]
		"available":
			return ["Tersedia", StarlightThemeHelper.GOLD_BRIGHT]
		"active":
			var rows: Array[Dictionary] = QuestManager.get_objective_rows(qd.id)
			var done: int = 0
			for r: Dictionary in rows:
				if bool(r["done"]):
					done += 1
			return ["Aktif %d/%d" % [done, rows.size()], StarlightThemeHelper.CRYSTAL_CYAN]
		"ready":
			return ["Siap Diserahkan", StarlightThemeHelper.CTA_GREEN_HOVER]
		"completed":
			return ["Selesai", Color("#7DD3A8")]
	return ["-", StarlightThemeHelper.TEXT_SUB]


func _quest_card(qd: QuestData) -> PanelContainer:
	var status: String = QuestManager.get_display_status(qd.id)
	var tracked: bool = QuestManager.get_tracked_quest_id() == qd.id
	var card: PanelContainer = make_card(tracked or status == "ready")
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	var title: String = qd.display_name + ("  ★ Dilacak" if tracked else "")
	top.add_child(make_label(title, 15, StarlightThemeHelper.GOLD_BRIGHT if status != "locked" else StarlightThemeHelper.TEXT_SUB))
	var st: Array = _status_text(qd, status)
	top.add_child(make_label(String(st[0]), 13, st[1] as Color, false))

	var cat_txt: String = String({"main": "Main", "side": "Side", "daily": "Harian"}.get(qd.quest_category, qd.quest_category))
	var exam_tag: String = "  •  UJIAN NAIK JOB TIER %d" % qd.advances_job_tier if qd.advances_job_tier > 0 else ""
	v.add_child(make_label("%s • Lv.%d • Pemberi: %s (%s)%s" % [cat_txt, qd.required_level, QuestManager.get_npc_name(qd.issuer_npc_id), QuestManager.get_npc_zone_name(qd.issuer_npc_id), exam_tag], 11, StarlightThemeHelper.TEXT_SUB))
	v.add_child(make_label(qd.description, 12, StarlightThemeHelper.TEXT_LIGHT))
	v.add_child(EquipmentModalController.build_reward_row(qd))

	if status == "locked":
		v.add_child(make_label("Syarat: %s" % String(QuestManager.can_accept(qd.id)["reason"]), 12, Color("#F4BCC8")))
	elif status == "available":
		v.add_child(make_label("Ambil quest ini dengan bicara ke %s di %s." % [QuestManager.get_npc_name(qd.issuer_npc_id), QuestManager.get_npc_zone_name(qd.issuer_npc_id)], 12, StarlightThemeHelper.GOLD_BRIGHT))

	if status in ["active", "ready", "completed"]:
		for row: Dictionary in QuestManager.get_objective_rows(qd.id):
			var oh: HBoxContainer = HBoxContainer.new()
			oh.add_theme_constant_override("separation", 8)
			var mark: String = "✔" if bool(row["done"]) else "•"
			var ol: Label = make_label("%s %s" % [mark, String(row["label"])], 12, StarlightThemeHelper.CTA_GREEN_HOVER if bool(row["done"]) else StarlightThemeHelper.TEXT_LIGHT)
			ol.custom_minimum_size = Vector2(360, 0)
			oh.add_child(ol)
			var bar: ProgressBar = make_bar(float(row["current"]), float(row["required"]), StarlightThemeHelper.EXP_GOLD, "%d / %d" % [int(row["current"]), int(row["required"])], 14.0)
			bar.custom_minimum_size = Vector2(200, 14)
			oh.add_child(bar)
			v.add_child(oh)

	if status == "ready":
		v.add_child(make_label("Serahkan ke %s di %s." % [QuestManager.get_npc_name(qd.issuer_npc_id), QuestManager.get_npc_zone_name(qd.issuer_npc_id)], 12, StarlightThemeHelper.CTA_GREEN_HOVER))

	if status in ["active", "ready"]:
		var btns: HBoxContainer = HBoxContainer.new()
		btns.add_theme_constant_override("separation", 8)
		v.add_child(btns)
		var tb: Button = make_button("Berhenti Lacak" if tracked else "Lacak", "subtle" if tracked else "royal", "zoom", 130)
		tb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			QuestManager.set_tracked_quest_id("" if tracked else qd.id)
		)
		btns.add_child(tb)
		var ab: Button = make_button("Batalkan", "exit", "", 100)
		ab.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			QuestManager.abandon_quest(qd.id)
		)
		btns.add_child(ab)
	return card
