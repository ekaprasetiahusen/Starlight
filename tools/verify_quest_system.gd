extends SceneTree

# Headless Quest System test (Phase 4):
# terima mq_01 -> bunuh 3 slime_blue -> kunjungi SunnyHarbor -> serahkan -> EXP/Gold bertambah & mq_02 tersedia.
# Juga menguji: ujian naik job q3_tier2 bisa diambil hanya dengan syarat level, deliver, harian, dan migrasi save v1.
var _errors: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)
		push_error("QUEST FAIL: " + msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== STARLIGHT TALES QUEST SYSTEM VERIFICATION ===")
	var gs: Node = root.get_node("GameState")
	var qm: Node = root.get_node_or_null("QuestManager")
	var reg: Node = root.get_node("DataRegistry")
	var bus: Node = root.get_node("EventBus")
	_assert(qm != null, "QuestManager autoload tidak terdaftar")
	if qm == null:
		_finish()
		return

	gs.call("new_game", "Tester", "fighter", {})
	qm.call("on_game_loaded")

	# --- 1. Alur mq_01 ---
	var mq1: String = "mq_01_arrival_forest"
	var mq2: String = "mq_02_citizen_register"
	_assert(String(qm.call("get_display_status", mq1)) == "available", "mq_01 harus Tersedia di awal game")
	_assert(String(qm.call("get_display_status", mq2)) == "locked", "mq_02 harus Terkunci sebelum mq_01 selesai")
	_assert(bool(qm.call("accept_quest", mq1, "npc_forest_guide")), "Gagal menerima mq_01")
	_assert(String(qm.call("get_display_status", mq1)) == "active", "mq_01 harus Aktif setelah diterima")
	for i: int in range(3):
		bus.emit_signal("monster_killed", "slime_blue", 0, 0)
	bus.emit_signal("monster_killed", "frog_forest", 0, 0)
	var rows: Array = qm.call("get_objective_rows", mq1) as Array
	_assert(rows.size() == 2 and int((rows[0] as Dictionary)["current"]) == 3, "Objective kill slime_blue harus 3/3")
	_assert(String(qm.call("get_display_status", mq1)) == "active", "mq_01 belum siap sebelum mengunjungi SunnyHarbor")
	bus.emit_signal("zone_loaded", "SunnyHarbor")
	_assert(String(qm.call("get_display_status", mq1)) == "ready", "mq_01 harus Siap Diserahkan")

	var exp_before: int = int(gs.player["exp"]) + int(gs.player["level"]) * 1000000
	var gold_before: int = int(gs.player["gold"])
	var egg_before: int = int(gs.call("get_item_qty", "egg_bird"))
	var res: Dictionary = qm.call("turn_in", mq1) as Dictionary
	_assert(bool(res.get("ok", false)), "turn_in mq_01 gagal: %s" % String(res.get("reason", "")))
	_assert(int(gs.player["exp"]) + int(gs.player["level"]) * 1000000 > exp_before, "EXP harus bertambah setelah menyerahkan mq_01")
	_assert(int(gs.player["gold"]) > gold_before, "Gold harus bertambah setelah menyerahkan mq_01")
	_assert(int(gs.call("get_item_qty", "egg_bird")) == egg_before + 1, "mq_01 harus memberi 1 Starlight Bird Egg")
	_assert(bool(qm.call("is_completed", mq1)), "mq_01 harus Selesai")
	# mq_02 butuh Lv.4: naik level hanya dari berburu (add_exp), bukan quest.
	while int(gs.player["level"]) < 4:
		gs.call("add_exp", 500)
	_assert(String(qm.call("get_display_status", mq2)) == "available", "mq_02 harus Tersedia setelah mq_01 selesai")

	# --- 2. Objective talk: menerima dari Governor langsung menghitung talk ke Governor ---
	_assert(bool(qm.call("accept_quest", mq2, "npc_governor")), "Gagal menerima mq_02")
	bus.emit_signal("npc_talked", "npc_quest_receptionist")
	_assert(String(qm.call("get_display_status", mq2)) == "ready", "mq_02 harus siap setelah bicara dengan Governor & Mira")

	# --- 3. Ujian naik job hanya butuh level (tanpa rantai Main Quest) ---
	var q3: String = "q3_tier2"
	var q3d: QuestData = reg.call("get_quest", q3) as QuestData
	_assert(q3d != null and q3d.prerequisite_quest_id.is_empty(), "q3_tier2 tidak boleh punya prasyarat quest")
	for exam_id: String in ["q5_tier3", "q7_tier4"]:
		var ed: QuestData = reg.call("get_quest", exam_id) as QuestData
		_assert(ed != null and ed.prerequisite_quest_id.is_empty(), "%s tidak boleh punya prasyarat quest" % exam_id)
	_assert(String(qm.call("get_display_status", q3)) == "locked", "q3_tier2 terkunci di bawah Lv.20")
	while int(gs.player["level"]) < 20:
		gs.call("add_exp", 5000)
	_assert(String(qm.call("get_display_status", q3)) == "available", "q3_tier2 harus tersedia di Lv.20 tanpa Main Quest")
	var child_jobs: Array = reg.call("get_child_jobs", "fighter") as Array
	_assert(child_jobs.size() > 0, "Fighter harus punya cabang Tier 2")
	if child_jobs.size() > 0:
		var tj: JobData = child_jobs[0] as JobData
		gs.player["gold"] = 999999
		_assert(not bool((gs.call("can_advance_job", tj.id) as Dictionary)["ok"]), "Naik job harus menunggu ujian q3_tier2 selesai")
		_assert(bool(qm.call("accept_quest", q3, "npc_guild_master")), "Gagal menerima q3_tier2")
		for obj: Dictionary in q3d.objectives:
			for k: int in range(int(obj.get("required", 1))):
				bus.emit_signal("monster_killed", String(obj.get("target_id", "")), 0, 0)
		_assert(bool((qm.call("turn_in", q3) as Dictionary).get("ok", false)), "Gagal menyerahkan q3_tier2")
		_assert(bool((gs.call("can_advance_job", tj.id) as Dictionary)["ok"]), "Setelah q3_tier2 selesai, naik job harus bisa")
		_assert(bool(gs.call("advance_job", tj.id)), "advance_job gagal")

	# --- 4. Deliver: item dikurangi saat diserahkan ---
	var dq: String = "dq_02_gov_apples"
	var dqd: QuestData = reg.call("get_quest", dq) as QuestData
	if dqd != null:
		_assert(bool(qm.call("accept_quest", dq, "npc_governor")), "Gagal menerima %s" % dq)
		var need: Dictionary = {}
		for obj: Dictionary in dqd.objectives:
			if String(obj.get("type", "")) == "deliver":
				need[String(obj["target_id"])] = int(obj.get("required", 1))
				gs.call("add_item", String(obj["target_id"]), int(obj.get("required", 1)) + 1)
			elif String(obj.get("type", "")) == "kill":
				for k: int in range(int(obj.get("required", 1))):
					bus.emit_signal("monster_killed", String(obj.get("target_id", "")), 0, 0)
		var before_qty: Dictionary = {}
		for iid: String in need.keys():
			before_qty[iid] = int(gs.call("get_item_qty", iid))
		_assert(bool((qm.call("turn_in", dq) as Dictionary).get("ok", false)), "Gagal menyerahkan quest deliver %s" % dq)
		for iid: String in need.keys():
			_assert(int(gs.call("get_item_qty", iid)) == int(before_qty[iid]) - int(need[iid]), "Deliver %s harus mengurangi item" % iid)
		# --- 5. Harian reset tiap hari kalender ---
		_assert(String(qm.call("get_display_status", dq)) == "completed", "Quest harian selesai hari ini")
		gs.quest_meta["last_daily_reset"] = "2000-01-01"
		qm.call("check_daily_reset")
		_assert(String(qm.call("get_display_status", dq)) != "completed", "Quest harian harus di-reset di hari berikutnya")

	# --- 6. Data: NPC pemberi quest ada di dunia & item hadiah ada ---
	var wmb_src: String = FileAccess.get_file_as_string("res://scripts/world/WorldMapBuilder.gd")
	var missing_items: Array[String] = []
	for qv: Variant in (reg.get("quests") as Dictionary).values():
		var qd: QuestData = qv as QuestData
		_assert(qd.issuer_npc_id != "npc_guild_receptionist", "%s masih memakai npc_guild_receptionist" % qd.id)
		_assert(wmb_src.contains("\"id\": \"%s\"" % qd.issuer_npc_id), "NPC pemberi %s (%s) tidak ditaruh di WorldMapBuilder" % [qd.issuer_npc_id, qd.id])
		for rw: Dictionary in qd.reward_items:
			if reg.call("get_item", String(rw.get("item_id", ""))) == null:
				missing_items.append("%s:%s" % [qd.id, String(rw.get("item_id", ""))])
	if not missing_items.is_empty():
		print("CATATAN (susulan): item hadiah belum ada di data/items -> ", ", ".join(missing_items))

	# --- 7. Save v2 roundtrip & migrasi save v1 ---
	var sm: Node = root.get_node("SaveManager")
	var save_dict: Dictionary = gs.call("to_save_dict") as Dictionary
	_assert(int(save_dict.get("version", 0)) == int(sm.CURRENT_SAVE_VERSION), "Save schema harus versi terbaru")
	var v1: Dictionary = save_dict.duplicate(true)
	v1["version"] = 1
	v1.erase("quest_meta")
	v1["quests"] = {"junk": "bad"}
	var migrated: Dictionary = sm.call("migrate_save", v1) as Dictionary
	_assert(int(migrated["version"]) == int(sm.CURRENT_SAVE_VERSION), "Migrasi v1 -> terbaru gagal")
	_assert(bool((migrated["quest_meta"] as Dictionary).get("prologue_seen", false)), "Save lama tidak boleh menampilkan prolog lagi")
	_assert(not (migrated["quests"] as Dictionary).has("junk"), "Entri quest tak valid harus dibuang saat migrasi")

	# --- 7b. Penyimpanan aman: .tmp -> rename, cadangan .bak, fallback bila save utama rusak ---
	var tpath: String = "user://verify_quest_save.json"
	sm.call("delete_save", tpath)
	_assert(bool(sm.call("save_game", tpath)), "save_game pertama gagal")
	_assert(bool(sm.call("save_game", tpath)), "save_game kedua gagal")
	var bak: String = String(sm.call("get_backup_path", tpath))
	_assert(bak == "user://verify_quest_save.bak.json", "Path cadangan salah: " + bak)
	_assert(FileAccess.file_exists(bak), "File cadangan .bak harus ada setelah save kedua")
	_assert(not FileAccess.file_exists(tpath + ".tmp"), "File .tmp harus sudah diganti nama")
	var cf: FileAccess = FileAccess.open(tpath, FileAccess.WRITE)
	cf.store_string("{rusak")
	cf.close()
	_assert(bool(sm.call("load_game", tpath)), "load_game harus memakai cadangan saat save utama rusak")
	sm.call("delete_save", tpath)
	_assert(not FileAccess.file_exists(bak), "delete_save harus ikut menghapus cadangan")

	# --- 7c. Regresi crash simpan: save v1 lama (angka float dari JSON) -> muat -> simpan berkali-kali
	# saat file tujuan & .bak sudah ada -> muat lagi. Bentuk data meniru save pemain 17 Des (mage Lv.4).
	var legacy: Dictionary = {
		"version": 1, "zone": "StarlightForest", "saved_at": "2026-12-17T23:02:25",
		"unlocked_zones": ["StarlightForest", "SunnyHarbor", "SunnyMeadow"],
		"inventory": [{"item_id": "potion_s", "qty": 11.0}, {"item_id": "egg_slime", "qty": 2.0}],
		"pets": {"active_index": -1.0, "auto_loot": true, "owned": []},
		"player": {"name": "Kael", "job_id": "mage", "level": 4.0, "exp": 170, "gold": 1157, "hp": 362.0, "mp": 251,
			"stat_points": 9.0, "skill_points": 3.0, "stats": {"str": 5.0, "agi": 5.0, "int": 5.0, "vit": 5.0},
			"skill_levels": {"m_bolt": 1.0, "m_nova": 1.0, "m_shield": 1.0}, "hotbar": ["m_bolt", "m_nova", "m_shield", "", "", ""],
			"appearance": {"gender": "male", "preset_id": "styled_hero", "weapon_enhance": 7.0}},
		"quests": {}, "store": {"unlocked_cosmetics": []},
	}
	var lf: FileAccess = FileAccess.open(tpath, FileAccess.WRITE)
	lf.store_string(JSON.stringify(legacy, "\t"))
	lf.close()
	_assert(bool(sm.call("load_game", tpath)), "Muat save v1 lama gagal")
	_assert(int((gs.player["appearance"] as Dictionary)["weapon_enhance"]) == 0, "Aura +7 save lama harus disamakan dengan senjata +0")
	for n_save: int in range(3):
		_assert(bool(sm.call("save_game", tpath)), "Simpan ke-%d setelah muat save lama gagal" % (n_save + 1))
	_assert(FileAccess.file_exists(bak) and not FileAccess.file_exists(tpath + ".tmp"), "Setelah simpan berulang harus ada .bak dan tanpa .tmp")
	_assert(bool(sm.call("load_game", tpath)) and bool(sm.call("save_game", tpath)), "Muat-simpan ulang gagal")
	var reread: Variant = sm.call("_read_save_dict", tpath)
	_assert(reread is Dictionary and int((reread as Dictionary).get("version", 0)) == int(sm.CURRENT_SAVE_VERSION), "Save hasil simpan harus versi terbaru")
	sm.call("delete_save", tpath)

	# --- 8. Scene modal baru bisa dimuat ---
	for p: String in ["res://scenes/ui/QuestLogModal.tscn", "res://scenes/ui/NpcDialogModal.tscn"]:
		var packed: Resource = load(p)
		_assert(packed is PackedScene, "Gagal memuat " + p)
		if packed is PackedScene:
			var inst: Node = (packed as PackedScene).instantiate()
			root.add_child(inst)
			await process_frame
			inst.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	if _errors.is_empty():
		print("ALL QUEST SYSTEM CHECKS PASSED (mq_01 flow, talk/visit/deliver, daily reset, job exam by level, save v3 + legacy resave)!")
		quit(0)
	else:
		print("QUEST SYSTEM FAILED WITH %d ERRORS:" % _errors.size())
		for e: String in _errors:
			print("  - " + e)
		quit(1)
