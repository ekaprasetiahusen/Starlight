extends "res://scripts/ui/StarlightModalBase.gd"
class_name JobMasterModal

# Job Master (Master Vance, Balai Guild SunnyHarbor) — juga bisa dibuka dari Status [K].
# Menampilkan job saat ini, cabang berikutnya (JobData.parent_job_id), syarat level, biaya Gold,
# ujian quest (q3_tier2 / q5_tier3 / q7_tier4), skill baru, & bonus pasif. Naik Job -> GameState.advance_job().

const JOB_MASTER_NPC_ID: String = "npc_guild_master"


func _init() -> void:
	modal_title = "Job Master — Master Vance"
	modal_icon = "skill"
	modal_hotkey = "Balai Guild SunnyHarbor"
	modal_size = Vector2(920, 590)


func _refresh() -> void:
	clear_children(content)
	var p: Dictionary = GameState.player
	var cur: JobData = DataRegistry.get_job(String(p.get("job_id", "fighter")))
	if cur == null:
		content.add_child(make_label("Job tidak ditemukan.", 14, StarlightThemeHelper.HP_RED))
		return

	var cur_card: PanelContainer = make_card(true)
	content.add_child(cur_card)
	var cv: VBoxContainer = VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	cur_card.add_child(cv)
	cv.add_child(make_label("Job Saat Ini: %s (Tier %d)  •  Lv.%d  •  Gold %d G" % [cur.display_name, cur.tier, int(p.get("level", 1)), int(p.get("gold", 0))], 16, StarlightThemeHelper.GOLD_BRIGHT))
	if not cur.role_summary.is_empty():
		cv.add_child(make_label(cur.role_summary, 12, StarlightThemeHelper.TEXT_SUB))
	if not cur.passive_name.is_empty():
		cv.add_child(make_label("Pasif: %s — %s" % [cur.passive_name, cur.passive_description], 12, StarlightThemeHelper.CRYSTAL_CYAN))
	cv.add_child(make_label("Naik level dari berburu monster. Quest hanya wajib sebagai ujian naik job.", 11, StarlightThemeHelper.TEXT_SUB))

	var children: Array[JobData] = DataRegistry.get_child_jobs(cur.id)
	if children.is_empty():
		content.add_child(make_label("Kamu sudah mencapai job tertinggi (Tier %d). Luar biasa, Starborn!" % cur.tier, 14, StarlightThemeHelper.GOLD_BRIGHT))
		return

	content.add_child(make_label("Pilih cabang berikutnya:", 14, StarlightThemeHelper.GOLD_BRIGHT))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	var current_skills: Array[String] = DataRegistry.get_unlocked_skill_ids_for_job(cur.id)
	for child: JobData in children:
		row.add_child(_branch_card(child, current_skills))


func _req_line(ok: bool, text: String) -> Label:
	return make_label("%s %s" % ["✔" if ok else "✘", text], 12, StarlightThemeHelper.CTA_GREEN_HOVER if ok else Color("#F4BCC8"))


func _branch_card(job: JobData, current_skills: Array[String]) -> PanelContainer:
	var p: Dictionary = GameState.player
	var card: PanelContainer = make_card(false)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)
	v.add_child(make_label("%s (Tier %d)" % [job.display_name, job.tier], 16, StarlightThemeHelper.GOLD_BRIGHT))
	if not job.role_summary.is_empty():
		v.add_child(make_label(job.role_summary, 11, StarlightThemeHelper.TEXT_SUB))

	var lv: int = int(p.get("level", 1))
	var gold: int = int(p.get("gold", 0))
	v.add_child(_req_line(lv >= job.required_level, "Level %d (sekarang Lv.%d)" % [job.required_level, lv]))
	v.add_child(_req_line(gold >= job.advancement_cost_gold, "Biaya %d Gold (dibayar saat naik job)" % job.advancement_cost_gold))
	var exam_status: String = ""
	if not job.required_quest_id.is_empty():
		var qd: QuestData = DataRegistry.get_quest(job.required_quest_id)
		exam_status = QuestManager.get_display_status(job.required_quest_id)
		var status_txt: String = {"locked": "Terkunci", "available": "Tersedia", "active": "Sedang berjalan", "ready": "Siap diserahkan ke Master Vance", "completed": "Lulus"}.get(exam_status, exam_status)
		v.add_child(_req_line(exam_status == "completed", "Ujian: %s — %s" % [qd.display_name if qd != null else job.required_quest_id, status_txt]))

	var new_skills: Array[String] = []
	for sid: String in job.unlocked_skill_ids:
		if not (sid in current_skills):
			var sd: SkillData = DataRegistry.get_skill(sid)
			if sd != null:
				new_skills.append(sd.display_name + (" (Ultimate)" if sd.is_ultimate else ""))
	if not new_skills.is_empty():
		v.add_child(make_label("Skill baru: " + ", ".join(new_skills), 12, StarlightThemeHelper.TEXT_LIGHT))
	if not job.passive_name.is_empty():
		v.add_child(make_label("Pasif: %s — %s" % [job.passive_name, job.passive_description], 12, StarlightThemeHelper.CRYSTAL_CYAN))
	var bonus: Array[String] = []
	for b: Array in [["STR", job.bonus_str], ["AGI", job.bonus_agi], ["INT", job.bonus_int], ["VIT", job.bonus_vit]]:
		if int(b[1]) != 0:
			bonus.append("%s +%d" % [String(b[0]), int(b[1])])
	if not bonus.is_empty():
		v.add_child(make_label("Bonus job: " + ", ".join(bonus), 11, StarlightThemeHelper.TEXT_SUB))

	var btns: HBoxContainer = HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	v.add_child(btns)
	if exam_status == "available":
		var eb: Button = make_button("Ambil Ujian", "royal", "quest", 130)
		eb.pressed.connect(func() -> void:
			if not QuestManager.accept_quest(job.required_quest_id, JOB_MASTER_NPC_ID):
				toast(String(QuestManager.can_accept(job.required_quest_id)["reason"]))
			queue_refresh()
		)
		btns.add_child(eb)
	var check: Dictionary = GameState.can_advance_job(job.id)
	# Alasan dari GameState memakai id quest; tampilkan nama ujiannya.
	var exam_qd: QuestData = DataRegistry.get_quest(job.required_quest_id) if not job.required_quest_id.is_empty() else null
	if exam_qd != null:
		check["reason"] = String(check["reason"]).replace(job.required_quest_id, "\"%s\"" % exam_qd.display_name)
	var adv: Button = make_button("Naik Job", "hero", "check", 130)
	adv.disabled = not bool(check["ok"])
	adv.tooltip_text = String(check["reason"])
	adv.pressed.connect(func() -> void: _advance(job))
	btns.add_child(adv)
	if not bool(check["ok"]):
		v.add_child(make_label("Belum bisa: %s" % String(check["reason"]), 12, Color("#F4BCC8")))
	return card


func _advance(job: JobData) -> void:
	var check: Dictionary = GameState.can_advance_job(job.id)
	if not bool(check["ok"]):
		toast(String(check["reason"]))
		return
	if GameState.advance_job(job.id):
		# LevelUpFx + SFX diputar MainController lewat EventBus.player_job_changed; hotbar diperbarui otomatis.
		toast("Selamat! Kamu kini seorang %s (Tier %d)!" % [job.display_name, job.tier])
		queue_refresh()
