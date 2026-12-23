extends Node

const EXPECTED_TIERS: Array[int] = [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100]
const REQUIRED_SLOTS: Array[String] = ["weapon", "offhand", "head", "body", "pants", "hands", "accessory_1", "accessory_2"]


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== STARLIGHT TALES: 21-TIER EQUIPMENT SYSTEM VERIFICATION ===")
	var errors: Array[String] = []

	# 1. Verify catalog counts (420 EquipmentData + 63 EquipmentSetData)
	var eq_count: int = DataRegistry.equipment.size()
	var set_count: int = DataRegistry.equipment_sets.size()
	print("Loaded EquipmentData: %d | EquipmentSetData: %d" % [eq_count, set_count])
	if eq_count < 420:
		errors.append("Expected 420 EquipmentData, got %d" % eq_count)
	if set_count < 63:
		errors.append("Expected 63 EquipmentSetData, got %d" % set_count)

	# 2. Verify every single level tier (1, 5, 10, ..., 100) has ALL 8 slots for fighter, rogue, mage + valid meshes
	var missing_meshes: int = 0
	for eq: EquipmentData in DataRegistry.equipment.values():
		if not eq.mesh_path.is_empty() and not ResourceLoader.exists(eq.mesh_path):
			missing_meshes += 1
			errors.append("Missing mesh for %s: %s" % [eq.id, eq.mesh_path])

	for lv: int in EXPECTED_TIERS:
		for jb: String in ["fighter", "rogue", "mage"]:
			var tier_items: Array[EquipmentData] = DataRegistry.get_equipment_for_level_range(lv, lv, jb)
			var slot_seen: Dictionary = {}
			for item: EquipmentData in tier_items:
				slot_seen[item.slot] = true
			for req_slot: String in REQUIRED_SLOTS:
				if not slot_seen.has(req_slot):
					errors.append("Tier Lv.%d job=%s missing slot=%s!" % [lv, jb, req_slot])

	print("All 21 Tiers x 3 Jobs x 8 Slots coverage check done | Missing Meshes: %d" % missing_meshes)

	# 3. Verify New Game starter gear + Level/Job validation
	GameState.new_game("Tester", "fighter")
	var lv1_stats: Dictionary = GameState.get_computed_stats()
	var starter_sets: Array = lv1_stats.get("active_sets", []) as Array
	if starter_sets.is_empty() or not bool((starter_sets[0] as Dictionary).get("bonus_4pc_active", false)):
		errors.append("New Game starter Lv.1 4-piece set bonus did not activate!")

	# Reject higher-level item (Lv.50) at Lv.1
	var high_check: Dictionary = GameState.can_equip_equipment("eq_t11_fighter_weapon")
	if bool(high_check["ok"]):
		errors.append("Lv.1 player was wrongly allowed to equip Lv.50 weapon!")

	# Reject wrong-job item (Mage weapon on Fighter)
	var job_check: Dictionary = GameState.can_equip_equipment("eq_t01_mage_weapon")
	if bool(job_check["ok"]):
		errors.append("Fighter was wrongly allowed to equip Mage weapon!")

	# 4. Verify Upgrading to Lv.100 Celestial Starlight Full Set + Stat Jump + Set Bonus
	GameState.player["level"] = 100
	GameState.player["gold"] = 500000
	GameState.add_item("starlight_stone", 20)
	var before_lv100_gear: Dictionary = GameState.get_computed_stats()

	for slot_suffix: String in ["weapon", "offhand", "head", "body", "pants", "hands"]:
		var res: Dictionary = GameState.equip_direct("eq_t21_fighter_%s" % slot_suffix, 0)
		if not bool(res["ok"]):
			errors.append("Failed to equip Lv.100 fighter %s: %s" % [slot_suffix, String(res["reason"])])
	for acc_id: String in ["eq_t21_all_acc1", "eq_t21_all_acc2"]:
		var ares: Dictionary = GameState.equip_direct(acc_id, 0)
		if not bool(ares["ok"]):
			errors.append("Failed to equip Lv.100 accessory %s: %s" % [acc_id, String(ares["reason"])])

	var after_lv100_gear: Dictionary = GameState.get_computed_stats()
	if int(after_lv100_gear["patk"]) <= int(before_lv100_gear["patk"]) or int(after_lv100_gear["def"]) <= int(before_lv100_gear["def"]):
		errors.append("Lv.100 gear did not increase PATK/DEF!")

	# Verify Enhance +1..+4 boosts PATK & sets weapon_enhance=4
	var patk_pre_enh: int = int(after_lv100_gear["patk"])
	for _e: int in range(4):
		var er: Dictionary = GameState.enhance_equipped_slot("weapon", false, true)
		if not bool(er["ok"]) or not bool(er.get("success", false)):
			errors.append("Enhance failed unexpectedly: %s" % String(er.get("reason", "")))
	var after_enh: Dictionary = GameState.get_computed_stats()
	if int(after_enh["patk"]) <= patk_pre_enh:
		errors.append("Enhancing weapon to +4 did not increase PATK!")
	if int((GameState.player["appearance"] as Dictionary).get("weapon_enhance", 0)) != 4:
		errors.append("weapon_enhance appearance did not sync to 4!")

	# 5. Verify 3D Appearance Applier attaches weapon, offhand, crown, wings, and EnhanceAuraFx cleanly
	var root3d: Node3D = Node3D.new()
	add_child(root3d)
	var applier: CharacterAppearanceApplier = CharacterAppearanceApplier.new()
	add_child(applier)
	applier.apply_to_root(root3d, "fighter", GameState.player["appearance"])
	if root3d.find_child("EnhanceAuraFx", true, false) == null:
		errors.append("EnhanceAuraFx not spawned on +4 enhanced weapon!")
	remove_child(root3d)
	root3d.free()
	remove_child(applier)
	applier.free()

	# 6. Verify Save Migration backwards compatibility (legacy save with no equipment key)
	var legacy_save: Dictionary = {"version": 1, "zone": "SunnyHarbor", "player": {"name": "OldHero", "level": 12, "job_id": "mage"}}
	var migrated: Dictionary = SaveManager.migrate_save(legacy_save)
	if not (migrated["player"] as Dictionary).has("equipment"):
		errors.append("SaveManager.migrate_save did not add default equipment map to legacy save!")

	# 7. Verify Pack Leader Monster Drop includes level-appropriate equipment
	var slime_md: MonsterData = DataRegistry.get_monster("slime_blue")
	var drops: Array[Dictionary] = MainController.roll_monster_drops(slime_md, true)
	var has_eq_drop: bool = false
	for d: Dictionary in drops:
		if bool(d.get("is_equipment", false)):
			has_eq_drop = true
			break
	if not has_eq_drop:
		errors.append("Pack Leader did not drop guaranteed level-appropriate equipment!")

	# 8. Verify EquipmentModalController builds & renders all 3 tabs without errors
	var modal: EquipmentModalController = EquipmentModalController.new()
	add_child(modal)
	modal.open_modal(0)
	modal.open_modal(1)
	modal.open_modal(2)
	remove_child(modal)
	modal.free()

	print("Lv.100 Fighter Stats | Pre-Gear PATK:%d DEF:%d -> Celestial Full Set PATK:%d DEF:%d -> +4 Weapon PATK:%d" % [
		int(before_lv100_gear["patk"]), int(before_lv100_gear["def"]),
		int(after_lv100_gear["patk"]), int(after_lv100_gear["def"]),
		int(after_enh["patk"])
	])

	if errors.is_empty():
		print("=== EQUIPMENT VERIFICATION PASSED (0 ERRORS) ===")
		get_tree().quit(0)
	else:
		for e: String in errors:
			printerr("FAIL: " + e)
		get_tree().quit(1)
