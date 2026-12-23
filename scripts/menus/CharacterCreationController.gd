extends Control
class_name CharacterCreationController

const MAIN_MENU_SCENE: String = "res://scenes/menus/MainMenu.tscn"
const MAIN_GAME_SCENE: String = "res://scenes/main/Main.tscn"

const RANDOM_NAMES: Array[String] = [
	"Kael", "Lyra", "Aether", "Stella", "Zephyr", "Luna", "Orion", "Sora", "Mira", "Ren"
]
const HAIR_SWATCHES: Array[Dictionary] = [
	{"name": "Asli", "hex": "default", "col": Color("#E2E8F0")},
	{"name": "Biru Bintang", "hex": "#5AB2E8", "col": Color("#5AB2E8")},
	{"name": "Putih Salju", "hex": "#F4F7FF", "col": Color("#F4F7FF")},
	{"name": "Emas", "hex": "#F5C954", "col": Color("#F5C954")},
	{"name": "Sakura", "hex": "#F28CB1", "col": Color("#F28CB1")},
	{"name": "Ungu Astral", "hex": "#9B72F2", "col": Color("#9B72F2")},
]
const CHARACTER_PRESETS: Array[Dictionary] = [
	{"id": "vroid_chibi_m", "preset_id": "vroid_chibi", "gender": "male",   "label": "Kael (VRoid M)"},
	{"id": "vroid_chibi_f", "preset_id": "vroid_chibi", "gender": "female", "label": "Lyra (VRoid F)"},
	{"id": "vanguard_m",    "preset_id": "vanguard_m",  "gender": "male",   "label": "Vanguard M"},
	{"id": "sage_f",        "preset_id": "sage_f",      "gender": "female", "label": "Sage F"},
	{"id": "styled_hero",   "preset_id": "styled_hero", "gender": "male",   "label": "Styled Hero"},
	{"id": "elf_m",         "preset_id": "elf_m",       "gender": "male",   "label": "Elf Cowok"},
	{"id": "elf_f",         "preset_id": "elf_f",       "gender": "female", "label": "Elf Cewek"},
	{"id": "orc_m",         "preset_id": "orc_m",       "gender": "male",   "label": "Orc Cowok"},
	{"id": "orc_f",         "preset_id": "orc_f",       "gender": "female", "label": "Orc Cewek"},
]
const ENHANCE_PREVIEWS: Array[Dictionary] = [
	{"label": "+0", "lv": 0, "col": Color("#94A3B8")},
	{"label": "+4 Biru", "lv": 4, "col": Color("#38D4FF")},
	{"label": "+5 Ungu", "lv": 5, "col": Color("#A855F7")},
	{"label": "+6 Emas", "lv": 6, "col": Color("#FFD859")},
	{"label": "+7 Kosmik", "lv": 7, "col": Color("#FF6B35")},
]
const HEAD_ACCESSORIES: Array[Dictionary] = [
	{"label": "Tanpa Topi", "path": ""},
	{"label": "Wizard Star", "path": "res://assets/models/characters/accessories/hat_wizard_star.glb"},
	{"label": "Cat Ears", "path": "res://assets/models/characters/accessories/hat_cat_ears.glb"},
	{"label": "Knight Helm", "path": "res://assets/models/characters/accessories/knight_helmet.glb"},
	{"label": "Crown Star", "path": "res://assets/models/characters/accessories/crown_starlight.glb"},
	{"label": "Bandana", "path": "res://assets/models/characters/accessories/bandana_rogue.glb"},
]
const BACK_ACCESSORIES: Array[Dictionary] = [
	{"label": "Tanpa Sayap", "path": ""},
	{"label": "Starlight Wing", "path": "res://assets/models/characters/accessories/wing_starlight.glb"},
	{"label": "Angel Wing", "path": "res://assets/models/characters/accessories/wing_angel.glb"},
	{"label": "Royal Cape", "path": "res://assets/models/characters/accessories/cape_royal.glb"},
]

var _selected_preset_key: String = "vroid_chibi_m"
var _selected_preset_id: String = "vroid_chibi"
var _selected_gender: String = "male"
var _selected_job: String = "fighter"
var _selected_hair_hex: String = "default"
var _selected_head_acc: String = ""
var _selected_back_acc: String = ""
var _selected_enhance_lv: int = 0

var _name_input: LineEdit
var _job_title_lbl: Label
var _job_desc_lbl: Label
var _skills_box: VBoxContainer
var _job_buttons: Dictionary = {}
var _gender_buttons: Dictionary = {}
var _preview_stage: Node3D
var _preview_cam: Camera3D
var _applier: CharacterAppearanceApplier
var _is_dragging: bool = false
var _last_mouse_x: float = 0.0
var _zoomed_face: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_preview(false)
	_refresh_job_info()
	AudioManager.play_zone_bgm("CharacterCreation")


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#09132A")
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 14)
	margin.add_child(root_v)

	# Header bar (Starlight Astral Royal)
	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", StarlightThemeHelper.make_header_style(12, 10))
	root_v.add_child(header)

	var htitle: Label = Label.new()
	htitle.text = "Pembuatan Karakter — Pilih Penampilan & Base Job (Lv. 1)"
	htitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	htitle.add_theme_font_size_override("font_size", 22)
	htitle.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	header.add_child(htitle)

	# 3-Column body
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	root_v.add_child(cols)

	# --- LEFT COLUMN (30%): Customization ---
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.30
	left_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style())
	cols.add_child(left_panel)

	var left_scroll: ScrollContainer = ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_child(left_scroll)

	var lv: VBoxContainer = VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 8)
	left_scroll.add_child(lv)

	lv.add_child(_section_label("1. Nama Petualang"))
	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	lv.add_child(name_row)

	_name_input = LineEdit.new()
	_name_input.text = "Kael"
	_name_input.max_length = 16
	_name_input.placeholder_text = "Nama karakter..."
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name_input)

	var dice_btn: Button = Button.new()
	dice_btn.text = "Acak"
	StarlightThemeHelper.style_button(dice_btn, StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.INK_DARK)
	dice_btn.pressed.connect(_on_random_name)
	name_row.add_child(dice_btn)

	lv.add_child(_section_label("2. Karakter & Ras (9 Preset / 13 Model)"))
	var p_grid: GridContainer = GridContainer.new()
	p_grid.columns = 3
	p_grid.add_theme_constant_override("h_separation", 5)
	p_grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(p_grid)

	for pr: Dictionary in CHARACTER_PRESETS:
		var pb: Button = Button.new()
		pb.text = String(pr["label"])
		pb.custom_minimum_size = Vector2(0, 30)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.add_theme_font_size_override("font_size", 11)
		pb.pressed.connect(_on_preset_selected.bind(pr))
		p_grid.add_child(pb)
		_gender_buttons[String(pr["id"])] = pb

	lv.add_child(_section_label("3. Warna Rambut"))
	var h_grid: GridContainer = GridContainer.new()
	h_grid.columns = 3
	h_grid.add_theme_constant_override("h_separation", 5)
	h_grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(h_grid)

	for sw: Dictionary in HAIR_SWATCHES:
		var sb: Button = Button.new()
		sb.text = sw["name"]
		sb.custom_minimum_size = Vector2(0, 28)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		StarlightThemeHelper.style_button(sb, sw["col"], (sw["col"] as Color).lightened(0.15), StarlightThemeHelper.INK_DARK, StarlightThemeHelper.INK_DARK, 6)
		sb.pressed.connect(_on_hair_selected.bind(sw["hex"]))
		h_grid.add_child(sb)

	lv.add_child(_section_label("4. Aksesoris Kepala (5 Model)"))
	var a_grid: GridContainer = GridContainer.new()
	a_grid.columns = 3
	a_grid.add_theme_constant_override("h_separation", 5)
	a_grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(a_grid)

	for acc: Dictionary in HEAD_ACCESSORIES:
		var ab: Button = Button.new()
		ab.text = acc["label"]
		ab.custom_minimum_size = Vector2(0, 28)
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.add_theme_font_size_override("font_size", 11)
		StarlightThemeHelper.style_button(ab, StarlightThemeHelper.ROYAL_CARD, StarlightThemeHelper.SKY_PRIMARY, StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.TEXT_LIGHT, 6)
		ab.pressed.connect(_on_head_acc_selected.bind(acc["path"]))
		a_grid.add_child(ab)

	lv.add_child(_section_label("5. Sayap & Jubah Punggung"))
	var b_grid: GridContainer = GridContainer.new()
	b_grid.columns = 2
	b_grid.add_theme_constant_override("h_separation", 5)
	b_grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(b_grid)

	for bacc: Dictionary in BACK_ACCESSORIES:
		var bb: Button = Button.new()
		bb.text = bacc["label"]
		bb.custom_minimum_size = Vector2(0, 28)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_theme_font_size_override("font_size", 11)
		StarlightThemeHelper.style_button(bb, StarlightThemeHelper.ROYAL_CARD, StarlightThemeHelper.SKY_PRIMARY, StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.TEXT_LIGHT, 6)
		bb.pressed.connect(_on_back_acc_selected.bind(bacc["path"]))
		b_grid.add_child(bb)

	lv.add_child(_section_label("6. Preview Aura Senjata (+4..+7)"))
	var e_grid: GridContainer = GridContainer.new()
	e_grid.columns = 3
	e_grid.add_theme_constant_override("h_separation", 5)
	e_grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(e_grid)

	for ep: Dictionary in ENHANCE_PREVIEWS:
		var eb: Button = Button.new()
		eb.text = String(ep["label"])
		eb.custom_minimum_size = Vector2(0, 26)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.add_theme_font_size_override("font_size", 11)
		var col: Color = ep["col"] as Color
		StarlightThemeHelper.style_button(eb, col, col.lightened(0.18), StarlightThemeHelper.INK_DARK, StarlightThemeHelper.INK_DARK, 6)
		eb.pressed.connect(_on_enhance_preview_selected.bind(int(ep["lv"])))
		e_grid.add_child(eb)

	var left_spacer: Control = Control.new()
	left_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(left_spacer)

	var back_btn: Button = Button.new()
	back_btn.text = "← Kembali ke Menu"
	back_btn.custom_minimum_size = Vector2(0, 40)
	StarlightThemeHelper.style_button(back_btn, Color("#7A8696"), Color("#8F9CAD"), Color("#4B5563"))
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_MENU_SCENE))
	lv.add_child(back_btn)

	# --- CENTER COLUMN (38%): 3D Chibi Turntable Preview ---
	var center_panel: PanelContainer = PanelContainer.new()
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.size_flags_stretch_ratio = 0.38
	center_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color("#1A3554"), StarlightThemeHelper.GOLD_BRIGHT, 14, 3, 6))
	cols.add_child(center_panel)

	var center_box: VBoxContainer = VBoxContainer.new()
	center_panel.add_child(center_box)

	var svc: SubViewportContainer = SubViewportContainer.new()
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.stretch = true
	svc.gui_input.connect(_on_preview_gui_input)
	center_box.add_child(svc)

	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(480, 560)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)

	var stage_root: Node3D = Node3D.new()
	vp.add_child(stage_root)

	var env: WorldEnvironment = WorldEnvironment.new()
	var e: Environment = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#6FB6E8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#E8F2FF")
	e.ambient_light_energy = 0.85
	env.environment = e
	stage_root.add_child(env)

	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	light.light_energy = 1.3
	stage_root.add_child(light)

	# Pedestal disk
	var ped: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 0.82
	cyl.height = 0.14
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Color("#F5D77F")
	pmat.metallic = 0.25
	pmat.roughness = 0.35
	cyl.material = pmat
	ped.mesh = cyl
	ped.position = Vector3(0.0, -0.07, 0.0)
	stage_root.add_child(ped)

	_preview_stage = Node3D.new()
	_preview_stage.name = "PreviewTurntable"
	stage_root.add_child(_preview_stage)

	_applier = CharacterAppearanceApplier.new()
	add_child(_applier)

	_preview_cam = Camera3D.new()
	_preview_cam.fov = 38.0
	_preview_cam.position = Vector3(0.0, 0.85, 2.55)
	stage_root.add_child(_preview_cam)
	_preview_cam.look_at(Vector3(0.0, 0.65, 0.0), Vector3.UP)

	var ctrl_row: HBoxContainer = HBoxContainer.new()
	ctrl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_row.add_theme_constant_override("separation", 12)
	center_box.add_child(ctrl_row)

	var hint_lbl: Label = Label.new()
	hint_lbl.text = "Seret mouse untuk putar 360°"
	hint_lbl.add_theme_color_override("font_color", Color("#E4F4FF"))
	hint_lbl.add_theme_font_size_override("font_size", 12)
	ctrl_row.add_child(hint_lbl)

	var zoom_btn: Button = Button.new()
	zoom_btn.text = "Zoom Wajah / Badan"
	StarlightThemeHelper.style_button(zoom_btn, StarlightThemeHelper.SKY_PRIMARY, Color("#72C4F5"), StarlightThemeHelper.SKY_DARK, Color.WHITE, 6)
	zoom_btn.pressed.connect(_on_toggle_zoom)
	ctrl_row.add_child(zoom_btn)

	# --- RIGHT COLUMN (32%): Base Job Selection ---
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.32
	right_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style())
	cols.add_child(right_panel)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_panel.add_child(rv)

	rv.add_child(_section_label("Pilih Base Job (Tier 1 — Lv. 1)"))

	for jid: String in ["fighter", "rogue", "mage"]:
		var jd: JobData = DataRegistry.get_job(jid)
		var jb: Button = Button.new()
		jb.text = "%s — %s" % [jd.display_name, jd.weapon_type.capitalize()] if jd != null else jid.capitalize()
		jb.custom_minimum_size = Vector2(0, 44)
		jb.pressed.connect(_on_job_selected.bind(jid))
		rv.add_child(jb)
		_job_buttons[jid] = jb

	var info_card: PanelContainer = PanelContainer.new()
	info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.CREAM_CARD, StarlightThemeHelper.GOLD_BORDER, 10, 2, 10))
	rv.add_child(info_card)

	var iv: VBoxContainer = VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	info_card.add_child(iv)

	_job_title_lbl = Label.new()
	_job_title_lbl.add_theme_font_size_override("font_size", 18)
	_job_title_lbl.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	iv.add_child(_job_title_lbl)

	_job_desc_lbl = Label.new()
	_job_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_job_desc_lbl.add_theme_font_size_override("font_size", 13)
	_job_desc_lbl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_LIGHT)
	iv.add_child(_job_desc_lbl)

	_skills_box = VBoxContainer.new()
	_skills_box.add_theme_constant_override("separation", 4)
	iv.add_child(_skills_box)

	var start_btn: Button = Button.new()
	start_btn.text = "MULAI PETUALANGAN →"
	start_btn.custom_minimum_size = Vector2(0, 50)
	StarlightThemeHelper.style_button(start_btn, StarlightThemeHelper.CTA_GREEN, StarlightThemeHelper.CTA_GREEN_HOVER, Color("#2E8B45"))
	start_btn.pressed.connect(_on_start_adventure)
	rv.add_child(start_btn)


func _section_label(txt: String) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
	return l


func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_is_dragging = mb.pressed
			_last_mouse_x = mb.position.x
	elif event is InputEventMouseMotion and _is_dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var dx: float = mm.position.x - _last_mouse_x
		_last_mouse_x = mm.position.x
		if _preview_stage != null:
			_preview_stage.rotate_y(dx * 0.012)


func _on_toggle_zoom() -> void:
	_zoomed_face = not _zoomed_face
	if _zoomed_face:
		_preview_cam.position = Vector3(0.0, 1.02, 1.15)
		_preview_cam.look_at(Vector3(0.0, 0.96, 0.0), Vector3.UP)
	else:
		_preview_cam.position = Vector3(0.0, 0.85, 2.55)
		_preview_cam.look_at(Vector3(0.0, 0.65, 0.0), Vector3.UP)


func _on_random_name() -> void:
	AudioManager.play_sfx_id("ui_click")
	_name_input.text = RANDOM_NAMES[randi() % RANDOM_NAMES.size()]


func _on_preset_selected(pr: Dictionary) -> void:
	AudioManager.play_sfx_id("ui_click")
	_selected_preset_key = String(pr["id"])
	_selected_preset_id = String(pr["preset_id"])
	_selected_gender = String(pr["gender"])
	if _name_input.text in ["Kael", "Lyra"]:
		_name_input.text = "Lyra" if _selected_gender == "female" else "Kael"
	_refresh_preview(false)


func _on_hair_selected(hex_val: String) -> void:
	AudioManager.play_sfx_id("ui_click")
	_selected_hair_hex = hex_val
	_refresh_preview(false)


func _on_head_acc_selected(path: String) -> void:
	AudioManager.play_sfx_id("equip")
	_selected_head_acc = path
	_refresh_preview(false)


func _on_back_acc_selected(path: String) -> void:
	AudioManager.play_sfx_id("equip")
	_selected_back_acc = path
	_refresh_preview(false)


func _on_enhance_preview_selected(lv: int) -> void:
	AudioManager.play_sfx_id("enhance_ok" if lv >= 4 else "ui_click")
	_selected_enhance_lv = lv
	_refresh_preview(false)


func _on_job_selected(jid: String) -> void:
	_selected_job = jid
	_refresh_preview(true)
	_refresh_job_info()


func _refresh_preview(play_pose: bool) -> void:
	for pid: String in _gender_buttons.keys():
		var b: Button = _gender_buttons[pid] as Button
		if pid == _selected_preset_key:
			StarlightThemeHelper.style_button(b, StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.INK_DARK)
		else:
			StarlightThemeHelper.style_button(b, StarlightThemeHelper.ROYAL_CARD, StarlightThemeHelper.SKY_PRIMARY, StarlightThemeHelper.SKY_PRIMARY, StarlightThemeHelper.TEXT_LIGHT)

	var app: Dictionary = {
		"gender": _selected_gender,
		"preset_id": _selected_preset_id,
		"hair_color": _selected_hair_hex,
		"head_accessory": _selected_head_acc,
		"back_accessory": _selected_back_acc,
		"weapon_enhance": _selected_enhance_lv,
	}
	_applier.apply_to_root(_preview_stage, _selected_job, app)
	if play_pose:
		AudioManager.play_sfx_id("ui_click")
		var pose_anim: String = "Attack_Melee"
		if _selected_job == "mage":
			pose_anim = "Attack_Cast"
		elif _selected_job == "rogue":
			pose_anim = "Attack_Bow"
		_applier.play_animation(pose_anim, false)
	else:
		_applier.play_animation("Idle", true)


func _refresh_job_info() -> void:
	for jid: String in _job_buttons.keys():
		var b: Button = _job_buttons[jid] as Button
		if jid == _selected_job:
			StarlightThemeHelper.style_button(b, StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.INK_DARK)
		else:
			StarlightThemeHelper.style_button(b, StarlightThemeHelper.ROYAL_CARD, StarlightThemeHelper.SKY_PRIMARY, StarlightThemeHelper.CRYSTAL_CYAN, StarlightThemeHelper.TEXT_LIGHT)

	var jd: JobData = DataRegistry.get_job(_selected_job)
	if jd == null:
		return
	var children: Array[JobData] = DataRegistry.get_child_jobs(jd.id)
	var branch_names: Array[String] = []
	for cj: JobData in children:
		branch_names.append(cj.display_name)

	_job_title_lbl.text = "%s (Passive: %s)" % [jd.display_name, jd.passive_name]
	_job_desc_lbl.text = "%s\nBonus Stat: +%d STR, +%d AGI, +%d INT, +%d VIT\nCabang Lv. 20: %s" % [
		jd.role_summary, jd.bonus_str, jd.bonus_agi, jd.bonus_int, jd.bonus_vit, " / ".join(branch_names)
	]

	for ch: Node in _skills_box.get_children():
		ch.queue_free()

	var sh: Label = Label.new()
	sh.text = "3 Skill Awal (Lv. 1 — klik ikon untuk dengar SFX):"
	sh.add_theme_font_size_override("font_size", 13)
	sh.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	_skills_box.add_child(sh)

	for sid: String in jd.unlocked_skill_ids:
		var sd: SkillData = DataRegistry.get_skill(sid)
		if sd != null:
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_skills_box.add_child(row)

			var ic_btn: Button = Button.new()
			ic_btn.custom_minimum_size = Vector2(38, 38)
			ic_btn.tooltip_text = "Klik untuk preview suara %s" % sd.display_name
			StarlightThemeHelper.style_button(ic_btn, Color("#1B2E48"), StarlightThemeHelper.SKY_PRIMARY, StarlightThemeHelper.GOLD_BORDER, Color.WHITE, 6)
			var tr: TextureRect = TextureRect.new()
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.offset_left = 2
			tr.offset_top = 2
			tr.offset_right = -2
			tr.offset_bottom = -2
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.texture = sd.get_icon_texture()
			ic_btn.add_child(tr)
			ic_btn.pressed.connect(func() -> void: AudioManager.play_skill_sfx(sd))
			row.add_child(ic_btn)

			var sl: Label = Label.new()
			sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sl.text = "%s (MP %d, CD %.1fs)\n%s" % [sd.display_name, sd.mp_cost, sd.cooldown, sd.description]
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl.add_theme_font_size_override("font_size", 11)
			sl.add_theme_color_override("font_color", StarlightThemeHelper.TEXT_SUB)
			row.add_child(sl)


func _on_start_adventure() -> void:
	AudioManager.play_sfx_id("ui_click")
	var cname: String = _name_input.text.strip_edges()
	if cname.length() < 3:
		cname = "Kael" if _selected_gender == "male" else "Lyra"
	GameState.new_game(cname, _selected_job, {
		"gender": _selected_gender,
		"preset_id": _selected_preset_id,
		"hair_color": _selected_hair_hex,
		"head_accessory": _selected_head_acc,
		"back_accessory": _selected_back_acc,
		"weapon_enhance": _selected_enhance_lv,
	})
	SaveManager.save_game()
	get_tree().change_scene_to_file(MAIN_GAME_SCENE)
