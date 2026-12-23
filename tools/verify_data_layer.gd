extends SceneTree

# Headless Phase 2 verification suite for Starlight Tales (Godot 4.7.2)
# Run: Godot_v4.7.2-stable_win64_console.exe --path "<project>" --headless --script "res://tools/verify_data_layer.gd"

var _errors: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append("FAIL: " + msg)
		push_error("VERIFY FAIL: " + msg)


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== STARLIGHT TALES PHASE 2 DATA LAYER VERIFICATION ===")
	var reg: Node = root.get_node_or_null("DataRegistry")
	var gs: Node = root.get_node_or_null("GameState")
	var sm: Node = root.get_node_or_null("SaveManager")
	var eb: Node = root.get_node_or_null("EventBus")
	var am: Node = root.get_node_or_null("AudioManager")

	_assert(eb != null, "Autoload EventBus missing")
	_assert(reg != null, "Autoload DataRegistry missing")
	_assert(gs != null, "Autoload GameState missing")
	_assert(am != null, "Autoload AudioManager missing")
	_assert(sm != null, "Autoload SaveManager missing")

	if not _errors.is_empty():
		_finish()
		return

	reg.reload_all()

	# 1. Exact registry counts
	_assert(reg.jobs.size() == 21, "Expected 21 jobs, got %d" % reg.jobs.size())
	_assert(reg.skills.size() == 45, "Expected 45 skills, got %d" % reg.skills.size())
	_assert(reg.monsters.size() == 27, "Expected 27 monsters, got %d" % reg.monsters.size())
	_assert(reg.pets.size() == 4, "Expected 4 pets, got %d" % reg.pets.size())
	_assert(reg.items.size() == 24, "Expected 24 items, got %d" % reg.items.size())
	_assert(reg.quests.size() == 50, "Expected 50 quests (20 main + 18 side + 12 daily), got %d" % reg.quests.size())
	_assert(reg.store_items.size() == 6, "Expected 6 store items, got %d" % reg.store_items.size())
	_assert(reg.is_feature_enabled("enable_pet_mount"), "FeatureFlag enable_pet_mount should be true")

	# 1b. Item & gear icons: every gear/item .tres has an icon_path whose PNG exists (+ 8 empty-slot silhouettes)
	_assert(reg.equipment.size() == 420, "Expected 420 equipment, got %d" % reg.equipment.size())
	var bad_gear_icons: int = 0
	for eqd: EquipmentData in reg.equipment.values():
		if eqd.icon_path.is_empty() or not ResourceLoader.exists(eqd.icon_path):
			bad_gear_icons += 1
			if bad_gear_icons <= 5:
				_assert(false, "Gear %s icon_path missing/invalid: '%s'" % [eqd.id, eqd.icon_path])
	_assert(bad_gear_icons == 0, "%d of %d gear have no valid icon_path" % [bad_gear_icons, reg.equipment.size()])
	var bad_item_icons: int = 0
	for itd: ItemData in reg.items.values():
		if itd.icon_path.is_empty() or not ResourceLoader.exists(itd.icon_path):
			bad_item_icons += 1
			_assert(false, "Item %s icon_path missing/invalid: '%s'" % [itd.id, itd.icon_path])
	_assert(bad_item_icons == 0, "%d of %d items have no valid icon_path" % [bad_item_icons, reg.items.size()])
	for slot_id: String in ["weapon", "offhand", "head", "body", "pants", "hands", "accessory_1", "accessory_2"]:
		_assert(EquipmentData.get_slot_icon(slot_id) != null, "Empty-slot silhouette icon missing for %s" % slot_id)

	# 2. Cross-reference integrity: Jobs -> Parents, Quests, Skills, Weapons
	var t4_count: int = 0
	for jd: JobData in reg.jobs.values():
		if jd.tier > 1:
			_assert(reg.get_job(jd.parent_job_id) != null, "Job %s missing parent %s" % [jd.id, jd.parent_job_id])
		if not jd.required_quest_id.is_empty():
			_assert(reg.get_quest(jd.required_quest_id) != null, "Job %s missing quest %s" % [jd.id, jd.required_quest_id])
		for sid: String in jd.unlocked_skill_ids:
			_assert(reg.get_skill(sid) != null, "Job %s references missing skill %s" % [jd.id, sid])
		if not jd.weapon_mesh_path.is_empty():
			_assert(ResourceLoader.exists(jd.weapon_mesh_path), "Job %s weapon mesh missing: %s" % [jd.id, jd.weapon_mesh_path])
		if not jd.offhand_mesh_path.is_empty():
			_assert(ResourceLoader.exists(jd.offhand_mesh_path), "Job %s offhand mesh missing: %s" % [jd.id, jd.offhand_mesh_path])
		if jd.tier == 4:
			t4_count += 1
			var full_skills: Array[String] = reg.get_unlocked_skill_ids_for_job(jd.id)
			_assert(full_skills.size() == 9, "Tier 4 job %s should inherit 9 skills, got %d" % [jd.id, full_skills.size()])
			var ult_count: int = 0
			for sid: String in full_skills:
				if reg.get_skill(sid).is_ultimate:
					ult_count += 1
			_assert(ult_count == 1, "Tier 4 job %s should have 1 ultimate, got %d" % [jd.id, ult_count])
	_assert(t4_count == 6, "Expected 6 Tier-4 jobs, got %d" % t4_count)

	# 2b. Verify ALL 45 skills have dedicated 128x128 icon PNG + dedicated unique SFX WAV
	for sd: SkillData in reg.skills.values():
		_assert(not sd.icon_path.is_empty() and ResourceLoader.exists(sd.icon_path), "Skill %s missing icon PNG: %s" % [sd.id, sd.icon_path])
		_assert(not sd.sfx_path.is_empty() and ResourceLoader.exists(sd.sfx_path), "Skill %s missing audio WAV: %s" % [sd.id, sd.sfx_path])
	for util_ic: String in ["basic_attack", "hp_potion", "auto_battle"]:
		_assert(ResourceLoader.exists("res://assets/ui/icons/skills/%s.png" % util_ic), "Missing HUD utility icon: %s" % util_ic)

	# 3. Cross-reference integrity: Monsters -> Models & Drops
	for md: MonsterData in reg.monsters.values():
		_assert(ResourceLoader.exists(md.model_path), "Monster %s model missing: %s" % [md.id, md.model_path])
		for drop: Dictionary in md.drops:
			_assert(reg.get_item(String(drop["item_id"])) != null, "Monster %s drop item missing: %s" % [md.id, drop["item_id"]])

	# 4. Cross-reference integrity: Pets -> Universal all 21 jobs, 3 models, egg item
	for pd: PetData in reg.pets.values():
		_assert(reg.get_item(pd.egg_item_id) != null, "Pet %s egg item missing: %s" % [pd.id, pd.egg_item_id])
		_assert(pd.stage_model_paths.size() == 3, "Pet %s should have 3 stage models" % pd.id)
		for mp: String in pd.stage_model_paths:
			_assert(ResourceLoader.exists(mp), "Pet %s stage model missing: %s" % [pd.id, mp])
		for job_id: String in reg.jobs.keys():
			_assert(pd.is_allowed_for_job(job_id), "Pet %s must be universal for job %s" % [pd.id, job_id])

	# 5. Cross-reference integrity: Items, Quests, Store
	for it: ItemData in reg.items.values():
		_assert(ResourceLoader.exists(it.model_path), "Item %s model missing: %s" % [it.id, it.model_path])
	var main_q: int = 0
	var side_q: int = 0
	var daily_q: int = 0
	for qd: QuestData in reg.quests.values():
		if qd.quest_category == "main":
			main_q += 1
			_assert(qd.story_act >= 1 and qd.story_act <= 5, "Main quest %s missing story_act 1..5" % qd.id)
			_assert(qd.accept_dialogue.size() >= 2, "Main quest %s missing accept_dialogue" % qd.id)
			_assert(qd.progress_dialogue.size() >= 1, "Main quest %s missing progress_dialogue" % qd.id)
			_assert(qd.complete_dialogue.size() >= 2, "Main quest %s missing complete_dialogue" % qd.id)
		elif qd.quest_category == "side":
			side_q += 1
		elif qd.quest_category == "daily":
			daily_q += 1
			_assert(qd.is_repeatable, "Daily quest %s must be repeatable" % qd.id)
		if not qd.prerequisite_quest_id.is_empty():
			_assert(reg.get_quest(qd.prerequisite_quest_id) != null, "Quest %s missing prerequisite %s" % [qd.id, qd.prerequisite_quest_id])
		for obj: Dictionary in qd.objectives:
			if String(obj["type"]) == "kill":
				_assert(reg.get_monster(String(obj["target_id"])) != null, "Quest %s kill target missing: %s" % [qd.id, obj["target_id"]])
			elif String(obj["type"]) == "deliver":
				_assert(reg.get_item(String(obj["target_id"])) != null, "Quest %s deliver item missing: %s" % [qd.id, obj["target_id"]])
		for ri: Dictionary in qd.reward_items:
			_assert(reg.get_item(String(ri["item_id"])) != null, "Quest %s reward item missing: %s" % [qd.id, ri["item_id"]])
	_assert(main_q == 20 and side_q == 18 and daily_q == 12, "Expected 20 main / 18 side / 12 daily quests, got %d/%d/%d" % [main_q, side_q, daily_q])

	# Validate story_cutscenes.json (Prologue + 5 Acts + Ending)
	var sf: FileAccess = FileAccess.open("res://data/config/story_cutscenes.json", FileAccess.READ)
	_assert(sf != null, "Missing res://data/config/story_cutscenes.json")
	if sf != null:
		var parsed: Variant = JSON.parse_string(sf.get_as_text())
		sf.close()
		_assert(parsed is Dictionary, "story_cutscenes.json invalid JSON")
		if parsed is Dictionary:
			var sd: Dictionary = parsed as Dictionary
			_assert((sd.get("prologue", []) as Array).size() == 4, "Expected 4 prologue slides")
			_assert((sd.get("acts", []) as Array).size() == 5, "Expected 5 story acts")
			_assert((sd.get("ending", []) as Array).size() == 5, "Expected 5 ending slides")
	for st: StoreItemData in reg.store_items.values():
		_assert(ResourceLoader.exists(st.model_path), "Store %s model missing: %s" % [st.id, st.model_path])
		for gi: Dictionary in st.grant_items:
			_assert(reg.get_item(String(gi["item_id"])) != null, "Store %s grant item missing: %s" % [st.id, gi["item_id"]])

	# 6. Exact SDD Math Formulas
	_assert(StatCalculator.exp_required(1) == 100, "EXP Lv1 expected 100, got %d" % StatCalculator.exp_required(1))
	_assert(StatCalculator.exp_required(20) == 12813, "EXP Lv20 expected 12813, got %d" % StatCalculator.exp_required(20))
	_assert(StatCalculator.exp_required(50) == 56536, "EXP Lv50 expected 56536, got %d" % StatCalculator.exp_required(50))
	_assert(StatCalculator.exp_required(80) == 121061, "EXP Lv80 expected 121061, got %d" % StatCalculator.exp_required(80))
	_assert(StatCalculator.exp_required(99) == 170973, "EXP Lv99 expected 170973, got %d" % StatCalculator.exp_required(99))

	# 7. Gameplay State Simulation: New Game -> Level Up -> Advance Job -> Hatch/Evolve/Mount Pet -> Damage
	gs.new_game("Kael", "fighter", {"gender": "male"})
	# Formula checks below use the naked base character: take off the starter gear first
	for slot_k: Variant in (gs.player["equipment"] as Dictionary).keys():
		gs.player["equipment"][slot_k] = {"eq_id": "", "enhance": 0}
	var s1: Dictionary = gs.get_computed_stats()
	_assert(int(s1["str"]) == 9 and int(s1["vit"]) == 9, "Fighter Lv1 expected STR=9, VIT=9")
	# Base MaxHP = 120 + 24 + 9*18 + 9*4 = 342; +10% Sturdy Body = 376
	_assert(int(s1["max_hp"]) == 376, "Fighter Lv1 expected MaxHP=376, got %d" % int(s1["max_hp"]))
	gs.add_exp(100)
	_assert(int(gs.player["level"]) == 2 and int(gs.player["stat_points"]) == 3 and int(gs.player["skill_points"]) == 1, "Level up Lv1->Lv2 failed")

	# Test Pet Hatch + Evolve Stage 2 + Mount (+45% speed)
	gs.add_item("egg_bird", 1)
	_assert(gs.hatch_pet_egg("egg_bird", "Pipi"), "Hatch bird egg failed")
	var pstate: Dictionary = gs.get_active_pet_state()
	pstate["level"] = 25
	_assert(gs.evolve_active_pet(), "Pet evolve to Stage 2 failed")
	_assert(int(gs.get_active_pet_state()["stage"]) == 2, "Pet stage should be 2")
	var speed_before: float = float(gs.get_computed_stats()["move_speed"])
	_assert(gs.toggle_mount(), "Toggle mount Stage 2 failed")
	var speed_mounted: float = float(gs.get_computed_stats()["move_speed"])
	_assert(absf(speed_mounted - speed_before * 1.45) < 0.05, "Mount Stage 2 speed should be +45%% (%.2f vs %.2f)" % [speed_mounted, speed_before * 1.45])

	# Test deterministic damage formula
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	var dmg_res: Dictionary = DamageSystem.compute_damage(gs.get_computed_stats(), 50.0, 1.5, false, 0.0, true, 0.0, rng)
	_assert(bool(dmg_res["is_crit"]) and int(dmg_res["damage"]) > 0, "DamageSystem crit calculation failed")

	# 8. SaveManager JSON round-trip + legacy schema migration test
	var tmp_save: String = "user://verify_phase2_save.json"
	_assert(sm.save_game(tmp_save), "SaveManager.save_game failed")
	_assert(sm.has_save_file(tmp_save), "SaveManager.has_save_file returned false")
	var preview: Dictionary = sm.get_save_preview(tmp_save)
	_assert(String(preview["name"]) == "Kael" and int(preview["level"]) == 2, "Save preview mismatch")
	gs.reset_to_defaults()
	_assert(sm.load_game(tmp_save), "SaveManager.load_game failed")
	_assert(String(gs.player["name"]) == "Kael" and int(gs.player["level"]) == 2 and gs.get_active_pet_state().get("nickname") == "Pipi", "Save/Load round-trip mismatch")
	sm.delete_save(tmp_save)

	# Test merge_defaults / migrate_save against sparse legacy v0 dict
	var legacy: Dictionary = {"version": 0, "player": {"name": "OldHero", "level": 15}}
	var migrated: Dictionary = sm.migrate_save(legacy)
	_assert(int(migrated["version"]) == int(sm.CURRENT_SAVE_VERSION) and String(migrated["player"]["name"]) == "OldHero" and String(migrated["player"]["appearance"]["gender"]) == "male" and String(migrated["zone"]) == "StarlightForest", "Legacy save migration failed")

	_finish()


func _finish() -> void:
	if _errors.is_empty():
		print("ALL PHASE 2 CHECKS PASSED (21 Jobs, 45 Skills, 27 Monsters, 4 Universal Pets, 24 Items, 50 Quests [20 Main / 18 Side / 12 Daily], 6 Store, Formulas, Save/Migrate)!")
		quit(0)
	else:
		print("PHASE 2 VERIFICATION FAILED WITH %d ERRORS:" % _errors.size())
		for e: String in _errors:
			print("  - " + e)
		quit(1)
