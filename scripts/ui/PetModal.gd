extends "res://scripts/ui/StarlightModalBase.gd"
class_name PetModal

# Pet [P]: hanya pet yang benar-benar dimiliki (GameState.pets.owned). Pet lain tampil sebagai siluet terkunci
# beserta cara mendapatkannya. Tetaskan telur dari tas (Lv.1 stage 1), Jadikan Aktif, Beri Makan, Evolusi (Lv.25 / Lv.60).
# Pet instan untuk tes hanya muncul bila FeatureFlags.enable_debug_overlay aktif.

const EVOLUTION_FX_SCENE: String = "res://scenes/vfx/EvolutionFx.tscn"
const DEBUG_PET_LEVEL: int = 25


func _init() -> void:
	modal_title = "Pet & Mount"
	modal_icon = "pet"
	modal_hotkey = "[P]"
	modal_size = Vector2(920, 590)


func _refresh() -> void:
	clear_children(content)
	var owned: Array = GameState.pets.get("owned", []) as Array
	var active_idx: int = int(GameState.pets.get("active_index", -1))

	content.add_child(make_label("Pet menerima 50% EXP dari monster yang kamu kalahkan. Mount [M] terbuka saat pet aktif mencapai Stage 2 (Lv.25).", 12, StarlightThemeHelper.TEXT_SUB))

	# --- Telur di tas ---
	var eggs: Array[ItemData] = []
	var foods: Array[ItemData] = []
	for entry: Dictionary in GameState.inventory:
		var it: ItemData = DataRegistry.get_item(String(entry.get("item_id", "")))
		if it == null or int(entry.get("qty", 0)) <= 0:
			continue
		if it.category == "pet_egg":
			eggs.append(it)
		elif it.category == "pet_food":
			foods.append(it)
	if not eggs.is_empty():
		var egg_card: PanelContainer = make_card(true)
		content.add_child(egg_card)
		var ev: VBoxContainer = VBoxContainer.new()
		ev.add_theme_constant_override("separation", 6)
		egg_card.add_child(ev)
		ev.add_child(make_label("Telur Pet di Tas", 14, StarlightThemeHelper.GOLD_BRIGHT))
		for egg: ItemData in eggs:
			var eh: HBoxContainer = HBoxContainer.new()
			eh.add_theme_constant_override("separation", 8)
			ev.add_child(eh)
			eh.add_child(make_label("%s x%d — %s" % [egg.display_name, GameState.get_item_qty(egg.id), egg.description], 12, StarlightThemeHelper.TEXT_LIGHT))
			var hb: Button = make_button("Tetaskan", "hero", "pet", 120)
			var egg_id: String = egg.id
			hb.pressed.connect(func() -> void: _hatch(egg_id))
			eh.add_child(hb)

	# --- Pet dimiliki ---
	content.add_child(make_label("Pet Milikku (%d)" % owned.size(), 14, StarlightThemeHelper.GOLD_BRIGHT))
	if owned.is_empty():
		content.add_child(make_label("Belum punya pet. Selesaikan Ch.1 bersama Lina untuk mendapatkan Starlight Bird Egg, lalu tetaskan di sini.", 12, StarlightThemeHelper.TEXT_SUB))
	var owned_ids: Dictionary = {}
	for i: int in range(owned.size()):
		if owned[i] is Dictionary:
			var st: Dictionary = owned[i] as Dictionary
			owned_ids[String(st.get("pet_id", ""))] = true
			content.add_child(_owned_card(i, st, i == active_idx, foods))

	# --- Pet belum dimiliki: siluet terkunci ---
	var locked: Array[PetData] = []
	for pv: Variant in DataRegistry.pets.values():
		var pd: PetData = pv as PetData
		if pd != null and not owned_ids.has(pd.id):
			locked.append(pd)
	locked.sort_custom(func(a: PetData, b: PetData) -> bool: return a.id < b.id)
	if not locked.is_empty():
		content.add_child(make_label("Belum Dimiliki", 14, StarlightThemeHelper.TEXT_SUB))
		for pd: PetData in locked:
			content.add_child(_locked_card(pd))

	if DataRegistry.is_feature_enabled("enable_debug_overlay"):
		var dbg: HBoxContainer = HBoxContainer.new()
		dbg.add_theme_constant_override("separation", 6)
		content.add_child(dbg)
		dbg.add_child(make_label("[DEBUG] Pet instan Lv.%d:" % DEBUG_PET_LEVEL, 11, Color("#F4BCC8"), false))
		for pv: Variant in DataRegistry.pets.values():
			var dpd: PetData = pv as PetData
			var db: Button = make_button(dpd.display_name, "exit", "", 0)
			var dpid: String = dpd.id
			db.pressed.connect(func() -> void: _debug_grant(dpid))
			dbg.add_child(db)


func _stage_name(pd: PetData, stage: int) -> String:
	if pd != null and stage - 1 >= 0 and stage - 1 < pd.stage_names.size():
		return pd.stage_names[stage - 1]
	return "Stage %d" % stage


func _owned_card(idx: int, st: Dictionary, is_active: bool, foods: Array[ItemData]) -> PanelContainer:
	var pd: PetData = DataRegistry.get_pet(String(st.get("pet_id", "")))
	var lv: int = int(st.get("level", 1))
	var stage: int = int(st.get("stage", 1))
	var card: PanelContainer = make_card(is_active)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)

	var title: String = "%s — %s (Stage %d)  •  Lv.%d%s" % [String(st.get("nickname", "Pet")), _stage_name(pd, stage), stage, lv, "  ★ AKTIF" if is_active else ""]
	v.add_child(make_label(title, 15, StarlightThemeHelper.GOLD_BRIGHT))
	var bars: HBoxContainer = HBoxContainer.new()
	bars.add_theme_constant_override("separation", 8)
	v.add_child(bars)
	var req: int = StatCalculator.exp_required(lv)
	bars.add_child(make_bar(float(st.get("exp", 0)), float(req), StarlightThemeHelper.EXP_GOLD, "EXP %d / %d" % [int(st.get("exp", 0)), req], 15.0))
	bars.add_child(make_bar(float(st.get("hunger", 0)), 100.0, StarlightThemeHelper.CTA_GREEN, "Kenyang %d/100" % int(st.get("hunger", 0)), 15.0))
	bars.add_child(make_bar(float(st.get("affinity", 0)), 100.0, Color("#F472B6"), "Afinitas %d/100" % int(st.get("affinity", 0)), 15.0))
	if pd != null:
		v.add_child(make_label("Pasif: %s (+%.1f%%)  •  Skill: %s" % [pd.passive_description, pd.get_passive_pct(lv, float(st.get("affinity", 0))) * 100.0, pd.active_skill_name], 11, StarlightThemeHelper.CRYSTAL_CYAN))
		var next_stage_lv: int = pd.evolve_level_stage2 if stage < 2 else (pd.evolve_level_stage3 if stage < 3 else 0)
		var mount_txt: String = "Mount: bisa ditunggangi [M] (+%d%% kecepatan)" % int(pd.get_mount_speed_bonus(stage) * 100.0) if stage >= pd.mount_unlock_stage else "Mount: terbuka di Stage %d" % pd.mount_unlock_stage
		var evo_txt: String = ("Evolusi berikutnya: Lv.%d" % next_stage_lv) if next_stage_lv > 0 else "Evolusi maksimal"
		v.add_child(make_label("%s  •  %s" % [evo_txt, mount_txt], 11, StarlightThemeHelper.TEXT_SUB))

	var btns: HBoxContainer = HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	v.add_child(btns)
	if not is_active:
		var ab: Button = make_button("Jadikan Aktif", "royal", "pet", 140)
		ab.pressed.connect(func() -> void: _set_active(idx))
		btns.add_child(ab)
		v.add_child(make_label("Jadikan aktif untuk memberi makan & evolusi.", 11, StarlightThemeHelper.TEXT_SUB))
		return card

	if foods.is_empty():
		btns.add_child(make_label("Tidak ada makanan pet di tas (Apple, Carrot, Berries, Pumpkin).", 11, StarlightThemeHelper.TEXT_SUB, false))
	for food: ItemData in foods:
		var fb: Button = make_button("Beri %s (x%d)" % [food.display_name, GameState.get_item_qty(food.id)], "subtle", "", 0)
		var fid: String = food.id
		fb.disabled = int(st.get("hunger", 0)) >= 100 and int(st.get("affinity", 0)) >= 100
		fb.pressed.connect(func() -> void: _feed(fid))
		btns.add_child(fb)
	var can_evolve: bool = pd != null and pd.get_stage_for_level(lv) > stage
	var evb: Button = make_button("Evolusi", "hero", "check", 110)
	evb.disabled = not can_evolve
	if pd != null and not can_evolve:
		evb.tooltip_text = "Evolusi butuh Lv.%d (Stage 2) / Lv.%d (Stage 3)." % [pd.evolve_level_stage2, pd.evolve_level_stage3]
	evb.pressed.connect(_evolve)
	btns.add_child(evb)
	return card


func _locked_card(pd: PetData) -> PanelContainer:
	var card: PanelContainer = make_card(false)
	card.modulate = Color(0.72, 0.76, 0.86, 0.9)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	card.add_child(v)
	v.add_child(make_label("🔒 ??? — %s" % pd.display_name, 14, Color("#94A3B8")))
	v.add_child(make_label("Cara mendapatkan: " + "; ".join(_get_sources(pd)), 11, StarlightThemeHelper.TEXT_SUB))
	return card


# Sumber telur dibaca dari data (.tres): hadiah quest, drop monster, & paket Store.
func _get_sources(pd: PetData) -> Array[String]:
	var src: Array[String] = []
	var egg_id: String = pd.egg_item_id
	var egg: ItemData = DataRegistry.get_item(egg_id)
	var egg_name: String = egg.display_name if egg != null else egg_id
	for qv: Variant in DataRegistry.quests.values():
		var qd: QuestData = qv as QuestData
		for rw: Dictionary in qd.reward_items:
			if String(rw.get("item_id", "")) == egg_id:
				src.append("hadiah quest %s (Lv.%d)" % [qd.display_name, qd.required_level])
	var drops: Array[String] = []
	for mv: Variant in DataRegistry.monsters.values():
		var md: MonsterData = mv as MonsterData
		for d: Dictionary in md.drops:
			if String(d.get("item_id", "")) == egg_id:
				drops.append("%s %d%%" % [md.display_name, int(round(float(d.get("chance", 0.0)) * 100.0))])
	if not drops.is_empty():
		src.append("drop " + ", ".join(drops))
	for sv: Variant in DataRegistry.store_items.values():
		var si: StoreItemData = sv as StoreItemData
		if si == null:
			continue
		for g: Dictionary in si.grant_items:
			if String(g.get("item_id", "")) == egg_id:
				src.append("Store: %s" % si.display_name)
	if src.is_empty():
		src.append("belum tersedia")
	src.insert(0, "Tetaskan %s" % egg_name)
	return src


func _hatch(egg_id: String) -> void:
	AudioManager.play_ui_click()
	if GameState.hatch_pet_egg(egg_id):
		AudioManager.play_sfx_id("evolve")
		spawn_fx_at_player(EVOLUTION_FX_SCENE)
		var st: Dictionary = (GameState.pets.get("owned", []) as Array).back() as Dictionary
		toast("Telur menetas! %s (Lv.1 Stage 1) bergabung denganmu!" % String(st.get("nickname", "Pet")))
	else:
		toast("Telur tidak bisa ditetaskan.")
	queue_refresh()


func _set_active(idx: int) -> void:
	AudioManager.play_ui_click()
	if GameState.is_mounted:
		GameState.toggle_mount()
	GameState.pets["active_index"] = idx
	EventBus.pet_updated.emit(GameState.get_active_pet_state())
	EventBus.player_stats_changed.emit()
	toast("Pet aktif: %s" % String(GameState.get_active_pet_state().get("nickname", "Pet")))


func _feed(food_id: String) -> void:
	AudioManager.play_ui_click()
	if GameState.feed_active_pet(food_id):
		toast("Pet senang! Kenyang & afinitas naik.")
	else:
		toast("Gagal memberi makan.")


func _evolve() -> void:
	if GameState.evolve_active_pet():
		AudioManager.play_sfx_id("evolve")
		spawn_fx_at_player(EVOLUTION_FX_SCENE)
		var pd: PetData = GameState.get_active_pet_data()
		var st: Dictionary = GameState.get_active_pet_state()
		toast("Evolusi berhasil! %s kini %s (Stage %d)!" % [String(st.get("nickname", "Pet")), _stage_name(pd, int(st.get("stage", 1))), int(st.get("stage", 1))])
	else:
		toast("Pet belum memenuhi level evolusi.")
	queue_refresh()


func _debug_grant(pet_id: String) -> void:
	var pd: PetData = DataRegistry.get_pet(pet_id)
	if pd == null:
		return
	var owned: Array = GameState.pets.get("owned", []) as Array
	owned.append({"pet_id": pd.id, "nickname": pd.display_name, "level": DEBUG_PET_LEVEL, "exp": 0, "stage": pd.get_stage_for_level(DEBUG_PET_LEVEL), "affinity": 80, "hunger": 100})
	GameState.pets["owned"] = owned
	if int(GameState.pets.get("active_index", -1)) < 0:
		GameState.pets["active_index"] = owned.size() - 1
	EventBus.pet_updated.emit(GameState.get_active_pet_state())
	toast("[DEBUG] %s Lv.%d ditambahkan." % [pd.display_name, DEBUG_PET_LEVEL])
