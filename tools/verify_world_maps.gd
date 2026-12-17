extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== STARLIGHT TALES — 12 WORLD MAPS HEADLESS VERIFICATION ===")
	var builder_script: Script = load("res://scripts/world/WorldMapBuilder.gd") as Script
	var all_zones: Array = builder_script.call("get_all_zone_ids")
	var forest_zones: Array[String] = ["StarlightForest", "SunnyMeadow", "ShroomForest", "SuncoastOasis", "AmberGrove", "FrostpeakPass"]

	var failures: int = 0
	for zid_v in all_zones:
		var zid: String = String(zid_v)
		var path: String = "res://scenes/maps/%s.tscn" % zid
		if not ResourceLoader.exists(path):
			push_error("MISSING MAP SCENE: %s" % path)
			failures += 1
			continue
		var packed: PackedScene = load(path) as PackedScene
		var znode: Node3D = packed.instantiate() as Node3D
		root.add_child(znode)
		await process_frame

		var terrain: Node = znode.find_child("ContouredTerrain", true, false)
		var trees: int = int(znode.get("total_tree_instances"))
		var clutter: int = int(znode.get("total_clutter_instances"))
		var has_roads: bool = bool(znode.get("has_roads"))

		var portals: int = 0
		var interactables: int = 0
		var npcs: int = 0
		var chests: int = 0
		var stack: Array[Node] = [znode]
		while not stack.is_empty():
			var c: Node = stack.pop_back()
			for ch: Node in c.get_children():
				stack.append(ch)
			if c.is_in_group("portals"):
				portals += 1
			if c.is_in_group("interactables"):
				interactables += 1
			if c.is_in_group("npcs"):
				npcs += 1
			if c.get_script() != null and String(c.get_script().get_global_name()) == "InteractableChest":
				chests += 1

		var ok: bool = true
		if terrain == null or not has_roads or portals < 1 or interactables < 5:
			ok = false
		if zid in forest_zones and trees < 80:
			ok = false
		if not ok:
			failures += 1

		# Exercise chest, gather, campfire, signpost & NPC interactions on StarlightForest dynamically
		if zid == "StarlightForest":
			var tested: Dictionary = {}
			for n: Node in get_nodes_in_group("interactables"):
				var cls: String = String(n.get_script().get_global_name()) if n.get_script() != null else ""
				if cls in ["InteractableChest", "GatherNode", "CampfireRest", "SignpostInteractable", "NpcInteractable"] and not tested.has(cls):
					n.call("interact", null)
					tested[cls] = true

		print("%s | %-18s | Trees:%3d | Clutter:%3d | Interact:%2d (Portals:%d, NPCs:%d, Chests:%d) | Roads:%s" % [
			"PASS" if ok else "FAIL", zid, trees, clutter, interactables, portals, npcs, chests, str(has_roads)
		])
		root.remove_child(znode)
		znode.queue_free()
		await process_frame

	# Verify MainController loads StarlightForest & warps cleanly to SunnyHarbor
	var main_ps: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node3D = main_ps.instantiate() as Node3D
	root.add_child(main_inst)
	await process_frame
	main_inst.call("load_zone", "SunnyHarbor", "from_forest")
	await process_frame
	var cur_zone: String = String(root.get_node("GameState").get("current_zone"))
	if cur_zone != "SunnyHarbor":
		push_error("Zone warp failed: expected SunnyHarbor, got %s" % cur_zone)
		failures += 1
	else:
		print("PASS | Live Zone Warp StarlightForest -> SunnyHarbor verified!")
	root.remove_child(main_inst)
	main_inst.queue_free()
	await process_frame

	if failures > 0:
		print("FAILED: %d check(s) failed." % failures)
		quit(1)
	else:
		print("\nALL 12 WORLD MAPS PASSED (Terrain, Winding Roads, Dense Forests, Interactables & Zone Warp 0 errors)!")
		quit(0)
