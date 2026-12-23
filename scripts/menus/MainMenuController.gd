extends Control
class_name MainMenuController

const CHAR_CREATE_SCENE: String = "res://scenes/menus/CharacterCreation.tscn"
const MAIN_GAME_SCENE: String = "res://scenes/main/Main.tscn"
const SETTINGS_MODAL_SCENE: String = "res://scenes/ui/SettingsModal.tscn"
const STORE_MODAL_SCENE: String = "res://scenes/ui/StoreModal.tscn"

var _continue_btn: Button
var _preview_lbl: Label
var _confirm_dialog: ConfirmationDialog
var _diorama_cam: Camera3D
var _orbit_angle: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_3d_diorama()
	_build_menu_ui()
	_refresh_save_state()
	AudioManager.play_zone_bgm("MainMenu")


func _process(delta: float) -> void:
	if _diorama_cam != null:
		_orbit_angle += delta * 0.14
		var r: float = 11.5
		_diorama_cam.position = Vector3(sin(_orbit_angle) * r, 4.8, cos(_orbit_angle) * r)
		_diorama_cam.look_at(Vector3(0.0, 1.5, 0.0), Vector3.UP)


func _build_3d_diorama() -> void:
	var svc: SubViewportContainer = SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)

	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)

	var world_root: Node3D = Node3D.new()
	world_root.name = "DioramaWorld"
	vp.add_child(world_root)

	# Bright pastel sky + sunlight
	var env: WorldEnvironment = WorldEnvironment.new()
	var e: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#3D98E0")
	sky_mat.sky_horizon_color = Color("#B7E4FA")
	sky_mat.ground_bottom_color = Color("#5CA663")
	sky_mat.ground_horizon_color = Color("#9FD89E")
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.75
	env.environment = e
	world_root.add_child(env)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	sun.light_energy = 1.35
	sun.light_color = Color("#FFF4DE")
	world_root.add_child(sun)

	# Grass ground plane
	var ground: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	gmat.albedo_color = Color("#6EC46E")
	gmat.roughness = 0.85
	plane.material = gmat
	ground.mesh = plane
	world_root.add_child(ground)

	# Spawn curated 3D town & forest diorama props (upgraded with ready v3.0 assets!)
	_spawn_model(world_root, "res://assets/models/env_town/Houses_FirstAge_1_Level1.gltf", Vector3(-3.5, 0.0, -3.0), Vector3(0.0, 35.0, 0.0), 1.4)
	_spawn_model(world_root, "res://assets/models/env_town/Windmill_FirstAge.gltf", Vector3(4.2, 0.0, -4.2), Vector3(0.0, -25.0, 0.0), 1.35)
	_spawn_model(world_root, "res://assets/models/env_town/town_well.glb", Vector3(-2.8, 0.0, 1.8), Vector3.ZERO, 0.85)
	_spawn_model(world_root, "res://assets/models/env_town/town_banner_2017.glb", Vector3(2.8, 0.0, -2.0), Vector3(0.0, -20.0, 0.0), 1.1)
	_spawn_model(world_root, "res://assets/models/env_town/training_dummy.glb", Vector3(-4.6, 0.0, 0.4), Vector3(0.0, 50.0, 0.0), 1.0)
	_spawn_model(world_root, "res://assets/models/env_ruins/animated_chest.glb", Vector3(-1.4, 0.0, -0.9), Vector3(0.0, 28.0, 0.0), 0.8)
	_spawn_model(world_root, "res://assets/models/env_nature/commontree_1.glb", Vector3(-6.2, 0.0, 1.5), Vector3.ZERO, 1.2)
	_spawn_model(world_root, "res://assets/models/env_nature/birchtree_1.glb", Vector3(6.0, 0.0, 2.0), Vector3.ZERO, 1.25)
	_spawn_model(world_root, "res://assets/models/env_nature/flowers.glb", Vector3(-1.2, 0.0, 2.2), Vector3.ZERO, 1.3)
	_spawn_model(world_root, "res://assets/models/env_nature/flowers.glb", Vector3(2.1, 0.0, 1.8), Vector3(0.0, 90.0, 0.0), 1.2)

	# Hero + Starlight Bird + Starlight Pegasus Mount in the diorama!
	var hero: Node3D = _spawn_model(world_root, "res://assets/models/characters/player_fighter_m.glb", Vector3(0.0, 0.0, 0.5), Vector3(0.0, 15.0, 0.0), 1.0)
	_play_first_anim(hero, "Idle")
	var bird: Node3D = _spawn_model(world_root, "res://assets/models/pets/pet_bird_t1.glb", Vector3(-1.2, 0.0, 1.1), Vector3(0.0, 28.0, 0.0), 1.0)
	_play_first_anim(bird, "Idle")
	var peg: Node3D = _spawn_model(world_root, "res://assets/models/pets/pet_pegasus_t2.glb", Vector3(2.1, 0.0, 0.9), Vector3(0.0, -35.0, 0.0), 1.0)
	_play_first_anim(peg, "Idle")

	_diorama_cam = Camera3D.new()
	_diorama_cam.fov = 48.0
	_diorama_cam.position = Vector3(0.0, 4.8, 11.5)
	world_root.add_child(_diorama_cam)
	_diorama_cam.look_at(Vector3(0.0, 1.5, 0.0), Vector3.UP)


func _spawn_model(parent: Node3D, path: String, pos: Vector3, rot_deg: Vector3, scale_f: float) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed: Resource = load(path)
	if packed is PackedScene:
		var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
		if inst != null:
			inst.position = pos
			inst.rotation_degrees = rot_deg
			inst.scale = Vector3.ONE * scale_f
			parent.add_child(inst)
			return inst
	return null


func _play_first_anim(root_node: Node3D, anim_name: String) -> void:
	if root_node == null:
		return
	var ap: AnimationPlayer = root_node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null and ap.has_animation(anim_name):
		var anim: Animation = ap.get_animation(anim_name)
		anim.loop_mode = Animation.LOOP_LINEAR
		ap.play(anim_name)


func _build_menu_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	# Official Starlight Tales Title Logo (transparent floating crest, fallback to horizontal banner or text)
	var official_logo_path: String = "res://assets/ui/logo/starlight_tales_logo.png"
	var banner_logo_path: String = "res://assets/ui/logo_starlight.png"
	if ResourceLoader.exists(official_logo_path):
		var logo_tex: TextureRect = TextureRect.new()
		logo_tex.texture = load(official_logo_path) as Texture2D
		logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_tex.custom_minimum_size = Vector2(360, 230)
		logo_tex.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		vbox.add_child(logo_tex)
	elif ResourceLoader.exists(banner_logo_path):
		var title_box: PanelContainer = PanelContainer.new()
		title_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		title_box.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color(0.11, 0.25, 0.45, 0.84), StarlightThemeHelper.GOLD_BRIGHT, 16, 3, 12))
		vbox.add_child(title_box)
		var logo_tex: TextureRect = TextureRect.new()
		logo_tex.texture = load(banner_logo_path) as Texture2D
		logo_tex.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_tex.custom_minimum_size = Vector2(460, 118)
		title_box.add_child(logo_tex)
	else:
		var title_box: PanelContainer = PanelContainer.new()
		title_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		title_box.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(Color(0.11, 0.25, 0.45, 0.84), StarlightThemeHelper.GOLD_BRIGHT, 16, 3, 12))
		vbox.add_child(title_box)
		var tv: VBoxContainer = VBoxContainer.new()
		title_box.add_child(tv)
		var title: Label = Label.new()
		title.text = "STARLIGHT TALES"
		title.add_theme_font_size_override("font_size", 42)
		title.add_theme_color_override("font_color", StarlightThemeHelper.GOLD_BRIGHT)
		tv.add_child(title)

	# Menu Card (5 Vertical Buttons — Starlight Astral Royal Midnight Glass)
	var menu_panel: PanelContainer = PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(336, 0)
	menu_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_panel_style(StarlightThemeHelper.ROYAL_SURFACE, StarlightThemeHelper.GOLD_BORDER, 14, 2, 16))
	vbox.add_child(menu_panel)

	var mv: VBoxContainer = VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	menu_panel.add_child(mv)

	_continue_btn = Button.new()
	_continue_btn.text = "Lanjutkan Petualangan"
	_continue_btn.custom_minimum_size = Vector2(296, 46)
	StarlightThemeHelper.style_button(_continue_btn, StarlightThemeHelper.CTA_GREEN, StarlightThemeHelper.CTA_GREEN_HOVER, StarlightThemeHelper.GOLD_BORDER)
	_continue_btn.pressed.connect(_on_continue_pressed)
	mv.add_child(_continue_btn)

	_preview_lbl = Label.new()
	_preview_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_lbl.add_theme_font_size_override("font_size", 12)
	_preview_lbl.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	mv.add_child(_preview_lbl)

	var new_btn: Button = Button.new()
	new_btn.text = "Mulai Baru (New Game)"
	new_btn.custom_minimum_size = Vector2(296, 44)
	StarlightThemeHelper.style_button(new_btn, StarlightThemeHelper.SKY_PRIMARY, Color("#3C88DB"), StarlightThemeHelper.CRYSTAL_CYAN)
	new_btn.pressed.connect(_on_new_game_pressed)
	mv.add_child(new_btn)

	var store_btn: Button = Button.new()
	store_btn.text = "Starlight Store"
	store_btn.custom_minimum_size = Vector2(296, 42)
	StarlightThemeHelper.style_button(store_btn, StarlightThemeHelper.GOLD_BORDER, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.GOLD_BRIGHT, StarlightThemeHelper.INK_DARK)
	store_btn.pressed.connect(_on_store_pressed)
	mv.add_child(store_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "Pengaturan (Settings)"
	settings_btn.custom_minimum_size = Vector2(296, 42)
	StarlightThemeHelper.style_button(settings_btn, StarlightThemeHelper.ROYAL_CARD, Color("#243E73"), StarlightThemeHelper.GOLD_BORDER)
	settings_btn.pressed.connect(_on_settings_pressed)
	mv.add_child(settings_btn)

	var exit_btn: Button = Button.new()
	exit_btn.text = "Keluar (Exit)"
	exit_btn.custom_minimum_size = Vector2(296, 40)
	StarlightThemeHelper.style_button(exit_btn, Color("#8E2C3B"), Color("#B33A4D"), Color("#E87A88"))
	exit_btn.pressed.connect(_on_exit_pressed)
	mv.add_child(exit_btn)

	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.title = "Mulai Petualangan Baru?"
	_confirm_dialog.dialog_text = "Data save yang ada akan ditimpa saat karakter baru mulai bermain. Lanjutkan ke Pembuatan Karakter?"
	_confirm_dialog.confirmed.connect(_go_to_char_creation)
	add_child(_confirm_dialog)


func _refresh_save_state() -> void:
	var has_save: bool = SaveManager.has_save_file()
	_continue_btn.disabled = not has_save
	if has_save:
		var pv: Dictionary = SaveManager.get_save_preview()
		var job_data: JobData = DataRegistry.get_job(String(pv.get("job_id", "fighter")))
		var jname: String = job_data.display_name if job_data != null else String(pv.get("job_id", "Fighter"))
		_preview_lbl.text = "%s • Lv.%d %s • %s" % [pv.get("name", "Hero"), int(pv.get("level", 1)), jname, pv.get("zone", "StarlightForest")]
		_preview_lbl.visible = true
	else:
		_preview_lbl.text = "Belum ada data simpanan"
		_preview_lbl.visible = true


func _on_continue_pressed() -> void:
	AudioManager.play_sfx_id("ui_click")
	if SaveManager.load_game():
		get_tree().change_scene_to_file(MAIN_GAME_SCENE)


func _on_new_game_pressed() -> void:
	AudioManager.play_sfx_id("ui_click")
	if SaveManager.has_save_file():
		_confirm_dialog.popup_centered()
	else:
		_go_to_char_creation()


func _go_to_char_creation() -> void:
	get_tree().change_scene_to_file(CHAR_CREATE_SCENE)


func _on_store_pressed() -> void:
	AudioManager.play_sfx_id("ui_click")
	var modal: Node = (load(STORE_MODAL_SCENE) as PackedScene).instantiate()
	add_child(modal)


func _on_settings_pressed() -> void:
	AudioManager.play_sfx_id("ui_click")
	var modal: Node = (load(SETTINGS_MODAL_SCENE) as PackedScene).instantiate()
	add_child(modal)


func _on_exit_pressed() -> void:
	get_tree().quit()
