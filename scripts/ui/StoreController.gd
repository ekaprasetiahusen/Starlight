extends Control
class_name StoreController

signal closed()

var _currency_label: Label
var _status_label: Label
var _cards_grid: GridContainer
var _active_tab: String = "cosmetics"
var _tab_buttons: Dictionary = {}

const TAB_DEFS: Array[Dictionary] = [
	{"id": "cosmetics", "label": "Kosmetik & Topi", "icon": "cosmetics"},
	{"id": "pet_skins", "label": "Skin Pet",        "icon": "pet"},
	{"id": "bundles",   "label": "Item Bundle",     "icon": "bundle"},
]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_store()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.13, 0.68)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(840, 540)
	panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(16))
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Ribbon Header (Starlight Royal Crest)
	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", StarlightThemeHelper.make_header_style(14, 9))
	vbox.add_child(header)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	header.add_child(hbox)

	var store_ic: TextureRect = TextureRect.new()
	store_ic.texture = StarlightThemeHelper.load_menu_icon("store")
	store_ic.custom_minimum_size = Vector2(30, 30)
	store_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	store_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(store_ic)

	var title: Label = Label.new()
	title.text = "Starlight Store — Kosmetik & Bundle"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title)

	_currency_label = Label.new()
	_currency_label.add_theme_font_size_override("font_size", 15)
	_currency_label.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	hbox.add_child(_currency_label)

	# Icon Category Tabs
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	vbox.add_child(tab_row)

	for td: Dictionary in TAB_DEFS:
		var b: Button = Button.new()
		b.text = String(td["label"])
		b.custom_minimum_size = Vector2(180, 40)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(_on_tab_selected.bind(String(td["id"])))
		tab_row.add_child(b)
		_tab_buttons[String(td["id"])] = b

	# Scrollable grid
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 3
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 12)
	_cards_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_cards_grid)

	# Footer
	var footer: HBoxContainer = HBoxContainer.new()
	vbox.add_child(footer)

	_status_label = Label.new()
	_status_label.text = "Dapatkan Starlight Coins dari Government Quest & World Boss!"
	_status_label.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_status_label)

	var close_btn: Button = Button.new()
	close_btn.text = "Tutup"
	close_btn.custom_minimum_size = Vector2(120, 38)
	close_btn.add_theme_font_size_override("font_size", 13)
	StarlightThemeHelper.style_game_button(close_btn, "subtle", "exit", 18, 10)
	close_btn.pressed.connect(_on_close_pressed)
	footer.add_child(close_btn)


func _on_tab_selected(tab_id: String) -> void:
	AudioManager.play_ui_click()
	_active_tab = tab_id
	_refresh_store()


func _refresh_store() -> void:
	var gold: int = int(GameState.player.get("gold", 0))
	var sc: int = int(GameState.player.get("starlight_coins", 0))
	_currency_label.text = "Gold: %d G  |  Starlight Coins: %d SC" % [gold, sc]

	for td: Dictionary in TAB_DEFS:
		var tid: String = String(td["id"])
		var b: Button = _tab_buttons[tid] as Button
		StarlightThemeHelper.style_game_button(b, "selected" if tid == _active_tab else "royal", String(td["icon"]), 22, 11)

	for ch: Node in _cards_grid.get_children():
		ch.queue_free()

	var unlocked: Array = GameState.store.get("unlocked_cosmetics", [])
	var cur_head: String = String(GameState.player.get("appearance", {}).get("head_accessory", ""))
	var tab_icon_id: String = "cosmetics" if _active_tab == "cosmetics" else ("pet" if _active_tab == "pet_skins" else "bundle")

	for item_res: StoreItemData in DataRegistry.store_items.values():
		if item_res.tab != _active_tab:
			continue
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(246, 185)
		card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(true, 12))
		_cards_grid.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 7)
		card.add_child(cv)

		var top_row: HBoxContainer = HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 10)
		cv.add_child(top_row)

		var ic: TextureRect = TextureRect.new()
		ic.texture = StarlightThemeHelper.load_menu_icon(tab_icon_id)
		# Same item icons as the bag: show the first granted item/gear when the offer has one
		for gi: Dictionary in item_res.grant_items:
			var gid: String = String(gi.get("item_id", gi.get("eq_id", "")))
			var geq: EquipmentData = DataRegistry.get_equipment(gid)
			var git: ItemData = DataRegistry.get_item(gid)
			if geq != null:
				ic.texture = geq.get_icon_texture()
				break
			elif git != null:
				ic.texture = git.get_icon_texture()
				break
		ic.custom_minimum_size = Vector2(48, 48)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_row.add_child(ic)

		var name_l: Label = Label.new()
		name_l.text = item_res.display_name
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_l.add_theme_font_size_override("font_size", 15)
		name_l.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
		top_row.add_child(name_l)

		var desc_l: Label = Label.new()
		desc_l.text = item_res.description
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_size_override("font_size", 12)
		desc_l.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
		desc_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(desc_l)

		var price_parts: Array[String] = []
		if item_res.price_gold > 0:
			price_parts.append("%d G" % item_res.price_gold)
		if item_res.price_starlight_coins > 0:
			price_parts.append("%d SC" % item_res.price_starlight_coins)
		var price_l: Label = Label.new()
		price_l.text = "Harga: " + " / ".join(price_parts)
		price_l.add_theme_font_size_override("font_size", 13)
		price_l.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
		cv.add_child(price_l)

		var action_btn: Button = Button.new()
		action_btn.custom_minimum_size = Vector2(0, 36)
		action_btn.add_theme_font_size_override("font_size", 13)
		var owned: bool = item_res.is_one_time and (item_res.id in unlocked)
		if owned and item_res.cosmetic_slot == "head":
			var is_equipped: bool = (cur_head == item_res.model_path)
			action_btn.text = "Dipakai" if is_equipped else "Pakai"
			action_btn.disabled = is_equipped
			StarlightThemeHelper.style_game_button(action_btn, "subtle" if is_equipped else "royal", "check", 18, 10)
			action_btn.pressed.connect(_on_equip_cosmetic.bind(item_res))
		elif owned:
			action_btn.text = "Dimiliki"
			action_btn.disabled = true
			StarlightThemeHelper.style_game_button(action_btn, "subtle", "check", 18, 10)
		else:
			action_btn.text = "Beli Item"
			StarlightThemeHelper.style_game_button(action_btn, "hero", "store", 18, 10)
			action_btn.pressed.connect(_on_buy_item.bind(item_res))
		cv.add_child(action_btn)


func _on_buy_item(item_res: StoreItemData) -> void:
	var gold: int = int(GameState.player.get("gold", 0))
	var sc: int = int(GameState.player.get("starlight_coins", 0))
	var paid: bool = false
	if item_res.price_starlight_coins > 0 and sc >= item_res.price_starlight_coins:
		GameState.player["starlight_coins"] = sc - item_res.price_starlight_coins
		paid = true
	elif item_res.price_gold > 0 and gold >= item_res.price_gold:
		GameState.player["gold"] = gold - item_res.price_gold
		paid = true

	if not paid:
		_status_label.text = "Saldo Gold / Starlight Coins belum mencukupi!"
		return

	if item_res.is_one_time:
		var unlocked: Array = GameState.store.get("unlocked_cosmetics", [])
		if not (item_res.id in unlocked):
			unlocked.append(item_res.id)
		GameState.store["unlocked_cosmetics"] = unlocked

	for grant: Dictionary in item_res.grant_items:
		GameState.add_item(String(grant["item_id"]), int(grant["qty"]))

	_status_label.text = "Berhasil membeli %s!" % item_res.display_name
	AudioManager.play_sfx("res://assets/audio/sfx/coin.wav")
	EventBus.ui_toast_requested.emit("Dibeli: %s" % item_res.display_name)
	_refresh_store()


func _on_equip_cosmetic(item_res: StoreItemData) -> void:
	AudioManager.play_ui_click()
	var app: Dictionary = GameState.player.get("appearance", {})
	app["head_accessory"] = item_res.model_path
	GameState.player["appearance"] = app
	_status_label.text = "Memakai aksesoris: %s" % item_res.display_name
	EventBus.player_stats_changed.emit()
	_refresh_store()


func _on_close_pressed() -> void:
	AudioManager.play_ui_click()
	closed.emit()
	queue_free()
