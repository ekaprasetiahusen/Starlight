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


## Builds a massive 640m x 640m animated ocean stretching to the horizon + coastal pier railings & flanking reef rocks.
static func build_ocean_horizon(
	parent: Node3D,
	water_y: float = -0.35,
	shallow_col: Color = Color("#2ED2FA"),
	deep_col: Color = Color("#1364AD"),
	shore_side: String = "S",
	shore_coord: float = 48.0,
	fence_span: float = 124.0,
	pier_gaps: Array[Dictionary] = []
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "OceanHorizonBoundary"
	parent.add_child(root)

	var wmi: MeshInstance3D = MeshInstance3D.new()
	wmi.name = "EndlessOceanMesh"
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(680.0, 680.0)
	pm.subdivide_width = 56
	pm.subdivide_depth = 56

	var wmat: ShaderMaterial = ShaderMaterial.new()
	wmat.shader = WATER_SHADER
	wmat.set_shader_parameter("shallow_color", shallow_col)
	wmat.set_shader_parameter("deep_color", deep_col)
	wmat.set_shader_parameter("wave_speed", 0.85)
	wmat.set_shader_parameter("wave_scale", 0.22)
	wmat.set_shader_parameter("alpha_val", 0.96)
	pm.material = wmat
	wmi.mesh = pm

	var offset_v: Vector3 = Vector3(0.0, water_y, 0.0)
	match shore_side:
		"S": offset_v.z = shore_coord + 325.0
		"N": offset_v.z = shore_coord - 325.0
		"W": offset_v.x = shore_coord - 325.0
		"E": offset_v.x = shore_coord + 325.0
	wmi.position = offset_v
	root.add_child(wmi)

	# Coastal wooden pier railing posts + double horizontal rails along the shoreline
	var wood_mat: StandardMaterial3D = StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#8D5B30")
	wood_mat.roughness = 0.72
	var cap_mat: StandardMaterial3D = StandardMaterial3D.new()
	cap_mat.albedo_color = Color("#D9B277")
	cap_mat.roughness = 0.58

	var post_m: CylinderMesh = CylinderMesh.new()
	post_m.top_radius = 0.13
	post_m.bottom_radius = 0.16
	post_m.height = 1.40
	post_m.material = wood_mat

	var post_cap: SphereMesh = SphereMesh.new()
	post_cap.radius = 0.16
	post_cap.height = 0.24
	post_cap.material = cap_mat

	var seg_step: float = 4.0
	var n_posts: int = int(floor(fence_span / seg_step))
	var actual_step: float = fence_span / float(maxi(1, n_posts))
	var rail_m: BoxMesh = BoxMesh.new()
	rail_m.size = Vector3(actual_step + 0.10, 0.13, 0.11)
	rail_m.material = wood_mat

	var post_xforms: Array[Transform3D] = []
	var cap_xforms: Array[Transform3D] = []
	var rail_xforms: Array[Transform3D] = []
	var is_ns: bool = (shore_side == "S" or shore_side == "N")
	var rail_rot: Basis = Basis.IDENTITY if is_ns else Basis(Vector3.UP, PI * 0.5)

	for i: int in range(n_posts + 1):
		var c: float = -fence_span * 0.5 + float(i) * actual_step
		var pos: Vector3 = Vector3(c, 0.60, shore_coord - 3.6)
		if shore_side == "N":
			pos = Vector3(c, 0.60, shore_coord + 3.6)
		elif shore_side == "W":
			pos = Vector3(shore_coord + 3.6, 0.60, c)
		elif shore_side == "E":
			pos = Vector3(shore_coord - 3.6, 0.60, c)
		if _is_in_gate_gap(Vector2(pos.x, pos.z), pier_gaps):
			continue
		post_xforms.append(Transform3D(Basis.IDENTITY, pos))
		cap_xforms.append(Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.72, 0.0)))

		if i < n_posts:
			var next_c: float = c + actual_step
			var mid_c: float = (c + next_c) * 0.5
			var mpos: Vector3 = Vector3(mid_c, 0.0, pos.z) if is_ns else Vector3(pos.x, 0.0, mid_c)
			var npos: Vector3 = Vector3(next_c, 0.0, pos.z) if is_ns else Vector3(pos.x, 0.0, next_c)
			if not _is_in_gate_gap(Vector2(mpos.x, mpos.z), pier_gaps) and not _is_in_gate_gap(Vector2(npos.x, npos.z), pier_gaps):
				rail_xforms.append(Transform3D(rail_rot, Vector3(mpos.x, 0.52, mpos.z)))
				rail_xforms.append(Transform3D(rail_rot, Vector3(mpos.x, 1.02, mpos.z)))

	_attach_mm(root, "ShorePostsMM", post_m, post_xforms)
	_attach_mm(root, "ShorePostCapsMM", post_cap, cap_xforms)
	_attach_mm(root, "ShoreRailsMM", rail_m, rail_xforms)

	# Coastal stone quay wall along the shoreline + flanking seaside reef headlands framing the horizon!
	var quay_mat: StandardMaterial3D = StandardMaterial3D.new()
	quay_mat.albedo_color = Color("#B7B2A6")
	quay_mat.roughness = 0.78
	var quay_m: BoxMesh = BoxMesh.new()
	quay_m.size = Vector3(fence_span + 16.0, 1.6, 3.2) if is_ns else Vector3(3.2, 1.6, fence_span + 16.0)
	quay_m.material = quay_mat
	var quay_mi: MeshInstance3D = MeshInstance3D.new()
	quay_mi.name = "HarborStoneQuay"
	quay_mi.mesh = quay_m
	match shore_side:
		"S": quay_mi.position = Vector3(0.0, -0.78, shore_coord - 3.6)
		"N": quay_mi.position = Vector3(0.0, -0.78, shore_coord + 3.6)
		"W": quay_mi.position = Vector3(shore_coord + 3.6, -0.78, 0.0)
		"E": quay_mi.position = Vector3(shore_coord - 3.6, -0.78, 0.0)
	root.add_child(quay_mi)

	# Smooth pastel reef boulders flanking the outer left/right edges of the harbor coast
	var reef_mat: StandardMaterial3D = StandardMaterial3D.new()
	reef_mat.albedo_color = Color("#7A8694")
	reef_mat.roughness = 0.85
	var reef_mesh: SphereMesh = SphereMesh.new()
	reef_mesh.radial_segments = 12
	reef_mesh.rings = 8
	reef_mesh.radius = 1.0
	reef_mesh.height = 1.6
	reef_mesh.material = reef_mat
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4042
	var reef_xforms: Array[Transform3D] = []
	for side_s: float in [-1.0, 1.0]:
		for k: int in range(12):
			var lat: float = side_s * (fence_span * 0.5 + 3.0 + float(k) * 5.2 + rng.randf_range(-1.5, 1.5))
			var sea_d: float = rng.randf_range(-2.0, 26.0)
			var rpos: Vector3 = Vector3(lat, rng.randf_range(-0.6, 0.4), shore_coord + sea_d)
			if shore_side == "N":
				rpos = Vector3(lat, rng.randf_range(-0.6, 0.4), shore_coord - sea_d)
			elif shore_side == "W":
				rpos = Vector3(shore_coord - sea_d, rng.randf_range(-0.6, 0.4), lat)
			elif shore_side == "E":
				rpos = Vector3(shore_coord + sea_d, rng.randf_range(-0.6, 0.4), lat)
			var sx: float = rng.randf_range(3.2, 7.5)
			var sy: float = rng.randf_range(1.6, 5.2)
			var sz: float = rng.randf_range(3.2, 7.0)
			reef_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sz)), rpos))
	_attach_mm(root, "CoastalReefRocksMM", reef_mesh, reef_xforms)

	return root


## Builds towering fortified castle/town perimeter walls with crenellations, watchtowers & clean openings at portal gates.
static func build_castle_wall_ring(
	parent: Node3D,
	map_size: float,
	sides: Array[String] = ["N", "W", "E"],
	gate_gaps: Array[Dictionary] = [],
	wall_color: Color = Color("#C2C7D0"),
	roof_color: Color = Color("#3A82DE"),
	wall_height: float = 8.5,
	max_z_limit: float = 9999.0
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "CastleWallBoundary"
	parent.add_child(root)

	var half: float = map_size * 0.5 - 12.0
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = wall_color
	stone_mat.roughness = 0.72
	var cap_stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	cap_stone_mat.albedo_color = wall_color.lightened(0.14)
	cap_stone_mat.roughness = 0.66
	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = roof_color
	trim_mat.roughness = 0.52
	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#F5C84B")
	gold_mat.metallic = 0.65
	gold_mat.roughness = 0.30

	var wall_seg: BoxMesh = BoxMesh.new()
	wall_seg.size = Vector3(10.2, wall_height, 2.5)
	wall_seg.material = stone_mat

	var cornice_seg: BoxMesh = BoxMesh.new()
	cornice_seg.size = Vector3(10.3, 0.55, 3.0)
	cornice_seg.material = cap_stone_mat

	var merlon_m: BoxMesh = BoxMesh.new()
	merlon_m.size = Vector3(1.5, 1.15, 0.95)
	merlon_m.material = cap_stone_mat

	var tower_m: CylinderMesh = CylinderMesh.new()
	tower_m.radial_segments = 16
	tower_m.top_radius = 2.75
	tower_m.bottom_radius = 3.15
	tower_m.height = wall_height + 4.4
	tower_m.material = stone_mat

	var tower_rim_m: CylinderMesh = CylinderMesh.new()
	tower_rim_m.radial_segments = 16
	tower_rim_m.top_radius = 3.25
	tower_rim_m.bottom_radius = 2.90
	tower_rim_m.height = 0.95
	tower_rim_m.material = cap_stone_mat

	var cone_m: CylinderMesh = CylinderMesh.new()
	cone_m.radial_segments = 16
	cone_m.top_radius = 0.18
	cone_m.bottom_radius = 3.65
	cone_m.height = 4.4
	cone_m.material = trim_mat

	var finial_m: SphereMesh = SphereMesh.new()
	finial_m.radius = 0.38
	finial_m.height = 0.76
	finial_m.material = gold_mat

	var wall_xforms: Array[Transform3D] = []
	var cornice_xforms: Array[Transform3D] = []
	var merlon_xforms: Array[Transform3D] = []
	var tower_xforms: Array[Transform3D] = []
	var rim_xforms: Array[Transform3D] = []
	var roof_xforms: Array[Transform3D] = []
	var finial_xforms: Array[Transform3D] = []

	for side: String in sides:
		var c_min: float = -half
		var c_max: float = half
		if (side == "W" or side == "E") and max_z_limit < half:
			c_max = max_z_limit
		var span: float = c_max - c_min
		var seg_count: int = int(ceil(span / 9.8))
		for i: int in range(seg_count + 1):
			var coord: float = c_min + float(i) * (span / float(maxi(1, seg_count)))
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

			var b_rot: Basis = Basis(Vector3.UP, rot_y)
			if i % 3 == 0 or i == seg_count:
				tower_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px, (wall_height + 4.4) * 0.5 - 0.5, pz)))
				rim_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px, wall_height + 3.6, pz)))
				roof_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px, wall_height + 6.1, pz)))
				finial_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px, wall_height + 8.45, pz)))
			wall_xforms.append(Transform3D(b_rot, Vector3(px, wall_height * 0.5 - 0.5, pz)))
			cornice_xforms.append(Transform3D(b_rot, Vector3(px, wall_height - 0.35, pz)))
			for m_off: float in [-3.4, -1.15, 1.15, 3.4]:
				var local_m: Vector3 = b_rot * Vector3(m_off, wall_height + 0.45, 0.85)
				var local_m2: Vector3 = b_rot * Vector3(m_off, wall_height + 0.45, -0.85)
				merlon_xforms.append(Transform3D(b_rot, Vector3(px, 0.0, pz) + local_m))
				merlon_xforms.append(Transform3D(b_rot, Vector3(px, 0.0, pz) + local_m2))

	_attach_mm(root, "CastleWallSegsMM", wall_seg, wall_xforms)
	_attach_mm(root, "CastleWallCorniceMM", cornice_seg, cornice_xforms)
	_attach_mm(root, "CastleWallMerlonsMM", merlon_m, merlon_xforms)
	_attach_mm(root, "CastleTowersMM", tower_m, tower_xforms)
	_attach_mm(root, "CastleTowerRimsMM", tower_rim_m, rim_xforms)
	_attach_mm(root, "CastleTowerRoofsMM", cone_m, roof_xforms)
	_attach_mm(root, "CastleTowerFinialsMM", finial_m, finial_xforms)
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

	var half: float = map_size * 0.5 - 6.0
	var bar_mat: StandardMaterial3D = StandardMaterial3D.new()
	bar_mat.albedo_color = Color(barrier_color.r, barrier_color.g, barrier_color.b, 0.14)
	bar_mat.emission_enabled = true
	bar_mat.emission = barrier_color
	bar_mat.emission_energy_multiplier = 0.85
	bar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bar_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var pillar_mat: StandardMaterial3D = StandardMaterial3D.new()
	pillar_mat.albedo_color = Color("#D6CEE8")
	pillar_mat.roughness = 0.52
	var rail_mat: StandardMaterial3D = StandardMaterial3D.new()
	rail_mat.albedo_color = Color("#B9AED2")
	rail_mat.roughness = 0.58
	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#F5CE5C")
	gold_mat.metallic = 0.75
	gold_mat.roughness = 0.26

	# 4 subtle shimmering rune energy veils + low marble parapet balustrades
	var span: float = half * 2.0
	var walls: Array[Dictionary] = [
		{"pos": Vector3(0, 3.0, -half), "size": Vector3(span, 5.2, 0.14), "rail": Vector3(span, 1.1, 0.75)},
		{"pos": Vector3(0, 3.0, half),  "size": Vector3(span, 5.2, 0.14), "rail": Vector3(span, 1.1, 0.75)},
		{"pos": Vector3(-half, 3.0, 0), "size": Vector3(0.14, 5.2, span), "rail": Vector3(0.75, 1.1, span)},
		{"pos": Vector3(half, 3.0, 0),  "size": Vector3(0.14, 5.2, span), "rail": Vector3(0.75, 1.1, span)},
	]
	for w: Dictionary in walls:
		var mi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = w["size"] as Vector3
		bm.material = bar_mat
		mi.mesh = bm
		mi.position = w["pos"] as Vector3
		root.add_child(mi)

		var rmi: MeshInstance3D = MeshInstance3D.new()
		var rbm: BoxMesh = BoxMesh.new()
		rbm.size = w["rail"] as Vector3
		rbm.material = rail_mat
		rmi.mesh = rbm
		var wp: Vector3 = w["pos"] as Vector3
		rmi.position = Vector3(wp.x, 0.55, wp.z)
		root.add_child(rmi)

	# Perimeter astral marble pillars with glowing gold finials
	var pil_m: CylinderMesh = CylinderMesh.new()
	pil_m.radial_segments = 14
	pil_m.top_radius = 0.52; pil_m.bottom_radius = 0.68; pil_m.height = 6.2; pil_m.material = pillar_mat
	var orb_m: SphereMesh = SphereMesh.new()
	orb_m.radius = 0.45; orb_m.height = 0.90; orb_m.material = gold_mat

	var pxforms: Array[Transform3D] = []
	var oxforms: Array[Transform3D] = []
	var cnt: int = int(ceil(span / 16.0))
	for side: String in ["N", "S", "W", "E"]:
		for i: int in range(cnt + 1):
			var c: float = -half + float(i) * (span / float(maxi(1, cnt)))
			var pos: Vector3 = Vector3(c, 3.1, -half) if side == "N" else (
				Vector3(c, 3.1, half) if side == "S" else (
				Vector3(-half, 3.1, c) if side == "W" else Vector3(half, 3.1, c)
			))
			pxforms.append(Transform3D(Basis.IDENTITY, pos))
			oxforms.append(Transform3D(Basis.IDENTITY, Vector3(pos.x, 6.65, pos.z)))
	_attach_mm(root, "AstralPillarsMM", pil_m, pxforms)
	_attach_mm(root, "AstralOrbsMM", orb_m, oxforms)

	# Billowing soft pastel 3D sky clouds drifting just below & beyond the island rim!
	var cl_mat: StandardMaterial3D = StandardMaterial3D.new()
	cl_mat.albedo_color = Color("#E8D8FF")
	cl_mat.emission_enabled = true
	cl_mat.emission = Color("#A884D8")
	cl_mat.emission_energy_multiplier = 0.25
	cl_mat.roughness = 0.92
	var cl_mesh: SphereMesh = SphereMesh.new()
	cl_mesh.radial_segments = 12; cl_mesh.rings = 8; cl_mesh.radius = 1.0; cl_mesh.height = 1.1; cl_mesh.material = cl_mat
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6061
	var cl_xforms: Array[Transform3D] = []
	for ci: int in range(64):
		var ang: float = float(ci) * TAU / 64.0 + rng.randf_range(-0.08, 0.08)
		var rad: float = half + rng.randf_range(28.0, 95.0)
		var cx: float = cos(ang) * rad
		var cz: float = sin(ang) * rad
		var cy: float = rng.randf_range(-12.0, -7.0)
		var sx: float = rng.randf_range(16.0, 32.0)
		var sy: float = rng.randf_range(2.8, 5.5)
		var sz: float = rng.randf_range(14.0, 28.0)
		cl_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sz)), Vector3(cx, cy, cz)))
	_attach_mm(root, "SkyCloudsMM", cl_mesh, cl_xforms)

	# Vast 760x760 cosmic cloud sea beneath the floating sanctum
	var cmi: MeshInstance3D = MeshInstance3D.new()
	var cpm: PlaneMesh = PlaneMesh.new()
	cpm.size = Vector2(760.0, 760.0)
	var cmat: ShaderMaterial = ShaderMaterial.new()
	cmat.shader = WATER_SHADER
	cmat.set_shader_parameter("shallow_color", barrier_color * 0.72)
	cmat.set_shader_parameter("deep_color", cloud_color)
	cmat.set_shader_parameter("foam_color", Color("#FFE8B3"))
	cmat.set_shader_parameter("wave_speed", 0.28)
	cmat.set_shader_parameter("wave_scale", 0.12)
	cmat.set_shader_parameter("alpha_val", 0.94)
	cpm.material = cmat
	cmi.mesh = cpm
	cmi.position = Vector3(0.0, -5.5, 0.0)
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
