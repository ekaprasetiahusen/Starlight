extends SceneTree

# Headless verification for Starlight Tales Monster Ecosystem:
# - Grouped spots + Pack Kings + Zone/Dungeon/Raid Bosses across all 11 combat maps
# - EXP-balanced monotonic respawn timers
# - Realistic MonsterData.drops (100-kill simulation at Lv.2, Lv.42, Lv.100 — 0 endgame leaks!)
# - Live respawn cycle check

var _errors: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)
		push_error("ECOSYSTEM FAIL: " + msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== STARLIGHT TALES — MONSTER ECOSYSTEM, RESPAWN & DROP VERIFICATION ===")
	var reg: Node = root.get_node_or_null("DataRegistry")
	_assert(reg != null, "DataRegistry autoload missing")
	if reg == null:
		_finish()
		return
	reg.reload_all()

	# 1. Verify all 27 monster .tres drops exist & check monotonic EXP vs Respawn curves
	var regs: Array[MonsterData] = []
	var bosses: Array[MonsterData] = []
	for md: MonsterData in reg.monsters.values():
		_assert(not md.drops.is_empty(), "Monster %s has empty drops!" % md.id)
		for d: Dictionary in md.drops:
			var iid: String = String(d.get("item_id", ""))
			_assert(reg.get_item(iid) != null, "Monster %s references invalid drop item: %s" % [md.id, iid])
		if md.is_boss or md.is_mini_boss:
			bosses.append(md)
		else:
			regs.append(md)

	regs.sort_custom(func(a: MonsterData, b: MonsterData) -> bool: return a.level < b.level)
	bosses.sort_custom(func(a: MonsterData, b: MonsterData) -> bool: return a.level < b.level)

	print("\n--- Regular Monsters Monotonicity Check (%d species) ---" % regs.size())
	var prev_r_exp: int = -1
	var prev_r_rt: float = -1.0
	for m: MonsterData in regs:
		print("  %-18s | Lv.%2d | EXP:%6d | Respawn:%5.1fs | PackKing:%5.1fs" % [m.id, m.level, m.exp_reward, m.respawn_time, m.respawn_time * 2.4])
		_assert(m.exp_reward >= prev_r_exp, "Regular monster EXP not monotonic at %s (%d < %d)" % [m.id, m.exp_reward, prev_r_exp])
		_assert(m.respawn_time >= prev_r_rt, "Regular monster respawn not monotonic at %s (%.1f < %.1f)" % [m.id, m.respawn_time, prev_r_rt])
		prev_r_exp = m.exp_reward
		prev_r_rt = m.respawn_time

	print("\n--- Mini-Boss & Boss Monotonicity Check (%d bosses) ---" % bosses.size())
	var prev_b_exp: int = -1
	var prev_b_rt: float = -1.0
	for b: MonsterData in bosses:
		var tag: String = "BOSS" if b.is_boss else "MINI"
		print("  %-18s | %-4s | Lv.%3d | EXP:%6d | Respawn:%5.1fs | Coins:%3d (%.0f%%)" % [b.id, tag, b.level, b.exp_reward, b.respawn_time, b.starlight_coins_reward, b.starlight_coins_chance * 100.0])
		_assert(b.exp_reward >= prev_b_exp, "Boss EXP not monotonic at %s (%d < %d)" % [b.id, b.exp_reward, prev_b_exp])
		_assert(b.respawn_time >= prev_b_rt, "Boss respawn not monotonic at %s (%.1f < %.1f)" % [b.id, b.respawn_time, prev_b_rt])
		prev_b_exp = b.exp_reward
		prev_b_rt = b.respawn_time

	# 2. Verify all 12 World Maps (11 combat maps: >=4 grouped spots + >=1 boss squad; SunnyHarbor: 0 monsters)
	print("\n--- All 12 World Maps Spot & Boss Audit ---")
	var builder_script: Script = load("res://scripts/world/WorldMapBuilder.gd") as Script
	var all_zones: Array = builder_script.call("get_all_zone_ids")
	var spawned_species_seen: Dictionary = {}

	for zid_v in all_zones:
		var zid: String = String(zid_v)
		var ps: PackedScene = load("res://scenes/maps/%s.tscn" % zid) as PackedScene
		var znode: Node3D = ps.instantiate() as Node3D
		root.add_child(znode)
		await process_frame

		var normal_spots: int = 0
		var boss_squads: int = 0
		var pack_kings: int = 0
		var spawned_list: Array = znode.get("spawned_monsters") as Array
		var pack_list: Array = znode.get("monster_packs") as Array
		var total_mobs: int = spawned_list.size()

		for p_v in pack_list:
			var p: Node = p_v as Node
			if bool(p.get("is_boss_squad")):
				boss_squads += 1
				var ldr: Node = p.get("leader") as Node
				var lmd: MonsterData = ldr.get("monster_data") as MonsterData if ldr != null else null
				_assert(lmd != null and (lmd.is_boss or lmd.is_mini_boss), "Zone %s boss squad %s leader is not a boss!" % [zid, String(p.get("pack_id"))])
			else:
				normal_spots += 1
				var mems: Array = p.get("members") as Array
				_assert(mems.size() >= 4, "Zone %s spot %s has only %d members (expected >=4)" % [zid, String(p.get("pack_id")), mems.size()])
				if p.get("leader") != null:
					pack_kings += 1

		for mob_v in spawned_list:
			var mob: Node = mob_v as Node
			var mmd: MonsterData = mob.get("monster_data") as MonsterData
			spawned_species_seen[mmd.id] = true
			_assert(int(mob.get("max_hp_value")) > 0 and int(mob.get("exp_reward_value")) > 0 and float(mob.get("respawn_duration_value")) >= 8.0, "Invalid live monster stats in %s: %s" % [zid, mmd.id])

		if zid == "SunnyHarbor":
			_assert(total_mobs == 0, "Safe town SunnyHarbor should have 0 monsters, got %d" % total_mobs)
			print("  PASS | %-18s | Safe Town (0 monsters)" % zid)
		else:
			_assert(normal_spots >= 4, "Combat zone %s needs >=4 grouped spots, got %d" % [zid, normal_spots])
			_assert(boss_squads >= 1, "Combat zone %s needs >=1 boss squad, got %d" % [zid, boss_squads])
			print("  PASS | %-18s | Spots:%d (PackKings:%d) | BossSquads:%d | TotalMobs:%2d" % [zid, normal_spots, pack_kings, boss_squads, total_mobs])

		root.remove_child(znode)
		znode.queue_free()
		await process_frame

	print("  Unique monster species actively spawned across world: %d / %d" % [spawned_species_seen.size(), reg.monsters.size()])

	# 3. 100-Kill Drop Simulations (Lv.2 Slime, Lv.42 Amber Imp, Lv.100 Dragon Raid Boss)
	print("\n--- 100-Kill Drop Table Integrity Simulations ---")
	var main_script: Script = load("res://scripts/main/MainController.gd") as Script
	_assert(main_script != null, "Failed to load MainController.gd")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261223

	# A) Lv.2 Blue Slime (Regular + Pack King)
	var m_slime: MonsterData = reg.get_monster("slime_blue")
	var slime_counts: Dictionary = {}
	var slime_leaks: int = 0
	var endgame_forbidden: Array[String] = ["starlight_core", "protection_scroll", "gem_diamond", "egg_dragon", "egg_pegasus", "starlight_crown", "potion_l"]
	for _i: int in range(100):
		var drs: Array = main_script.call("roll_monster_drops", m_slime, false, rng) as Array
		for d_v in drs:
			var d: Dictionary = d_v as Dictionary
			if bool(d.get("is_equipment", false)):
				continue
			var iid: String = String(d["item_id"])
			slime_counts[iid] = int(slime_counts.get(iid, 0)) + int(d["qty"])
			if iid in endgame_forbidden:
				slime_leaks += 1
	_assert(slime_leaks == 0, "Lv.2 Slime leaked %d endgame items!" % slime_leaks)
	_assert(not slime_counts.is_empty(), "Lv.2 Slime dropped 0 items over 100 kills!")
	var pk_zero_drops: int = 0
	for _i: int in range(50):
		var pk_drs: Array = main_script.call("roll_monster_drops", m_slime, true, rng) as Array
		if pk_drs.is_empty():
			pk_zero_drops += 1
		for d_v in pk_drs:
			var d: Dictionary = d_v as Dictionary
			if bool(d.get("is_equipment", false)):
				continue
			if String(d["item_id"]) in endgame_forbidden:
				slime_leaks += 1
	_assert(pk_zero_drops == 0, "Pack King Slime had %d zero-drop kills (should guarantee >=1)" % pk_zero_drops)
	print("  PASS | 100x Blue Slime Lv.2    -> %s (Endgame leaks: %d)" % [str(slime_counts), slime_leaks])

	# B) Lv.42 Amber Imp (Mid-tier)
	var m_imp: MonsterData = reg.get_monster("imp_amber")
	var imp_counts: Dictionary = {}
	var imp_leaks: int = 0
	for _i: int in range(100):
		var drs: Array = main_script.call("roll_monster_drops", m_imp, false, rng) as Array
		for d_v in drs:
			var d: Dictionary = d_v as Dictionary
			if bool(d.get("is_equipment", false)):
				continue
			var iid: String = String(d["item_id"])
			imp_counts[iid] = int(imp_counts.get(iid, 0)) + int(d["qty"])
			if iid in ["starlight_crown", "egg_dragon", "gem_diamond"]:
				imp_leaks += 1
	_assert(imp_leaks == 0, "Lv.42 Amber Imp leaked %d endgame items!" % imp_leaks)
	_assert(int(imp_counts.get("starlight_stone", 0)) > 0 and int(imp_counts.get("gem_ruby", 0)) > 0, "Lv.42 Amber Imp missing expected mid-tier drops")
	print("  PASS | 100x Amber Imp Lv.42    -> %s (Endgame leaks: %d)" % [str(imp_counts), imp_leaks])

	# C) Lv.100 Dragon Raid Boss
	var m_dragon: MonsterData = reg.get_monster("dragon_boss")
	var drag_counts: Dictionary = {}
	var drag_min_beams: int = 99
	for _i: int in range(100):
		var drs: Array = main_script.call("roll_monster_drops", m_dragon, true, rng) as Array
		drag_min_beams = mini(drag_min_beams, drs.size())
		for d_v in drs:
			var d: Dictionary = d_v as Dictionary
			if bool(d.get("is_equipment", false)):
				continue
			var iid: String = String(d["item_id"])
			drag_counts[iid] = int(drag_counts.get(iid, 0)) + int(d["qty"])
	_assert(drag_min_beams >= 3, "Dragon Raid Boss min loot beams expected >=3, got %d" % drag_min_beams)
	_assert(int(drag_counts.get("starlight_crown", 0)) == 100, "Dragon Raid Boss should drop Starlight Crown 100%% of the time, got %d" % int(drag_counts.get("starlight_crown", 0)))
	_assert(int(drag_counts.get("starlight_core", 0)) >= 300, "Dragon Raid Boss should drop 3-5 Starlight Cores every kill")
	print("  PASS | 100x Dragon Boss Lv.100 -> %s (Min beams/kill: %d)" % [str(drag_counts), drag_min_beams])

	# 4. Live Respawn & Summon Cycle Verification
	var sf_ps: PackedScene = load("res://scenes/maps/StarlightForest.tscn") as PackedScene
	var sf: Node3D = sf_ps.instantiate() as Node3D
	root.add_child(sf)
	await process_frame
	var sf_mobs: Array = sf.get("spawned_monsters") as Array
	var test_mob: Node = sf_mobs[0] as Node
	var expected_rt: float = float(test_mob.call("get_effective_respawn_time"))
	test_mob.call("take_damage", 99999, true)
	_assert(not bool(test_mob.get("is_alive")) and not bool(test_mob.get("visible")), "Monster should be dead & hidden after lethal hit")
	test_mob.call("_physics_process", expected_rt + 0.5)
	_assert(bool(test_mob.get("is_alive")) and bool(test_mob.get("visible")) and int(test_mob.get("current_hp")) == int(test_mob.get("max_hp_value")), "Monster failed to respawn cleanly after %.1fs!" % expected_rt)
	print("  PASS | Live Kill -> Respawn Cycle verified (%.1fs -> revived cleanly at full HP)!" % expected_rt)
	root.remove_child(sf)
	sf.queue_free()
	await process_frame

	_finish()


func _finish() -> void:
	if _errors.is_empty():
		print("\nALL MONSTER ECOSYSTEM, RESPAWN & DROP CHECKS PASSED (0 ERRORS)!")
		quit(0)
	else:
		print("\nECOSYSTEM VERIFICATION FAILED WITH %d ERRORS:" % _errors.size())
		for e: String in _errors:
			print("  - " + e)
		quit(1)
