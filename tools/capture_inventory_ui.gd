extends SceneTree
## Captures the "Karakter & Tas" window in 5 states (Vulkan, 1280x720) for review/showcase.
## Run (non-headless):  godot --path . --rendering-driver vulkan --resolution 1280x720 --script res://tools/capture_inventory_ui.gd

const OUT_DIR: String = "res://docs/showcase/inventory"

var _modal: Control = null


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var gs: Node = root.get_node_or_null("GameState")
	gs.call("new_game", "Kael", "fighter", {"gender": "male", "preset_id": "vroid_chibi"})
	var qm: Variant = gs.get("quest_meta")
	if qm is Dictionary:
		(qm as Dictionary)["prologue_seen"] = true
	var pl: Dictionary = gs.get("player") as Dictionary
	pl["level"] = 62
	pl["job_id"] = "crusader"
	pl["gold"] = 48250
	pl["starlight_coins"] = 320
	for slot_k: Variant in (pl["equipment"] as Dictionary).keys():
		pl["equipment"][slot_k] = {"eq_id": "", "enhance": 0}
	pl["equipment_bag"] = []
	(gs.get("inventory") as Array).clear()
	for it: Array in [["potion_s", 12], ["potion_m", 6], ["potion_l", 2], ["starlight_stone", 18], ["protection_scroll", 3], ["gem_ruby", 4], ["gem_sapphire", 2], ["monster_essence", 27], ["food_apple", 9], ["egg_bird", 1], ["dungeon_key", 1]]:
		gs.call("add_item", String(it[0]), int(it[1]))
	var gear_t12: Array[String] = ["eq_t12_fighter_weapon", "eq_t12_fighter_offhand", "eq_t12_fighter_head", "eq_t12_fighter_body", "eq_t12_fighter_pants", "eq_t12_fighter_hands", "eq_t12_all_acc1", "eq_t12_all_acc2"]
	for gid: String in gear_t12:
		gs.call("add_equipment_to_bag", gid, 0)
	for gid: String in ["eq_t13_fighter_weapon", "eq_t11_fighter_body", "eq_t13_all_acc1", "eq_t14_mage_weapon", "eq_t09_rogue_head"]:
		gs.call("add_equipment_to_bag", gid, 2 if gid.begins_with("eq_t11") else 0)

	var main: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(20)
	_modal = _find_modal(main)
	if _modal == null:
		push_error("EquipmentModalController not found under Main")
		quit(1)
		return

	# (a) Empty paperdoll, bag filled
	_modal.call("open_modal", 0)
	await _frames(40)
	await _shot("a_paperdoll_empty")

	# (b) All 8 gear equipped (equip from bag like the player does)
	for gid: String in gear_t12:
		var bag: Array = (gs.get("player") as Dictionary)["equipment_bag"] as Array
		for i: int in range(bag.size()):
			if String((bag[i] as Dictionary).get("eq_id", "")) == gid:
				gs.call("equip_from_bag", i)
				break
	(pl["equipment"]["weapon"] as Dictionary)["enhance"] = 6
	(pl["equipment"]["body"] as Dictionary)["enhance"] = 3
	gs.get("player")
	var eb: Node = root.get_node_or_null("EventBus")
	eb.emit_signal("equipment_changed")
	await _frames(45)
	await _shot("b_paperdoll_full")

	# (c) Bag with comparison tooltip (hover a better weapon in the bag)
	await _frames(4)
	var hover_idx: int = int(_modal.call("debug_bag_cell_index", "eq_t13_fighter_weapon"))
	_modal.call("debug_hover_bag_cell", hover_idx)
	await _frames(12)
	await _shot("c_bag_compare_tooltip")
	_modal.call("_hide_tooltip")

	# (d) Gear shop
	_modal.call("open_modal", 1)
	await _frames(30)
	await _shot("d_gear_shop")

	# (e) Tempa at +6
	_modal.call("open_modal", 2)
	await _frames(50)
	await _shot("e_forge_plus6")

	print("INVENTORY UI CAPTURE DONE -> ", ProjectSettings.globalize_path(OUT_DIR))
	var am: Node = root.get_node_or_null("AudioManager")
	if am != null and am.has_method("stop_all"):
		am.call("stop_all")
	quit(0)


func _frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, name]))
	print("saved ", name)


func _find_modal(n: Node) -> Control:
	if n is Control and n.has_method("debug_hover_bag_cell"):
		return n as Control
	for c: Node in n.get_children():
		var r: Control = _find_modal(c)
		if r != null:
			return r
	return null
