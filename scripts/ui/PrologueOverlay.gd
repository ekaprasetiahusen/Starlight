extends Control
class_name PrologueOverlay

# Prolog 4 slide dari data/config/story_cutscenes.json → prologue. Bisa dilewati.
# Selesai/dilewati → quest_meta.prologue_seen = true lalu otomatis menerima mq_01_arrival_forest.

const CUTSCENE_PATH: String = "res://data/config/story_cutscenes.json"

signal prologue_finished()

var _slides: Array = []
var _index: int = 0
var _speaker_lbl: Label
var _text_lbl: Label
var _page_lbl: Label
var _next_btn: Button


static func load_prologue_slides() -> Array:
	if not FileAccess.file_exists(CUTSCENE_PATH):
		return []
	var f: FileAccess = FileAccess.open(CUTSCENE_PATH, FileAccess.READ)
	if f == null:
		return []
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary and (parsed as Dictionary).get("prologue", []) is Array:
		return (parsed as Dictionary)["prologue"] as Array
	return []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_slides = load_prologue_slides()
	get_tree().paused = true
	_build_ui()
	if _slides.is_empty():
		call_deferred("_finish")
		return
	_show_slide(0)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.04, 0.10, 0.96)
	add_child(bg)

	var logo_p: String = "res://assets/ui/logo/starlight_tales_logo.png"
	if ResourceLoader.exists(logo_p):
		var logo: TextureRect = TextureRect.new()
		logo.texture = load(logo_p) as Texture2D
		logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
		logo.offset_left = -170
		logo.offset_right = 170
		logo.offset_top = 30
		logo.offset_bottom = 250
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.modulate = Color(1, 1, 1, 0.92)
		add_child(logo)

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -400
	panel.offset_right = 400
	panel.offset_top = -270
	panel.offset_bottom = -50
	panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(20))
	add_child(panel)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 18)
	_speaker_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	v.add_child(_speaker_lbl)

	_text_lbl = Label.new()
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_lbl.add_theme_font_size_override("font_size", 17)
	_text_lbl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_LIGHT)
	v.add_child(_text_lbl)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	v.add_child(hb)

	_page_lbl = Label.new()
	_page_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_lbl.add_theme_font_size_override("font_size", 13)
	_page_lbl.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	hb.add_child(_page_lbl)

	var skip_btn: Button = Button.new()
	skip_btn.text = "Lewati Prolog"
	skip_btn.custom_minimum_size = Vector2(140, 38)
	StarlightThemeHelper.style_game_button(skip_btn, "subtle", "", 18, 10)
	skip_btn.pressed.connect(_finish)
	hb.add_child(skip_btn)

	_next_btn = Button.new()
	_next_btn.custom_minimum_size = Vector2(140, 38)
	StarlightThemeHelper.style_game_button(_next_btn, "hero", "play", 18, 10)
	_next_btn.pressed.connect(_next)
	hb.add_child(_next_btn)


func _show_slide(i: int) -> void:
	_index = i
	var sl: Dictionary = _slides[i] as Dictionary
	_speaker_lbl.text = String(sl.get("speaker", "Narator"))
	_text_lbl.text = String(sl.get("text", ""))
	_page_lbl.text = "Prolog %d / %d   •   [Spasi/Enter] Lanjut   •   [Esc] Lewati" % [i + 1, _slides.size()]
	_next_btn.text = "Mulai Petualangan" if i >= _slides.size() - 1 else "Lanjut"


func _next() -> void:
	AudioManager.play_ui_click()
	if _index + 1 >= _slides.size():
		_finish()
	else:
		_show_slide(_index + 1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				_finish()
				get_viewport().set_input_as_handled()
			elif ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				_next()
				get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false


func _finish() -> void:
	if is_queued_for_deletion():
		return
	GameState.quest_meta["prologue_seen"] = true
	QuestManager.accept_quest(QuestManager.PROLOGUE_QUEST_ID, "npc_forest_guide")
	prologue_finished.emit()
	queue_free()
