extends RefCounted
class_name MapBoundaryBuilder

const WATER_SHADER: Shader = preload("res://assets/materials/stylized_water.gdshader")


## Adds 4 invisible solid boundary walls (StaticBody3D, height 16m) around the playable square
## so the player can NEVER fall off the terrain edge or cross forbidden ocean/cliffs.
static func build_perimeter_colliders(parent: Node3D, half_extent: float, wall_height: float = 16.0, custom_bounds: Dictionary = {}) -> StaticBody3D:
	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = "MapBoundaryColliders"
	sb.collision_layer = 1
	parent.add_child(sb)

	var min_x: float = float(custom_bounds.get("min_x", -half_extent))
	var max_x: float = float(custom_bounds.get("max_x", half_extent))
	var min_z: float = float(custom_bounds.get("min_z", -half_extent))
	var max_z: float = float(custom_bounds.get("max_z", half_extent))
	var span_x: float = (max_x - min_x) + 8.0
	var span_z: float = (max_z - min_z) + 8.0
	var mid_x: float = (min_x + max_x) * 0.5
	var mid_z: float = (min_z + max_z) * 0.5

	var defs: Array[Dictionary] = [
		{"pos": Vector3(mid_x, wall_height * 0.5, min_z - 1.5), "size": Vector3(span_x, wall_height, 3.0)}, # North
		{"pos": Vector3(mid_x, wall_height * 0.5, max_z + 1.5), "size": Vector3(span_x, wall_height, 3.0)}, # South
		{"pos": Vector3(min_x - 1.5, wall_height * 0.5, mid_z), "size": Vector3(3.0, wall_height, span_z)}, # West
		{"pos": Vector3(max_x + 1.5, wall_height * 0.5, mid_z), "size": Vector3(3.0, wall_height, span_z)}, # East
	]
	for d: Dictionary in defs:
		var cs: CollisionShape3D = CollisionShape3D.new()
		var bx: BoxShape3D = BoxShape3D.new()
		bx.size = d["size"] as Vector3
		cs.shape = bx
		cs.position = d["pos"] as Vector3
		sb.add_child(cs)
	return sb


## Builds an organic multi-tiered ring of towering rocky cliffs & mountain ridges around map borders.
## sides: subset of ["N", "S", "W", "E"]
static func build_cliff_ring(
	parent: Node3D,
	map_size: float,
	sides: Array[String] = ["N", "S", "W", "E"],
	cliff_color: Color = Color("#626D7A"),
	cap_color: Color = Color("#467E44"),
	height_min: float = 12.0,
	height_max: float = 20.0,
	seed_val: int = 777,
	gate_gaps: Array[Dictionary] = []
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "CliffBoundaryRing"
	parent.add_child(root)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val
	var half: float = map_size * 0.5

	# Build a single smooth organic mountain-ridge mound mesh with soft vertex-color rock->moss blend
	var hill_mat: StandardMaterial3D = StandardMaterial3D.new()
	hill_mat.vertex_color_use_as_albedo = true
	hill_mat.roughness = 0.88

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: int = 8
	var segs_r: int = 16
	var ring_verts: Array = []
	for r_i: int in range(rings + 1):
		var v_t: float = float(r_i) / float(rings) # 0 = wide base, 1 = rounded summit
		var y: float = sin(v_t * PI * 0.5) * 1.45
		var rad: float = cos(v_t * PI * 0.5)
		var row: Array[Dictionary] = []
		for s_i: int in range(segs_r):
			var ang: float = float(s_i) * TAU / float(segs_r)
			# Subtle organic rock lobe irregularity (no perfect spheres!)
			var lobe: float = 1.0 + 0.14 * sin(ang * 3.0 + v_t * 2.1) + 0.08 * cos(ang * 5.0 - v_t * 1.7)
			var vx: float = cos(ang) * rad * lobe
			var vz: float = sin(ang) * rad * lobe
			var col: Color = cliff_color.lerp(cap_color, smoothstep(0.45, 0.85, v_t))
			row.append({"pos": Vector3(vx, y, vz), "col": col})
		ring_verts.append(row)

	for r_i: int in range(rings):
		var row0: Array = ring_verts[r_i]
		var row1: Array = ring_verts[r_i + 1]
		for s_i: int in range(segs_r):
			var s_n: int = (s_i + 1) % segs_r
			var a: Dictionary = row0[s_i]
			var b: Dictionary = row0[s_n]
			var c: Dictionary = row1[s_n]
			var d: Dictionary = row1[s_i]
			st.set_color(a["col"]); st.add_vertex(a["pos"])
			st.set_color(c["col"]); st.add_vertex(c["pos"])
			st.set_color(b["col"]); st.add_vertex(b["pos"])
			st.set_color(a["col"]); st.add_vertex(a["pos"])
			st.set_color(d["col"]); st.add_vertex(d["pos"])
			st.set_color(c["col"]); st.add_vertex(c["pos"])
	st.index()
	st.generate_normals()
	var rock_mesh: ArrayMesh = st.commit()
	rock_mesh.surface_set_material(0, hill_mat)

	var body_xforms: Array[Transform3D] = []

	for side: String in sides:
		var steps: int = int(ceil(map_size / 8.5)) + 3
		for tier: int in range(2): # Inner slope tier + outer towering ridge tier
			var out_off: float = -1.0 + float(tier) * 11.0
			for i: int in range(steps):
				var t: float = -1.10 + (float(i) / float(maxi(1, steps - 1))) * 2.20
				var coord: float = t * half
				var px: float = 0.0
				var pz: float = 0.0
				match side:
					"N":
						px = coord
						pz = -(half + out_off)
					"S":
						px = coord
						pz = (half + out_off)
					"W":
						px = -(half + out_off)
						pz = coord
					"E":
						px = (half + out_off)
						pz = coord

				if _is_in_gate_gap(Vector2(px, pz), gate_gaps):
					continue

				var h: float = rng.randf_range(height_min, height_max) * (0.68 if tier == 0 else 1.25)
				var rad_x: float = rng.randf_range(9.5, 16.0)
				var rad_z: float = rng.randf_range(9.5, 16.0)
				var rot_y: float = rng.randf_range(0.0, TAU)
				var b: Basis = Basis(Vector3.UP, rot_y).scaled(Vector3(rad_x, h * 0.72, rad_z))
				body_xforms.append(Transform3D(b, Vector3(px, -1.8, pz)))

	_attach_mm(root, "CliffRocksMM", rock_mesh, body_xforms)
	return root


## Builds a massive 600m x 600m animated ocean stretching to the horizon + coastal reef boulders & wooden fence railing.
static func build_ocean_horizon(
	parent: Node3D,
	water_y: float = -0.38,
	shallow_col: Color = Color("#2ED2FA"),
	deep_col: Color = Color("#1364AD"),
	shore_side: String = "S",
	shore_coord: float = 48.0,
	fence_span: float = 140.0
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "OceanHorizonBoundary"
	parent.add_child(root)

	var wmi: MeshInstance3D = MeshInstance3D.new()
	wmi.name = "EndlessOceanMesh"
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(640.0, 640.0)
	pm.subdivide_width = 48
	pm.subdivide_depth = 48

	var wmat: ShaderMaterial = ShaderMaterial.new()
	wmat.shader = WATER_SHADER
	wmat.set_shader_parameter("shallow_color", shallow_col)
	wmat.set_shader_parameter("deep_color", deep_col)
	wmat.set_shader_parameter("wave_speed", 0.95)
	wmat.set_shader_parameter("wave_scale", 0.28)
	wmat.set_shader_parameter("alpha_val", 0.94)
	pm.material = wmat
	wmi.mesh = pm

	var offset_v: Vector3 = Vector3(0.0, water_y, 0.0)
	match shore_side:
		"S": offset_v.z = shore_coord + 305.0
		"N": offset_v.z = shore_coord - 305.0
		"W": offset_v.x = shore_coord - 305.0
		"E": offset_v.x = shore_coord + 305.0
	wmi.position = offset_v
	root.add_child(wmi)

	# Coastal wooden pier railing posts along the shoreline so players clearly see the impassable sea edge
	var wood_mat: StandardMaterial3D = StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#8C5D32")
	wood_mat.roughness = 0.72
	var post_m: CylinderMesh = CylinderMesh.new()
	post_m.top_radius = 0.14
	post_m.bottom_radius = 0.16
	post_m.height = 1.45
	post_m.material = wood_mat

	var post_xforms: Array[Transform3D] = []
	var n_posts: int = int(floor(fence_span / 5.5))
	for i: int in range(n_posts + 1):
		var c: float = -fence_span * 0.5 + float(i) * (fence_span / float(maxi(1, n_posts)))
		var pos: Vector3 = Vector3(c, 0.65, shore_coord - 1.5)
		if shore_side == "N":
			pos = Vector3(c, 0.65, shore_coord + 1.5)
		elif shore_side == "W":
			pos = Vector3(shore_coord + 1.5, 0.65, c)
		elif shore_side == "E":
			pos = Vector3(shore_coord - 1.5, 0.65, c)
		post_xforms.append(Transform3D(Basis.IDENTITY, pos))
	_attach_mm(root, "ShorePostsMM", post_m, post_xforms)

	return root


## Builds towering fortified castle/town perimeter walls with watchtowers & clean openings at portal gates.
static func build_castle_wall_ring(
	parent: Node3D,
	map_size: float,
	sides: Array[String] = ["N", "W", "E"],
	gate_gaps: Array[Dictionary] = [],
	wall_color: Color = Color("#AEB6C2"),
	roof_color: Color = Color("#3478D6"),
	wall_height: float = 8.5
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "CastleWallBoundary"
	parent.add_child(root)

	var half: float = map_size * 0.5 - 6.0
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = wall_color
	stone_mat.roughness = 0.72
	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = roof_color
	trim_mat.roughness = 0.58

	var wall_seg: BoxMesh = BoxMesh.new()
	wall_seg.size = Vector3(10.2, wall_height, 2.4)
	wall_seg.material = stone_mat

	var tower_m: CylinderMesh = CylinderMesh.new()
	tower_m.radial_segments = 12
	tower_m.top_radius = 2.6
	tower_m.bottom_radius = 2.9
	tower_m.height = wall_height + 4.2
	tower_m.material = stone_mat

	var cone_m: CylinderMesh = CylinderMesh.new()
	cone_m.radial_segments = 12
	cone_m.top_radius = 0.25
	cone_m.bottom_radius = 3.35
	cone_m.height = 4.0
	cone_m.material = trim_mat

	var wall_xforms: Array[Transform3D] = []
	var tower_xforms: Array[Transform3D] = []
	var roof_xforms: Array[Transform3D] = []

	for side: String in sides:
		var seg_count: int = int(ceil((half * 2.0) / 10.0))
		for i: int in range(seg_count + 1):
			var coord: float = -half + float(i) * ((half * 2.0) / float(maxi(1, seg_count)))
			var px: float = 0.0
			var pz: float = 0.0
			var rot_y: float = 0.0
			match side:
				"N": px = coord; pz = -half; rot_y = 0.0
				"S": px = coord; pz = half;  rot_y = 0.0
				"W": px = -half; pz = coord; rot_y = PI * 0.5
				"E": px = half;  pz = coord; rot_y = PI * 0.5

			if _is_in_gate_gap(Vector2(px, pz), gate_gaps):
				continue

			if i % 3 == 0 or i == seg_count:
				tower_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px, (wall_height + 4.2) * 0.5 - 0.5, pz)))
				roof_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px, wall_height + 5.2, pz)))
			wall_xforms.append(Transform3D(Basis(Vector3.UP, rot_y), Vector3(px, wall_height * 0.5 - 0.5, pz)))

	_attach_mm(root, "CastleWallSegsMM", wall_seg, wall_xforms)
	_attach_mm(root, "CastleTowersMM", tower_m, tower_xforms)
	_attach_mm(root, "CastleTowerRoofsMM", cone_m, roof_xforms)
	return root


## Builds a 360-degree enclosed subterranean dungeon / cavern stone perimeter (high walls + outer rock rim).
static func build_cavern_walls(
	parent: Node3D,
	map_size: float,
	wall_color: Color = Color("#2C3B48"),
	accent_color: Color = Color("#1F2B35"),
	wall_height: float = 16.0,
	seed_val: int = 999
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "CavernBoundaryWalls"
	parent.add_child(root)

	# Solid enclosed rocky cliff wall ring around all 4 sides + high stone cornice rim
	build_cliff_ring(root, map_size - 6.0, ["N", "S", "W", "E"], wall_color, accent_color, wall_height, wall_height + 6.0, seed_val)
	return root


## Builds a cosmic sky-temple balustrade + shimmering translucent rune energy barrier + endless cloud sea below.
static func build_astral_barrier(
	parent: Node3D,
	map_size: float,
	barrier_color: Color = Color("#C084FC"),
	cloud_color: Color = Color("#341C58")
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "AstralBarrierBoundary"
	parent.add_child(root)

	var half: float = map_size * 0.5 - 5.0
	var bar_mat: StandardMaterial3D = StandardMaterial3D.new()
	bar_mat.albedo_color = Color(barrier_color.r, barrier_color.g, barrier_color.b, 0.24)
	bar_mat.emission_enabled = true
	bar_mat.emission = barrier_color
	bar_mat.emission_energy_multiplier = 1.6
	bar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bar_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var pillar_mat: StandardMaterial3D = StandardMaterial3D.new()
	pillar_mat.albedo_color = Color("#9F96B8")
	pillar_mat.roughness = 0.55
	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#FFD859")
	gold_mat.metallic = 0.8
	gold_mat.roughness = 0.24

	# 4 shimmering rune energy walls
	var span: float = half * 2.0
	var walls: Array[Dictionary] = [
		{"pos": Vector3(0, 3.2, -half), "size": Vector3(span, 6.4, 0.18)},
		{"pos": Vector3(0, 3.2, half),  "size": Vector3(span, 6.4, 0.18)},
		{"pos": Vector3(-half, 3.2, 0), "size": Vector3(0.18, 6.4, span)},
		{"pos": Vector3(half, 3.2, 0),  "size": Vector3(0.18, 6.4, span)},
	]
	for w: Dictionary in walls:
		var mi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = w["size"] as Vector3
		bm.material = bar_mat
		mi.mesh = bm
		mi.position = w["pos"] as Vector3
		root.add_child(mi)

	# Perimeter astral pillars with glowing gold orbs
	var pil_m: CylinderMesh = CylinderMesh.new()
	pil_m.top_radius = 0.55; pil_m.bottom_radius = 0.72; pil_m.height = 7.2; pil_m.material = pillar_mat
	var orb_m: SphereMesh = SphereMesh.new()
	orb_m.radius = 0.52; orb_m.height = 1.04; orb_m.material = gold_mat

	var pxforms: Array[Transform3D] = []
	var oxforms: Array[Transform3D] = []
	var cnt: int = int(ceil(span / 14.0))
	for side: String in ["N", "S", "W", "E"]:
		for i: int in range(cnt + 1):
			var c: float = -half + float(i) * (span / float(maxi(1, cnt)))
			var pos: Vector3 = Vector3(c, 3.6, -half) if side == "N" else (
				Vector3(c, 3.6, half) if side == "S" else (
				Vector3(-half, 3.6, c) if side == "W" else Vector3(half, 3.6, c)
			))
			pxforms.append(Transform3D(Basis.IDENTITY, pos))
			oxforms.append(Transform3D(Basis.IDENTITY, Vector3(pos.x, 7.6, pos.z)))
	_attach_mm(root, "AstralPillarsMM", pil_m, pxforms)
	_attach_mm(root, "AstralOrbsMM", orb_m, oxforms)

	# Vast 640x640 cosmic cloud sea beneath the floating sanctum
	var cmi: MeshInstance3D = MeshInstance3D.new()
	var cpm: PlaneMesh = PlaneMesh.new()
	cpm.size = Vector2(640.0, 640.0)
	var cmat: ShaderMaterial = ShaderMaterial.new()
	cmat.shader = WATER_SHADER
	cmat.set_shader_parameter("shallow_color", barrier_color * 0.75)
	cmat.set_shader_parameter("deep_color", cloud_color)
	cmat.set_shader_parameter("foam_color", Color("#FFE8A3"))
	cmat.set_shader_parameter("wave_speed", 0.35)
	cmat.set_shader_parameter("wave_scale", 0.14)
	cmat.set_shader_parameter("alpha_val", 0.92)
	cpm.material = cmat
	cmi.mesh = cpm
	cmi.position = Vector3(0.0, -4.5, 0.0)
	root.add_child(cmi)
	return root


static func _is_in_gate_gap(pt: Vector2, gate_gaps: Array[Dictionary]) -> bool:
	for g: Dictionary in gate_gaps:
		var c: Vector2 = g["xz"] as Vector2
		var r: float = float(g.get("r", 10.0))
		if pt.distance_to(c) < r:
			return true
	return false


static func _attach_mm(parent: Node3D, node_name: String, mesh: Mesh, xforms: Array[Transform3D]) -> void:
	if xforms.is_empty():
		return
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = node_name
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i: int in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	mmi.multimesh = mm
	parent.add_child(mmi)
