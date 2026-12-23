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
var _hero_applier: CharacterAppearanceApplier
var _sparkles_root: Node3D
var _sparkle_nodes: Array[Node3D] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_3d_diorama()
	_build_menu_ui()
	_refresh_save_state()
	AudioManager.play_zone_bgm("MainMenu")


func _process(delta: float) -> void:
	_orbit_angle += delta * 0.28
	if _diorama_cam != null:
		# Smooth cinematic slow-pan across SunnyHarbor Plaza while keeping Hero + Pets framed on the right!
		var sway_x: float = sin(_orbit_angle) * 0.72
		var sway_y: float = sin(_orbit_angle * 0.7) * 0.10
		_diorama_cam.position = Vector3(0.35 + sway_x, 1.55 + sway_y, 20.8)
		_diorama_cam.look_at(Vector3(0.45, 1.48, -8.0), Vector3.UP)
	for i: int in range(_sparkle_nodes.size()):
		var sp: Node3D = _sparkle_nodes[i]
		if is_instance_valid(sp):
			sp.position.y += sin(_orbit_angle * 2.2 + float(i) * 1.1) * delta * 0.16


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

	# Load the REAL polished SunnyHarbor 3D city scene directly as the living Main Menu backdrop!
	var city_path: String = "res://scenes/maps/SunnyHarbor.tscn"
	if ResourceLoader.exists(city_path):
		var city_ps: PackedScene = load(city_path) as PackedScene
		if city_ps != null:
			var city_inst: Node3D = city_ps.instantiate() as Node3D
			world_root.add_child(city_inst)

	# Place Hero Chibi (from saved character if available) + Starlight Bird + Starlight Pegasus cleanly on SunnyHarbor Plaza right-foreground!
	var hero_stage: Node3D = Node3D.new()
	hero_stage.name = "MenuHeroStage"
	hero_stage.position = Vector3(1.85, 0.04, 15.5)
	hero_stage.rotation_degrees = Vector3(0.0, -18.0, 0.0)
	world_root.add_child(hero_stage)

	_hero_applier = CharacterAppearanceApplier.new()
	world_root.add_child(_hero_applier)
	var hero_job: String = "fighter"
	var hero_app: Dictionary = {"gender": "male", "preset_id": "vroid_chibi", "weapon_enhance": 5}
	if SaveManager.has_save_file():
		var pv: Dictionary = SaveManager.get_save_preview()
		var pj: String = String(pv.get("job_id", "fighter"))
		if DataRegistry.get_job(pj) != null:
			hero_job = pj
	_hero_applier.apply_to_root(hero_stage, hero_job, hero_app)
	_hero_applier.play_animation("Idle", true)

	var bird: Node3D = _spawn_model(world_root, "res://assets/models/pets/pet_bird_t1.glb", Vector3(0.82, 0.04, 16.05), Vector3(0.0, 18.0, 0.0), 1.0)
	_play_first_anim(bird, "Idle")
	var peg: Node3D = _spawn_model(world_root, "res://assets/models/pets/pet_pegasus_t2.glb", Vector3(3.15, 0.04, 15.15), Vector3(0.0, -32.0, 0.0), 1.0)
	_play_first_anim(peg, "Idle")

	# Soft floating Starlight golden dust sparkles around Hero & Pets
	_sparkles_root = Node3D.new()
	world_root.add_child(_sparkles_root)
	var sp_mesh: SphereMesh = SphereMesh.new()
	sp_mesh.radius = 0.042
	sp_mesh.height = 0.084
	var sp_mat: StandardMaterial3D = StandardMaterial3D.new()
	sp_mat.albedo_color = Color("#FFE885")
	sp_mat.emission_enabled = true
	sp_mat.emission = Color("#FFD859")
	sp_mat.emission_energy_multiplier = 2.4
	sp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sp_mesh.material = sp_mat
	var sp_offsets: Array[Vector3] = [
		Vector3(0.35, 1.35, 15.6), Vector3(1.35, 2.05, 14.9), Vector3(2.65, 1.85, 15.9),
		Vector3(3.65, 2.35, 14.7), Vector3(1.75, 2.45, 14.5), Vector3(2.95, 1.15, 16.1),
		Vector3(-0.05, 2.15, 14.4), Vector3(4.05, 1.65, 15.4),
	]
	for p: Vector3 in sp_offsets:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = sp_mesh
		mi.position = p
		_sparkles_root.add_child(mi)
		_sparkle_nodes.append(mi)

	_diorama_cam = Camera3D.new()
	_diorama_cam.fov = 42.0
	_diorama_cam.far = 260.0
	_diorama_cam.position = Vector3(0.35, 1.55, 20.8)
	world_root.add_child(_diorama_cam)
	_diorama_cam.look_at(Vector3(0.45, 1.48, -8.0), Vector3.UP)
	_diorama_cam.current = true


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
	# Smooth Midnight-Sapphire left vignette so the Logo & Menu Card stand out cleanly over SunnyHarbor!
	add_child(StarlightThemeHelper.make_left_vignette(580))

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

	# Menu Card (Starlight Royal Crest — Sculpted RPG Panel + Medallion Icons, Zero Rainbow!)
	var menu_panel: PanelContainer = PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(348, 0)
	menu_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu_panel.add_theme_stylebox_override("panel", StarlightThemeHelper.make_rpg_window_style(14))
	vbox.add_child(menu_panel)

	var mv: VBoxContainer = VBoxContainer.new()
	mv.add_theme_constant_override("separation", 9)
	menu_panel.add_child(mv)

	var ribbon: PanelContainer = StarlightThemeHelper.make_ribbon_header("Menu Petualang", "menu")
	mv.add_child(ribbon)

	_continue_btn = Button.new()
	_continue_btn.text = "Lanjutkan Petualangan"
	_continue_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_continue_btn.custom_minimum_size = Vector2(312, 46)
	_continue_btn.add_theme_font_size_override("font_size", 15)
	StarlightThemeHelper.style_game_button(_continue_btn, "hero", "play", 28, 13)
	_continue_btn.pressed.connect(_on_continue_pressed)
	mv.add_child(_continue_btn)

	_preview_lbl = Label.new()
	_preview_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_lbl.add_theme_font_size_override("font_size", 12)
	_preview_lbl.add_theme_color_override("font_color", StarlightThemeHelper.CRYSTAL_CYAN)
	mv.add_child(_preview_lbl)

	var new_btn: Button = Button.new()
	new_btn.text = "Mulai Baru (Buat Karakter)"
	new_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	new_btn.custom_minimum_size = Vector2(312, 43)
	new_btn.add_theme_font_size_override("font_size", 14)
	StarlightThemeHelper.style_game_button(new_btn, "royal", "new_game", 26, 12)
	new_btn.pressed.connect(_on_new_game_pressed)
	mv.add_child(new_btn)

	var store_btn: Button = Button.new()
	store_btn.text = "Starlight Store"
	store_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	store_btn.custom_minimum_size = Vector2(312, 42)
	store_btn.add_theme_font_size_override("font_size", 14)
	StarlightThemeHelper.style_game_button(store_btn, "royal", "store", 26, 12)
	store_btn.pressed.connect(_on_store_pressed)
	mv.add_child(store_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "Pengaturan"
	settings_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	settings_btn.custom_minimum_size = Vector2(312, 42)
	settings_btn.add_theme_font_size_override("font_size", 14)
	StarlightThemeHelper.style_game_button(settings_btn, "royal", "settings", 26, 12)
	settings_btn.pressed.connect(_on_settings_pressed)
	mv.add_child(settings_btn)

	var div: ColorRect = ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = Color(0.85, 0.69, 0.35, 0.35)
	mv.add_child(div)

	var exit_btn: Button = Button.new()
	exit_btn.text = "Keluar dari Game"
	exit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	exit_btn.custom_minimum_size = Vector2(312, 40)
	exit_btn.add_theme_font_size_override("font_size", 14)
	StarlightThemeHelper.style_game_button(exit_btn, "exit", "exit", 24, 12)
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
