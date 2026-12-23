extends "res://scripts/ui/StarlightModalBase.gd"
class_name StatsModal

# Status [K]: bagi stat point (+1 / +5), stat turunan, Reset Stat (Scroll atau Gold), skill point, & akses Job Master.

const STAT_ROWS: Array = [
	["str", "STR", "Kekuatan — menaikkan P.ATK."],
	["agi", "AGI", "Ketangkasan — Crit, Evasion & kecepatan serang."],
	["int", "INT", "Kecerdasan — menaikkan M.ATK & MP."],
	["vit", "VIT", "Vitalitas — menaikkan HP & DEF."],
]
const ALLOC_STEPS: Array[int] = [1, 5]


func _init() -> void:
	modal_title = "Status Karakter"
	modal_icon = "character"
	modal_hotkey = "[K]"
	modal_size = Vector2(900, 580)


func _refresh() -> void:
	clear_children(content)
	var p: Dictionary = GameState.player
	var stats: Dictionary = GameState.get_computed_stats()
	var jd: JobData = DataRegistry.get_job(String(p.get("job_id", "fighter")))
	var free_pts: int = int(p.get("stat_points", 0))

	var head: PanelContainer = make_card(true)
	content.add_child(head)
	var hh: HBoxContainer = HBoxContainer.new()
	hh.add_theme_constant_override("separation", 12)
	head.add_child(hh)
	var name_v: VBoxContainer = VBoxContainer.new()
	name_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(name_v)
	name_v.add_child(make_label("%s  •  Lv.%d %s (Tier %d)" % [String(p.get("name", "Hero")), int(p.get("level", 1)), jd.display_name if jd != null else "-", jd.tier if jd != null else 1], 16, StarlightThemeHelper.GOLD_BRIGHT))
	var lv: int = int(p.get("level", 1))
	name_v.add_child(make_bar(float(p.get("exp", 0)), float(StatCalculator.exp_required(lv)), StarlightThemeHelper.EXP_GOLD, "EXP %d / %d  (naik level dari berburu monster)" % [int(p.get("exp", 0)), StatCalculator.exp_required(lv)], 15.0))
	var pts_v: VBoxContainer = VBoxContainer.new()
	hh.add_child(pts_v)
	pts_v.add_child(make_label("Stat Point: %d" % free_pts, 15, StarlightThemeHelper.GOLD_BRIGHT if free_pts > 0 else StarlightThemeHelper.TEXT_SUB, false))
	pts_v.add_child(make_label("Skill Point: %d (naik level skill segera hadir)" % int(p.get("skill_points", 0)), 12, StarlightThemeHelper.CRYSTAL_CYAN, false))
	var job_btn: Button = make_button("Job Master", "hero", "skill", 150)
	job_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		EventBus.ui_modal_requested.emit("job_master")
	)
	hh.add_child(job_btn)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	content.add_child(cols)

	# --- Kolom kiri: stat dasar + alokasi ---
	var left: PanelContainer = make_card(false)
	left.size_flags_stretch_ratio = 1.2
	cols.add_child(left)
	var lv_box: VBoxContainer = VBoxContainer.new()
	lv_box.add_theme_constant_override("separation", 8)
	left.add_child(lv_box)
	lv_box.add_child(make_label("Stat Dasar (dibagi) → Total", 14, StarlightThemeHelper.GOLD_BRIGHT))
	var base_stats: Dictionary = p.get("stats", {}) as Dictionary
	for row: Array in STAT_ROWS:
		var key: String = String(row[0])
		var rh: HBoxContainer = HBoxContainer.new()
		rh.add_theme_constant_override("separation", 6)
		lv_box.add_child(rh)
		var tv: VBoxContainer = VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		rh.add_child(tv)
		tv.add_child(make_label("%s  %d  →  %d" % [String(row[1]), int(base_stats.get(key, 5)), int(stats.get(key, 0))], 14, StarlightThemeHelper.TEXT_LIGHT))
		tv.add_child(make_label(String(row[2]), 11, StarlightThemeHelper.TEXT_SUB))
		for step: int in ALLOC_STEPS:
			var b: Button = make_button("+%d" % step, "royal", "", 52)
			b.disabled = free_pts < step
			b.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				if GameState.allocate_stat(key, step):
					GameState.call("_clamp_hp_mp_after_stat_change")
			)
			rh.add_child(b)

	var reset_row: HBoxContainer = HBoxContainer.new()
	reset_row.add_theme_constant_override("separation", 6)
	lv_box.add_child(reset_row)
	var spent: int = GameState.get_spent_stat_points()
	var scroll_qty: int = GameState.get_item_qty(GameState.STAT_RESET_ITEM_ID)
	var scroll_btn: Button = make_button("Reset Stat (Scroll x%d)" % scroll_qty, "subtle", "", 0)
	scroll_btn.disabled = spent <= 0 or scroll_qty <= 0
	scroll_btn.tooltip_text = "Pakai 1 Stat Reset Scroll (dari Adventurer Reset Bundle di Store)."
	scroll_btn.pressed.connect(func() -> void: _do_reset(true))
	reset_row.add_child(scroll_btn)
	var gold_cost: int = GameState.get_stat_reset_gold_cost()
	var gold_btn: Button = make_button("Reset Stat (%d G)" % gold_cost, "subtle", "", 0)
	gold_btn.disabled = spent <= 0 or int(p.get("gold", 0)) < gold_cost
	gold_btn.pressed.connect(func() -> void: _do_reset(false))
	reset_row.add_child(gold_btn)

	# --- Kolom kanan: stat turunan ---
	var right: PanelContainer = make_card(false)
	cols.add_child(right)
	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	right.add_child(rv)
	rv.add_child(make_label("Stat Turunan", 14, StarlightThemeHelper.GOLD_BRIGHT))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 4)
	rv.add_child(grid)
	var derived: Array = [
		["HP", str(int(stats.get("max_hp", 0)))],
		["MP", str(int(stats.get("max_mp", 0)))],
		["P.ATK", str(int(stats.get("patk", 0)))],
		["M.ATK", str(int(stats.get("matk", 0)))],
		["DEF", str(int(stats.get("def", 0)))],
		["Crit", _pct(float(stats.get("crit_rate", 0.0)))],
		["Crit DMG", "x%.2f" % float(stats.get("crit_mult", 1.5))],
		["Evasion", _pct(float(stats.get("evasion", 0.0)))],
		["Kec. Serang", "x%.2f" % float(stats.get("attack_speed", 1.0))],
		["Kec. Gerak", "%.1f" % float(stats.get("move_speed", 0.0))],
	]
	for d: Array in derived:
		grid.add_child(make_label(String(d[0]), 13, StarlightThemeHelper.TEXT_SUB, false))
		grid.add_child(make_label(String(d[1]), 13, StarlightThemeHelper.TEXT_LIGHT, false))
	if jd != null and not jd.passive_name.is_empty():
		rv.add_child(make_label("Pasif Job: %s — %s" % [jd.passive_name, jd.passive_description], 12, StarlightThemeHelper.CRYSTAL_CYAN))


static func _pct(v: float) -> String:
	return "%.1f%%" % (v * 100.0 if v <= 1.0 else v)


func _do_reset(use_item: bool) -> void:
	AudioManager.play_ui_click()
	var res: Dictionary = GameState.reset_stats_paid(use_item)
	toast(String(res["reason"]))
	queue_refresh()
