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
		print("ALL PROGRESSION UI CHECKS PASSED (Status alloc/reset, Job Master advance, Pet hatch/feed/evolve/mount, standalone modals)!")
		quit(0)
	else:
		print("PROGRESSION UI FAILED WITH %d ERRORS:" % _errors.size())
		for e: String in _errors:
			print("  - " + e)
		quit(1)
