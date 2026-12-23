extends Node

# QuestManager (Phase 4) — menerima, melacak, dan menyelesaikan 50 quest dari data/quests/*.tres.
# Progres disimpan di GameState.quests: { quest_id: {"status": "active|ready|completed", "progress": [int], "completed_at": String} }
# Aturan desain (CHANGE_LOG CHG-017): quest TIDAK mengunci level/zona/toko/tempa/pet.
# Quest hanya wajib sebagai ujian naik job (q3_tier2 / q5_tier3 / q7_tier4) yang bisa diambil cukup dengan syarat level.

const STATUS_LOCKED: String = "locked"
const STATUS_AVAILABLE: String = "available"
const STATUS_ACTIVE: String = "active"
const STATUS_READY: String = "ready"
const STATUS_COMPLETED: String = "completed"

const PROLOGUE_QUEST_ID: String = "mq_01_arrival_forest"

# Nama tampilan NPC (selaras 06_STORY_LORE_AND_DIALOGUES.md & WorldMapBuilder).
const NPC_NAMES: Dictionary = {
	"npc_forest_guide": "Lina (Pemandu Hutan)",
	"npc_governor": "Governor Aldric",
	"npc_quest_receptionist": "Mira (Resepsionis Guild)",
	"npc_guild_master": "Master Vance (Guild Master)",
	"npc_blacksmith": "Bram (Blacksmith)",
	"npc_town_guard": "Kapten Rowan (Penjaga Kota)",
	"npc_hunter_master": "Sera (Master Pemburu)",
	"npc_arena_captain": "Kapten Leo (Juara Arena)",
	"npc_arcane_elder": "Tetua Lyraen (Tetua Sihir)",
	"npc_tower_wizard": "Archmage Orin (Penyihir Menara)",
	"npc_village_elder": "Tetua Barnaby (Tetua Pelabuhan)",
	"npc_potion_merchant": "Tobi (Pedagang Potion & Pet)",
	"npc_dwarf_smith": "Dori (Pandai Besi Kurcaci)",
	"npc_relic_trader": "Kira (Pedagang Relik)",
}

# Lokasi NPC pemberi quest (untuk petunjuk di Buku Quest).
const NPC_ZONES: Dictionary = {
	"npc_forest_guide": "StarlightForest",
	"npc_hunter_master": "StarlightForest",
	"npc_governor": "SunnyHarbor",
	"npc_quest_receptionist": "SunnyHarbor",
	"npc_guild_master": "SunnyHarbor",
	"npc_blacksmith": "SunnyHarbor",
	"npc_town_guard": "SunnyHarbor",
	"npc_village_elder": "SunnyHarbor",
	"npc_potion_merchant": "SunnyHarbor",
	"npc_relic_trader": "SunnyMeadow",
	"npc_arcane_elder": "StarlightRuins",
	"npc_tower_wizard": "AstralSanctum",
	"npc_arena_captain": "AmberGrove",
	"npc_dwarf_smith": "FrostpeakPass",
}


func _ready() -> void:
	EventBus.monster_killed.connect(_on_monster_killed)
	EventBus.npc_talked.connect(_on_npc_talked)
	EventBus.zone_loaded.connect(_on_zone_loaded)
	EventBus.inventory_changed.connect(_refresh_live_objectives)
	EventBus.equipment_changed.connect(_refresh_live_objectives)
	EventBus.pet_updated.connect(func(_st: Dictionary) -> void: _refresh_live_objectives())
	check_daily_reset()


# ------------------------------------------------------------------------------
# Query API
# ------------------------------------------------------------------------------
func get_state(quest_id: String) -> Dictionary:
	var st: Variant = GameState.quests.get(quest_id, {})
	return st as Dictionary if st is Dictionary else {}


func is_completed(quest_id: String) -> bool:
	return String(get_state(quest_id).get("status", "")) == STATUS_COMPLETED


func is_active(quest_id: String) -> bool:
	var s: String = String(get_state(quest_id).get("status", ""))
	return s == STATUS_ACTIVE or s == STATUS_READY


func can_accept(quest_id: String) -> Dictionary:
	var qd: QuestData = DataRegistry.get_quest(quest_id)
	if qd == null:
		return {"ok": false, "reason": "Quest tidak ditemukan."}
	check_daily_reset()
	var status: String = String(get_state(quest_id).get("status", ""))
	if status == STATUS_ACTIVE or status == STATUS_READY:
		return {"ok": false, "reason": "Quest sedang berjalan."}
	if status == STATUS_COMPLETED:
		if qd.quest_category == "daily":
			return {"ok": false, "reason": "Quest harian sudah selesai hari ini."}
		return {"ok": false, "reason": "Quest sudah selesai."}
	if int(GameState.player.get("level", 1)) < qd.required_level:
		return {"ok": false, "reason": "Minimal Level %d." % qd.required_level}
	if not qd.prerequisite_quest_id.is_empty() and not is_completed(qd.prerequisite_quest_id):
		var pre: QuestData = DataRegistry.get_quest(qd.prerequisite_quest_id)
		return {"ok": false, "reason": "Selesaikan dulu: %s." % (pre.display_name if pre != null else qd.prerequisite_quest_id)}
	return {"ok": true, "reason": ""}


# locked / available / active / ready / completed
func get_display_status(quest_id: String) -> String:
	var status: String = String(get_state(quest_id).get("status", ""))
	if status in [STATUS_ACTIVE, STATUS_READY, STATUS_COMPLETED]:
		return status
	return STATUS_AVAILABLE if bool(can_accept(quest_id)["ok"]) else STATUS_LOCKED


# Array of {"type", "target_id", "required", "current", "label", "done"}
func get_objective_rows(quest_id: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var qd: QuestData = DataRegistry.get_quest(quest_id)
	if qd == null:
		return rows
	var st: Dictionary = get_state(quest_id)
	var prog: Array = st.get("progress", []) as Array
	var completed: bool = String(st.get("status", "")) == STATUS_COMPLETED
	for i: int in range(qd.objectives.size()):
		var obj: Dictionary = qd.objectives[i]
		var req: int = maxi(1, int(obj.get("required", 1)))
		var cur: int = req if completed else (int(prog[i]) if i < prog.size() else 0)
		rows.append({
			"type": String(obj.get("type", "")),
			"target_id": String(obj.get("target_id", "")),
			"required": req,
			"current": mini(cur, req),
			"label": get_objective_label(obj),
			"done": cur >= req,
		})
	return rows


func get_objective_label(obj: Dictionary) -> String:
	var t: String = String(obj.get("type", ""))
	var target: String = String(obj.get("target_id", ""))
	match t:
		"kill":
			var md: MonsterData = DataRegistry.get_monster(target)
			return "Kalahkan %s" % (md.display_name if md != null else target)
		"talk":
			return "Bicara dengan %s" % get_npc_name(target)
		"visit":
			return "Kunjungi %s" % _zone_name(target)
		"deliver":
			var it: ItemData = DataRegistry.get_item(target)
			return "Kumpulkan & serahkan %s" % (it.display_name if it != null else target)
		"enhance":
			return "Tempa senjata hingga +%d" % _parse_trailing_int(target, 1)
		"pet_evolve":
			return "Evolusikan Pet ke Stage %d" % _parse_trailing_int(target, 2)
	return target


func get_npc_name(npc_id: String) -> String:
	return String(NPC_NAMES.get(npc_id, npc_id))


func get_npc_zone_name(npc_id: String) -> String:
	var z: String = String(NPC_ZONES.get(npc_id, ""))
	return _zone_name(z) if not z.is_empty() else "-"


func get_quests_for_npc(npc_id: String) -> Dictionary:
	# {"available": [QuestData], "active": [QuestData], "ready": [QuestData]}
	var out: Dictionary = {"available": [], "active": [], "ready": []}
	if npc_id.is_empty():
		return out
	for qd: QuestData in DataRegistry.get_quests_by_npc(npc_id):
		match get_display_status(qd.id):
			STATUS_AVAILABLE:
				(out["available"] as Array).append(qd)
			STATUS_ACTIVE:
				(out["active"] as Array).append(qd)
			STATUS_READY:
				(out["ready"] as Array).append(qd)
	for key: String in out.keys():
		(out[key] as Array).sort_custom(func(a: QuestData, b: QuestData) -> bool: return a.required_level < b.required_level)
	return out


func get_tracked_quest_id() -> String:
	var tid: String = String(GameState.quest_meta.get("tracked_quest_id", ""))
	if not tid.is_empty() and not is_active(tid):
		return ""
	return tid


func set_tracked_quest_id(quest_id: String) -> void:
	GameState.quest_meta["tracked_quest_id"] = quest_id
	EventBus.quest_tracking_changed.emit(quest_id)


# Pelacak HUD: quest dilacak, atau quest aktif pertama (Main lebih dulu).
func get_hud_quest_id() -> String:
	var tid: String = get_tracked_quest_id()
	if not tid.is_empty():
		return tid
	var best_id: String = ""
	var best_rank: int = 999999
	for qid: Variant in GameState.quests.keys():
		if not is_active(String(qid)):
			continue
		var qd: QuestData = DataRegistry.get_quest(String(qid))
		if qd == null:
			continue
		var rank: int = (0 if qd.quest_category == "main" else (1000 if qd.quest_category == "side" else 2000)) + qd.required_level
		if rank < best_rank:
			best_rank = rank
			best_id = qd.id
	return best_id


# ------------------------------------------------------------------------------
# Actions
# ------------------------------------------------------------------------------
func accept_quest(quest_id: String, from_npc_id: String = "") -> bool:
	if not bool(can_accept(quest_id)["ok"]):
		return false
	var qd: QuestData = DataRegistry.get_quest(quest_id)
	var prog: Array = []
	for _o: Dictionary in qd.objectives:
		prog.append(0)
	GameState.quests[quest_id] = {"status": STATUS_ACTIVE, "progress": prog, "completed_at": ""}
	# Bicara dengan NPC pemberi quest langsung terhitung untuk objective "talk" ke NPC yang sama.
	if not from_npc_id.is_empty():
		_advance_matching(quest_id, "talk", from_npc_id, 1)
	# Objective "visit" ke zona yang sedang ditempati langsung terpenuhi.
	_advance_matching(quest_id, "visit", GameState.current_zone, 1)
	_recompute_live(quest_id)
	_update_ready_state(quest_id, false)
	if get_tracked_quest_id().is_empty():
		GameState.quest_meta["tracked_quest_id"] = quest_id
	AudioManager.play_sfx_id("ui_panel")
	EventBus.ui_toast_requested.emit("Quest diterima: %s" % qd.display_name)
	EventBus.quest_updated.emit(quest_id)
	return true


func turn_in(quest_id: String) -> Dictionary:
	var qd: QuestData = DataRegistry.get_quest(quest_id)
	if qd == null:
		return {"ok": false, "reason": "Quest tidak ditemukan."}
	if not is_active(quest_id):
		return {"ok": false, "reason": "Quest belum diterima."}
	_recompute_live(quest_id)
	_update_ready_state(quest_id, false)
	if String(get_state(quest_id).get("status", "")) != STATUS_READY:
		return {"ok": false, "reason": "Objective quest belum terpenuhi."}

	# Deliver: cek lalu kurangi item dari tas.
	for obj: Dictionary in qd.objectives:
		if String(obj.get("type", "")) == "deliver":
			var iid: String = String(obj.get("target_id", ""))
			if GameState.get_item_qty(iid) < int(obj.get("required", 1)):
				return {"ok": false, "reason": "Item belum cukup untuk diserahkan."}
	for obj: Dictionary in qd.objectives:
		if String(obj.get("type", "")) == "deliver":
			GameState.remove_item(String(obj.get("target_id", "")), int(obj.get("required", 1)))

	var st: Dictionary = get_state(quest_id)
	st["status"] = STATUS_COMPLETED
	st["completed_at"] = Time.get_datetime_string_from_system()
	GameState.quests[quest_id] = st
	if String(GameState.quest_meta.get("tracked_quest_id", "")) == quest_id:
		GameState.quest_meta["tracked_quest_id"] = ""

	var p: Dictionary = GameState.player
	p["gold"] = int(p.get("gold", 0)) + qd.reward_gold
	p["starlight_coins"] = int(p.get("starlight_coins", 0)) + qd.reward_starlight_coins
	p["guild_exp"] = int(p.get("guild_exp", 0)) + qd.guild_exp_reward
	p["gov_reputation"] = int(p.get("gov_reputation", 0)) + qd.gov_rep_reward
	if not qd.reward_guild_rank.is_empty():
		p["guild_rank"] = qd.reward_guild_rank
	if not qd.reward_citizen_title.is_empty():
		p["citizen_title"] = qd.reward_citizen_title
	# Catatan saja: zona tidak pernah dikunci quest (CHG-017).
	if not qd.unlocks_zone_id.is_empty() and not (qd.unlocks_zone_id in GameState.unlocked_zones):
		GameState.unlocked_zones.append(qd.unlocks_zone_id)
	var item_txt: Array[String] = []
	for rw: Dictionary in qd.reward_items:
		var iid: String = String(rw.get("item_id", ""))
		var qty: int = maxi(1, int(rw.get("qty", 1)))
		var it: ItemData = DataRegistry.get_item(iid)
		if it != null:
			GameState.add_item(iid, qty)
			item_txt.append("%s x%d" % [it.display_name, qty])
		else:
			push_warning("QuestManager: reward item '%s' (quest %s) belum ada di data/items." % [iid, quest_id])
	GameState.add_exp(qd.reward_exp)

	AudioManager.play_sfx_id("quest_complete")
	var reward_line: String = "+%d EXP, +%d Gold" % [qd.reward_exp, qd.reward_gold]
	if qd.reward_starlight_coins > 0:
		reward_line += ", +%d SC" % qd.reward_starlight_coins
	if not item_txt.is_empty():
		reward_line += ", " + ", ".join(item_txt)
	EventBus.ui_toast_requested.emit("Quest selesai: %s (%s)" % [qd.display_name, reward_line])
	EventBus.player_stats_changed.emit()
	EventBus.quest_updated.emit(quest_id)
	return {"ok": true, "reason": reward_line}


func abandon_quest(quest_id: String) -> bool:
	if not is_active(quest_id):
		return false
	GameState.quests.erase(quest_id)
	if String(GameState.quest_meta.get("tracked_quest_id", "")) == quest_id:
		GameState.quest_meta["tracked_quest_id"] = ""
	EventBus.quest_updated.emit(quest_id)
	return true


# Quest harian di-reset tiap hari kalender (tanggal reset terakhir disimpan di quest_meta).
func check_daily_reset() -> void:
	var today: String = Time.get_date_string_from_system()
	if String(GameState.quest_meta.get("last_daily_reset", "")) == today:
		return
	GameState.quest_meta["last_daily_reset"] = today
	var changed: Array[String] = []
	for qid: Variant in GameState.quests.keys():
		var qd: QuestData = DataRegistry.get_quest(String(qid))
		if qd != null and qd.quest_category == "daily" and is_completed(qd.id):
			changed.append(qd.id)
	for qid: String in changed:
		GameState.quests.erase(qid)
		EventBus.quest_updated.emit(qid)


# Dipanggil setelah load save / game baru.
func on_game_loaded() -> void:
	for qid: Variant in GameState.quests.keys().duplicate():
		if DataRegistry.get_quest(String(qid)) == null:
			GameState.quests.erase(qid)
	check_daily_reset()
	_refresh_live_objectives()


# ------------------------------------------------------------------------------
# Event handlers
# ------------------------------------------------------------------------------
func _on_monster_killed(mob_id: String, _exp_reward: int, _gold_reward: int) -> void:
	for qid: String in _active_ids():
		if _advance_matching(qid, "kill", mob_id, 1):
			_update_ready_state(qid, true)
			EventBus.quest_updated.emit(qid)


func _on_npc_talked(npc_id: String) -> void:
	for qid: String in _active_ids():
		if _advance_matching(qid, "talk", npc_id, 1):
			_update_ready_state(qid, true)
			EventBus.quest_updated.emit(qid)


func _on_zone_loaded(zone_id: String) -> void:
	for qid: String in _active_ids():
		if _advance_matching(qid, "visit", zone_id, 1):
			_update_ready_state(qid, true)
			EventBus.quest_updated.emit(qid)


func _refresh_live_objectives() -> void:
	for qid: String in _active_ids():
		var before: String = JSON.stringify(get_state(qid))
		_recompute_live(qid)
		_update_ready_state(qid, true)
		if JSON.stringify(get_state(qid)) != before:
			EventBus.quest_updated.emit(qid)


# ------------------------------------------------------------------------------
# Internals
# ------------------------------------------------------------------------------
func _active_ids() -> Array[String]:
	var ids: Array[String] = []
	for qid: Variant in GameState.quests.keys():
		if is_active(String(qid)):
			ids.append(String(qid))
	return ids


func _advance_matching(quest_id: String, obj_type: String, target_id: String, amount: int) -> bool:
	var qd: QuestData = DataRegistry.get_quest(quest_id)
	var st: Dictionary = get_state(quest_id)
	if qd == null or st.is_empty():
		return false
	var prog: Array = st.get("progress", []) as Array
	while prog.size() < qd.objectives.size():
		prog.append(0)
	var changed: bool = false
	for i: int in range(qd.objectives.size()):
		var obj: Dictionary = qd.objectives[i]
		if String(obj.get("type", "")) != obj_type or String(obj.get("target_id", "")) != target_id:
			continue
		var req: int = maxi(1, int(obj.get("required", 1)))
		if int(prog[i]) < req:
			prog[i] = mini(req, int(prog[i]) + amount)
			changed = true
	st["progress"] = prog
	GameState.quests[quest_id] = st
	return changed


# Objective yang dihitung dari kondisi saat ini: deliver (isi tas), enhance (level tempa senjata), pet_evolve (stage pet).
func _recompute_live(quest_id: String) -> void:
	var qd: QuestData = DataRegistry.get_quest(quest_id)
	var st: Dictionary = get_state(quest_id)
	if qd == null or st.is_empty():
		return
	var prog: Array = st.get("progress", []) as Array
	while prog.size() < qd.objectives.size():
		prog.append(0)
	for i: int in range(qd.objectives.size()):
		var obj: Dictionary = qd.objectives[i]
		var req: int = maxi(1, int(obj.get("required", 1)))
		var target: String = String(obj.get("target_id", ""))
		match String(obj.get("type", "")):
			"deliver":
				prog[i] = mini(req, GameState.get_item_qty(target))
			"enhance":
				prog[i] = req if _weapon_enhance_level() >= _parse_trailing_int(target, 1) else 0
			"pet_evolve":
				prog[i] = req if _max_pet_stage() >= _parse_trailing_int(target, 2) else 0
	st["progress"] = prog
	GameState.quests[quest_id] = st


func _update_ready_state(quest_id: String, announce: bool) -> void:
	var qd: QuestData = DataRegistry.get_quest(quest_id)
	var st: Dictionary = get_state(quest_id)
	if qd == null or st.is_empty() or String(st.get("status", "")) == STATUS_COMPLETED:
		return
	var prog: Array = st.get("progress", []) as Array
	var all_done: bool = true
	for i: int in range(qd.objectives.size()):
		var req: int = maxi(1, int(qd.objectives[i].get("required", 1)))
		if i >= prog.size() or int(prog[i]) < req:
			all_done = false
			break
	var old: String = String(st.get("status", ""))
	var new_status: String = STATUS_READY if all_done else STATUS_ACTIVE
	if old == new_status:
		return
	st["status"] = new_status
	GameState.quests[quest_id] = st
	if announce and new_status == STATUS_READY:
		AudioManager.play_sfx_id("ui_panel")
		EventBus.ui_toast_requested.emit("Quest siap diserahkan: %s → %s" % [qd.display_name, get_npc_name(qd.issuer_npc_id)])


func _weapon_enhance_level() -> int:
	var eq_map: Dictionary = GameState.player.get("equipment", {}) as Dictionary
	var w: Dictionary = eq_map.get("weapon", {}) as Dictionary
	if String(w.get("eq_id", "")).is_empty():
		return 0
	return int(w.get("enhance", 0))


func _max_pet_stage() -> int:
	var best: int = 0
	for p: Variant in GameState.pets.get("owned", []):
		if p is Dictionary:
			best = maxi(best, int((p as Dictionary).get("stage", 1)))
	return best


static func _parse_trailing_int(text: String, fallback: int) -> int:
	var digits: String = ""
	for i: int in range(text.length() - 1, -1, -1):
		var c: String = text[i]
		if c >= "0" and c <= "9":
			digits = c + digits
		else:
			break
	return int(digits) if not digits.is_empty() else fallback


func _zone_name(zone_id: String) -> String:
	if zone_id.is_empty():
		return "-"
	var meta: Dictionary = WorldMapBuilder.get_zone_meta(zone_id)
	return String(meta.get("name", zone_id))
