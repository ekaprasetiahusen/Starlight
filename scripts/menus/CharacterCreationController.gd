extends Control
class_name CharacterCreationController

const MAIN_MENU_SCENE: String = "res://scenes/menus/MainMenu.tscn"
const MAIN_GAME_SCENE: String = "res://scenes/main/Main.tscn"

const RANDOM_NAMES: Array[String] = [
	"Kael", "Lyra", "Aether", "Stella", "Zephyr", "Luna", "Orion", "Sora", "Mira", "Ren"
]
const HAIR_SWATCHES: Array[Dictionary] = [
	{"name": "Asli",   "hex": "default", "orb": "default"},
	{"name": "Biru",   "hex": "#5AB2E8", "orb": "blue"},
	{"name": "Putih",  "hex": "#F4F7FF", "orb": "white"},
	{"name": "Emas",   "hex": "#F5C954", "orb": "gold"},
	{"name": "Sakura", "hex": "#F28CB1", "orb": "pink"},
	{"name": "Ungu",   "hex": "#9B72F2", "orb": "purple"},
]
const CHARACTER_PRESETS: Array[Dictionary] = [
	{"id": "vroid_chibi_m", "preset_id": "vroid_chibi", "gender": "male",   "label": "Kael (Human M)"},
	{"id": "vroid_chibi_f", "preset_id": "vroid_chibi", "gender": "female", "label": "Lyra (Human F)"},
	{"id": "vanguard_m",    "preset_id": "vanguard_m",  "gender": "male",   "label": "Vanguard M"},
	{"id": "sage_f",        "preset_id": "sage_f",      "gender": "female", "label": "Sage F"},
	{"id": "styled_hero",   "preset_id": "styled_hero", "gender": "male",   "label": "Awakened Hero"},
	{"id": "elf_m",         "preset_id": "elf_m",       "gender": "male",   "label": "Elf Cowok"},
	{"id": "elf_f",         "preset_id": "elf_f",       "gender": "female", "label": "Elf Cewek"},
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
var _hair_buttons: Dictionary = {}
var _head_acc_buttons: Dictionary = {}
var _back_acc_buttons: Dictionary = {}
var _enhance_buttons: Dictionary = {}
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

	# Header bar (Starlight Royal Crest Ribbon)
	var header: PanelContainer = StarlightThemeHelper.make_ribbon_header(
		"Pembuatan Karakter — Penampilan & Base Job (Lv. 1)", "character", "Tier 1 • Lv. 1"
	)
	root_v.add_child(header)

	# 3-Column body
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	root_v.add_child(cols)

	# --- LEFT COLUMN (31%): Customization ---
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.31
	left_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(14))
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
	StarlightThemeHelper.style_line_edit(_name_input)
	name_row.add_child(_name_input)

	var dice_btn: Button = Button.new()
	dice_btn.text = "Acak"
	dice_btn.custom_minimum_size = Vector2(84, 34)
	dice_btn.add_theme_font_size_override("font_size", 12)
	StarlightThemeHelper.style_game_button(dice_btn, "royal", "dice", 20, 10)
	dice_btn.pressed.connect(_on_random_name)
	name_row.add_child(dice_btn)

	lv.add_child(_section_label("2. Karakter & Ras (7 Preset / 11 Model)"))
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

	lv.add_child(_section_label("3. Warna Rambut (Kristal Warna)"))
	var h_grid: GridContainer = GridContainer.new()
	h_grid.columns = 3
	h_grid.add_theme_constant_override("h_separation", 5)
	h_grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(h_grid)

	for sw: Dictionary in HAIR_SWATCHES:
		var sb: Button = Button.new()
		sb.text = String(sw["name"])
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sb.custom_minimum_size = Vector2(0, 30)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.add_theme_font_size_override("font_size", 11)
		StarlightThemeHelper.style_game_button(sb, "royal", "", 18, 9)
		var orb_tex: Texture2D = StarlightThemeHelper.load_hair_orb(String(sw["orb"]))
		if orb_tex != null:
			sb.icon = orb_tex
			sb.expand_icon = true
			sb.add_theme_constant_override("icon_max_width", 18)
			sb.add_theme_constant_override("h_separation", 6)
		sb.pressed.connect(_on_hair_selected.bind(sw["hex"]))
		h_grid.add_child(sb)
		_hair_buttons[String(sw["hex"])] = sb

	lv.add_child(_section_label("4. Aksesoris Kepala (5 Model)"))
	var a_grid: GridContainer = GridContainer.new()
	a_grid.columns = 3
	a_grid.add_theme_constant_override("h_separation", 5)
	a_grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(a_grid)

	for acc: Dictionary in HEAD_ACCESSORIES:
		var ab: Button = Button.new()
		ab.text = acc["label"]
		ab.custom_minimum_size = Vector2(0, 29)
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.add_theme_font_size_override("font_size", 11)
		StarlightThemeHelper.style_game_button(ab, "royal", "", 16, 8)
		ab.pressed.connect(_on_head_acc_selected.bind(acc["path"]))
		a_grid.add_child(ab)
		_head_acc_buttons[String(acc["path"])] = ab

	lv.add_child(_section_label("5. Sayap & Jubah Punggung"))
	var b_grid: GridContainer = GridContainer.new()
	b_grid.columns = 2
	b_grid.add_theme_constant_override("h_separation", 5)
	b_grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(b_grid)

	for bacc: Dictionary in BACK_ACCESSORIES:
		var bb: Button = Button.new()
		bb.text = bacc["label"]
		bb.custom_minimum_size = Vector2(0, 29)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_theme_font_size_override("font_size", 11)
		StarlightThemeHelper.style_game_button(bb, "royal", "", 16, 8)
		bb.pressed.connect(_on_back_acc_selected.bind(bacc["path"]))
		b_grid.add_child(bb)
		_back_acc_buttons[String(bacc["path"])] = bb

	lv.add_child(_section_label("6. Preview Aura Senjata (+4..+7)"))
	var e_grid: GridContainer = GridContainer.new()
	e_grid.columns = 3
	e_grid.add_theme_constant_override("h_separation", 5)
	e_grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(e_grid)

	for ep: Dictionary in ENHANCE_PREVIEWS:
		var eb: Button = Button.new()
		eb.text = String(ep["label"])
		eb.custom_minimum_size = Vector2(0, 28)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.add_theme_font_size_override("font_size", 11)
		StarlightThemeHelper.style_game_button(eb, "royal", "", 16, 8)
		eb.pressed.connect(_on_enhance_preview_selected.bind(int(ep["lv"])))
		e_grid.add_child(eb)
		_enhance_buttons[int(ep["lv"])] = eb

	var left_spacer: Control = Control.new()
	left_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(left_spacer)

	var back_btn: Button = Button.new()
	back_btn.text = "Kembali ke Menu"
	back_btn.custom_minimum_size = Vector2(0, 38)
	back_btn.add_theme_font_size_override("font_size", 13)
	StarlightThemeHelper.style_game_button(back_btn, "subtle", "exit", 20, 10)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_MENU_SCENE))
	lv.add_child(back_btn)

	# --- CENTER COLUMN (37%): 3D Chibi Turntable Preview ---
	var center_panel: PanelContainer = PanelContainer.new()
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.size_flags_stretch_ratio = 0.37
	center_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(8))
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
	var sky: Sky = Sky.new()
	var smat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	smat.sky_top_color = Color("#0C1B44")
	smat.sky_horizon_color = Color("#346BB8")
	smat.ground_bottom_color = Color("#081228")
	smat.ground_horizon_color = Color("#1B3B70")
	sky.sky_material = smat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#CFE4FF")
	e.ambient_light_energy = 0.65
	e.glow_enabled = true
	e.glow_intensity = 0.55
	env.environment = e
	stage_root.add_child(env)

	# 3-Point Studio Lighting (Warm Key + Crystal Cyan Rim + Soft Fill)
	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-32.0, 26.0, 0.0)
	key_light.light_energy = 1.35
	key_light.light_color = Color("#FFF4E2")
	stage_root.add_child(key_light)

	var rim_light: DirectionalLight3D = DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-22.0, -148.0, 0.0)
	rim_light.light_energy = 0.95
	rim_light.light_color = Color("#57D7FF")
	stage_root.add_child(rim_light)

	var fill_light: OmniLight3D = OmniLight3D.new()
	fill_light.position = Vector3(-1.4, 1.3, 1.6)
	fill_light.light_energy = 0.65
	fill_light.light_color = Color("#C2DCFF")
	stage_root.add_child(fill_light)

	# Starlight Astral Royal Ornate Stone-Sapphire & Gold Pedestal + Glowing Rune Ring!
	var ped: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 0.86
	cyl.height = 0.16
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Color("#172C59")
	pmat.metallic = 0.35
	pmat.roughness = 0.32
	cyl.material = pmat
	ped.mesh = cyl
	ped.position = Vector3(0.0, -0.08, 0.0)
	stage_root.add_child(ped)

	var gold_ring: MeshInstance3D = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 0.70
	tor.outer_radius = 0.77
	var grmat: StandardMaterial3D = StandardMaterial3D.new()
	grmat.albedo_color = Color("#FFD859")
	grmat.metallic = 0.75
	grmat.roughness = 0.22
	grmat.emission_enabled = true
	grmat.emission = Color("#E8B84A")
	grmat.emission_energy_multiplier = 0.65
	tor.material = grmat
	gold_ring.mesh = tor
	gold_ring.position = Vector3(0.0, 0.01, 0.0)
	stage_root.add_child(gold_ring)

	var cyan_ring: MeshInstance3D = MeshInstance3D.new()
	var ctor: TorusMesh = TorusMesh.new()
	ctor.inner_radius = 0.90
	ctor.outer_radius = 0.935
	var crmat: StandardMaterial3D = StandardMaterial3D.new()
	crmat.albedo_color = Color("#57D7FF")
	crmat.emission_enabled = true
	crmat.emission = Color("#57D7FF")
	crmat.emission_energy_multiplier = 1.6
	crmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ctor.material = crmat
	cyan_ring.mesh = ctor
	cyan_ring.position = Vector3(0.0, 0.02, 0.0)
	stage_root.add_child(cyan_ring)

	# Soft Astral Sanctuary background silhouettes (trees + floating stars)
	for bg_prop: Dictionary in [
		{"p": "res://assets/models/env_nature/commontree_1.glb", "pos": Vector3(-2.8, -0.2, -3.8), "sc": 0.95},
		{"p": "res://assets/models/env_nature/birchtree_1.glb",  "pos": Vector3(2.9, -0.2, -4.1),  "sc": 0.95},
		{"p": "res://assets/models/env_nature/flowers.glb",      "pos": Vector3(-1.3, -0.15, -1.8), "sc": 1.1},
		{"p": "res://assets/models/env_nature/flowers.glb",      "pos": Vector3(1.35, -0.15, -1.9), "sc": 1.1},
	]:
		if ResourceLoader.exists(String(bg_prop["p"])):
			var bp: PackedScene = load(String(bg_prop["p"])) as PackedScene
			if bp != null:
				var bi: Node3D = bp.instantiate() as Node3D
				bi.position = bg_prop["pos"] as Vector3
				bi.scale = Vector3.ONE * float(bg_prop["sc"])
				stage_root.add_child(bi)

	var st_mesh: SphereMesh = SphereMesh.new()
	st_mesh.radius = 0.032
	st_mesh.height = 0.064
	var st_mat: StandardMaterial3D = StandardMaterial3D.new()
	st_mat.albedo_color = Color("#FFF0A8")
	st_mat.emission_enabled = true
	st_mat.emission = Color("#FFD859")
	st_mat.emission_energy_multiplier = 2.4
	st_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st_mesh.material = st_mat
	for sp_pos: Vector3 in [
		Vector3(-1.15, 1.42, -1.1), Vector3(1.18, 1.55, -1.2), Vector3(-0.82, 0.68, -0.9),
		Vector3(0.95, 0.85, -1.0), Vector3(1.28, 1.18, -1.4), Vector3(-1.35, 1.02, -1.5),
	]:
		var smi: MeshInstance3D = MeshInstance3D.new()
		smi.mesh = st_mesh
		smi.position = sp_pos
		stage_root.add_child(smi)

	_preview_stage = Node3D.new()
	_preview_stage.name = "PreviewTurntable"
	stage_root.add_child(_preview_stage)

	_applier = CharacterAppearanceApplier.new()
	add_child(_applier)

	_preview_cam = Camera3D.new()
	_preview_cam.fov = 38.0
	_preview_cam.position = Vector3(0.0, 0.92, 2.85)
	stage_root.add_child(_preview_cam)
	_preview_cam.look_at(Vector3(0.0, 0.62, 0.0), Vector3.UP)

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
	zoom_btn.custom_minimum_size = Vector2(186, 34)
	zoom_btn.add_theme_font_size_override("font_size", 12)
	StarlightThemeHelper.style_game_button(zoom_btn, "royal", "zoom", 20, 10)
	zoom_btn.pressed.connect(_on_toggle_zoom)
	ctrl_row.add_child(zoom_btn)

	# --- RIGHT COLUMN (32%): Base Job Selection ---
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.32
	right_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(14))
	cols.add_child(right_panel)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_panel.add_child(rv)

	rv.add_child(_section_label("Pilih Base Job (Tier 1 — Lv. 1)"))

	var job_icons: Dictionary = {"fighter": "sword", "rogue": "dagger", "mage": "staff"}
	for jid: String in ["fighter", "rogue", "mage"]:
		var jd: JobData = DataRegistry.get_job(jid)
		var jb: Button = Button.new()
		jb.text = "%s — %s" % [jd.display_name, jd.weapon_type.capitalize()] if jd != null else jid.capitalize()
		jb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		jb.custom_minimum_size = Vector2(0, 44)
		jb.add_theme_font_size_override("font_size", 14)
		StarlightThemeHelper.style_game_button(jb, "royal", String(job_icons.get(jid, "sword")), 26, 12)
		jb.pressed.connect(_on_job_selected.bind(jid))
		rv.add_child(jb)
		_job_buttons[jid] = jb

	var info_card: PanelContainer = PanelContainer.new()
	info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_card.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_card_style(true, 11))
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
	start_btn.text = "MULAI PETUALANGAN!"
	start_btn.custom_minimum_size = Vector2(0, 50)
	start_btn.add_theme_font_size_override("font_size", 15)
	StarlightThemeHelper.style_game_button(start_btn, "hero", "play", 26, 13)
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
		_preview_cam.position = Vector3(0.0, 0.92, 2.85)
		_preview_cam.look_at(Vector3(0.0, 0.62, 0.0), Vector3.UP)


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
		StarlightThemeHelper.style_game_button(b, "selected" if pid == _selected_preset_key else "royal", "", 16, 9)
	for hkey: String in _hair_buttons.keys():
		var hb: Button = _hair_buttons[hkey] as Button
		StarlightThemeHelper.style_game_button(hb, "selected" if hkey == _selected_hair_hex else "royal", "", 18, 9)
	for akey: String in _head_acc_buttons.keys():
		var ab: Button = _head_acc_buttons[akey] as Button
		StarlightThemeHelper.style_game_button(ab, "selected" if akey == _selected_head_acc else "royal", "", 16, 8)
	for bkey: String in _back_acc_buttons.keys():
		var bb: Button = _back_acc_buttons[bkey] as Button
		StarlightThemeHelper.style_game_button(bb, "selected" if bkey == _selected_back_acc else "royal", "", 16, 8)
	for elv: int in _enhance_buttons.keys():
		var eb: Button = _enhance_buttons[elv] as Button
		StarlightThemeHelper.style_game_button(eb, "selected" if elv == _selected_enhance_lv else "royal", "", 16, 8)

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
	var job_icons: Dictionary = {"fighter": "sword", "rogue": "dagger", "mage": "staff"}
	for jid: String in _job_buttons.keys():
		var b: Button = _job_buttons[jid] as Button
		StarlightThemeHelper.style_game_button(b, "selected" if jid == _selected_job else "royal", String(job_icons.get(jid, "sword")), 26, 12)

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
