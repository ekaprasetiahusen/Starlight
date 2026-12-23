extends "res://scripts/ui/StarlightModalBase.gd"
class_name NpcDialogModal

# Panel dialog NPC: Terima quest (accept_dialogue), progres (progress_dialogue), Serahkan (complete_dialogue),
# atau dialogue_line biasa bila NPC tidak punya quest untuk pemain saat ini.

var npc_id: String = ""
var npc_name: String = "NPC"
var npc_role: String = ""
var idle_line: String = ""
var is_shop: bool = false


func _init() -> void:
	modal_title = "Dialog"
	modal_icon = "quest"
	modal_size = Vector2(760, 420)


func setup(p_npc_id: String, p_name: String, p_role: String, p_line: String, p_is_shop: bool) -> void:
	npc_id = p_npc_id
	npc_name = p_name
	npc_role = p_role
	idle_line = p_line
	is_shop = p_is_shop
	modal_title = p_name
	modal_hotkey = "<%s>" % p_role if not p_role.is_empty() else ""


func _refresh() -> void:
	clear_children(content)
	var groups: Dictionary = QuestManager.get_quests_for_npc(npc_id)
	var ready_q: Array = groups["ready"] as Array
	var active_q: Array = groups["active"] as Array
	var avail_q: Array = groups["available"] as Array

	if ready_q.is_empty() and active_q.is_empty() and avail_q.is_empty():
		content.add_child(_line_card(npc_name, idle_line, false))
	else:
		for qv: Variant in ready_q:
			_add_ready_card(qv as QuestData)
		for qv: Variant in active_q:
			_add_active_card(qv as QuestData)
		for qv: Variant in avail_q:
			_add_available_card(qv as QuestData)

	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	content.add_child(actions)
	if npc_id == "npc_guild_master":
		var jb: Button = make_button("Naik Job (Job Master)", "hero", "character", 200)
		jb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			EventBus.ui_modal_requested.emit("job_master")
		)
		actions.add_child(jb)
	if npc_id == "npc_potion_merchant":
		var pb: Button = make_button("Lihat Pet & Telur", "royal", "pet", 180)
		pb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			EventBus.ui_modal_requested.emit("pet")
		)
		actions.add_child(pb)
	if is_shop:
		var sb: Button = make_button("Buka Toko Gear", "royal", "store", 170)
		sb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			var n: String = npc_name
			queue_free()
			EventBus.equipment_shop_requested.emit(n)
		)
		actions.add_child(sb)
	var log_b: Button = make_button("Buku Quest [J]", "subtle", "quest", 150)
	log_b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		EventBus.ui_modal_requested.emit("quest_log")
	)
	actions.add_child(log_b)


func _line_card(speaker: String, text: String, gold: bool) -> PanelContainer:
	var card: PanelContainer = make_card(gold)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	v.add_child(make_label(speaker, 13, StarlightThemeHelper.GOLD_BRIGHT))
	v.add_child(make_label("\"%s\"" % text, 14, StarlightThemeHelper.TEXT_LIGHT))
	return card


func _dialogue_box(lines: Array[Dictionary], fallback_text: String) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	if lines.is_empty():
		v.add_child(make_label("%s: \"%s\"" % [npc_name, fallback_text], 13, StarlightThemeHelper.TEXT_LIGHT))
		return v
	for ln: Dictionary in lines:
		var row: VBoxContainer = VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		row.add_child(make_label(String(ln.get("speaker", npc_name)), 12, StarlightThemeHelper.GOLD_BRIGHT))
		row.add_child(make_label("\"%s\"" % String(ln.get("text", "")), 13, StarlightThemeHelper.TEXT_LIGHT))
		v.add_child(row)
	return v


func _quest_header(qd: QuestData, tag: String, tag_color: Color) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_child(make_label(qd.display_name, 15, StarlightThemeHelper.GOLD_BRIGHT))
	var t: Label = make_label(tag, 12, tag_color, false)
	hb.add_child(t)
	return hb


func _objective_lines(qd: QuestData) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	for row: Dictionary in QuestManager.get_objective_rows(qd.id):
		var mark: String = "✔" if bool(row["done"]) else "•"
		v.add_child(make_label("%s %s  %d/%d" % [mark, String(row["label"]), int(row["current"]), int(row["required"])], 12,
			StarlightThemeHelper.CTA_GREEN_HOVER if bool(row["done"]) else StarlightThemeHelper.TEXT_SUB))
	return v


func _reward_text(qd: QuestData) -> String:
	var parts: Array[String] = ["%d EXP" % qd.reward_exp, "%d Gold" % qd.reward_gold]
	if qd.reward_starlight_coins > 0:
		parts.append("%d SC" % qd.reward_starlight_coins)
	for rw: Dictionary in qd.reward_items:
		var it: ItemData = DataRegistry.get_item(String(rw.get("item_id", "")))
		parts.append("%s x%d" % [it.display_name if it != null else String(rw.get("item_id", "")), int(rw.get("qty", 1))])
	return "Hadiah: " + ", ".join(parts)


func _add_ready_card(qd: QuestData) -> void:
	var card: PanelContainer = make_card(true)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(_quest_header(qd, "Siap Diserahkan", StarlightThemeHelper.CTA_GREEN_HOVER))
	v.add_child(_dialogue_box(qd.complete_dialogue, "Kerja bagus! Ini hadiahmu."))
	v.add_child(make_label(_reward_text(qd), 12, StarlightThemeHelper.CRYSTAL_CYAN))
	var b: Button = make_button("Serahkan", "hero", "check", 140)
	b.pressed.connect(func() -> void:
		var res: Dictionary = QuestManager.turn_in(qd.id)
		if not bool(res["ok"]):
			toast(String(res["reason"]))
		queue_refresh()
	)
	v.add_child(b)
	content.add_child(card)


func _add_active_card(qd: QuestData) -> void:
	var card: PanelContainer = make_card(false)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(_quest_header(qd, "Aktif", StarlightThemeHelper.CRYSTAL_CYAN))
	v.add_child(_dialogue_box(qd.progress_dialogue, qd.description))
	v.add_child(_objective_lines(qd))
	content.add_child(card)


func _add_available_card(qd: QuestData) -> void:
	var card: PanelContainer = make_card(qd.quest_category == "main")
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var cat_txt: String = {"main": "Main Quest", "side": "Side Quest", "daily": "Quest Harian"}.get(qd.quest_category, "Quest")
	v.add_child(_quest_header(qd, "%s • Lv.%d" % [cat_txt, qd.required_level], StarlightThemeHelper.TEXT_SUB))
	v.add_child(_dialogue_box(qd.accept_dialogue, qd.description))
	if not qd.accept_dialogue.is_empty():
		v.add_child(make_label(qd.description, 12, StarlightThemeHelper.TEXT_SUB))
	v.add_child(make_label(_reward_text(qd), 12, StarlightThemeHelper.CRYSTAL_CYAN))
	var b: Button = make_button("Terima", "hero", "quest", 140)
	b.pressed.connect(func() -> void:
		if not QuestManager.accept_quest(qd.id, npc_id):
			toast(String(QuestManager.can_accept(qd.id)["reason"]))
		queue_refresh()
	)
	v.add_child(b)
	content.add_child(card)
