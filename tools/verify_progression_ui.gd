extends SceneTree

# Headless test modal progres mandiri: Status [K] (alokasi & reset stat), Job Master (naik job), dan Pet [P].
var _errors: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)
		push_error("PROGRESSION FAIL: " + msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== STARLIGHT TALES PROGRESSION UI VERIFICATION ===")
	var gs: Node = root.get_node("GameState")
	var qm: Node = root.get_node("QuestManager")
	var reg: Node = root.get_node("DataRegistry")
	gs.call("new_game", "Tester", "rogue", {})
	gs.quest_meta["prologue_seen"] = true

	# --- Status: stat point dari level (berburu) lalu dibagi ---
	gs.call("add_exp", 2000)
	var pts: int = int(gs.player["stat_points"])
	_assert(pts > 0, "Naik level dari EXP harus memberi stat point")
	_assert(int(gs.player["skill_points"]) > 0, "Naik level harus memberi skill point")
	var agi_before: int = int((gs.player["stats"] as Dictionary)["agi"])
	_assert(bool(gs.call("allocate_stat", "agi", 1)), "allocate_stat +1 gagal")
	_assert(int((gs.player["stats"] as Dictionary)["agi"]) == agi_before + 1, "AGI harus +1")
	# Reset dengan Gold
	gs.player["gold"] = 100000
	var cost: int = int(gs.call("get_stat_reset_gold_cost"))
	var r1: Dictionary = gs.call("reset_stats_paid", false) as Dictionary
	_assert(bool(r1["ok"]), "Reset stat dengan Gold gagal: %s" % String(r1["reason"]))
	_assert(int(gs.player["gold"]) == 100000 - cost, "Reset stat harus memotong %d Gold" % cost)
	_assert(int(gs.player["stat_points"]) == pts, "Reset stat harus mengembalikan semua stat point")
	# Reset dengan Scroll (dari Store reset pack)
	gs.call("allocate_stat", "str", 1)
	gs.call("add_item", "scroll_stat_reset", 1)
	var gold_mid: int = int(gs.player["gold"])
	var r2: Dictionary = gs.call("reset_stats_paid", true) as Dictionary
	_assert(bool(r2["ok"]) and int(gs.call("get_item_qty", "scroll_stat_reset")) == 0 and int(gs.player["gold"]) == gold_mid, "Reset stat dengan Scroll gagal")
	_assert(not bool((gs.call("reset_stats_paid", false) as Dictionary)["ok"]), "Reset tanpa stat terpakai harus ditolak")

	# --- Skill: naik level skill memakai Skill Point (Lv.1-10, pengali naik, CD & MP turun) ---
	var sk_ids: Array = (gs.player["skill_levels"] as Dictionary).keys()
	_assert(not sk_ids.is_empty(), "Karakter baru harus punya skill")
	var base_sid: String = ""
	for sid_v: Variant in sk_ids:
		var sdc: SkillData = reg.call("get_skill", String(sid_v)) as SkillData
		if sdc != null and not sdc.is_ultimate and sdc.cooldown > 0.0 and sdc.mp_cost > 0:
			base_sid = String(sid_v)
			break
	_assert(not base_sid.is_empty(), "Butuh skill non-ultimate ber-MP untuk tes naik level")
	if not base_sid.is_empty():
		var sk: SkillData = reg.call("get_skill", base_sid) as SkillData
		_assert(sk.get_effective_multiplier(10) > sk.get_effective_multiplier(1), "Pengali Lv.10 harus > Lv.1")
		_assert(sk.get_effective_cooldown(10) < sk.get_effective_cooldown(1), "Cooldown Lv.10 harus < Lv.1")
		_assert(sk.get_effective_mp_cost(10) <= sk.get_effective_mp_cost(1), "MP Lv.10 tidak boleh > Lv.1")
		gs.player["skill_points"] = 0
		_assert(not bool((gs.call("level_up_skill", base_sid) as Dictionary)["ok"]), "Naik level skill tanpa SP harus ditolak")
		gs.player["skill_points"] = 3
		var lv_now: int = int(gs.player["level"])
		var res_up: Dictionary = gs.call("level_up_skill", base_sid) as Dictionary
		var need_lv2: int = int(gs.call("get_skill_level_player_req", 2))
		if lv_now >= need_lv2:
			_assert(bool(res_up["ok"]) and int(gs.call("get_skill_level", base_sid)) == 2 and int(gs.player["skill_points"]) == 2, "Naik level skill ke Lv.2 gagal: %s" % String(res_up["reason"]))
		gs.player["skill_levels"][base_sid] = 10
		_assert(not bool((gs.call("level_up_skill", base_sid) as Dictionary)["ok"]), "Skill Lv.10 tidak boleh naik lagi")
		# SkillExecutor membaca level skill: biaya MP Lv.10 lebih murah
		var ex: Node = (load("res://scripts/combat/SkillExecutor.gd") as GDScript).new() as Node
		root.add_child(ex)
		var caster: Node3D = Node3D.new()
		root.add_child(caster)
		gs.player["mp"] = 5000
		var mp0: int = int(gs.player["mp"])
		var no_mobs: Array[Node3D] = []
		ex.call("execute_skill", base_sid, caster, null, no_mobs)
		var spent10: int = mp0 - int(gs.player["mp"])
		_assert(spent10 < sk.mp_cost or sk.mp_cost <= 1, "SkillExecutor harus memakai biaya MP sesuai level skill (%d vs dasar %d)" % [spent10, sk.mp_cost])
		_assert(float(ex.call("get_cooldown_remaining", base_sid)) < sk.cooldown, "SkillExecutor harus memakai cooldown sesuai level skill")
		ex.queue_free()
		caster.queue_free()
		gs.player["skill_levels"][base_sid] = 1

	# --- Migrasi save v3: aura weapon_enhance lama disamakan dengan enhance senjata yang dipakai ---
	var sm: Node = root.get_node("SaveManager")
	var old_save: Dictionary = gs.call("to_save_dict") as Dictionary
	old_save["version"] = 2
	(old_save["player"]["appearance"] as Dictionary)["weapon_enhance"] = 7
	(old_save["player"]["equipment"] as Dictionary)["weapon"]["enhance"] = 0
	(old_save["player"]["skill_levels"] as Dictionary)["junk_skill"] = 99
	var mig: Dictionary = sm.call("migrate_save", old_save) as Dictionary
	_assert(int(mig["version"]) == int(sm.CURRENT_SAVE_VERSION), "Versi save harus naik ke terbaru")
	_assert(int((mig["player"]["appearance"] as Dictionary)["weapon_enhance"]) == 0, "Migrasi v3 harus menyamakan weapon_enhance dengan senjata +0")
	_assert(int((mig["player"]["skill_levels"] as Dictionary)["junk_skill"]) == 10, "Migrasi v3 harus membatasi level skill ke 10")

	# --- InGameMenu: tab Quest/Pet diarahkan ke modal mandiri, tanpa pet instan Lv.25 ---
	var igm_src: String = FileAccess.get_file_as_string("res://scripts/ui/InGameMenuController.gd")
	_assert(not igm_src.contains("\"level\": 25"), "Jalan pintas pet instan Lv.25 harus dihapus dari InGameMenu")
	var redirected: Array[String] = []
	var on_modal: Callable = func(mid: String) -> void: redirected.append(mid)
	root.get_node("EventBus").connect("ui_modal_requested", on_modal)
	for tab_pair: Array in [["quest", "quest_log"], ["pet", "pet"]]:
		var igm: Node = (load("res://scenes/ui/InGameMenuModal.tscn") as PackedScene).instantiate()
		igm.call("open_tab", String(tab_pair[0]))
		root.add_child(igm)
		await process_frame
		await process_frame
		_assert(String(tab_pair[1]) in redirected, "Tab %s harus membuka modal %s" % [tab_pair[0], tab_pair[1]])
	root.get_node("EventBus").disconnect("ui_modal_requested", on_modal)
	await process_frame

	# --- Job Master: ujian Tier 2 diambil hanya dengan level ---
	while int(gs.player["level"]) < 20:
		gs.call("add_exp", 5000)
	var children: Array = reg.call("get_child_jobs", "rogue") as Array
	_assert(not children.is_empty(), "Rogue harus punya cabang Tier 2")
	if not children.is_empty():
		var tj: JobData = children[0] as JobData
		_assert(String((gs.call("can_advance_job", tj.id) as Dictionary)["reason"]).contains(tj.required_quest_id), "Alasan gagal harus menyebut ujian quest")
		_assert(bool(qm.call("accept_quest", tj.required_quest_id, "npc_guild_master")), "Ujian naik job harus bisa diambil di Lv.20")
		var qd: QuestData = reg.call("get_quest", tj.required_quest_id) as QuestData
		for obj: Dictionary in qd.objectives:
			for k: int in range(int(obj.get("required", 1))):
				root.get_node("EventBus").emit_signal("monster_killed", String(obj.get("target_id", "")), 0, 0)
		_assert(bool((qm.call("turn_in", tj.required_quest_id) as Dictionary)["ok"]), "Serahkan ujian gagal")
		var hotbar_before: Array = (gs.player["hotbar"] as Array).duplicate()
		_assert(bool(gs.call("advance_job", tj.id)), "Naik job gagal")
		_assert(String(gs.player["job_id"]) == tj.id, "Job harus berubah ke %s" % tj.id)
		_assert(JSON.stringify(gs.player["hotbar"]) != JSON.stringify(hotbar_before) or tj.unlocked_skill_ids.is_empty(), "Hotbar harus mendapat skill baru")

	# --- Pet: tetaskan telur (Lv.1 stage 1), makan, evolusi di Lv.25, mount hanya stage 2+ ---
	gs.pets["owned"] = []
	gs.pets["active_index"] = -1
	gs.call("add_item", "egg_bird", 1)
	_assert(bool(gs.call("hatch_pet_egg", "egg_bird", "")), "Tetaskan egg_bird gagal")
	var pst: Dictionary = gs.call("get_active_pet_state") as Dictionary
	_assert(int(pst.get("level", 0)) == 1 and int(pst.get("stage", 0)) == 1, "Pet hasil tetas harus Lv.1 stage 1")
	_assert(not bool(gs.call("toggle_mount")), "Mount harus ditolak untuk pet stage 1")
	_assert(not bool(gs.call("evolve_active_pet")), "Evolusi harus ditolak di Lv.1")
	pst["hunger"] = 40
	gs.call("add_item", "food_apple", 1)
	_assert(bool(gs.call("feed_active_pet", "food_apple")) and int(pst["hunger"]) > 40, "Beri makan harus menaikkan kenyang")
	pst["level"] = 25
	_assert(bool(gs.call("evolve_active_pet")) and int(pst["stage"]) == 2, "Evolusi ke stage 2 di Lv.25 gagal")
	_assert(bool(gs.call("toggle_mount")), "Mount harus bisa untuk pet stage 2")
	gs.call("toggle_mount")
	var mq1d: QuestData = reg.call("get_quest", "mq_01_arrival_forest") as QuestData
	var gives_egg: bool = false
	for rw: Dictionary in mq1d.reward_items:
		if String(rw.get("item_id", "")) == "egg_bird":
			gives_egg = true
	_assert(gives_egg, "mq_01 harus memberi Starlight Bird Egg")

	# --- Modal mandiri bisa dibuat tanpa error ---
	for p: String in [
		"res://scenes/ui/StatsModal.tscn",
		"res://scenes/ui/JobMasterModal.tscn",
		"res://scenes/ui/PetModal.tscn",
		"res://scenes/ui/QuestLogModal.tscn",
	]:
		if not ResourceLoader.exists(p):
			_assert(false, "Scene hilang: " + p)
			continue
		var inst: Node = (load(p) as PackedScene).instantiate()
		root.add_child(inst)
		await process_frame
		await process_frame
		inst.queue_free()
	await process_frame

	if _errors.is_empty():
		print("ALL PROGRESSION UI CHECKS PASSED (Status alloc/reset, Skill level-up, Save v3, InGameMenu redirect, Job Master advance, Pet hatch/feed/evolve/mount, standalone modals)!")
		quit(0)
	else:
		print("PROGRESSION UI FAILED WITH %d ERRORS:" % _errors.size())
		for e: String in _errors:
			print("  - " + e)
		quit(1)
