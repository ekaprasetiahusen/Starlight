extends Node

func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== STARLIGHT TALES: MONSTER PACK & LEADER VERIFICATION ===")
	var errors: Array[String] = []
	var root_node: Window = get_tree().root

	# Create dummy player in "player" group for aggro tests
	var dummy_player: Node3D = Node3D.new()
	dummy_player.name = "DummyPlayer"
	dummy_player.add_to_group("player")
	add_child(dummy_player)

	# Test 1: Populate StarlightForest, SunnyMeadow & FrostpeakPass and inspect packs
	for zid: String in ["StarlightForest", "SunnyMeadow", "FrostpeakPass"]:
		var zone: WorldZoneScene = WorldZoneScene.new()
		zone.zone_id = zid
		add_child(zone)

		print("Zone %-16s | Packs: %d | Total Monsters: %d" % [zid, zone.monster_packs.size(), zone.spawned_monsters.size()])
		if zone.monster_packs.is_empty():
			errors.append("%s spawned 0 monster packs!" % zid)
		for pack: MonsterPack in zone.monster_packs:
			if pack.leader == null or not pack.leader.is_pack_leader:
				errors.append("%s pack %s missing leader!" % [zid, pack.pack_id])
			if pack.members.size() < 3:
				errors.append("%s pack %s has too few members (%d)" % [zid, pack.pack_id, pack.members.size()])
			for m: TrainingMonster in pack.members:
				if m.monster_data == null or m.monster_data.id != pack.species_id:
					errors.append("%s pack %s has mixed species!" % [zid, pack.pack_id])

		# Run live combat behavior test on first pack of StarlightForest
		if zid == "StarlightForest" and not zone.monster_packs.is_empty():
			var p0: MonsterPack = zone.monster_packs[0]
			var ldr: TrainingMonster = p0.leader
			var mem: TrainingMonster = null
			for m: TrainingMonster in p0.members:
				if m != ldr:
					mem = m
					break

			if ldr.find_child("LeaderCrown", true, false) == null:
				errors.append("Pack Leader missing LeaderCrown visual!")
			if ldr.find_child("LeaderAuraRing", true, false) == null:
				errors.append("Pack Leader missing LeaderAuraRing visual!")
			if ldr.max_hp_value <= mem.max_hp_value:
				errors.append("Pack Leader HP (%d) not greater than member HP (%d)!" % [ldr.max_hp_value, mem.max_hp_value])

			# Verify Leader Rally Aura buff
			p0._refresh_member_aura_states()
			if not mem.pack_buff_active:
				errors.append("Pack Member did not receive Leader Rally Aura buff!")
			var buffed_atk: float = mem.get_effective_atk()

			# Verify Shared Pack Aggro when hitting 1 member
			dummy_player.global_position = mem.global_position + Vector3(1.5, 0.0, 0.0)
			mem.take_damage(5, false)
			if ldr._aggro_target != dummy_player:
				errors.append("Pack Leader did not rally when member was attacked!")

			# Verify Morale Break when Pack Leader dies
			var leader_signal_fired: Array[bool] = [false]
			ldr.pack_leader_died_at.connect(func(_pos, _md): leader_signal_fired[0] = true)
			ldr.take_damage(ldr.max_hp_value + 999, true)
			if not leader_signal_fired[0]:
				errors.append("pack_leader_died_at signal did not emit on leader death!")
			if mem.morale_broken_timer <= 0.0 or mem.pack_buff_active:
				errors.append("Morale Break did not apply to member when leader died!")
			var broken_atk: float = mem.get_effective_atk()
			if broken_atk >= buffed_atk:
				errors.append("Member ATK did not drop after Morale Break (buffed=%.1f broken=%.1f)" % [buffed_atk, broken_atk])

			print("  [Pack Test] %s | Leader HP:%d vs Member HP:%d | Member ATK Buffed:%.1f -> Broken:%.1f | Crown+Aura:OK | SharedAggro:OK | MoraleBreak:OK" % [
				p0.pack_name, ldr.max_hp_value, mem.max_hp_value, buffed_atk, broken_atk
			])

		remove_child(zone)
		zone.free()

	if errors.is_empty():
		print("=== VERIFICATION PASSED (0 ERRORS) ===")
		get_tree().quit(0)
	else:
		for e: String in errors:
			printerr("FAIL: " + e)
		get_tree().quit(1)
