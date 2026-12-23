extends Control
class_name StoreController

signal closed()

var _currency_label: Label
var _status_label: Label
var _cards_grid: GridContainer
var _active_tab: String = "cosmetics"
var _tab_buttons: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_store()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.08, 0.14, 0.65)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 540)
	panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style())
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Header (Starlight Astral Royal)
	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", StarlightThemeHelper.make_header_style(8, 10))
	vbox.add_child(header)

	var hbox: HBoxContainer = HBoxContainer.new()
	header.add_child(hbox)

	var title: Label = Label.new()
	title.text = "Starlight Store — Kosmetik & Bundle"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title)

	_currency_label = Label.new()
	_currency_label.add_theme_font_size_override("font_size", 16)
	_currency_label.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	hbox.add_child(_currency_label)

	# Tabs
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	vbox.add_child(tab_row)

	var tab_defs: Array[Dictionary] = [
		{"id": "cosmetics", "label": "Kosmetik & Topi"},
		{"id": "pet_skins", "label": "Skin Pet"},
		{"id": "bundles", "label": "Item Bundle"},
	]
	for td: Dictionary in tab_defs:
		var b: Button = Button.new()
		b.text = td["label"]
		b.custom_minimum_size = Vector2(165, 36)
		b.pressed.connect(_on_tab_selected.bind(td["id"]))
		tab_row.add_child(b)
		_tab_buttons[td["id"]] = b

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
	_status_label.text = "Dapatkan Starlight Coins dari Government Quest & Boss!"
	_status_label.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_status_label)

	var close_btn: Button = Button.new()
	close_btn.text = "Tutup"
	close_btn.custom_minimum_size = Vector2(120, 38)
	StarlightThemeHelper.style_button(close_btn, Color("#8A95A5"), Color("#9EA9B8"), Color("#566070"))
	close_btn.pressed.connect(_on_close_pressed)
	footer.add_child(close_btn)


func _on_tab_selected(tab_id: String) -> void:
	_active_tab = tab_id
	_refresh_store()


func _refresh_store() -> void:
	var gold: int = int(GameState.player.get("gold", 0))
	var sc: int = int(GameState.player.get("starlight_coins", 0))
	_currency_label.text = "Gold: %d G  |  Starlight Coins: %d SC" % [gold, sc]

	for tid: String in _tab_buttons.keys():
		var b: Button = _tab_buttons[tid] as Button
		if tid == _active_tab:
			StarlightThemeHelper.style_button(b, StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.INK_DARK)
		else:
			StarlightThemeHelper.style_button(b, StarlightThemeHelper.ROYAL_CARD, StarlightThemeHelper.SKY_PRIMARY, StarlightThemeHelper.CRYSTAL_CYAN, StarlightThemeHelper.TEXT_LIGHT)

	for ch: Node in _cards_grid.get_children():
		ch.queue_free()

	var unlocked: Array = GameState.store.get("unlocked_cosmetics", [])
	var cur_head: String = String(GameState.player.get("appearance", {}).get("head_accessory", ""))

	for item_res: StoreItemData in DataRegistry.store_items.values():
		if item_res.tab != _active_tab:
			continue
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(240, 175)
		card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.CREAM_CARD, StarlightThemeHelper.GOLD_BORDER, 10, 2, 10))
		_cards_grid.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var name_l: Label = Label.new()
		name_l.text = item_res.display_name
		name_l.add_theme_font_size_override("font_size", 16)
		name_l.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
		cv.add_child(name_l)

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
		action_btn.custom_minimum_size = Vector2(0, 34)
		var owned: bool = item_res.is_one_time and (item_res.id in unlocked)
		if owned and item_res.cosmetic_slot == "head":
			var is_equipped: bool = (cur_head == item_res.model_path)
			action_btn.text = "Dipakai" if is_equipped else "Pakai"
			action_btn.disabled = is_equipped
			StarlightThemeHelper.style_button(action_btn, StarlightThemeHelper.SKY_PRIMARY, Color("#72C4F5"), StarlightThemeHelper.SKY_DARK)
			action_btn.pressed.connect(_on_equip_cosmetic.bind(item_res))
		elif owned:
			action_btn.text = "Dimiliki"
			action_btn.disabled = true
			StarlightThemeHelper.style_button(action_btn)
		else:
			action_btn.text = "Beli"
			StarlightThemeHelper.style_button(action_btn, StarlightThemeHelper.CTA_GREEN, StarlightThemeHelper.CTA_GREEN_HOVER, Color("#2E8B45"))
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
