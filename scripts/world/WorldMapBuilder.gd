extends RefCounted
class_name WorldMapBuilder

const TERRAIN_SHADER: Shader = preload("res://assets/materials/terrain_road_blend.gdshader")
const WATER_SHADER: Shader = preload("res://assets/materials/stylized_water.gdshader")

const ZONE_CATALOG: Dictionary = {
	"StarlightForest":  {"name": "Hutan Starlight",          "lv": "Lv. 1–10",   "size": 150.0, "bgm": "StarlightForest"},
	"SunnyHarbor":      {"name": "Kota SunnyHarbor",         "lv": "Safe Zone",  "size": 160.0, "bgm": "SunnyHarbor"},
	"SunnyMeadow":      {"name": "Sunny Meadow",             "lv": "Lv. 10–25",  "size": 150.0, "bgm": "SunnyMeadow"},
	"ShroomForest":     {"name": "Shroom Forest",            "lv": "Lv. 25–55",  "size": 210.0, "bgm": "ShroomForest"},
	"StarlightRuins":   {"name": "Starlight Ruins",          "lv": "Lv. 55–82",  "size": 200.0, "bgm": "StarlightRuins"},
	"AstralSanctum":    {"name": "Astral Sanctum",           "lv": "Lv. 82–100", "size": 130.0, "bgm": "AstralSanctum"},
	"SuncoastOasis":    {"name": "Suncoast Oasis",           "lv": "Lv. 15–22",  "size": 140.0, "bgm": "SuncoastOasis"},
	"AmberGrove":       {"name": "Amber Grove",              "lv": "Lv. 35–48",  "size": 140.0, "bgm": "AmberGrove"},
	"FrostpeakPass":    {"name": "Frostpeak Pass",           "lv": "Lv. 68–80",  "size": 140.0, "bgm": "FrostpeakPass"},
	"SlimeCavern":      {"name": "Dungeon: Slime Cavern",    "lv": "Lv. 25",     "size": 110.0, "bgm": "DungeonSlimeCavern"},
	"ViperCrypt":       {"name": "Dungeon: Viper Crypt",     "lv": "Lv. 55",     "size": 110.0, "bgm": "DungeonViperCrypt"},
	"CelestialCitadel": {"name": "Celestial Citadel & Tower","lv": "Lv. 90–100", "size": 120.0, "bgm": "DungeonCelestialCitadel"},
}


static func get_all_zone_ids() -> Array[String]:
	return [
		"StarlightForest", "SunnyHarbor", "SunnyMeadow", "ShroomForest", "StarlightRuins", "AstralSanctum",
		"SuncoastOasis", "AmberGrove", "FrostpeakPass", "SlimeCavern", "ViperCrypt", "CelestialCitadel"
	]


static func get_zone_meta(zone_id: String) -> Dictionary:
	return ZONE_CATALOG.get(zone_id, ZONE_CATALOG["StarlightForest"])


static func populate_zone(zone: WorldZoneScene, zone_id: String) -> void:
	var meta: Dictionary = get_zone_meta(zone_id)
	zone.zone_id = zone_id
	zone.display_name = String(meta["name"])
	zone.level_range = String(meta["lv"])
	zone.map_size = float(meta["size"])
	zone.spawned_monsters.clear()
	zone.total_tree_instances = 0
	zone.total_clutter_instances = 0

	var cfg: Dictionary = _build_zone_config(zone_id)
	cfg["roads"] = _prepare_smooth_roads(cfg["roads"])
	var roads: Array = cfg["roads"]
	var clearings: Array = cfg["clearings"]
	var water_cfg: Dictionary = cfg.get("water", {})
	var seed_val: int = int(cfg.get("seed", 101))

	zone.has_roads = not roads.is_empty()
	zone.has_water = not water_cfg.is_empty()
	zone.spawn_points = cfg["spawns"].duplicate()

	# 1. Atmosphere, Sky, Fog, Sun & Ambient Particles
	_build_atmosphere(zone, cfg["env"])

	# 2. Contoured 3D Terrain Mesh (96x96 smooth grid) + Concave Collision + Vertex-Painted Winding Roads
	_build_contoured_terrain(zone, cfg)

	# 2b. Solid Physical Perimeter Boundary Colliders (impassable world edge on all 12 maps!)
	var b_half: float = zone.map_size * 0.5 - 6.0
	MapBoundaryBuilder.build_perimeter_colliders(zone, b_half, 16.0, cfg.get("custom_bounds", {}))

	# 2c. Per-Map Natural Visual Boundaries & Handcrafted Environmental Polish
	_build_zone_boundaries_and_polish(zone, zone_id, cfg)

	# 3. Animated Stylized Water (River / Harbor / Oasis / Cavern Pool)
	if not water_cfg.is_empty():
		_build_water_surface(zone, water_cfg)

	# 4. Dense MultiMesh Vegetation (Trees, Bushes, Rocks, Grass, Flowers, Mushrooms)
	_populate_dense_multimesh(zone, cfg, seed_val)

	# 5. Roadside Glowing Lanterns / Torches along Winding Roads
	_place_roadside_lanterns(zone, cfg)

	# 6. Hand-Placed Landmarks, Buildings, Bridges, Ruin Walls & Crops
	for item: Dictionary in cfg.get("props", []):
		var p2: Vector2 = item["xz"] as Vector2
		var y_off: float = float(item.get("y_off", 0.0))
		var py: float = _sample_height(p2.x, p2.y, cfg) + y_off
		if bool(item.get("flat_y", false)):
			py = y_off
		_spawn_static_prop(zone, String(item["path"]), Vector3(p2.x, py, p2.y), float(item.get("rot", 0.0)), float(item.get("scale", 1.0)), bool(item.get("collider", false)))

	# 7. Interactive World Objects (Chests, Gather Nodes, Campfires, Signposts, Portals, NPCs, Dummies)
	for ch: Dictionary in cfg.get("chests", []):
		var p2: Vector2 = ch["xz"] as Vector2
		var chest: InteractableChest = InteractableChest.new()
		chest.chest_id = String(ch["id"])
		chest.display_name = String(ch["name"])
		chest.rarity = String(ch.get("rarity", "rare"))
		chest.reward_gold = int(ch.get("gold", 80))
		chest.reward_item_id = String(ch.get("item", "potion_s"))
		chest.reward_item_qty = int(ch.get("qty", 2))
		chest.model_path = String(ch.get("model", "res://assets/models/env_ruins/chest_gold.gltf"))
		chest.position = Vector3(p2.x, _sample_height(p2.x, p2.y, cfg), p2.y)
		chest.rotation_degrees.y = float(ch.get("rot", 0.0))
		zone.add_child(chest)

	for gn: Dictionary in cfg.get("gather_nodes", []):
		var p2: Vector2 = gn["xz"] as Vector2
		var node: GatherNode = GatherNode.new()
		node.resource_name = String(gn["name"])
		node.item_id = String(gn.get("item", "food_apple"))
		node.reward_gold = int(gn.get("gold", 15))
		node.reward_exp = int(gn.get("exp", 20))
		node.model_path = String(gn["model"])
		node.model_scale = float(gn.get("scale", 1.25))
		node.position = Vector3(p2.x, _sample_height(p2.x, p2.y, cfg), p2.y)
		zone.add_child(node)

	for cf: Dictionary in cfg.get("campfires", []):
		var p2: Vector2 = cf["xz"] as Vector2
		var camp: CampfireRest = CampfireRest.new()
		camp.camp_name = String(cf.get("name", "Api Unggun Peristirahatan"))
		camp.position = Vector3(p2.x, _sample_height(p2.x, p2.y, cfg), p2.y)
		zone.add_child(camp)

	for sg: Dictionary in cfg.get("signposts", []):
		var p2: Vector2 = sg["xz"] as Vector2
		var sp: SignpostInteractable = SignpostInteractable.new()
		sp.sign_title = String(sg["title"])
		sp.sign_message = String(sg["msg"])
		sp.position = Vector3(p2.x, _sample_height(p2.x, p2.y, cfg), p2.y)
		sp.rotation_degrees.y = float(sg.get("rot", 0.0))
		zone.add_child(sp)

	for pt: Dictionary in cfg.get("portals", []):
		var p2: Vector2 = pt["xz"] as Vector2
		var portal: ZonePortal = ZonePortal.new()
		portal.target_zone_id = String(pt["target"])
		portal.target_display_name = String(pt["label"])
		portal.spawn_tag = String(pt.get("tag", "default"))
		portal.portal_color = pt.get("color", Color("#45D8FF")) as Color
		portal.position = Vector3(p2.x, _sample_height(p2.x, p2.y, cfg), p2.y)
		portal.rotation_degrees.y = float(pt.get("rot", 0.0))
		zone.add_child(portal)

	for npc_d: Dictionary in cfg.get("npcs", []):
		var p2: Vector2 = npc_d["xz"] as Vector2
		var npc: NpcInteractable = NpcInteractable.new()
		npc.npc_name = String(npc_d["name"])
		npc.npc_role = String(npc_d["role"])
		npc.dialogue_line = String(npc_d["line"])
		npc.model_path = String(npc_d["model"])
		npc.model_scale = float(npc_d.get("scale", 1.0))
		npc.position = Vector3(p2.x, _sample_height(p2.x, p2.y, cfg) + float(npc_d.get("y_off", 0.0)), p2.y)
		npc.rotation_degrees.y = float(npc_d.get("rot", 0.0))
		zone.add_child(npc)

	for td: Dictionary in cfg.get("dummies", []):
		var p2: Vector2 = td["xz"] as Vector2
		var dum: TrainingDummyInteractable = TrainingDummyInteractable.new()
		dum.dummy_name = String(td.get("name", "Training Dummy"))
		dum.position = Vector3(p2.x, _sample_height(p2.x, p2.y, cfg), p2.y)
		dum.rotation_degrees.y = float(td.get("rot", 0.0))
		zone.add_child(dum)

	# 8. Live Monsters & Bosses (positioned accurately on contoured terrain!)
	for ms: Dictionary in cfg.get("monsters", []):
		var md: MonsterData = DataRegistry.get_monster(String(ms["id"]))
		if md == null:
			md = DataRegistry.get_monster("slime_blue")
		if md != null:
			var p2: Vector2 = ms["xz"] as Vector2
			var py: float = _sample_height(p2.x, p2.y, cfg) + 0.15
			var mob: TrainingMonster = TrainingMonster.new()
			mob.setup(md, Vector3(p2.x, py, p2.y), String(ms.get("model", "")), String(ms.get("name", "")))
			zone.add_child(mob)
			zone.spawned_monsters.append(mob)

	# Snap spawn points to exact terrain height + 0.25m
	for sk: String in zone.spawn_points.keys():
		var sv: Vector3 = zone.spawn_points[sk] as Vector3
		zone.spawn_points[sk] = Vector3(sv.x, _sample_height(sv.x, sv.z, cfg) + 0.25, sv.z)


# ==============================================================================
# TERRAIN HEIGHT, DISTANCE-TO-ROAD & CONTOURED ARRAYMESH BUILDER
# ==============================================================================
static func _smooth_road_polyline(pts: PackedVector2Array, subs: int = 8) -> PackedVector2Array:
	if pts.size() < 3:
		return pts
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = pts.size()
	for i: int in range(n - 1):
		var p0: Vector2 = pts[maxi(0, i - 1)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(n - 1, i + 2)]
		for s: int in range(subs):
			var t: float = float(s) / float(subs)
			var t2: float = t * t
			var t3: float = t2 * t
			var q: Vector2 = 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(q)
	out.append(pts[n - 1])
	return out


static func _prepare_smooth_roads(roads: Array) -> Array:
	var smoothed: Array = []
	for road_entry in roads:
		var copy_d: Dictionary = (road_entry as Dictionary).duplicate()
		copy_d["pts"] = _smooth_road_polyline(road_entry["pts"] as PackedVector2Array, 8)
		smoothed.append(copy_d)
	return smoothed


static func _dist_to_polylines(x: float, z: float, roads: Array) -> float:
	var p: Vector2 = Vector2(x, z)
	var best: float = 9999.0
	for road_entry in roads:
		var pts: PackedVector2Array = road_entry["pts"]
		var hw: float = float(road_entry.get("half_w", 3.0))
		for i: int in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var ab: Vector2 = b - a
			var len_sq: float = ab.length_squared()
			var t: float = 0.0 if len_sq < 0.0001 else clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
			var proj: Vector2 = a + ab * t
			var d: float = p.distance_to(proj) - hw
			if d < best:
				best = d
	return best


static func _dist_to_water(x: float, z: float, water_cfg: Dictionary) -> float:
	if water_cfg.is_empty():
		return 9999.0
	var kind: String = String(water_cfg.get("kind", "river_z"))
	if kind == "river_z":
		var rz: float = float(water_cfg.get("z", 0.0)) + sin(x * 0.065) * float(water_cfg.get("bend", 4.5))
		return absf(z - rz) - float(water_cfg.get("half_w", 4.2))
	elif kind == "pond":
		var c: Vector2 = water_cfg.get("center", Vector2.ZERO) as Vector2
		return Vector2(x, z).distance_to(c) - float(water_cfg.get("radius", 14.0))
	elif kind == "harbor_south":
		return (float(water_cfg.get("shore_z", 34.0)) - z)
	return 9999.0


static func _sample_height(x: float, z: float, cfg: Dictionary) -> float:
	var hill_amp: float = float(cfg.get("hill_amp", 2.6))
	var size: float = float(cfg.get("size", 150.0))
	var half: float = size * 0.5

	# Rolling natural terrain waves + gentle perimeter valley rim
	var h: float = (
		sin(x * 0.048 + 0.7) * cos(z * 0.052 - 0.4) * 0.60
		+ sin((x + z) * 0.085) * 0.25
		+ cos((x - z) * 0.032) * 0.35
	) * hill_amp

	# Gentle perimeter hills to frame the horizon organically (skip ocean side for coastal harbor maps!)
	var water_cfg_early: Dictionary = cfg.get("water", {})
	var is_south_harbor: bool = String(water_cfg_early.get("kind", "")) == "harbor_south"
	var edge_d: float = maxf(absf(x), absf(z)) / half
	if is_south_harbor and z > float(water_cfg_early.get("shore_z", 48.0)) - 10.0:
		edge_d = absf(x) / half
	if edge_d > 0.76:
		var rim_t: float = smoothstep(0.76, 1.0, edge_d)
		h += rim_t * float(cfg.get("rim_height", 5.5))

	# Flatten smoothly near winding roads
	var rd: float = _dist_to_polylines(x, z, cfg["roads"])
	if rd < 6.0:
		var road_flat: float = smoothstep(-0.5, 6.0, rd)
		h *= road_flat

	# Flatten clearings (plazas, villages, boss arenas)
	for cl: Dictionary in cfg["clearings"]:
		var c: Vector2 = cl["xz"] as Vector2
		var rad: float = float(cl["r"])
		var d: float = Vector2(x, z).distance_to(c)
		if d < rad + 6.0:
			var ft: float = smoothstep(rad, rad + 6.0, d)
			h *= ft

	# Carve gentle, smoothly-sloped river / oasis / harbor basin (zero harsh vertical step!)
	var water_cfg: Dictionary = cfg.get("water", {})
	if not water_cfg.is_empty():
		var wd: float = _dist_to_water(x, z, water_cfg)
		if wd < 6.5:
			var wt: float = 1.0 - smoothstep(-2.8, 6.5, wd)
			h = lerpf(h, -1.25, wt * wt * (3.0 - 2.0 * wt))

	# Raise smooth dry road embankments (earthen abutments) right up to bridge piers so bridges meet dry ground seamlessly!
	for bc: Dictionary in cfg.get("bridge_crossings", []):
		var bpos: Vector2 = bc["xz"] as Vector2
		var inner_z: float = float(bc.get("inner_z", 3.5))
		var bank_z: float = float(bc.get("bank_z", 5.1))
		var half_w: float = float(bc.get("half_w", 3.4))
		var outer_w: float = float(bc.get("outer_w", 7.6))
		var bank_y: float = float(bc.get("bank_y", 0.05))
		var dx: float = absf(x - bpos.x)
		var dz: float = absf(z - bpos.y)
		if dx < outer_w and dz > inner_z:
			var xb: float = 1.0 - smoothstep(half_w, outer_w, dx)
			var zb: float = smoothstep(inner_z, bank_z, dz)
			var emb: float = xb * zb
			h = lerpf(h, bank_y, emb)

	# Multi-tier stepped acropolis / plateau elevation (e.g., 3-Tier StarlightRuins Acropolis!)
	for et: Dictionary in cfg.get("elev_tiers", []):
		var z_start: float = float(et["z_start"])
		var z_end: float = float(et["z_end"])
		var dh: float = float(et["dh"])
		h += smoothstep(z_start, z_end, z) * dh

	return h


static func _build_contoured_terrain(zone: WorldZoneScene, cfg: Dictionary) -> void:
	var size: float = float(cfg.get("size", 150.0))
	var half: float = size * 0.5
	var segs: int = 128 if size >= 190.0 else 112
	var step: float = size / float(segs)
	var row_stride: int = segs + 1

	# Precompute heights, analytical smooth normals, and smooth road/hill/bank vertex colors!
	var heights: PackedFloat32Array = PackedFloat32Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var total_v: int = row_stride * row_stride
	heights.resize(total_v)
	normals.resize(total_v)
	colors.resize(total_v)

	var water_cfg: Dictionary = cfg.get("water", {})
	var roads: Array = cfg["roads"]
	var paved_pads: Array[Dictionary] = []
	if bool(cfg.get("auto_pave_buildings", false)):
		for item: Dictionary in cfg.get("props", []):
			if float(item.get("y_off", 0.0)) > 0.5:
				continue
			var pth: String = String(item.get("path", ""))
			if pth.contains("Port_") or pth.contains("Dock_") or pth.contains("Barrel") or pth.contains("Crate") or pth.contains("archery_target"):
				continue
			var p2: Vector2 = item["xz"] as Vector2
			# Keep inner Starlight Farm soil lush green for crops
			if p2.x > 29.0 and p2.x < 49.0 and p2.y > 15.0 and p2.y < 31.0:
				continue
			var rad: float = 5.4 if (pth.contains("Market_") or pth.contains("Barracks_") or pth.contains("TownCenter_") or pth.contains("Windmill_")) else 4.4
			paved_pads.append({"xz": p2, "r": rad})

	for gz: int in range(row_stride):
		var z: float = -half + float(gz) * step
		for gx: int in range(row_stride):
			var x: float = -half + float(gx) * step
			var idx: int = gz * row_stride + gx
			var h: float = _sample_height(x, z, cfg)
			heights[idx] = h

			# Smooth wide-feathered vertex color channels (eliminates all hard diagonal lines!)
			var rd: float = _dist_to_polylines(x, z, roads)
			for pad: Dictionary in paved_pads:
				var d_pad: float = Vector2(x, z).distance_to(pad["xz"] as Vector2) - float(pad["r"])
				if d_pad < rd:
					rd = d_pad
			var road_m: float = 1.0 - smoothstep(-0.8, 3.0, rd)
			var hill_m: float = clampf(h / 3.4, 0.0, 1.0)
			var bank_m: float = 0.0
			if not water_cfg.is_empty():
				var wd: float = _dist_to_water(x, z, water_cfg)
				bank_m = 1.0 - smoothstep(-0.6, 5.2, wd)
				var water_road_mask: float = 1.0 - smoothstep(-1.4, 0.8, -wd)
				# Keep dry dirt road painted all the way onto bridge abutments!
				for bc: Dictionary in cfg.get("bridge_crossings", []):
					var bpos: Vector2 = bc["xz"] as Vector2
					var dx_b: float = absf(x - bpos.x)
					var dz_b: float = absf(z - bpos.y)
					if dx_b < float(bc.get("half_w", 3.4)) + 1.8 and dz_b > float(bc.get("inner_z", 3.5)) + 0.6:
						var keep_t: float = (1.0 - smoothstep(float(bc.get("half_w", 3.4)), float(bc.get("half_w", 3.4)) + 1.8, dx_b)) * smoothstep(float(bc.get("inner_z", 3.5)) + 0.6, float(bc.get("bank_z", 5.1)), dz_b)
						water_road_mask = maxf(water_road_mask, keep_t)
						bank_m *= (1.0 - keep_t * 0.85)
				road_m *= water_road_mask
			colors[idx] = Color(road_m, hill_m, bank_m, 1.0)

	# Compute true shared-vertex smooth normals from neighboring height grid (ZERO triangle facet lines!)
	for gz: int in range(row_stride):
		var gz_m: int = maxi(0, gz - 1)
		var gz_p: int = mini(segs, gz + 1)
		for gx: int in range(row_stride):
			var gx_m: int = maxi(0, gx - 1)
			var gx_p: int = mini(segs, gx + 1)
			var hL: float = heights[gz * row_stride + gx_m]
			var hR: float = heights[gz * row_stride + gx_p]
			var hD: float = heights[gz_m * row_stride + gx]
			var hU: float = heights[gz_p * row_stride + gx]
			var dx_span: float = float(gx_p - gx_m) * step
			var dz_span: float = float(gz_p - gz_m) * step
			var n: Vector3 = Vector3((hL - hR) / maxf(0.001, dx_span), 1.0, (hD - hU) / maxf(0.001, dz_span)).normalized()
			normals[gz * row_stride + gx] = n

	# Build clean indexed ArrayMesh with smooth shared normals & vertex colors!
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for gz: int in range(row_stride):
		var z: float = -half + float(gz) * step
		var v_uv: float = float(gz) / float(segs)
		for gx: int in range(row_stride):
			var x: float = -half + float(gx) * step
			var idx: int = gz * row_stride + gx
			st.set_normal(normals[idx])
			st.set_color(colors[idx])
			st.set_uv(Vector2(float(gx) / float(segs), v_uv))
			st.add_vertex(Vector3(x, heights[idx], z))

	for gz: int in range(segs):
		for gx: int in range(segs):
			var i00: int = gz * row_stride + gx
			var i10: int = i00 + 1
			var i01: int = i00 + row_stride
			var i11: int = i01 + 1
			st.add_index(i00); st.add_index(i10); st.add_index(i11)
			st.add_index(i00); st.add_index(i11); st.add_index(i01)

	var mesh: ArrayMesh = st.commit()

	var smat: ShaderMaterial = ShaderMaterial.new()
	smat.shader = TERRAIN_SHADER
	var pal: Dictionary = cfg["terrain_pal"]
	smat.set_shader_parameter("grass_color_a", pal["grass_a"])
	smat.set_shader_parameter("grass_color_b", pal["grass_b"])
	smat.set_shader_parameter("hill_color", pal["hill"])
	smat.set_shader_parameter("road_color_a", pal["road_a"])
	smat.set_shader_parameter("road_color_b", pal["road_b"])
	smat.set_shader_parameter("bank_color", pal["bank"])
	smat.set_shader_parameter("road_is_cobble", float(pal.get("cobble", 0.0)))

	var ground_body: StaticBody3D = StaticBody3D.new()
	ground_body.name = "ContouredTerrain"
	ground_body.collision_layer = 1
	zone.add_child(ground_body)

	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "TerrainMesh"
	mi.mesh = mesh
	mi.material_override = smat
	# Prevent terrain self-shadowing acne stripes while still receiving all tree/building/hero shadows!
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_body.add_child(mi)

	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	ground_body.add_child(col)


static func _build_water_surface(zone: WorldZoneScene, water_cfg: Dictionary) -> void:
	if bool(water_cfg.get("skip_small_plane", false)):
		return
	var wmi: MeshInstance3D = MeshInstance3D.new()
	wmi.name = "StylizedWater"
	var pm: PlaneMesh = PlaneMesh.new()
	var wsize: Vector2 = water_cfg.get("plane_size", Vector2(150.0, 26.0)) as Vector2
	pm.size = wsize
	pm.subdivide_width = 36
	pm.subdivide_depth = 18

	var wmat: ShaderMaterial = ShaderMaterial.new()
	wmat.shader = WATER_SHADER
	wmat.set_shader_parameter("shallow_color", water_cfg.get("shallow", Color("#3BD2FF")))
	wmat.set_shader_parameter("deep_color", water_cfg.get("deep", Color("#1C7BC4")))
	pm.material = wmat

	wmi.mesh = pm
	wmi.position = water_cfg.get("plane_pos", Vector3(0.0, -0.32, 0.0)) as Vector3
	zone.add_child(wmi)


# ==============================================================================
# DENSE LAYERED MULTIMESH VEGETATION & GROUND CLUTTER (60 FPS!)
# ==============================================================================
static func _extract_mesh_and_xform(path: String) -> Dictionary:
	if not ResourceLoader.exists(path):
		return {}
	var packed: Resource = load(path)
	if not (packed is PackedScene):
		return {}
	var inst: Node = (packed as PackedScene).instantiate()
	var result: Dictionary = {}
	var stack: Array = [[inst, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var pair: Array = stack.pop_back()
		var n: Node = pair[0]
		var xf: Transform3D = pair[1]
		if n is Node3D:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			result = {"mesh": (n as MeshInstance3D).mesh, "xform": xf}
			break
		for ch: Node in n.get_children():
			stack.append([ch, xf])
	inst.free()
	return result


static func _populate_dense_multimesh(zone: WorldZoneScene, cfg: Dictionary, seed_val: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val
	var size: float = float(cfg.get("size", 150.0))
	var half: float = size * 0.5 - 4.0
	var roads: Array = cfg["roads"]
	var clearings: Array = cfg["clearings"]
	var water_cfg: Dictionary = cfg.get("water", {})

	var veg_root: Node3D = Node3D.new()
	veg_root.name = "DenseVegetation"
	zone.add_child(veg_root)

	# 1. Trees & Big Biome Landmarks (e.g., 100-160 instances!)
	var tree_groups: Array = cfg.get("trees", [])
	for grp: Dictionary in tree_groups:
		var extracted: Dictionary = _extract_mesh_and_xform(String(grp["path"]))
		if extracted.is_empty():
			continue
		var target_cnt: int = int(grp["count"])
		var s_min: float = float(grp.get("s_min", 1.0))
		var s_max: float = float(grp.get("s_max", 1.6))
		var road_pad: float = float(grp.get("road_pad", 3.4))
		var xforms: Array[Transform3D] = []
		var local_xf: Transform3D = extracted["xform"] as Transform3D

		var tries: int = 0
		while xforms.size() < target_cnt and tries < target_cnt * 12:
			tries += 1
			var px: float = rng.randf_range(-half, half)
			var pz: float = rng.randf_range(-half, half)
			if _dist_to_polylines(px, pz, roads) < road_pad:
				continue
			if not water_cfg.is_empty() and _dist_to_water(px, pz, water_cfg) < 2.2:
				continue
			var blocked: bool = false
			for cl: Dictionary in clearings:
				if Vector2(px, pz).distance_to(cl["xz"] as Vector2) < float(cl["r"]):
					blocked = true
					break
			if blocked:
				continue
			var py: float = _sample_height(px, pz, cfg) - 0.08
			var sc: float = rng.randf_range(s_min, s_max)
			var rot_y: float = rng.randf_range(0.0, TAU)
			var basis: Basis = Basis(Vector3.UP, rot_y).scaled(Vector3.ONE * sc)
			var xf: Transform3D = Transform3D(basis, Vector3(px, py, pz)) * local_xf
			xforms.append(xf)

		if not xforms.is_empty():
			_add_multimesh_node(veg_root, "MM_Tree_" + String(grp["path"]).get_file().get_basename(), extracted["mesh"] as Mesh, xforms)
			zone.total_tree_instances += xforms.size()

	# 2. Ground Clutter (Bushes, Rocks, Grass, Flowers, Mushrooms — 220-420 instances!)
	var clutter_groups: Array = cfg.get("clutter", [])
	for grp: Dictionary in clutter_groups:
		var extracted: Dictionary = _extract_mesh_and_xform(String(grp["path"]))
		if extracted.is_empty():
			continue
		var target_cnt: int = int(grp["count"])
		var s_min: float = float(grp.get("s_min", 0.85))
		var s_max: float = float(grp.get("s_max", 1.35))
		var hug_road: bool = bool(grp.get("hug_road", false))
		var xforms: Array[Transform3D] = []
		var local_xf: Transform3D = extracted["xform"] as Transform3D

		var tries: int = 0
		while xforms.size() < target_cnt and tries < target_cnt * 14:
			tries += 1
			var px: float = rng.randf_range(-half, half)
			var pz: float = rng.randf_range(-half, half)
			var rd: float = _dist_to_polylines(px, pz, roads)
			if rd < 0.7:
				continue
			if hug_road and rd > 8.5:
				continue
			if not water_cfg.is_empty() and _dist_to_water(px, pz, water_cfg) < 1.2:
				continue
			var py: float = _sample_height(px, pz, cfg) - 0.04
			var sc: float = rng.randf_range(s_min, s_max)
			var rot_y: float = rng.randf_range(0.0, TAU)
			var basis: Basis = Basis(Vector3.UP, rot_y).scaled(Vector3.ONE * sc)
			xforms.append(Transform3D(basis, Vector3(px, py, pz)) * local_xf)

		if not xforms.is_empty():
			_add_multimesh_node(veg_root, "MM_Clutter_" + String(grp["path"]).get_file().get_basename(), extracted["mesh"] as Mesh, xforms)
			zone.total_clutter_instances += xforms.size()


static func _add_multimesh_node(parent: Node3D, node_name: String, mesh: Mesh, xforms: Array[Transform3D]) -> void:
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


# ==============================================================================
# ROADSIDE GLOWING LANTERNS / TORCHES + ATMOSPHERE
# ==============================================================================
static func _place_roadside_lanterns(zone: WorldZoneScene, cfg: Dictionary) -> void:
	var roads: Array = cfg["roads"]
	var lantern_col: Color = cfg.get("lantern_color", Color("#FFD57E")) as Color
	var is_dungeon: bool = bool(cfg.get("is_ruins", false))
	var root: Node3D = Node3D.new()
	root.name = "RoadsideLanterns"
	zone.add_child(root)

	var post_mat: StandardMaterial3D = StandardMaterial3D.new()
	post_mat.albedo_color = Color("#5A422C") if not is_dungeon else Color("#525B6B")
	var glow_mat: StandardMaterial3D = StandardMaterial3D.new()
	glow_mat.albedo_color = lantern_col
	glow_mat.emission_enabled = true
	glow_mat.emission = lantern_col
	glow_mat.emission_energy_multiplier = 2.6

	var placed_count: int = 0
	for road_entry in roads:
		var pts: PackedVector2Array = road_entry["pts"]
		var hw: float = float(road_entry.get("half_w", 3.0))
		var accum: float = 9.0
		for i: int in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg_len: float = a.distance_to(b)
			if seg_len < 0.1:
				continue
			accum += seg_len
			if accum < 18.0:
				continue
			accum = 0.0
			if placed_count >= 18:
				return
			var dir: Vector2 = (b - a).normalized()
			var side: Vector2 = Vector2(-dir.y, dir.x)
			var s_sign: float = 1.0 if ((placed_count % 2) == 0) else -1.0
			var pos2: Vector2 = a.lerp(b, 0.5) + side * (hw + 1.4) * s_sign
			if not cfg.get("water", {}).is_empty() and _dist_to_water(pos2.x, pos2.y, cfg["water"]) < 2.0:
				continue
			var py: float = _sample_height(pos2.x, pos2.y, cfg)
			var lamp: Node3D = Node3D.new()
			lamp.position = Vector3(pos2.x, py, pos2.y)

			var post: MeshInstance3D = MeshInstance3D.new()
			var cm: CylinderMesh = CylinderMesh.new()
			cm.top_radius = 0.08
			cm.bottom_radius = 0.12
			cm.height = 2.75
			cm.material = post_mat
			post.mesh = cm
			post.position = Vector3(0.0, 1.38, 0.0)
			lamp.add_child(post)

			var orb: MeshInstance3D = MeshInstance3D.new()
			var sm: SphereMesh = SphereMesh.new()
			sm.radius = 0.20
			sm.height = 0.36
			sm.material = glow_mat
			orb.mesh = sm
			orb.position = Vector3(0.0, 2.86, 0.0)
			lamp.add_child(orb)

			if placed_count < 8:
				var ol: OmniLight3D = OmniLight3D.new()
				ol.position = Vector3(0.0, 2.86, 0.0)
				ol.light_color = lantern_col
				ol.light_energy = 1.65
				ol.omni_range = 9.5
				lamp.add_child(ol)

			root.add_child(lamp)
			placed_count += 1


static func _build_atmosphere(zone: WorldZoneScene, env_cfg: Dictionary) -> void:
	var we: WorldEnvironment = WorldEnvironment.new()
	we.name = "ZoneEnvironment"
	var e: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var smat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	smat.sky_top_color = env_cfg["sky_top"] as Color
	smat.sky_horizon_color = env_cfg["sky_hor"] as Color
	smat.ground_bottom_color = env_cfg["gnd_bot"] as Color
	smat.ground_horizon_color = env_cfg["sky_hor"] as Color
	sky.sky_material = smat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = float(env_cfg.get("amb", 0.72))
	e.fog_enabled = true
	e.fog_light_color = env_cfg["fog_col"] as Color
	e.fog_density = float(env_cfg.get("fog_dens", 0.0055))
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_bloom = 0.12
	we.environment = e
	zone.add_child(we)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "ZoneSun"
	sun.rotation_degrees = env_cfg.get("sun_rot", Vector3(-46.0, 32.0, 0.0)) as Vector3
	sun.light_energy = float(env_cfg.get("sun_energy", 1.35))
	sun.light_color = env_cfg.get("sun_col", Color("#FFF6E3")) as Color
	sun.shadow_enabled = true
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 1.8
	sun.directional_shadow_max_distance = 135.0
	sun.directional_shadow_fade_start = 0.85
	zone.add_child(sun)

	# Ambient mood particles (fireflies / autumn leaves / snow / starlight dust)
	var p_col: Color = env_cfg.get("particle_col", Color("#FFF0A6")) as Color
	var p_fall: bool = bool(env_cfg.get("particle_fall", false))
	var cp: CPUParticles3D = CPUParticles3D.new()
	cp.name = "AmbientParticles"
	cp.position = Vector3(0.0, 12.0 if p_fall else 4.5, 0.0)
	cp.amount = 65
	cp.lifetime = 5.5
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(48.0, 4.0, 48.0)
	cp.direction = Vector3(0.2, -1.0 if p_fall else 0.15, 0.1)
	cp.spread = 35.0
	cp.initial_velocity_min = 0.8 if p_fall else 0.25
	cp.initial_velocity_max = 1.9 if p_fall else 0.65
	cp.gravity = Vector3(0.0, -0.45 if p_fall else 0.0, 0.0)
	var pm: SphereMesh = SphereMesh.new()
	pm.radius = 0.08
	pm.height = 0.16
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = p_col
	pmat.emission_enabled = true
	pmat.emission = p_col
	pmat.emission_energy_multiplier = 2.0
	pm.material = pmat
	cp.mesh = pm
	zone.add_child(cp)


static func _spawn_static_prop(zone: WorldZoneScene, path: String, pos: Vector3, rot_y: float, sc: float, add_col: bool) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed: Resource = load(path)
	if not (packed is PackedScene):
		return null
	var inst: Node3D = (packed as PackedScene).instantiate() as Node3D
	if inst == null:
		return null
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	inst.scale = Vector3.ONE * sc
	zone.add_child(inst)
	if add_col:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		var cs: CollisionShape3D = CollisionShape3D.new()
		var bx: BoxShape3D = BoxShape3D.new()
		bx.size = Vector3(3.2 * sc, 4.0 * sc, 3.2 * sc)
		cs.shape = bx
		cs.position = Vector3(0.0, 2.0 * sc, 0.0)
		sb.add_child(cs)
		inst.add_child(sb)
	return inst


# ==============================================================================
# ALL 12 HAND-CRAFTED WORLD MAP CONFIGURATIONS (SDD v3.0 FULL EDITION)
# ==============================================================================
static func _build_zone_config(zone_id: String) -> Dictionary:
	match zone_id:
		"StarlightForest":
			return _cfg_starlight_forest()
		"SunnyHarbor":
			return _cfg_sunny_harbor()
		"SunnyMeadow":
			return _cfg_sunny_meadow()
		"ShroomForest":
			return _cfg_shroom_forest()
		"StarlightRuins":
			return _cfg_starlight_ruins()
		"AstralSanctum":
			return _cfg_astral_sanctum()
		"SuncoastOasis":
			return _cfg_suncoast_oasis()
		"AmberGrove":
			return _cfg_amber_grove()
		"FrostpeakPass":
			return _cfg_frostpeak_pass()
		"SlimeCavern":
			return _cfg_slime_cavern()
		"ViperCrypt":
			return _cfg_viper_crypt()
		"CelestialCitadel":
			return _cfg_celestial_citadel()
		_:
			return _cfg_starlight_forest()


static func _build_zone_boundaries_and_polish(zone: WorldZoneScene, zone_id: String, cfg: Dictionary) -> void:
	match zone_id:
		"StarlightForest":
			_polish_starlight_forest(zone, cfg)
		"SunnyHarbor":
			_polish_sunny_harbor(zone, cfg)
		"SunnyMeadow":
			_polish_sunny_meadow(zone, cfg)
		"ShroomForest":
			_polish_shroom_forest(zone, cfg)
		"StarlightRuins":
			_polish_starlight_ruins(zone, cfg)
		_:
			pass


static func _polish_starlight_forest(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 1) 360° Natural Cliffs framing S, W, E + NW/NE flanking the North SunnyHarbor Border Gate
	MapBoundaryBuilder.build_cliff_ring(zone, 146.0, ["S", "W", "E"], Color("#566874"), Color("#3E8245"), 15.0, 24.0, 1011)
	MapBoundaryBuilder.build_cliff_ring(zone, 146.0, ["N"], Color("#566874"), Color("#3E8245"), 14.0, 22.0, 1012, [{"xz": Vector2(0.0, -68.0), "r": 26.0}])

	# 2) North Stone Town Border Wall & Twin Gate Watchtowers framing Portal -> SunnyHarbor
	var north_gate_props: Array[Dictionary] = [
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-8.0, -58.0), "rot": 0.0, "scale": 1.35},
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(8.0, -58.0),  "rot": 0.0, "scale": 1.35},
		{"path": "res://assets/models/env_town/WallTowers_FirstAge.gltf",        "xz": Vector2(-18.5, -59.0),"rot": 0.0, "scale": 1.35},
		{"path": "res://assets/models/env_town/WallTowers_FirstAge.gltf",        "xz": Vector2(18.5, -59.0), "rot": 0.0, "scale": 1.35},
		{"path": "res://assets/models/env_town/Wall_FirstAge.gltf",              "xz": Vector2(-29.0, -60.0),"rot": 10.0,"scale": 1.4},
		{"path": "res://assets/models/env_town/Wall_FirstAge.gltf",              "xz": Vector2(29.0, -60.0), "rot": -10.0,"scale": 1.4},
	]
	for np: Dictionary in north_gate_props:
		var p2: Vector2 = np["xz"] as Vector2
		_spawn_static_prop(zone, String(np["path"]), Vector3(p2.x, _sample_height(p2.x, p2.y, cfg) - 0.15, p2.y), float(np["rot"]), float(np["scale"]), true)

	# 3) Dense Outer Perimeter Canopy Wall (120 giant pines & common trees hugging the cliff slopes!)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1099
	var pine_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/pinetree_1.glb")
	var tree_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/commontree_1.glb")
	if not pine_ex.is_empty() and not tree_ex.is_empty():
		var pxforms: Array[Transform3D] = []
		var txforms: Array[Transform3D] = []
		var p_lxf: Transform3D = pine_ex["xform"] as Transform3D
		var t_lxf: Transform3D = tree_ex["xform"] as Transform3D
		for i: int in range(130):
			var side_i: int = i % 4
			var px: float = 0.0
			var pz: float = 0.0
			if side_i == 0: # South
				px = rng.randf_range(-66.0, 66.0); pz = rng.randf_range(58.0, 69.0)
			elif side_i == 1: # West
				px = rng.randf_range(-69.0, -58.0); pz = rng.randf_range(-62.0, 62.0)
			elif side_i == 2: # East
				px = rng.randf_range(58.0, 69.0); pz = rng.randf_range(-62.0, 62.0)
			else: # North (skip gate opening |x| < 24)
				px = rng.randf_range(-66.0, -24.0) if (i % 8 == 3) else rng.randf_range(24.0, 66.0)
				pz = rng.randf_range(-68.0, -57.0)
			var py: float = _sample_height(px, pz, cfg) - 0.25
			var sc: float = rng.randf_range(2.6, 4.2)
			var b: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc)
			if i % 2 == 0:
				pxforms.append(Transform3D(b, Vector3(px, py, pz)) * p_lxf)
			else:
				txforms.append(Transform3D(b, Vector3(px, py, pz)) * t_lxf)
		_add_multimesh_node(zone, "MM_PerimeterPines", pine_ex["mesh"] as Mesh, pxforms)
		_add_multimesh_node(zone, "MM_PerimeterTrees", tree_ex["mesh"] as Mesh, txforms)
		zone.total_tree_instances += pxforms.size() + txforms.size()

	# 4) Natural Riverbank Dressing: mossy boulders & lush bushes hugging BOTH banks of the forest creek!
	var rock_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/rock_2.glb")
	var bush_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/bush_1.glb")
	var water_cfg: Dictionary = cfg["water"]
	if not rock_ex.is_empty() and not bush_ex.is_empty():
		var rxforms: Array[Transform3D] = []
		var bxforms: Array[Transform3D] = []
		var r_lxf: Transform3D = rock_ex["xform"] as Transform3D
		var b_lxf: Transform3D = bush_ex["xform"] as Transform3D
		for step_i: int in range(-32, 33):
			var rx: float = float(step_i) * 2.1 + rng.randf_range(-0.5, 0.5)
			if rx > -3.5 and rx < 9.5:
				continue # Leave clean approach around the Lantern Bridge!
			var rz_center: float = float(water_cfg["z"]) + sin(rx * 0.065) * float(water_cfg["bend"])
			for bank_s: float in [-1.0, 1.0]:
				var rz: float = rz_center + bank_s * rng.randf_range(4.2, 6.0)
				var py: float = _sample_height(rx, rz, cfg) - 0.12
				var rsc: float = rng.randf_range(0.95, 1.95)
				rxforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rsc), Vector3(rx, py, rz)) * r_lxf)
				if rng.randf() < 0.55:
					var bsc: float = rng.randf_range(0.75, 1.35)
					var bz: float = rz + bank_s * rng.randf_range(1.2, 2.4)
					bxforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * bsc), Vector3(rx + rng.randf_range(-0.9, 0.9), _sample_height(rx, bz, cfg) - 0.08, bz)) * b_lxf)
		_add_multimesh_node(zone, "MM_RiverbankRocks", rock_ex["mesh"] as Mesh, rxforms)
		_add_multimesh_node(zone, "MM_RiverbankBushes", bush_ex["mesh"] as Mesh, bxforms)
		zone.total_clutter_instances += rxforms.size() + bxforms.size()

	# 5) Rustic Wooden Fence framing Lina's Guide Outpost Camp (-18.. -8, 17.. 31)
	_build_bridge_walkway_and_abutments(zone, Vector3(3.0, -0.26, 2.97), 2.40)

	var wood_m: StandardMaterial3D = StandardMaterial3D.new()
	wood_m.albedo_color = Color("#8D5B30")
	wood_m.roughness = 0.72
	var rail_m: BoxMesh = BoxMesh.new()
	rail_m.size = Vector3(2.8, 0.14, 0.10)
	rail_m.material = wood_m
	var post_m: CylinderMesh = CylinderMesh.new()
	post_m.top_radius = 0.09; post_m.bottom_radius = 0.11; post_m.height = 1.15; post_m.material = wood_m

	var fence_pts: PackedVector2Array = PackedVector2Array([
		Vector2(-16.5, 31.0), Vector2(-13.8, 31.5), Vector2(-11.0, 31.0),
		Vector2(-17.5, 28.0), Vector2(-17.8, 25.0), Vector2(-17.2, 22.0), Vector2(-15.5, 19.2)
	])
	var f_root: Node3D = Node3D.new()
	f_root.name = "OutpostCampFence"
	zone.add_child(f_root)
	for fp: Vector2 in fence_pts:
		var py: float = _sample_height(fp.x, fp.y, cfg)
		var po: MeshInstance3D = MeshInstance3D.new()
		po.mesh = post_m
		po.position = Vector3(fp.x, py + 0.55, fp.y)
		f_root.add_child(po)
	for fi: int in range(fence_pts.size() - 1):
		var a: Vector2 = fence_pts[fi]
		var b: Vector2 = fence_pts[fi + 1]
		if a.distance_to(b) > 4.0:
			continue
		var mid: Vector2 = a.lerp(b, 0.5)
		var py: float = _sample_height(mid.x, mid.y, cfg)
		var ang: float = -atan2(b.y - a.y, b.x - a.x)
		for ry: float in [0.42, 0.82]:
			var rl: MeshInstance3D = MeshInstance3D.new()
			rl.mesh = rail_m
			rl.position = Vector3(mid.x, py + ry, mid.y)
			rl.rotation.y = ang
			f_root.add_child(rl)


static func _build_bridge_walkway_and_abutments(zone: WorldZoneScene, bridge_pos: Vector3, sc: float) -> void:
	# Adds flush wooden/stone entry ramps connecting dry dirt road -> first bridge plank
	# AND a smooth 7-segment arched StaticBody3D collider + side guardrails so player walks cleanly over the river!
	var root: Node3D = Node3D.new()
	root.name = "BridgeAbutmentsAndWalkway"
	root.position = bridge_pos
	zone.add_child(root)

	var wood_mat: StandardMaterial3D = StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#B58049")
	wood_mat.roughness = 0.64

	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color("#A5AEBA")
	stone_mat.roughness = 0.72

	var deck_w: float = 2.12 * sc
	var half_span: float = 2.40 * sc # matches town_bridge.glb outer pier centers (5.76m)
	var arch_h: float = 0.68 * sc
	var end_top_y: float = 0.21 * sc # matches local top surface of end plank (0.21 * sc)

	# Visual seamless approach aprons at North (-Z) and South (+Z) ends (blending flush into dry bank y=0.05)
	for s_dir: float in [-1.0, 1.0]:
		# Sloped timber entry apron from ground (y_world ~ 0.04) up onto first plank (y_world ~ 0.24)
		var ramp_mesh: BoxMesh = BoxMesh.new()
		ramp_mesh.size = Vector3(deck_w * 0.96, 0.24, 1.35)
		ramp_mesh.material = wood_mat
		var ramp_mi: MeshInstance3D = MeshInstance3D.new()
		ramp_mi.mesh = ramp_mesh
		ramp_mi.position = Vector3(0.0, end_top_y - 0.14, s_dir * (half_span + 0.78))
		ramp_mi.rotation_degrees.x = s_dir * 9.5
		root.add_child(ramp_mi)

		# Low cobblestone threshold sill embedded into dry dirt road right in front of the ramp
		var sill_mesh: BoxMesh = BoxMesh.new()
		sill_mesh.size = Vector3(deck_w * 1.08, 0.26, 0.75)
		sill_mesh.material = stone_mat
		var sill_mi: MeshInstance3D = MeshInstance3D.new()
		sill_mi.mesh = sill_mesh
		sill_mi.position = Vector3(0.0, end_top_y - 0.28, s_dir * (half_span + 1.42))
		sill_mi.rotation_degrees.x = s_dir * 6.0
		root.add_child(sill_mi)

		# Grounded stone pier plinths anchoring the 4 bridge corner piers deeply into the earthen bank
		for sx: float in [-1.0, 1.0]:
			var plinth_m: CylinderMesh = CylinderMesh.new()
			plinth_m.top_radius = 0.28 * sc
			plinth_m.bottom_radius = 0.36 * sc
			plinth_m.height = 0.95
			plinth_m.material = stone_mat
			var plinth_mi: MeshInstance3D = MeshInstance3D.new()
			plinth_mi.mesh = plinth_m
			plinth_mi.position = Vector3(sx * (2.15 * 0.48 * sc), 0.12, s_dir * half_span)
			root.add_child(plinth_mi)

	# Solid walkable arched deck collider (7 smooth sloped BoxShape3D segments + 2 handrail guard colliders)
	var col_body: StaticBody3D = StaticBody3D.new()
	col_body.name = "BridgeWalkableDeck"
	col_body.collision_layer = 1
	root.add_child(col_body)

	var n_segs: int = 7
	var total_z: float = (half_span + 1.45) * 2.0
	var seg_z: float = total_z / float(n_segs)
	for i: int in range(n_segs):
		var z0: float = -total_z * 0.5 + float(i) * seg_z
		var z1: float = z0 + seg_z
		var t0: float = clampf(z0 / (half_span + 0.3), -1.0, 1.0)
		var t1: float = clampf(z1 / (half_span + 0.3), -1.0, 1.0)
		var y0: float = end_top_y + arch_h * (1.0 - t0 * t0)
		var y1: float = end_top_y + arch_h * (1.0 - t1 * t1)
		if absf(z0) > half_span + 0.3:
			y0 = 0.28
		if absf(z1) > half_span + 0.3:
			y1 = 0.28
		var mid_z: float = (z0 + z1) * 0.5
		var mid_y: float = (y0 + y1) * 0.5
		var dz_len: float = z1 - z0
		var dy_len: float = y1 - y0
		var seg_len: float = sqrt(dz_len * dz_len + dy_len * dy_len) + 0.15
		var pitch: float = -atan2(dy_len, dz_len)

		var cs: CollisionShape3D = CollisionShape3D.new()
		var bx: BoxShape3D = BoxShape3D.new()
		bx.size = Vector3(deck_w, 0.36, seg_len)
		cs.shape = bx
		cs.position = Vector3(0.0, mid_y - 0.18, mid_z)
		cs.rotation.x = pitch
		col_body.add_child(cs)

	# Side handrail guard colliders so player doesn't accidentally slip off mid-bridge
	for sx: float in [-1.0, 1.0]:
		var rail_cs: CollisionShape3D = CollisionShape3D.new()
		var rail_bx: BoxShape3D = BoxShape3D.new()
		rail_bx.size = Vector3(0.32, 2.2, half_span * 2.0)
		rail_cs.shape = rail_bx
		rail_cs.position = Vector3(sx * (deck_w * 0.52), end_top_y + arch_h + 0.4, 0.0)
		col_body.add_child(rail_cs)


static func _cfg_starlight_forest() -> Dictionary:
	# 150x150m Lush Enchanted Forest: winding dirt road S -> Outpost Camp -> Lantern Bridge over river -> Hunting Clearing -> N Portal to SunnyHarbor
	var main_road: PackedVector2Array = PackedVector2Array([
		Vector2(0, 56), Vector2(-6, 40), Vector2(-4, 24),
		Vector2(3.0, 11.5), Vector2(3.0, -5.5),
		Vector2(-4, -20), Vector2(2, -38), Vector2(0, -56)
	])
	var west_branch: PackedVector2Array = PackedVector2Array([
		Vector2(-4, 24), Vector2(-22, 16), Vector2(-36, 4), Vector2(-42, -16)
	])
	var east_branch: PackedVector2Array = PackedVector2Array([
		Vector2(4, 10), Vector2(22, 6), Vector2(36, -10), Vector2(40, -28)
	])
	return {
		"size": 150.0, "seed": 1001, "hill_amp": 2.6, "rim_height": 7.5,
		"custom_bounds": {"min_x": -62.0, "max_x": 62.0, "min_z": -59.0, "max_z": 62.0},
		"spawns": {"default": Vector3(0, 0, 48), "from_town": Vector3(0, 0, -48)},
		"roads": [
			{"pts": main_road, "half_w": 3.4},
			{"pts": west_branch, "half_w": 2.4},
			{"pts": east_branch, "half_w": 2.4},
		],
		"clearings": [
			{"xz": Vector2(0, 44), "r": 12.0},    # Arrival glade
			{"xz": Vector2(-5, 22), "r": 12.0},   # Guide Outpost Camp
			{"xz": Vector2(2, -24), "r": 16.0},   # Main Slime & Frog hunting clearing
			{"xz": Vector2(-40, -16), "r": 10.0}, # West secret chest grove
			{"xz": Vector2(40, -28), "r": 10.0},  # East pond grove
			{"xz": Vector2(0, -54), "r": 10.0},   # Town gate portal
		],
		"water": {
			"kind": "river_z", "z": 2.0, "bend": 5.0, "half_w": 3.8,
			"plane_size": Vector2(150.0, 26.0), "plane_pos": Vector3(0.0, -0.35, 2.0),
			"shallow": Color("#38D6FF"), "deep": Color("#1D7DC4")
		},
		"bridge_crossings": [
			{"xz": Vector2(3.0, 2.97), "inner_z": 3.5, "bank_z": 5.1, "half_w": 3.5, "outer_w": 7.8, "bank_y": 0.06},
		],
		"terrain_pal": {
			"grass_a": Color("#387A3C"), "grass_b": Color("#549C46"), "hill": Color("#2E6636"),
			"road_a": Color("#C9A874"), "road_b": Color("#A98553"), "bank": Color("#D6C08A"), "cobble": 0.0
		},
		"env": {
			"sky_top": Color("#348EE0"), "sky_hor": Color("#BBE6FF"), "gnd_bot": Color("#3E7B42"),
			"fog_col": Color("#B2E2F5"), "fog_dens": 0.0048, "amb": 0.78, "sun_energy": 1.38,
			"sun_col": Color("#FFF5DC"), "particle_col": Color("#B8FFEC"), "particle_fall": false
		},
		"trees": [
			{"path": "res://assets/models/env_nature/commontree_1.glb", "count": 115, "s_min": 2.0, "s_max": 3.4, "road_pad": 3.8},
			{"path": "res://assets/models/env_nature/commontree_2.glb", "count": 105, "s_min": 2.0, "s_max": 3.3, "road_pad": 3.8},
			{"path": "res://assets/models/env_nature/birchtree_1.glb",  "count": 85,  "s_min": 1.9, "s_max": 3.0, "road_pad": 3.5},
			{"path": "res://assets/models/env_nature/pinetree_1.glb",   "count": 85,  "s_min": 2.1, "s_max": 3.5, "road_pad": 4.0},
			{"path": "res://assets/models/env_nature/willow_1.glb",     "count": 38,  "s_min": 1.8, "s_max": 2.8, "road_pad": 4.0},
		],
		"clutter": [
			{"path": "res://assets/models/env_nature/grass.glb",         "count": 260, "s_min": 1.0, "s_max": 1.7, "hug_road": true},
			{"path": "res://assets/models/env_nature/flowers.glb",       "count": 160, "s_min": 1.0, "s_max": 1.55, "hug_road": true},
			{"path": "res://assets/models/env_nature/bush_1.glb",        "count": 110, "s_min": 0.9, "s_max": 1.65},
			{"path": "res://assets/models/env_nature/bushberries_1.glb", "count": 75,  "s_min": 0.9, "s_max": 1.5},
			{"path": "res://assets/models/env_nature/rock_2.glb",        "count": 65,  "s_min": 1.1, "s_max": 2.2},
			{"path": "res://assets/models/env_nature/mushroom_1.glb",    "count": 75,  "s_min": 1.3, "s_max": 2.4},
		],
		"props": [
			{"path": "res://assets/models/env_town/town_bridge.glb", "xz": Vector2(3.0, 2.97), "rot": 90.0, "scale": 2.40, "flat_y": true, "y_off": -0.26},
			{"path": "res://assets/models/env_town/Houses_FirstAge_1_Level1.gltf", "xz": Vector2(-13.5, 25.0), "rot": 35.0, "scale": 0.95, "collider": true},
			{"path": "res://assets/models/env_town/town_well.glb", "xz": Vector2(-10.0, 18.0), "rot": 0.0, "scale": 0.95},
			{"path": "res://assets/models/env_town/Barrel.gltf", "xz": Vector2(-12.0, 22.0), "rot": 0.0, "scale": 1.0},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf", "xz": Vector2(-14.0, 21.5), "rot": 25.0, "scale": 1.0},
			{"path": "res://assets/models/env_town/town_banner_2017.glb", "xz": Vector2(-4.2, -52.0), "rot": 0.0, "scale": 1.1},
			{"path": "res://assets/models/env_town/town_banner_2017.glb", "xz": Vector2(4.2, -52.0), "rot": 0.0, "scale": 1.1},
			{"path": "res://assets/models/env_nature/woodlog_moss.glb", "xz": Vector2(12.0, 32.0), "rot": 40.0, "scale": 1.3},
			{"path": "res://assets/models/env_nature/treestump.glb", "xz": Vector2(-16.0, -10.0), "rot": 15.0, "scale": 1.2},
		],
		"chests": [
			{"id": "sf_west", "name": "Peti Tersembunyi Rimba Barat", "xz": Vector2(-42, -16), "rarity": "rare", "gold": 95, "item": "potion_s", "qty": 3, "rot": 35.0},
			{"id": "sf_east", "name": "Peti Tepi Sungai Timur", "xz": Vector2(40, -28), "rarity": "uncommon", "gold": 65, "item": "food_apple", "qty": 3, "rot": -45.0},
			{"id": "sf_camp", "name": "Peti Bekal Pendatang Baru", "xz": Vector2(-11, 29), "rarity": "common", "gold": 50, "item": "potion_s", "qty": 2, "rot": 15.0, "model": "res://assets/models/env_ruins/chest.gltf"},
		],
		"gather_nodes": [
			{"name": "Bunga Starlight", "xz": Vector2(8, 38), "item": "food_apple", "model": "res://assets/models/env_nature/flowers.glb", "scale": 1.4},
			{"name": "Semak Beri Segar", "xz": Vector2(-9, 34), "item": "food_apple", "model": "res://assets/models/env_nature/bushberries_1.glb", "scale": 0.75},
			{"name": "Jamur Hutan", "xz": Vector2(-24, 12), "item": "potion_s", "model": "res://assets/models/env_nature/mushroom_2.glb", "scale": 2.2},
			{"name": "Bunga Bintang", "xz": Vector2(18, 12), "item": "food_apple", "model": "res://assets/models/env_nature/flowers.glb", "scale": 1.4},
			{"name": "Jamur Emas", "xz": Vector2(28, -6), "item": "potion_s", "model": "res://assets/models/env_nature/mushroom_3.glb", "scale": 2.0},
			{"name": "Apel Liar", "xz": Vector2(-18, -22), "item": "food_apple", "model": "res://assets/models/env_crops/apple_crop.glb", "scale": 1.8},
			{"name": "Labu Hutan", "xz": Vector2(16, -34), "item": "food_apple", "model": "res://assets/models/env_crops/pumpkin_crop.glb", "scale": 1.1},
			{"name": "Batu Kristal Hutan", "xz": Vector2(-34, -8), "item": "potion_s", "model": "res://assets/models/items/starlight_stone.glb", "scale": 1.5, "gold": 25},
		],
		"campfires": [
			{"name": "Api Unggun Pos Pemandu", "xz": Vector2(-8, 22)},
			{"name": "Api Unggun Hutan Utara", "xz": Vector2(12, -26)},
		],
		"signposts": [
			{"title": "Penunjuk Hutan", "xz": Vector2(4.5, 42), "msg": "Utara: Pos Pemandu & Jembatan Sungai -> Kota SunnyHarbor!", "rot": -15.0},
			{"title": "Persimpangan Sungai", "xz": Vector2(6.5, -8), "msg": "Utara: Gerbang Kota SunnyHarbor | Barat/Timur: Hutan Berburu & Peti Rahasia", "rot": 20.0},
		],
		"portals": [
			{"target": "SunnyHarbor", "label": "Kota SunnyHarbor (Safe)", "xz": Vector2(0, -56), "tag": "from_forest", "color": Color("#45D8FF"), "rot": 0.0},
		],
		"npcs": [
			{"name": "Lina", "role": "Pemandu Hutan", "xz": Vector2(-6.5, 24.5), "rot": 30.0, "model": "res://assets/models/npcs/npc_forest_guide.glb", "line": "Selamat datang di Hutan Starlight! Seberangi jembatan berlentera di utara untuk menuju Kota SunnyHarbor."},
			{"name": "Kaelen", "role": "Pengintai Rimba", "xz": Vector2(6.5, -14.0), "rot": -40.0, "model": "res://assets/models/npcs/npc_hunter_master.glb", "line": "Hati-hati dengan Blue Slime & Forest Frog di padang depan. Jangan lupa cek peti harta di cabang jalan barat!"},
		],
		"monsters": [
			{"id": "slime_blue", "xz": Vector2(-4, -18), "model": "res://assets/models/monsters/slime.glb", "name": "Blue Slime"},
			{"id": "slime_blue", "xz": Vector2(8, -22), "model": "res://assets/models/monsters/slime.glb", "name": "Blue Slime"},
			{"id": "slime_blue", "xz": Vector2(-12, -28), "model": "res://assets/models/monsters/slime_crimson.glb", "name": "Crimson Slime"},
			{"id": "frog_forest", "xz": Vector2(14, -14), "model": "res://assets/models/monsters/frog.glb", "name": "Forest Frog"},
			{"id": "frog_forest", "xz": Vector2(-24, -12), "model": "res://assets/models/monsters/frog.glb", "name": "Forest Frog"},
			{"id": "frog_forest", "xz": Vector2(26, -20), "model": "res://assets/models/monsters/puglin.glb", "name": "Wild Puglin"},
			{"id": "slime_blue", "xz": Vector2(-34, -16), "model": "res://assets/models/monsters/imp.glb", "name": "Forest Imp"},
		],
	}


static func _polish_sunny_harbor(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 1) Endless Animated Ocean Horizon (680m x 680m) to the South + Stone Quay + Wooden Pier Railing + Flanking Reefs
	var pier_gaps: Array[Dictionary] = [
		{"xz": Vector2(-20.0, 44.4), "r": 5.5},
		{"xz": Vector2(20.0, 44.4),  "r": 5.5},
		{"xz": Vector2(0.0, 44.4),   "r": 4.2},
	]
	MapBoundaryBuilder.build_ocean_horizon(zone, -0.35, Color("#2ED4FC"), Color("#125EA8"), "S", 48.0, 128.0, pier_gaps)

	# 2) Towering Fortified Town Walls on North, West & East (stopping cleanly at harbor edge z = 44.5)
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(0.0, -64.0),  "r": 8.5},  # North Gate -> SlimeCavern Dungeon
		{"xz": Vector2(64.0, 0.0),   "r": 8.5},  # East Gate -> SunnyMeadow
		{"xz": Vector2(-64.0, 0.0),  "r": 8.5},  # West Gate -> SuncoastOasis
	]
	MapBoundaryBuilder.build_castle_wall_ring(zone, 152.0, ["N", "W", "E"], gate_gaps, Color("#C6CBD4"), Color("#3880E0"), 9.2, 44.5)

	# 3) Distant Green Foothills & Trees OUTSIDE the city walls (N, W, E) so horizon is lush & framed 360°!
	MapBoundaryBuilder.build_cliff_ring(zone, 174.0, ["N", "W", "E"], Color("#5D737C"), Color("#4B9449"), 14.0, 25.0, 2021)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2099
	var pine_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/pinetree_2.glb")
	var oak_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/commontree_1.glb")
	if not pine_ex.is_empty() and not oak_ex.is_empty():
		var pxforms: Array[Transform3D] = []
		var oxforms: Array[Transform3D] = []
		var p_lxf: Transform3D = pine_ex["xform"] as Transform3D
		var o_lxf: Transform3D = oak_ex["xform"] as Transform3D
		for i: int in range(96):
			var side_i: int = i % 3
			var px: float = 0.0
			var pz: float = 0.0
			if side_i == 0: # Outside North wall
				px = rng.randf_range(-74.0, 74.0)
				if absf(px) < 12.0:
					px += 16.0 if px >= 0.0 else -16.0
				pz = rng.randf_range(-79.0, -69.0)
			elif side_i == 1: # Outside West wall (above ocean shore)
				px = rng.randf_range(-79.0, -69.0)
				pz = rng.randf_range(-68.0, 34.0)
			else: # Outside East wall (above ocean shore)
				px = rng.randf_range(69.0, 79.0)
				pz = rng.randf_range(-68.0, 34.0)
			var py: float = _sample_height(px, pz, cfg) - 0.25
			var sc: float = rng.randf_range(2.6, 4.0)
			var b: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc)
			if i % 2 == 0:
				pxforms.append(Transform3D(b, Vector3(px, py, pz)) * p_lxf)
			else:
				oxforms.append(Transform3D(b, Vector3(px, py, pz)) * o_lxf)
		_add_multimesh_node(zone, "MM_OutsideWallPines", pine_ex["mesh"] as Mesh, pxforms)
		_add_multimesh_node(zone, "MM_OutsideWallOaks", oak_ex["mesh"] as Mesh, oxforms)
		zone.total_tree_instances += pxforms.size() + oxforms.size()

	# 4) Twin Chibi WatchTowers & Royal Banners flanking all 3 Town Gates + 2 Harbor Lighthouse Corners!
	var gate_towers: Array[Dictionary] = [
		# North Gate (SlimeCavern)
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-8.2, -62.5), "rot": 0.0,   "scale": 1.38},
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(8.2, -62.5),  "rot": 0.0,   "scale": 1.38},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(-5.2, -57.0), "rot": 0.0,   "scale": 1.25},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(5.2, -57.0),  "rot": 0.0,   "scale": 1.25},
		# East Gate (SunnyMeadow)
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(62.5, -8.2),  "rot": -90.0, "scale": 1.38},
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(62.5, 8.2),   "rot": -90.0, "scale": 1.38},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(57.0, -5.0),  "rot": -90.0, "scale": 1.25},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(57.0, 5.0),   "rot": -90.0, "scale": 1.25},
		# West Gate (SuncoastOasis)
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-62.5, -8.2), "rot": 90.0,  "scale": 1.38},
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-62.5, 8.2),  "rot": 90.0,  "scale": 1.38},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(-57.0, -5.0), "rot": 90.0,  "scale": 1.25},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(-57.0, 5.0),  "rot": 90.0,  "scale": 1.25},
		# Guild Hall & Government Terrace Banners (placed cleanly on top of the elevated civic terraces!)
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(-22.5, -24.0),"rot": 0.0,   "scale": 1.25, "y_off": 2.2},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(-12.5, -24.0),"rot": 0.0,   "scale": 1.25, "y_off": 2.2},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(12.5, -24.0), "rot": 0.0,   "scale": 1.25, "y_off": 2.2},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(22.5, -24.0), "rot": 0.0,   "scale": 1.25, "y_off": 2.2},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(-5.0, 39.5),  "rot": 180.0, "scale": 1.15},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(5.0, 39.5),   "rot": 180.0, "scale": 1.15},
	]
	for gt: Dictionary in gate_towers:
		var p2: Vector2 = gt["xz"] as Vector2
		_spawn_static_prop(zone, String(gt["path"]), Vector3(p2.x, _sample_height(p2.x, p2.y, cfg) + float(gt.get("y_off", 0.0)), p2.y), float(gt["rot"]), float(gt["scale"]), false)

	# 4b) Grand Elevated Stone Terraces with Wide Walkable Royal Stairs for Balai Guild (West) & Balai Pemerintah (East)!
	_build_civic_terrace_with_stairs(zone, "BalaiGuildTerrace", Vector3(-17.5, 0.0, -32.0), Vector2(21.0, 18.0), 2.2, Color("#3376D9"), Color("#F5C84B"), 1.0)
	_build_civic_terrace_with_stairs(zone, "BalaiPemerintahTerrace", Vector3(17.5, 0.0, -32.0), Vector2(21.0, 18.0), 2.2, Color("#C9424B"), Color("#F5C84B"), -1.0)

	# 5) Wooden Coastal Boardwalk Piers extending from Stone Quay cleanly out over the ocean + Plaza Benches & Starlight Farm Fence!
	var detail_root: Node3D = Node3D.new()
	detail_root.name = "SunnyHarborHandcraftedDetails"
	zone.add_child(detail_root)

	var wood_mat: StandardMaterial3D = StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#A8733E")
	wood_mat.roughness = 0.68
	var dark_wood: StandardMaterial3D = StandardMaterial3D.new()
	dark_wood.albedo_color = Color("#6D4624")
	dark_wood.roughness = 0.74
	var glow_mat: StandardMaterial3D = StandardMaterial3D.new()
	glow_mat.albedo_color = Color("#FFE28A")
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("#FFD666")
	glow_mat.emission_energy_multiplier = 2.6

	# Central Ferry Viewing Pier (x=0, z=43.2..53.5) + West/East Waterfront Piers cleanly aligned under Port & Dock!
	for pier_x: float in [-20.0, 0.0, 20.0]:
		var is_center: bool = absf(pier_x) < 1.0
		var deck_len: float = 10.5 if is_center else 8.2
		var deck_w: float = 6.2 if is_center else 8.0
		var deck_m: BoxMesh = BoxMesh.new()
		deck_m.size = Vector3(deck_w, 0.34, deck_len)
		deck_m.material = wood_mat
		var deck_mi: MeshInstance3D = MeshInstance3D.new()
		deck_mi.mesh = deck_m
		deck_mi.position = Vector3(pier_x, 0.06, 43.0 + deck_len * 0.5)
		detail_root.add_child(deck_mi)

		# Support pilings + glowing harbor pier lanterns at the ocean end
		var piling_m: CylinderMesh = CylinderMesh.new()
		piling_m.top_radius = 0.20; piling_m.bottom_radius = 0.24; piling_m.height = 2.6; piling_m.material = dark_wood
		var lamp_orb: SphereMesh = SphereMesh.new()
		lamp_orb.radius = 0.24; lamp_orb.height = 0.44; lamp_orb.material = glow_mat
		for sx: float in [-1.0, 1.0]:
			for pz_off: float in [2.2, deck_len - 0.5]:
				var pil: MeshInstance3D = MeshInstance3D.new()
				pil.mesh = piling_m
				pil.position = Vector3(pier_x + sx * (deck_w * 0.44), -0.35, 43.0 + pz_off)
				detail_root.add_child(pil)
			if is_center:
				# Harbor lantern post + side rope rail along central ferry pier
				var lp: MeshInstance3D = MeshInstance3D.new()
				lp.mesh = piling_m
				lp.position = Vector3(pier_x + sx * (deck_w * 0.44), 1.35, 43.0 + deck_len - 0.5)
				detail_root.add_child(lp)
				var orb: MeshInstance3D = MeshInstance3D.new()
				orb.mesh = lamp_orb
				orb.position = Vector3(pier_x + sx * (deck_w * 0.44), 2.75, 43.0 + deck_len - 0.5)
				detail_root.add_child(orb)
				var side_rail: BoxMesh = BoxMesh.new()
				side_rail.size = Vector3(0.12, 0.14, deck_len - 1.0)
				side_rail.material = wood_mat
				var sr_mi: MeshInstance3D = MeshInstance3D.new()
				sr_mi.mesh = side_rail
				sr_mi.position = Vector3(pier_x + sx * (deck_w * 0.44), 0.96, 43.0 + deck_len * 0.5)
				detail_root.add_child(sr_mi)

	# 5b) Curated Urban Park Trees & Flowerbeds INSIDE the fortified town (so neighborhoods feel lush & cozy, never empty!)
	var birch_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/birchtree_2.glb")
	var bush_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/bush_2.glb")
	var flw_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/flowers.glb")
	var park_tree_pts: Array[Vector2] = [
		# Around South Plaza corners (keeping North Guild & Government staircases 100% open & unobstructed!)
		Vector2(-12, 17), Vector2(12, 17),
		# North Civic District outer gardens (keeping elevated terraces clear!)
		Vector2(-31, -30), Vector2(31, -30), Vector2(-24, -52), Vector2(24, -52),
		Vector2(-54, -48), Vector2(54, -48), Vector2(-54, -22), Vector2(54, -22),
		Vector2(-10, -52), Vector2(10, -52),
		# West Market & Cottage Gardens
		Vector2(-28, -15), Vector2(-43, -8), Vector2(-55, -10), Vector2(-55, 14),
		Vector2(-24, 29), Vector2(-39, 29), Vector2(-55, 29), Vector2(-10, 30),
		# East Blacksmith, Windmill & Starlight Farm perimeter
		Vector2(29, -20), Vector2(55, -26), Vector2(55, -8), Vector2(26, -7),
		Vector2(55, 14), Vector2(55, 28), Vector2(23, 30), Vector2(10, 30),
		Vector2(36, 35), Vector2(48, 35), Vector2(25, 17),
		# Outer harbor promenade shade trees (keeping central portal waterfront vista wide open!)
		Vector2(-46, 40), Vector2(-13, 33), Vector2(13, 33), Vector2(46, 40),
	]
	if not birch_ex.is_empty() and not oak_ex.is_empty():
		var bxforms: Array[Transform3D] = []
		var oxforms2: Array[Transform3D] = []
		var bsh_xforms: Array[Transform3D] = []
		var flw_xforms: Array[Transform3D] = []
		var b_lxf: Transform3D = birch_ex["xform"] as Transform3D
		var o_lxf2: Transform3D = oak_ex["xform"] as Transform3D
		var bs_lxf: Transform3D = bush_ex["xform"] as Transform3D if not bush_ex.is_empty() else Transform3D.IDENTITY
		var fl_lxf: Transform3D = flw_ex["xform"] as Transform3D if not flw_ex.is_empty() else Transform3D.IDENTITY
		for ti: int in range(park_tree_pts.size()):
			var tp: Vector2 = park_tree_pts[ti]
			var py: float = _sample_height(tp.x, tp.y, cfg) - 0.06
			var sc: float = rng.randf_range(1.65, 2.35)
			var tb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc)
			if ti % 2 == 0:
				bxforms.append(Transform3D(tb, Vector3(tp.x, py, tp.y)) * b_lxf)
			else:
				oxforms2.append(Transform3D(tb, Vector3(tp.x, py, tp.y)) * o_lxf2)
			# Cluster decorative garden bushes & flowers right around each town tree!
			if not bush_ex.is_empty():
				for k: int in range(2):
					var ang_b: float = rng.randf_range(0.0, TAU)
					var bp: Vector2 = tp + Vector2(cos(ang_b), sin(ang_b)) * rng.randf_range(1.4, 2.3)
					bsh_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.75, 1.15)), Vector3(bp.x, _sample_height(bp.x, bp.y, cfg) - 0.04, bp.y)) * bs_lxf)
			if not flw_ex.is_empty():
				for k: int in range(3):
					var ang_f: float = rng.randf_range(0.0, TAU)
					var fp: Vector2 = tp + Vector2(cos(ang_f), sin(ang_f)) * rng.randf_range(1.6, 3.0)
					flw_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.0, 1.45)), Vector3(fp.x, _sample_height(fp.x, fp.y, cfg) - 0.02, fp.y)) * fl_lxf)
		_add_multimesh_node(zone, "MM_TownParkBirches", birch_ex["mesh"] as Mesh, bxforms)
		_add_multimesh_node(zone, "MM_TownParkOaks", oak_ex["mesh"] as Mesh, oxforms2)
		if not bsh_xforms.is_empty():
			_add_multimesh_node(zone, "MM_TownParkBushes", bush_ex["mesh"] as Mesh, bsh_xforms)
			zone.total_clutter_instances += bsh_xforms.size()
		if not flw_xforms.is_empty():
			_add_multimesh_node(zone, "MM_TownParkFlowers", flw_ex["mesh"] as Mesh, flw_xforms)
			zone.total_clutter_instances += flw_xforms.size()
		zone.total_tree_instances += bxforms.size() + oxforms2.size()

	# 4 Cozy Town Plaza Benches circling the Central Fountain Ring (r = 12.2m)
	var bench_seat: BoxMesh = BoxMesh.new(); bench_seat.size = Vector3(2.4, 0.14, 0.65); bench_seat.material = wood_mat
	var bench_back: BoxMesh = BoxMesh.new(); bench_back.size = Vector3(2.4, 0.55, 0.12); bench_back.material = wood_mat
	var bench_leg: BoxMesh = BoxMesh.new(); bench_leg.size = Vector3(0.16, 0.52, 0.58); bench_leg.material = dark_wood
	for bi: int in range(4):
		var ang: float = deg_to_rad(45.0 + float(bi) * 90.0)
		var bx: float = cos(ang) * 12.6
		var bz: float = sin(ang) * 12.6
		var bench: Node3D = Node3D.new()
		bench.position = Vector3(bx, _sample_height(bx, bz, cfg), bz)
		bench.rotation.y = -ang + PI * 0.5
		var seat_mi: MeshInstance3D = MeshInstance3D.new(); seat_mi.mesh = bench_seat; seat_mi.position = Vector3(0.0, 0.48, 0.0); bench.add_child(seat_mi)
		var back_mi: MeshInstance3D = MeshInstance3D.new(); back_mi.mesh = bench_back; back_mi.position = Vector3(0.0, 0.80, -0.28); bench.add_child(back_mi)
		for lx: float in [-0.95, 0.95]:
			var leg_mi: MeshInstance3D = MeshInstance3D.new(); leg_mi.mesh = bench_leg; leg_mi.position = Vector3(lx, 0.25, 0.0); bench.add_child(leg_mi)
		detail_root.add_child(bench)

	# Cozy Wooden Fence neatly framing the Starlight Farm (x: 28..50, z: 14..32) with an open West gate!
	var f_post: CylinderMesh = CylinderMesh.new(); f_post.top_radius = 0.09; f_post.bottom_radius = 0.11; f_post.height = 1.1; f_post.material = dark_wood
	var f_rail: BoxMesh = BoxMesh.new(); f_rail.size = Vector3(3.1, 0.12, 0.09); f_rail.material = wood_mat
	var farm_segs: Array = [
		[Vector2(28, 14), Vector2(50, 14)],
		[Vector2(50, 14), Vector2(50, 32)],
		[Vector2(50, 32), Vector2(28, 32)],
		[Vector2(28, 14), Vector2(28, 20)],
		[Vector2(28, 26), Vector2(28, 32)],
	]
	for seg in farm_segs:
		var a: Vector2 = seg[0] as Vector2
		var b: Vector2 = seg[1] as Vector2
		var dist: float = a.distance_to(b)
		var steps_f: int = maxi(1, int(round(dist / 3.0)))
		var ang_f: float = -atan2(b.y - a.y, b.x - a.x)
		for k: int in range(steps_f + 1):
			var p: Vector2 = a.lerp(b, float(k) / float(steps_f))
			var py: float = _sample_height(p.x, p.y, cfg)
			var po: MeshInstance3D = MeshInstance3D.new(); po.mesh = f_post; po.position = Vector3(p.x, py + 0.52, p.y); detail_root.add_child(po)
			if k < steps_f:
				var p2: Vector2 = a.lerp(b, float(k + 1) / float(steps_f))
				var mid: Vector2 = p.lerp(p2, 0.5)
				for ry: float in [0.40, 0.80]:
					var rl: MeshInstance3D = MeshInstance3D.new(); rl.mesh = f_rail
					rl.position = Vector3(mid.x, py + ry, mid.y); rl.rotation.y = ang_f
					detail_root.add_child(rl)


static func _build_civic_terrace_with_stairs(
	zone: WorldZoneScene,
	node_name: String,
	center_pos: Vector3,
	plat_size: Vector2,
	height: float,
	carpet_col: Color,
	gold_col: Color,
	inner_side_sign: float
) -> void:
	# Builds a grand elevated pastel-stone civic terrace (platform + decorative trim + perimeter balustrades
	# + wide front grand staircase with royal carpet + side staircase facing North Boulevard + walkable StaticBody3D colliders!)
	var root: Node3D = Node3D.new()
	root.name = node_name
	root.position = center_pos
	zone.add_child(root)

	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color("#D6D9E0")
	stone_mat.roughness = 0.68
	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#B5BDC8")
	trim_mat.roughness = 0.72
	var floor_mat: StandardMaterial3D = StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#E7E2D5")
	floor_mat.roughness = 0.65
	var carpet_mat: StandardMaterial3D = StandardMaterial3D.new()
	carpet_mat.albedo_color = carpet_col
	carpet_mat.roughness = 0.58
	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = gold_col
	gold_mat.metallic = 0.60
	gold_mat.roughness = 0.30
	var glow_mat: StandardMaterial3D = StandardMaterial3D.new()
	glow_mat.albedo_color = Color("#FFF0A8")
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("#FFE07D")
	glow_mat.emission_energy_multiplier = 2.6

	var hw: float = plat_size.x * 0.5
	var hd: float = plat_size.y * 0.5

	# 1) Main Elevated Stone Platform + Cornice Lip + Top Tile Deck
	var base_m: BoxMesh = BoxMesh.new()
	base_m.size = Vector3(plat_size.x, height, plat_size.y)
	base_m.material = stone_mat
	var base_mi: MeshInstance3D = MeshInstance3D.new()
	base_mi.mesh = base_m
	base_mi.position = Vector3(0.0, height * 0.5 - 0.04, 0.0)
	root.add_child(base_mi)

	var deck_m: BoxMesh = BoxMesh.new()
	deck_m.size = Vector3(plat_size.x + 0.45, 0.22, plat_size.y + 0.45)
	deck_m.material = floor_mat
	var deck_mi: MeshInstance3D = MeshInstance3D.new()
	deck_mi.mesh = deck_m
	deck_mi.position = Vector3(0.0, height - 0.11, 0.0)
	root.add_child(deck_mi)

	# Royal carpet runner across top terrace floor leading straight to building doorway
	var top_carpet: BoxMesh = BoxMesh.new()
	top_carpet.size = Vector3(4.2, 0.05, plat_size.y * 0.55)
	top_carpet.material = carpet_mat
	var tc_mi: MeshInstance3D = MeshInstance3D.new()
	tc_mi.mesh = top_carpet
	tc_mi.position = Vector3(0.0, height + 0.025, hd * 0.42)
	root.add_child(tc_mi)

	# 2) Fortified Courtyard Castle/Guild Walls, Battlements, Corner Watchtowers & Arch Gateways!
	var roof_mat: StandardMaterial3D = StandardMaterial3D.new()
	roof_mat.albedo_color = carpet_col
	roof_mat.roughness = 0.52

	var wall_h: float = 3.6
	var low_rail_h: float = 1.05
	var front_stair_w: float = 6.8
	var side_stair_w: float = 4.4
	var merlon_m: BoxMesh = BoxMesh.new(); merlon_m.size = Vector3(1.15, 0.72, 0.72); merlon_m.material = floor_mat

	# Helper to place crenellated castle/guild wall segment
	var add_crenellated_wall := func(w_pos: Vector3, w_len: float, w_h: float, is_z_axis: bool) -> void:
		var wm: BoxMesh = BoxMesh.new()
		wm.size = Vector3(0.85, w_h, w_len) if is_z_axis else Vector3(w_len, w_h, 0.85)
		wm.material = stone_mat
		var wmi: MeshInstance3D = MeshInstance3D.new()
		wmi.mesh = wm
		wmi.position = w_pos + Vector3(0.0, w_h * 0.5, 0.0)
		root.add_child(wmi)

		var cm: BoxMesh = BoxMesh.new()
		cm.size = Vector3(1.10, 0.30, w_len + 0.12) if is_z_axis else Vector3(w_len + 0.12, 0.30, 1.10)
		cm.material = trim_mat
		var cmi: MeshInstance3D = MeshInstance3D.new()
		cmi.mesh = cm
		cmi.position = w_pos + Vector3(0.0, w_h + 0.15, 0.0)
		root.add_child(cmi)

		var m_cnt: int = maxi(2, int(floor(w_len / 2.2)))
		for mi_i: int in range(m_cnt):
			var off: float = -w_len * 0.5 + (float(mi_i) + 0.5) * (w_len / float(m_cnt))
			var mm_mi: MeshInstance3D = MeshInstance3D.new()
			mm_mi.mesh = merlon_m
			mm_mi.rotation.y = PI * 0.5 if is_z_axis else 0.0
			mm_mi.position = w_pos + (Vector3(0.0, w_h + 0.62, off) if is_z_axis else Vector3(off, w_h + 0.62, 0.0))
			root.add_child(mm_mi)

	# Tall fortified castle wall along Back (North) & Outer flank of Guild / Government Castle!
	add_crenellated_wall.call(Vector3(0.0, height, -hd + 0.42), plat_size.x, wall_h, false)
	var outer_x: float = -inner_side_sign * (hw - 0.42)
	add_crenellated_wall.call(Vector3(outer_x, height, 0.0), plat_size.y, wall_h, true)

	# Medium fortified crenellated parapet walls along Front (South) & Inner Boulevard side (flanking stairs!)
	var front_wing: float = (plat_size.x - front_stair_w) * 0.5
	for sx: float in [-1.0, 1.0]:
		add_crenellated_wall.call(Vector3(sx * (front_stair_w * 0.5 + front_wing * 0.5), height, hd - 0.42), front_wing, 2.0, false)

	var inner_x: float = inner_side_sign * (hw - 0.42)
	var side_wing_n: float = (plat_size.y * 0.5) - 0.5
	var side_wing_s: float = (plat_size.y * 0.5) - side_stair_w + 0.5
	add_crenellated_wall.call(Vector3(inner_x, height, -hd + side_wing_n * 0.5), side_wing_n, 2.4, true)
	add_crenellated_wall.call(Vector3(inner_x, height, hd - side_wing_s * 0.5), side_wing_s, 1.8, true)

	# 4 Mini Castle Corner Towers (tall conical-roofed turrets at rear corners + battlemented gate turrets at front corners!)
	var turret_m: CylinderMesh = CylinderMesh.new(); turret_m.radial_segments = 14; turret_m.top_radius = 1.35; turret_m.bottom_radius = 1.55; turret_m.height = 5.6; turret_m.material = stone_mat
	var turret_rim: CylinderMesh = CylinderMesh.new(); turret_rim.radial_segments = 14; turret_rim.top_radius = 1.65; turret_rim.bottom_radius = 1.45; turret_rim.height = 0.55; turret_rim.material = trim_mat
	var turret_roof: CylinderMesh = CylinderMesh.new(); turret_roof.radial_segments = 14; turret_roof.top_radius = 0.12; turret_roof.bottom_radius = 1.90; turret_roof.height = 2.8; turret_roof.material = roof_mat
	var turret_fin: SphereMesh = SphereMesh.new(); turret_fin.radius = 0.28; turret_fin.height = 0.56; turret_fin.material = gold_mat

	for c_pos: Vector3 in [Vector3(-hw + 0.3, height, -hd + 0.3), Vector3(hw - 0.3, height, -hd + 0.3), Vector3(outer_x, height, hd - 0.3)]:
		var tm: MeshInstance3D = MeshInstance3D.new(); tm.mesh = turret_m; tm.position = c_pos + Vector3(0.0, 2.8, 0.0); root.add_child(tm)
		var tr: MeshInstance3D = MeshInstance3D.new(); tr.mesh = turret_rim; tr.position = c_pos + Vector3(0.0, 5.5, 0.0); root.add_child(tr)
		var tf: MeshInstance3D = MeshInstance3D.new(); tf.mesh = turret_roof; tf.position = c_pos + Vector3(0.0, 7.1, 0.0); root.add_child(tf)
		var tn: MeshInstance3D = MeshInstance3D.new(); tn.mesh = turret_fin; tn.position = c_pos + Vector3(0.0, 8.6, 0.0); root.add_child(tn)

	# Grand Entry Stone Archway framing the Top of the Royal Staircase!
	var gate_col_m: BoxMesh = BoxMesh.new(); gate_col_m.size = Vector3(1.15, 4.4, 1.15); gate_col_m.material = stone_mat
	var gate_cap_m: BoxMesh = BoxMesh.new(); gate_cap_m.size = Vector3(1.45, 0.35, 1.45); gate_cap_m.material = gold_mat
	for sx: float in [-1.0, 1.0]:
		var gcol: MeshInstance3D = MeshInstance3D.new(); gcol.mesh = gate_col_m
		gcol.position = Vector3(sx * (front_stair_w * 0.5 + 0.35), height + 2.2, hd - 0.35)
		root.add_child(gcol)
		var gcap: MeshInstance3D = MeshInstance3D.new(); gcap.mesh = gate_cap_m
		gcap.position = Vector3(sx * (front_stair_w * 0.5 + 0.35), height + 4.5, hd - 0.35)
		root.add_child(gcap)
	var lintel_m: BoxMesh = BoxMesh.new(); lintel_m.size = Vector3(front_stair_w + 2.2, 0.85, 1.20); lintel_m.material = stone_mat
	var lintel_mi: MeshInstance3D = MeshInstance3D.new(); lintel_mi.mesh = lintel_m
	lintel_mi.position = Vector3(0.0, height + 4.85, hd - 0.35)
	root.add_child(lintel_mi)
	var crest_m: BoxMesh = BoxMesh.new(); crest_m.size = Vector3(2.2, 1.15, 1.32); crest_m.material = roof_mat
	var crest_mi: MeshInstance3D = MeshInstance3D.new(); crest_mi.mesh = crest_m
	crest_mi.position = Vector3(0.0, height + 5.15, hd - 0.35)
	root.add_child(crest_mi)
	var crest_emblem: SphereMesh = SphereMesh.new(); crest_emblem.radius = 0.42; crest_emblem.height = 0.84; crest_emblem.material = gold_mat
	var emb_mi: MeshInstance3D = MeshInstance3D.new(); emb_mi.mesh = crest_emblem
	emb_mi.position = Vector3(0.0, height + 5.85, hd - 0.35)
	root.add_child(emb_mi)

	# Glowing royal stone lantern pillars at inner corner & foot of the grand staircase
	var pil_m: CylinderMesh = CylinderMesh.new(); pil_m.top_radius = 0.34; pil_m.bottom_radius = 0.42; pil_m.height = 1.55; pil_m.material = stone_mat
	var cap_m: CylinderMesh = CylinderMesh.new(); cap_m.top_radius = 0.46; cap_m.bottom_radius = 0.46; cap_m.height = 0.18; cap_m.material = gold_mat
	var orb_m: SphereMesh = SphereMesh.new(); orb_m.radius = 0.28; orb_m.height = 0.50; orb_m.material = glow_mat
	var pillar_spots: Array[Vector3] = [
		Vector3(inner_x, height, hd - 0.3),
		Vector3(-front_stair_w * 0.5 - 0.25, 0.0, hd + 5.8),
		Vector3(front_stair_w * 0.5 + 0.25, 0.0, hd + 5.8),
	]
	for pspot: Vector3 in pillar_spots:
		var pm_mi: MeshInstance3D = MeshInstance3D.new(); pm_mi.mesh = pil_m; pm_mi.position = pspot + Vector3(0.0, 0.77, 0.0); root.add_child(pm_mi)
		var cm_mi: MeshInstance3D = MeshInstance3D.new(); cm_mi.mesh = cap_m; cm_mi.position = pspot + Vector3(0.0, 1.58, 0.0); root.add_child(cm_mi)
		var om_mi: MeshInstance3D = MeshInstance3D.new(); om_mi.mesh = orb_m; om_mi.position = pspot + Vector3(0.0, 1.92, 0.0); root.add_child(om_mi)

	# 3) Wide Front Grand Staircase (9 crisp stone steps + central royal carpet + sloped side stringer walls!)
	var n_steps: int = 9
	var stair_run: float = 5.6
	var step_d: float = stair_run / float(n_steps)
	var step_h: float = height / float(n_steps)
	for si: int in range(n_steps):
		var cur_h: float = height - float(si) * step_h
		var sz_pos: float = hd + (float(si) + 0.5) * step_d
		var sm: BoxMesh = BoxMesh.new()
		sm.size = Vector3(front_stair_w, cur_h, step_d + 0.06)
		sm.material = floor_mat if si % 2 == 0 else stone_mat
		var smi: MeshInstance3D = MeshInstance3D.new()
		smi.mesh = sm
		smi.position = Vector3(0.0, cur_h * 0.5, sz_pos)
		root.add_child(smi)

		# Royal carpet strip running smoothly down every step!
		var cm: BoxMesh = BoxMesh.new()
		cm.size = Vector3(3.6, 0.06, step_d + 0.08)
		cm.material = carpet_mat
		var cmi: MeshInstance3D = MeshInstance3D.new()
		cmi.mesh = cm
		cmi.position = Vector3(0.0, cur_h + 0.03, sz_pos)
		root.add_child(cmi)

	# Sloped stone stair cheek walls flanking left & right of front staircase
	var ramp_len: float = sqrt(stair_run * stair_run + height * height) + 0.4
	var ramp_ang: float = atan2(height, stair_run)
	var cheek_m: BoxMesh = BoxMesh.new()
	cheek_m.size = Vector3(0.55, 1.15, ramp_len)
	cheek_m.material = trim_mat
	for sx: float in [-1.0, 1.0]:
		var chk: MeshInstance3D = MeshInstance3D.new()
		chk.mesh = cheek_m
		chk.position = Vector3(sx * (front_stair_w * 0.5 + 0.25), height * 0.5 + 0.35, hd + stair_run * 0.5)
		chk.rotation.x = ramp_ang
		root.add_child(chk)

	# 4) Secondary Side Staircase facing the Central North Boulevard (for seamless side access!)
	var side_run: float = 4.5
	var s_steps: int = 8
	var s_step_d: float = side_run / float(s_steps)
	var s_step_h: float = height / float(s_steps)
	var side_stair_z: float = 2.0
	for si: int in range(s_steps):
		var cur_h: float = height - float(si) * s_step_h
		var sx_pos: float = inner_side_sign * (hw + (float(si) + 0.5) * s_step_d)
		var sm: BoxMesh = BoxMesh.new()
		sm.size = Vector3(s_step_d + 0.06, cur_h, side_stair_w)
		sm.material = floor_mat if si % 2 == 0 else stone_mat
		var smi: MeshInstance3D = MeshInstance3D.new()
		smi.mesh = sm
		smi.position = Vector3(sx_pos, cur_h * 0.5, side_stair_z)
		root.add_child(smi)

	# 5) Solid Walkable Colliders (Platform Deck + Smooth Front Stair Ramp + Smooth Side Stair Ramp!)
	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = node_name + "_Collider"
	sb.collision_layer = 1
	root.add_child(sb)

	var plat_cs: CollisionShape3D = CollisionShape3D.new()
	var plat_bx: BoxShape3D = BoxShape3D.new()
	plat_bx.size = Vector3(plat_size.x, height, plat_size.y)
	plat_cs.shape = plat_bx
	plat_cs.position = Vector3(0.0, height * 0.5, 0.0)
	sb.add_child(plat_cs)

	var front_cs: CollisionShape3D = CollisionShape3D.new()
	var front_bx: BoxShape3D = BoxShape3D.new()
	front_bx.size = Vector3(front_stair_w, 0.45, ramp_len)
	front_cs.shape = front_bx
	front_cs.position = Vector3(0.0, height * 0.5 - 0.16, hd + stair_run * 0.5)
	front_cs.rotation.x = ramp_ang
	sb.add_child(front_cs)

	var s_ramp_len: float = sqrt(side_run * side_run + height * height) + 0.4
	var s_ramp_ang: float = atan2(height, side_run)
	var side_cs: CollisionShape3D = CollisionShape3D.new()
	var side_bx: BoxShape3D = BoxShape3D.new()
	side_bx.size = Vector3(s_ramp_len, 0.45, side_stair_w)
	side_cs.shape = side_bx
	side_cs.position = Vector3(inner_side_sign * (hw + side_run * 0.5), height * 0.5 - 0.16, side_stair_z)
	side_cs.rotation.z = -inner_side_sign * s_ramp_ang
	sb.add_child(side_cs)


static func _cfg_sunny_harbor() -> Dictionary:
	# 160x160m Grand Cozy Chibi Coastal Harbor Town: FULL cobblestone street network connecting EVERY building & courtyard!
	var ns_ave: PackedVector2Array = PackedVector2Array([Vector2(0, 44), Vector2(0, 22), Vector2(0, 0), Vector2(0, -24), Vector2(0, -60)])
	var ew_ave: PackedVector2Array = PackedVector2Array([Vector2(-60, 0), Vector2(-26, 0), Vector2(0, 0), Vector2(26, 0), Vector2(60, 0)])
	var ring: PackedVector2Array = PackedVector2Array([
		Vector2(0, -18), Vector2(13, -13), Vector2(18, 0), Vector2(13, 13),
		Vector2(0, 18), Vector2(-13, 13), Vector2(-18, 0), Vector2(-13, -13), Vector2(0, -18)
	])
	var promenade: PackedVector2Array = PackedVector2Array([
		Vector2(-52, 37), Vector2(-24, 38), Vector2(0, 39), Vector2(24, 38), Vector2(52, 37)
	])
	# District side streets connecting EVERY house, market stall, guild terrace, castle, windmill & warehouse!
	var civic_front_ave: PackedVector2Array = PackedVector2Array([
		Vector2(-48, -14), Vector2(-34, -15), Vector2(-17.5, -16), Vector2(0, -18),
		Vector2(17.5, -16), Vector2(34, -15), Vector2(48, -14)
	])
	var north_outer_lane: PackedVector2Array = PackedVector2Array([
		Vector2(-46, -44), Vector2(-34, -49), Vector2(-17, -49), Vector2(0, -49),
		Vector2(17, -49), Vector2(34, -49), Vector2(46, -44)
	])
	var west_street_n: PackedVector2Array = PackedVector2Array([
		Vector2(-46, -44), Vector2(-46, -28), Vector2(-38, -20), Vector2(-34, -10), Vector2(-34, 0)
	])
	var west_street_s: PackedVector2Array = PackedVector2Array([
		Vector2(-24, 0), Vector2(-26, 12), Vector2(-24, 24), Vector2(-14, 24), Vector2(0, 24)
	])
	var west_outer_s: PackedVector2Array = PackedVector2Array([
		Vector2(-48, 0), Vector2(-46, 12), Vector2(-44, 24), Vector2(-38, 34), Vector2(-24, 38)
	])
	var east_street_n: PackedVector2Array = PackedVector2Array([
		Vector2(46, -44), Vector2(46, -28), Vector2(38, -18), Vector2(34, -10), Vector2(34, 0)
	])
	var east_street_s: PackedVector2Array = PackedVector2Array([
		Vector2(20, 0), Vector2(21, 14), Vector2(18, 25), Vector2(22, 36), Vector2(0, 24)
	])
	var east_outer_s: PackedVector2Array = PackedVector2Array([
		Vector2(50, 0), Vector2(52, 12), Vector2(53, 24), Vector2(50, 35), Vector2(30, 37)
	])
	var farm_gate_spur: PackedVector2Array = PackedVector2Array([
		Vector2(20, 23), Vector2(27, 23)
	])
	return {
		"size": 160.0, "seed": 2002, "hill_amp": 1.2, "rim_height": 4.0,
		"auto_pave_buildings": true,
		"custom_bounds": {"min_x": -60.0, "max_x": 60.0, "min_z": -60.0, "max_z": 43.2},
		"spawns": {"default": Vector3(0, 0, 28), "from_forest": Vector3(0, 0, 34), "from_meadow": Vector3(48, 0, 0)},
		"roads": [
			{"pts": ns_ave, "half_w": 4.8},
			{"pts": ew_ave, "half_w": 4.6},
			{"pts": ring, "half_w": 4.2},
			{"pts": promenade, "half_w": 3.8},
			{"pts": civic_front_ave, "half_w": 3.2},
			{"pts": north_outer_lane, "half_w": 3.0},
			{"pts": west_street_n, "half_w": 3.0},
			{"pts": west_street_s, "half_w": 3.4},
			{"pts": west_outer_s, "half_w": 2.9},
			{"pts": east_street_n, "half_w": 3.0},
			{"pts": east_street_s, "half_w": 3.0},
			{"pts": east_outer_s, "half_w": 2.8},
			{"pts": farm_gate_spur, "half_w": 2.4},
		],
		"clearings": [
			{"xz": Vector2(0, 0), "r": 58.0}, # Flat bustling fortified town plateau
		],
		"water": {
			"kind": "harbor_south", "shore_z": 48.0, "skip_small_plane": true,
			"plane_size": Vector2(160.0, 38.0), "plane_pos": Vector3(0.0, -0.35, 62.0),
			"shallow": Color("#2ED4FC"), "deep": Color("#125EA8")
		},
		"terrain_pal": {
			"grass_a": Color("#499446"), "grass_b": Color("#62AE54"), "hill": Color("#3B7A3D"),
			"road_a": Color("#C2B198"), "road_b": Color("#9A886F"), "bank": Color("#DFCC9E"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#2E8CE4"), "sky_hor": Color("#BCE6FF"), "gnd_bot": Color("#468646"),
			"fog_col": Color("#BEE6FA"), "fog_dens": 0.0020, "amb": 0.80, "sun_energy": 1.28,
			"sun_col": Color("#FFF5DE"), "particle_col": Color("#FFF5B8"), "particle_fall": false
		},
		"trees": [
			{"path": "res://assets/models/env_nature/commontree_1.glb", "count": 64, "s_min": 1.7, "s_max": 2.6, "road_pad": 5.5},
			{"path": "res://assets/models/env_nature/birchtree_2.glb",  "count": 52, "s_min": 1.7, "s_max": 2.5, "road_pad": 5.5},
			{"path": "res://assets/models/env_nature/pinetree_2.glb",   "count": 44, "s_min": 1.8, "s_max": 2.6, "road_pad": 5.5},
		],
		"clutter": [
			{"path": "res://assets/models/env_nature/flowers.glb", "count": 190, "s_min": 1.0, "s_max": 1.5, "hug_road": true},
			{"path": "res://assets/models/env_nature/bush_2.glb",  "count": 85,  "s_min": 0.8, "s_max": 1.35},
			{"path": "res://assets/models/env_nature/grass_2.glb", "count": 130, "s_min": 0.85, "s_max": 1.25, "hug_road": true},
		],
		"props": [
			# Central Fountain Plaza
			{"path": "res://assets/models/env_town/TownCenter_SecondAge_Level3.gltf", "xz": Vector2(0, 0), "rot": 0.0, "scale": 1.24},

			# === ELEVATED NORTH CIVIC DISTRICT (y_off = 2.2m on Grand Stone Terraces with Walkable Stairs!) ===
			# West Terrace: Balai Guild Utama + Sayap Quest
			{"path": "res://assets/models/env_town/Barracks_SecondAge_Level3.gltf",   "xz": Vector2(-16.5, -35.0), "rot": 0.0,  "scale": 1.38, "y_off": 2.2, "collider": true},
			{"path": "res://assets/models/env_town/Archery_SecondAge_Level1.gltf",    "xz": Vector2(-23.8, -30.5), "rot": 18.0, "scale": 1.00, "y_off": 2.2, "collider": true},
			# East Terrace: Balai Pemerintah Utama + Sayap Kantor Sipil
			{"path": "res://assets/models/env_town/TownCenter_FirstAge_Level3.gltf",  "xz": Vector2(16.5, -35.0),  "rot": 0.0,  "scale": 1.36, "y_off": 2.2, "collider": true},
			{"path": "res://assets/models/env_town/Temple_FirstAge_Level1.gltf",      "xz": Vector2(23.8, -30.5),  "rot": -18.0,"scale": 1.02, "y_off": 2.2, "collider": true},

			# North Outer Residential & Guard Mansions (behind & flanking both elevated civic halls)
			{"path": "res://assets/models/env_town/Houses_SecondAge_1_Level1.gltf",   "xz": Vector2(-17, -49), "rot": 10.0,  "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_2_Level1.gltf",   "xz": Vector2(17, -49),  "rot": -10.0, "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_3_Level1.gltf",    "xz": Vector2(-34, -49), "rot": 22.0,  "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_2_Level1.gltf",    "xz": Vector2(34, -49),  "rot": -22.0, "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Barracks_FirstAge_Level2.gltf",    "xz": Vector2(-46, -44), "rot": 35.0,  "scale": 1.20, "collider": true},
			{"path": "res://assets/models/env_town/Barracks_FirstAge_Level3.gltf",    "xz": Vector2(46, -44),  "rot": -35.0, "scale": 1.20, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_2_Level1.gltf",   "xz": Vector2(-37, -34), "rot": 85.0,  "scale": 1.16, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_1_Level1.gltf",   "xz": Vector2(37, -34),  "rot": -85.0, "scale": 1.16, "collider": true},
			{"path": "res://assets/models/env_town/Archery_FirstAge_Level2.gltf",     "xz": Vector2(-49, -30), "rot": 70.0,  "scale": 1.12, "collider": true},
			{"path": "res://assets/models/env_town/Archery_FirstAge_Level3.gltf",     "xz": Vector2(49, -30),  "rot": -70.0, "scale": 1.12, "collider": true},

			# === WEST DISTRICT: BUSTLING MARKET QUARTER & COZY CHIBI TOWNHOUSES ===
			{"path": "res://assets/models/env_town/Market_FirstAge_Level3.gltf",      "xz": Vector2(-20, 11),  "rot": 22.0,  "scale": 1.15},
			{"path": "res://assets/models/env_town/Market_SecondAge_Level2.gltf",     "xz": Vector2(-24, -10), "rot": -15.0, "scale": 1.15},
			{"path": "res://assets/models/env_town/Market_FirstAge_Level2.gltf",      "xz": Vector2(-34, 10),  "rot": 5.0,   "scale": 1.12},
			{"path": "res://assets/models/env_town/Market_SecondAge_Level1.gltf",     "xz": Vector2(-36, -10), "rot": -10.0, "scale": 1.12},
			{"path": "res://assets/models/env_town/Market_FirstAge_Level1.gltf",      "xz": Vector2(-24, 19),  "rot": 0.0,   "scale": 1.08},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level2.gltf",     "xz": Vector2(-48, -14), "rot": 40.0,  "scale": 1.16, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_2_Level1.gltf",   "xz": Vector2(-32, 24),  "rot": 45.0,  "scale": 1.20, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_1_Level1.gltf",   "xz": Vector2(-39, -21), "rot": 110.0, "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_2_Level1.gltf",    "xz": Vector2(-14, 24),  "rot": 15.0,  "scale": 1.16, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_3_Level1.gltf",    "xz": Vector2(-46, 20),  "rot": 20.0,  "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_1_Level1.gltf",    "xz": Vector2(-48, 8),   "rot": 80.0,  "scale": 1.16, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_1_Level1.gltf",   "xz": Vector2(-18, 31),  "rot": 0.0,   "scale": 1.14, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_2_Level1.gltf",    "xz": Vector2(-47, 31),  "rot": 12.0,  "scale": 1.14, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_2_Level1.gltf",   "xz": Vector2(-52, -2),  "rot": 90.0,  "scale": 1.14, "collider": true},
			{"path": "res://assets/models/env_town/Barrel.gltf",                      "xz": Vector2(-14, 15),  "rot": 0.0,   "scale": 1.05},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf",                "xz": Vector2(-16, 14),  "rot": 20.0,  "scale": 1.05},
			{"path": "res://assets/models/env_town/Barrel.gltf",                      "xz": Vector2(-29, 14),  "rot": 35.0,  "scale": 1.05},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf",                "xz": Vector2(-31, 13),  "rot": -15.0, "scale": 1.05},

			# === EAST DISTRICT: BLACKSMITH FORGE, TRAINING GROUND, WINDMILL & STARLIGHT FARM ===
			{"path": "res://assets/models/env_town/Windmill_FirstAge.gltf",           "xz": Vector2(36, -15),  "rot": -35.0, "scale": 1.26},
			{"path": "res://assets/models/env_town/Houses_SecondAge_2_Level1.gltf",   "xz": Vector2(20, 12),   "rot": -45.0, "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_1_Level1.gltf",   "xz": Vector2(14, 24),   "rot": -15.0, "scale": 1.16, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_3_Level1.gltf",    "xz": Vector2(19, 31),   "rot": -5.0,  "scale": 1.14, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_1_Level1.gltf",    "xz": Vector2(46, -10),  "rot": -85.0, "scale": 1.16, "collider": true},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level2.gltf",     "xz": Vector2(52, -18),  "rot": -75.0, "scale": 1.14, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_2_Level1.gltf",   "xz": Vector2(54, 8),    "rot": -95.0, "scale": 1.14, "collider": true},
			{"path": "res://assets/models/env_town/Farm_SecondAge_Level1.gltf",       "xz": Vector2(44, 18),   "rot": -20.0, "scale": 1.12},
			{"path": "res://assets/models/env_town/Farm_FirstAge_Level1.gltf",        "xz": Vector2(54, 20),   "rot": -90.0, "scale": 1.08},
			{"path": "res://assets/models/env_town/Farm_FirstAge_Level2.gltf",        "xz": Vector2(53, 31),   "rot": -110.0,"scale": 1.08},
			{"path": "res://assets/models/env_town/archery_target_arrows.glb",        "xz": Vector2(22, -10),  "rot": -90.0, "scale": 1.12},
			{"path": "res://assets/models/env_town/archery_target.glb",               "xz": Vector2(22, -14),  "rot": -90.0, "scale": 1.12},
			{"path": "res://assets/models/env_town/town_well.glb",                    "xz": Vector2(11, 11),   "rot": 0.0,   "scale": 1.06},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf",                "xz": Vector2(18, 8.5),  "rot": 15.0,  "scale": 1.0},

			# === SOUTH HARBOR WATERFRONT: PORT, TWIN DOCKS, WAREHOUSES & CARGO ===
			{"path": "res://assets/models/env_town/Port_FirstAge_Level2.gltf",        "xz": Vector2(-20, 48.0), "rot": 180.0, "scale": 1.18, "flat_y": true, "y_off": 0.12},
			{"path": "res://assets/models/env_town/Dock_FirstAge.gltf",               "xz": Vector2(20, 48.2),  "rot": 180.0, "scale": 1.24, "flat_y": true, "y_off": 0.12},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level1.gltf",     "xz": Vector2(-36, 31),   "rot": 10.0,  "scale": 1.10, "collider": true},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level1.gltf",     "xz": Vector2(31, 36),    "rot": -10.0, "scale": 1.08, "collider": true},
			{"path": "res://assets/models/env_town/Barrel.gltf",                      "xz": Vector2(-12, 41),   "rot": 0.0,   "scale": 1.05},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf",                "xz": Vector2(13, 41),    "rot": -25.0, "scale": 1.05},
		],
		"dummies": [
			{"name": "Training Dummy (Uji DPS)", "xz": Vector2(17.5, -8.5), "rot": -110.0},
			{"name": "Heavy Armor Dummy", "xz": Vector2(19.5, -13.5), "rot": -125.0},
		],
		"chests": [
			{"id": "sh_dock", "name": "Peti Dermaga SunnyHarbor", "xz": Vector2(-28, 41), "rarity": "rare", "gold": 120, "item": "potion_m", "qty": 2, "rot": 25.0},
			{"id": "sh_mill", "name": "Peti Kincir Angin", "xz": Vector2(44, -22), "rarity": "uncommon", "gold": 90, "item": "food_apple", "qty": 4, "rot": -60.0},
		],
		"gather_nodes": [
			{"name": "Gandum Starlight Farm", "xz": Vector2(31, 17), "item": "food_apple", "model": "res://assets/models/env_crops/wheat_3.glb", "scale": 1.35},
			{"name": "Jagung Manis", "xz": Vector2(35, 17), "item": "food_apple", "model": "res://assets/models/env_crops/corn_3.glb", "scale": 1.15},
			{"name": "Padi Emas", "xz": Vector2(39, 17), "item": "food_apple", "model": "res://assets/models/env_crops/rice_3.glb", "scale": 1.3},
			{"name": "Semangka Segar", "xz": Vector2(31, 22), "item": "food_apple", "model": "res://assets/models/env_crops/watermelon_3.glb", "scale": 1.2},
			{"name": "Tomat Merah", "xz": Vector2(35, 22), "item": "food_apple", "model": "res://assets/models/env_crops/tomato_3.glb", "scale": 1.1},
			{"name": "Selada Hijau", "xz": Vector2(39, 22), "item": "food_apple", "model": "res://assets/models/env_crops/lettuce_3.glb", "scale": 1.25},
			{"name": "Bit Merah", "xz": Vector2(31, 27), "item": "food_apple", "model": "res://assets/models/env_crops/beet_3.glb", "scale": 1.25},
			{"name": "Labu Emas", "xz": Vector2(36, 28), "item": "food_apple", "model": "res://assets/models/env_crops/pumpkin_crop.glb", "scale": 1.15},
			{"name": "Pohon Jeruk", "xz": Vector2(44, 26), "item": "food_apple", "model": "res://assets/models/env_crops/orange_3.glb", "scale": 0.95},
			{"name": "Apel Starlight", "xz": Vector2(45, 30), "item": "food_apple", "model": "res://assets/models/env_crops/apple_crop.glb", "scale": 1.5},
		],
		"campfires": [
			{"name": "Perapian Alun-Alun", "xz": Vector2(-11, 11)},
		],
		"signposts": [
			{"title": "Peta Kota SunnyHarbor", "xz": Vector2(5.5, 19), "msg": "Utara: Balai Guild & Pemerintah | Barat: Pasar & Oasis | Timur: Training, Farm & SunnyMeadow | Selatan: Pelabuhan & Hutan Starlight", "rot": 0.0},
		],
		"portals": [
			{"target": "StarlightForest", "label": "Hutan Starlight (Lv.1-10)", "xz": Vector2(0, 40.5), "tag": "from_town", "color": Color("#5EE896"), "rot": 180.0},
			{"target": "SunnyMeadow", "label": "Sunny Meadow (Lv.10-25)", "xz": Vector2(58, 0), "tag": "default", "color": Color("#FFD859"), "rot": 90.0},
			{"target": "SuncoastOasis", "label": "Suncoast Oasis (Lv.15-22)", "xz": Vector2(-58, 0), "tag": "default", "color": Color("#45E4FF"), "rot": -90.0},
			{"target": "SlimeCavern", "label": "Dungeon: Slime Cavern (Lv.25)", "xz": Vector2(0, -58), "tag": "default", "color": Color("#A974FF"), "rot": 0.0},
		],
		"npcs": [
			{"name": "Master Aldric", "role": "Guild Master & Job Master", "xz": Vector2(-16.5, -26.5), "y_off": 2.2, "rot": 10.0, "model": "res://assets/models/npcs/npc_guild_master.glb", "line": "Selamat datang di Balai Guild! Capai Lv.20/50/80 untuk naik Tier Job bersama kami!"},
			{"name": "Governor Valen", "role": "Kantor Pemerintah", "xz": Vector2(16.5, -26.5), "y_off": 2.2, "rot": -10.0, "model": "res://assets/models/npcs/npc_governor.glb", "line": "Atas nama Pemerintah Starlight, kami mendaftarkanmu sebagai Warga Resmi SunnyHarbor!"},
			{"name": "Mira", "role": "Resepsionis Quest Guild", "xz": Vector2(-22.0, -25.5), "y_off": 2.2, "rot": 25.0, "model": "res://assets/models/npcs/npc_quest_receptionist.glb", "line": "Papan Quest harian siap diambil! Kalahkan monster untuk naik Guild Rank E -> S."},
			{"name": "Gromm", "role": "Blacksmith Tempa (+1..+7)", "xz": Vector2(18.0, 6.0), "rot": -55.0, "model": "res://assets/models/npcs/Orc_Male.glb", "line": "Bawa Starlight Stone kemari! Aku akan menempa senjatamu hingga menyala +7!"},
			{"name": "Tia", "role": "Potion & Pet Merchant", "xz": Vector2(-20.0, 8.0), "rot": 50.0, "model": "res://assets/models/npcs/npc_potion_merchant.glb", "line": "Stok HP Potion, makanan Pet, dan Telur Pet Universal lengkap di tokoku!"},
			{"name": "Captain Vex", "role": "Kapten Penjaga Kota", "xz": Vector2(6.5, 26.0), "rot": -25.0, "model": "res://assets/models/npcs/npc_town_guard.glb", "line": "SunnyHarbor adalah zona aman. Uji jurus barumu pada Training Dummy di sebelah timur!"},
			{"name": "Elder Rowan", "role": "Tetua Pelabuhan", "xz": Vector2(-10.0, -8.0), "rot": 40.0, "model": "res://assets/models/npcs/npc_village_elder.glb", "line": "Legenda mengatakan Naga Langit bersemayam di puncak Astral Sanctum..."},
		],
		"monsters": [],
	}


static func _polish_sunny_meadow(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 1) 360° Rolling Lush Green Valley Cliffs framing all 4 sides (with clean gaps at West/East/North portals!)
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(-66.0, 0.0),  "r": 14.0}, # West -> SunnyHarbor
		{"xz": Vector2(66.0, 0.0),   "r": 14.0}, # East -> ShroomForest
		{"xz": Vector2(0.0, -66.0),  "r": 14.0}, # North -> AmberGrove
	]
	MapBoundaryBuilder.build_cliff_ring(zone, 148.0, ["N", "S", "W", "E"], Color("#627B6A"), Color("#56A646"), 14.0, 23.0, 3031, gate_gaps)

	# 2) Border Gate Landmarks at all 3 Portals (Town Watchtowers on West, Banner Posts on East & North)
	var border_props: Array[Dictionary] = [
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-59.5, -7.8), "rot": 90.0,  "scale": 1.32},
		{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-59.5, 7.8),  "rot": 90.0,  "scale": 1.32},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(-53.5, -4.5), "rot": 90.0,  "scale": 1.18},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(-53.5, 4.5),  "rot": 90.0,  "scale": 1.18},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(53.5, -4.5),  "rot": -90.0, "scale": 1.18},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(53.5, 4.5),   "rot": -90.0, "scale": 1.18},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(-4.5, -53.5), "rot": 0.0,   "scale": 1.18},
		{"path": "res://assets/models/env_town/town_banner_2017.glb",            "xz": Vector2(4.5, -53.5),  "rot": 0.0,   "scale": 1.18},
	]
	for bp: Dictionary in border_props:
		var p2: Vector2 = bp["xz"] as Vector2
		_spawn_static_prop(zone, String(bp["path"]), Vector3(p2.x, _sample_height(p2.x, p2.y, cfg) - 0.1, p2.y), float(bp["rot"]), float(bp["scale"]), false)

	# 3) Dense Outer Birch & Pine Perimeter Tree Belt hugging the 360° valley cliffs (140 tall trees!)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3099
	var birch_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/birchtree_2.glb")
	var pine_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/pinetree_3.glb")
	if not birch_ex.is_empty() and not pine_ex.is_empty():
		var bxforms: Array[Transform3D] = []
		var pxforms: Array[Transform3D] = []
		var b_lxf: Transform3D = birch_ex["xform"] as Transform3D
		var p_lxf: Transform3D = pine_ex["xform"] as Transform3D
		for i: int in range(140):
			var side_i: int = i % 4
			var px: float = 0.0
			var pz: float = 0.0
			if side_i == 0:
				px = rng.randf_range(-66.0, 66.0); pz = rng.randf_range(59.0, 69.0)
			elif side_i == 1:
				px = rng.randf_range(-69.0, -59.0); pz = rng.randf_range(-64.0, 64.0)
				if absf(pz) < 11.0: continue
			elif side_i == 2:
				px = rng.randf_range(59.0, 69.0); pz = rng.randf_range(-64.0, 64.0)
				if absf(pz) < 11.0: continue
			else:
				px = rng.randf_range(-66.0, 66.0); pz = rng.randf_range(-69.0, -59.0)
				if absf(px) < 11.0: continue
			var py: float = _sample_height(px, pz, cfg) - 0.22
			var sc: float = rng.randf_range(2.5, 4.0)
			var b: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc)
			if i % 2 == 0:
				bxforms.append(Transform3D(b, Vector3(px, py, pz)) * b_lxf)
			else:
				pxforms.append(Transform3D(b, Vector3(px, py, pz)) * p_lxf)
		_add_multimesh_node(zone, "MM_MeadowPerimeterBirches", birch_ex["mesh"] as Mesh, bxforms)
		_add_multimesh_node(zone, "MM_MeadowPerimeterPines", pine_ex["mesh"] as Mesh, pxforms)
		zone.total_tree_instances += bxforms.size() + pxforms.size()

	# 4) Clear Meadow Pond Shoreline Dressing: mossy rocks, lush flowers & 7 weeping willows + small wooden fishing dock!
	var lake_c: Vector2 = Vector2(-24.0, -26.0)
	var rock_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/rock_3.glb")
	var willow_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/willow_1.glb")
	var flw_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/flowers.glb")
	if not rock_ex.is_empty():
		var rxforms: Array[Transform3D] = []
		var r_lxf: Transform3D = rock_ex["xform"] as Transform3D
		for i: int in range(28):
			var ang: float = float(i) * TAU / 28.0 + rng.randf_range(-0.08, 0.08)
			if ang > 1.25 and ang < 1.85:
				continue # Keep south fishing dock landing clean!
			var rr: float = rng.randf_range(11.4, 13.6)
			var rx: float = lake_c.x + cos(ang) * rr
			var rz: float = lake_c.y + sin(ang) * rr
			var py: float = _sample_height(rx, rz, cfg) - 0.14
			var rsc: float = rng.randf_range(1.15, 2.25)
			rxforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rsc), Vector3(rx, py, rz)) * r_lxf)
		_add_multimesh_node(zone, "MM_LakeShoreRocks", rock_ex["mesh"] as Mesh, rxforms)
		zone.total_clutter_instances += rxforms.size()

	if not willow_ex.is_empty():
		var wxforms: Array[Transform3D] = []
		var w_lxf: Transform3D = willow_ex["xform"] as Transform3D
		for w_ang: float in [-2.6, -2.0, -1.2, -0.5, 0.45, 2.45, 2.95]:
			var wr: float = rng.randf_range(13.8, 15.8)
			var wx: float = lake_c.x + cos(w_ang) * wr
			var wz: float = lake_c.y + sin(w_ang) * wr
			var py: float = _sample_height(wx, wz, cfg) - 0.12
			var wsc: float = rng.randf_range(2.1, 2.8)
			wxforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * wsc), Vector3(wx, py, wz)) * w_lxf)
		_add_multimesh_node(zone, "MM_LakeWillows", willow_ex["mesh"] as Mesh, wxforms)
		zone.total_tree_instances += wxforms.size()

	# 5) Lush Golden Wheat, Corn & Pumpkin Farm Fields around the Windmill Ranch (x: -44..-16, z: 22..40)
	var wheat_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_crops/wheat_3.glb")
	var corn_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_crops/corn_3.glb")
	var pump_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_crops/pumpkin_crop.glb")
	if not wheat_ex.is_empty():
		var wh_xforms: Array[Transform3D] = []
		var wh_lxf: Transform3D = wheat_ex["xform"] as Transform3D
		for gx: int in range(11):
			for gz: int in range(6):
				var wx: float = -42.5 + float(gx) * 2.0 + rng.randf_range(-0.3, 0.3)
				var wz: float = 25.0 + float(gz) * 2.1 + rng.randf_range(-0.3, 0.3)
				var py: float = _sample_height(wx, wz, cfg) - 0.04
				var sc: float = rng.randf_range(2.25, 2.85)
				wh_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc), Vector3(wx, py, wz)) * wh_lxf)
		_add_multimesh_node(zone, "MM_MeadowWheatField", wheat_ex["mesh"] as Mesh, wh_xforms)
		zone.total_clutter_instances += wh_xforms.size()

	if not corn_ex.is_empty():
		var cn_xforms: Array[Transform3D] = []
		var cn_lxf: Transform3D = corn_ex["xform"] as Transform3D
		for gx: int in range(5):
			for gz: int in range(5):
				var cx: float = -30.0 + float(gx) * 2.1 + rng.randf_range(-0.25, 0.25)
				var cz: float = 25.5 + float(gz) * 2.3 + rng.randf_range(-0.25, 0.25)
				var py: float = _sample_height(cx, cz, cfg) - 0.04
				var sc: float = rng.randf_range(1.65, 2.15)
				cn_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc), Vector3(cx, py, cz)) * cn_lxf)
		_add_multimesh_node(zone, "MM_MeadowCornField", corn_ex["mesh"] as Mesh, cn_xforms)
		zone.total_clutter_instances += cn_xforms.size()

	if not pump_ex.is_empty():
		var pm_xforms: Array[Transform3D] = []
		var pm_lxf: Transform3D = pump_ex["xform"] as Transform3D
		for i: int in range(18):
			var px: float = -18.5 + float(i % 6) * 2.3 + rng.randf_range(-0.3, 0.3)
			var pz: float = 26.0 + float(i / 6) * 2.6 + rng.randf_range(-0.3, 0.3)
			var py: float = _sample_height(px, pz, cfg) - 0.03
			var sc: float = rng.randf_range(0.95, 1.45)
			pm_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc), Vector3(px, py, pz)) * pm_lxf)
		_add_multimesh_node(zone, "MM_MeadowPumpkinPatch", pump_ex["mesh"] as Mesh, pm_xforms)
		zone.total_clutter_instances += pm_xforms.size()

	# 6) Circular Stone Mini-Boss Arena for King Slime (center: (0, -38), r = 13.5m) + Banners & Braziers!
	var arena_c: Vector2 = Vector2(0.0, -38.0)
	var detail_root: Node3D = Node3D.new()
	detail_root.name = "SunnyMeadowHandcraftedDetails"
	zone.add_child(detail_root)

	var stone_mat: StandardMaterial3D = StandardMaterial3D.new(); stone_mat.albedo_color = Color("#A5AEBA"); stone_mat.roughness = 0.78
	var gold_mat: StandardMaterial3D = StandardMaterial3D.new(); gold_mat.albedo_color = Color("#F5C84B"); gold_mat.metallic = 0.6; gold_mat.roughness = 0.3
	var glow_mat: StandardMaterial3D = StandardMaterial3D.new(); glow_mat.albedo_color = Color("#FFE28A"); glow_mat.emission_enabled = true; glow_mat.emission = Color("#FFCC55"); glow_mat.emission_energy_multiplier = 2.6
	var wood_mat: StandardMaterial3D = StandardMaterial3D.new(); wood_mat.albedo_color = Color("#9B6A3B"); wood_mat.roughness = 0.72
	var dark_wood: StandardMaterial3D = StandardMaterial3D.new(); dark_wood.albedo_color = Color("#6D4624"); dark_wood.roughness = 0.76

	# Stone ring monoliths + glowing entrance pillars around King Slime Arena
	var pil_m: CylinderMesh = CylinderMesh.new(); pil_m.top_radius = 0.45; pil_m.bottom_radius = 0.62; pil_m.height = 2.3; pil_m.material = stone_mat
	var cap_m: CylinderMesh = CylinderMesh.new(); cap_m.top_radius = 0.66; cap_m.bottom_radius = 0.66; cap_m.height = 0.22; cap_m.material = gold_mat
	var orb_m: SphereMesh = SphereMesh.new(); orb_m.radius = 0.30; orb_m.height = 0.54; orb_m.material = glow_mat
	var low_wall_m: BoxMesh = BoxMesh.new(); low_wall_m.size = Vector3(3.2, 0.85, 0.75); low_wall_m.material = stone_mat

	for ai: int in range(16):
		var ang: float = float(ai) * TAU / 16.0
		var ax: float = arena_c.x + cos(ang) * 13.8
		var az: float = arena_c.y + sin(ang) * 13.8
		# Leave wide North & South entrances open along x=0!
		if absf(ax) < 4.5:
			continue
		var py: float = _sample_height(ax, az, cfg)
		var is_gate_flank: bool = absf(ax) < 7.2
		var pm: MeshInstance3D = MeshInstance3D.new(); pm.mesh = pil_m; pm.position = Vector3(ax, py + 1.15, az); detail_root.add_child(pm)
		if is_gate_flank:
			var cm: MeshInstance3D = MeshInstance3D.new(); cm.mesh = cap_m; cm.position = Vector3(ax, py + 2.35, az); detail_root.add_child(cm)
			var om: MeshInstance3D = MeshInstance3D.new(); om.mesh = orb_m; om.position = Vector3(ax, py + 2.75, az); detail_root.add_child(om)
		var lw: MeshInstance3D = MeshInstance3D.new(); lw.mesh = low_wall_m
		lw.position = Vector3(ax, py + 0.42, az)
		lw.rotation.y = -ang + PI * 0.5
		detail_root.add_child(lw)

	# Arena War Banners flanking South & North entrances
	for b_xz: Vector2 in [Vector2(-5.5, -24.5), Vector2(5.5, -24.5), Vector2(-5.5, -51.5), Vector2(5.5, -51.5)]:
		_spawn_static_prop(zone, "res://assets/models/env_town/town_banner_2017.glb", Vector3(b_xz.x, _sample_height(b_xz.x, b_xz.y, cfg), b_xz.y), 0.0, 1.30, false)

	# Small cozy wooden fishing jetty anchored cleanly on dry lakeside path (-11.2 -> -18.4) with twin glowing lanterns!
	var dock_m: BoxMesh = BoxMesh.new(); dock_m.size = Vector3(3.8, 0.28, 7.2); dock_m.material = wood_mat
	var dock_mi: MeshInstance3D = MeshInstance3D.new(); dock_mi.mesh = dock_m; dock_mi.position = Vector3(-24.0, 0.06, -14.8); detail_root.add_child(dock_mi)
	var pil_d: CylinderMesh = CylinderMesh.new(); pil_d.top_radius = 0.14; pil_d.bottom_radius = 0.16; pil_d.height = 2.0; pil_d.material = dark_wood
	var d_orb: SphereMesh = SphereMesh.new(); d_orb.radius = 0.22; d_orb.height = 0.40; d_orb.material = glow_mat
	for sx: float in [-1.6, 1.6]:
		for dz_p: float in [-11.5, -18.1]:
			var pd: MeshInstance3D = MeshInstance3D.new(); pd.mesh = pil_d; pd.position = Vector3(-24.0 + sx, -0.20, dz_p); detail_root.add_child(pd)
		var lpost: MeshInstance3D = MeshInstance3D.new(); lpost.mesh = pil_d; lpost.position = Vector3(-24.0 + sx, 0.95, -18.1); detail_root.add_child(lpost)
		var lorb: MeshInstance3D = MeshInstance3D.new(); lorb.mesh = d_orb; lorb.position = Vector3(-24.0 + sx, 2.05, -18.1); detail_root.add_child(lorb)

	# 7) Rustic Long Wooden Ranch Perimeter Fences + Farm Field Fences (framing the meadow organically!)
	var f_post: CylinderMesh = CylinderMesh.new(); f_post.top_radius = 0.11; f_post.bottom_radius = 0.14; f_post.height = 1.25; f_post.material = dark_wood
	var f_rail: BoxMesh = BoxMesh.new(); f_rail.size = Vector3(4.1, 0.14, 0.10); f_rail.material = wood_mat
	var post_xforms: Array[Transform3D] = []
	var rail_xforms: Array[Transform3D] = []
	var add_fence_line := func(a: Vector2, b: Vector2) -> void:
		var dist: float = a.distance_to(b)
		var steps_f: int = maxi(1, int(round(dist / 4.0)))
		var ang_f: float = -atan2(b.y - a.y, b.x - a.x)
		var rot_b: Basis = Basis(Vector3.UP, ang_f)
		for k: int in range(steps_f + 1):
			var p: Vector2 = a.lerp(b, float(k) / float(steps_f))
			var py: float = _sample_height(p.x, p.y, cfg)
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(p.x, py + 0.58, p.y)))
			if k < steps_f:
				var p2: Vector2 = a.lerp(b, float(k + 1) / float(steps_f))
				var mid: Vector2 = p.lerp(p2, 0.5)
				var mpy: float = _sample_height(mid.x, mid.y, cfg)
				rail_xforms.append(Transform3D(rot_b, Vector3(mid.x, mpy + 0.45, mid.y)))
				rail_xforms.append(Transform3D(rot_b, Vector3(mid.x, mpy + 0.90, mid.y)))

	# Outer meadow ranch perimeter fence lines (with wide openings at West/East/North portals)
	add_fence_line.call(Vector2(-56, 54), Vector2(56, 54))    # South ranch fence
	add_fence_line.call(Vector2(-56, 10), Vector2(-56, 54))   # West-South
	add_fence_line.call(Vector2(-56, -54), Vector2(-56, -10)) # West-North
	add_fence_line.call(Vector2(56, 10), Vector2(56, 54))     # East-South
	add_fence_line.call(Vector2(56, -54), Vector2(56, -10))   # East-North
	add_fence_line.call(Vector2(-56, -54), Vector2(-10, -54)) # North-West
	add_fence_line.call(Vector2(10, -54), Vector2(56, -54))   # North-East
	# Cozy farm field paddock fence bordering the Wheat & Pumpkin patches
	add_fence_line.call(Vector2(-44, 23), Vector2(-44, 39))
	add_fence_line.call(Vector2(-44, 39), Vector2(-6, 39))
	add_fence_line.call(Vector2(-6, 39), Vector2(-6, 23))

	_add_multimesh_node(detail_root, "MM_RanchFencePosts", f_post, post_xforms)
	_add_multimesh_node(detail_root, "MM_RanchFenceRails", f_rail, rail_xforms)

	# Extra wildflower ribbons hugging the winding dirt roads!
	if not flw_ex.is_empty():
		var fl_lxf: Transform3D = flw_ex["xform"] as Transform3D
		var fl_xforms: Array[Transform3D] = []
		for i: int in range(120):
			var fx: float = rng.randf_range(-52.0, 52.0)
			var fz: float = rng.randf_range(-52.0, 50.0)
			var rd: float = _dist_to_polylines(fx, fz, cfg["roads"])
			if rd < 0.8 or rd > 4.2:
				continue
			if _dist_to_water(fx, fz, cfg["water"]) < 1.5:
				continue
			var fy: float = _sample_height(fx, fz, cfg) - 0.02
			fl_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.1, 1.6)), Vector3(fx, fy, fz)) * fl_lxf)
		if not fl_xforms.is_empty():
			_add_multimesh_node(detail_root, "MM_RoadsideWildflowers", flw_ex["mesh"] as Mesh, fl_xforms)
			zone.total_clutter_instances += fl_xforms.size()


static func _cfg_sunny_meadow() -> Dictionary:
	# 150x150m Bright Rolling Pastoral Meadow: winding dirt roads -> Windmill Ranch & Wheat/Pumpkin Fields -> Willow Pond -> Circular King Slime Boss Arena!
	var r1: PackedVector2Array = PackedVector2Array([Vector2(-56, 0), Vector2(-28, 6), Vector2(0, -2), Vector2(28, 4), Vector2(56, 0)])
	var r2: PackedVector2Array = PackedVector2Array([Vector2(0, -2), Vector2(2, -20), Vector2(0, -38), Vector2(0, -56)])
	var r_farm: PackedVector2Array = PackedVector2Array([Vector2(-28, 6), Vector2(-28, 17), Vector2(-14, 18), Vector2(0, 12), Vector2(14, 4)])
	var r_lake: PackedVector2Array = PackedVector2Array([Vector2(-10, -4), Vector2(-18, -10), Vector2(-24, -13)])
	return {
		"size": 150.0, "seed": 3003, "hill_amp": 2.4, "rim_height": 7.0,
		"custom_bounds": {"min_x": -58.0, "max_x": 58.0, "min_z": -58.0, "max_z": 56.0},
		"spawns": {"default": Vector3(-48, 0, 0), "from_shroom": Vector3(48, 0, 0)},
		"roads": [
			{"pts": r1, "half_w": 3.4},
			{"pts": r2, "half_w": 2.9},
			{"pts": r_farm, "half_w": 2.5},
			{"pts": r_lake, "half_w": 2.2},
		],
		"clearings": [
			{"xz": Vector2(-48, 0), "r": 12.0},
			{"xz": Vector2(0, -2), "r": 14.0},
			{"xz": Vector2(-26, 26), "r": 22.0}, # Flat Windmill Ranch & Wheat/Pumpkin Field
			{"xz": Vector2(0, -38), "r": 16.0},  # Circular King Slime Boss Arena
			{"xz": Vector2(52, 0), "r": 10.0},
		],
		"water": {
			"kind": "pond", "center": Vector2(-24, -26), "radius": 11.5,
			"plane_size": Vector2(32.0, 32.0), "plane_pos": Vector3(-24.0, -0.35, -26.0),
			"shallow": Color("#46DCFF"), "deep": Color("#2288C8")
		},
		"terrain_pal": {
			"grass_a": Color("#55A842"), "grass_b": Color("#7BC74E"), "hill": Color("#428E3A"),
			"road_a": Color("#D9BA82"), "road_b": Color("#BA985E"), "bank": Color("#E4D198"), "cobble": 0.0
		},
		"env": {
			"sky_top": Color("#3E9EF0"), "sky_hor": Color("#D4F2FF"), "gnd_bot": Color("#5BA449"),
			"fog_col": Color("#D2F0FF"), "fog_dens": 0.0036, "amb": 0.84, "sun_energy": 1.42,
			"sun_col": Color("#FFF9E2"), "particle_col": Color("#FFF7A8"), "particle_fall": false
		},
		"trees": [
			{"path": "res://assets/models/env_nature/birchtree_2.glb",  "count": 95, "s_min": 1.9, "s_max": 3.0, "road_pad": 4.2},
			{"path": "res://assets/models/env_nature/commontree_3.glb", "count": 88, "s_min": 2.0, "s_max": 3.1, "road_pad": 4.2},
			{"path": "res://assets/models/env_nature/pinetree_3.glb",   "count": 52, "s_min": 2.0, "s_max": 3.2, "road_pad": 4.4},
		],
		"clutter": [
			{"path": "res://assets/models/env_nature/grass_2.glb",       "count": 190, "s_min": 0.85, "s_max": 1.35, "hug_road": true},
			{"path": "res://assets/models/env_nature/flowers.glb",       "count": 180, "s_min": 1.0,  "s_max": 1.55, "hug_road": true},
			{"path": "res://assets/models/env_nature/bushberries_1.glb", "count": 65,  "s_min": 0.80, "s_max": 1.30},
			{"path": "res://assets/models/env_nature/rock_3.glb",        "count": 40,  "s_min": 0.95, "s_max": 1.75},
		],
		"props": [
			# Windmill Ranch & Farmhouse Cluster (connected directly by r_farm dirt road!)
			{"path": "res://assets/models/env_town/Windmill_FirstAge.gltf",       "xz": Vector2(-36, 17), "rot": 25.0,  "scale": 1.30, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_2_Level1.gltf","xz": Vector2(-24, 19), "rot": 10.0,  "scale": 1.15, "collider": true},
			{"path": "res://assets/models/env_town/Farm_SecondAge_Level1.gltf",   "xz": Vector2(-12, 20), "rot": -20.0, "scale": 1.10, "collider": true},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level1.gltf", "xz": Vector2(-32, 11), "rot": 35.0,  "scale": 1.05, "collider": true},
			{"path": "res://assets/models/env_town/town_well.glb",                "xz": Vector2(-21, 13), "rot": 0.0,   "scale": 1.05},
			{"path": "res://assets/models/env_town/Barrel.gltf",                  "xz": Vector2(-27, 15), "rot": 0.0,   "scale": 1.05},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf",            "xz": Vector2(-29, 14), "rot": 20.0,  "scale": 1.05},
			# Eastern Shepherd's Rest Hut along road to ShroomForest
			{"path": "res://assets/models/env_town/Houses_FirstAge_1_Level1.gltf","xz": Vector2(30, 14),  "rot": -35.0, "scale": 1.10, "collider": true},
			{"path": "res://assets/models/env_nature/woodlog_moss.glb",           "xz": Vector2(18, -14), "rot": 40.0,  "scale": 1.35},
		],
		"chests": [
			{"id": "sm_pond", "name": "Peti Danau Padang Rumput", "xz": Vector2(-36, -32), "rarity": "rare", "gold": 140, "item": "potion_m", "qty": 2, "rot": 40.0},
			{"id": "sm_boss", "name": "Peti Mahkota King Slime",  "xz": Vector2(8, -46),   "rarity": "epic", "gold": 220, "item": "potion_m", "qty": 3, "rot": -25.0},
		],
		"gather_nodes": [
			{"name": "Gandum Padang", "xz": Vector2(-28, 26), "item": "food_apple", "model": "res://assets/models/env_crops/wheat_3.glb", "scale": 1.45},
			{"name": "Jagung Manis",  "xz": Vector2(-22, 26), "item": "food_apple", "model": "res://assets/models/env_crops/corn_3.glb", "scale": 1.25},
			{"name": "Labu Besar",    "xz": Vector2(-14, 28), "item": "food_apple", "model": "res://assets/models/env_crops/pumpkin_crop.glb", "scale": 1.25},
			{"name": "Bunga Padang",  "xz": Vector2(14, 10),  "item": "food_apple", "model": "res://assets/models/env_nature/flowers.glb", "scale": 1.5},
			{"name": "Beri Manis",    "xz": Vector2(22, -16), "item": "food_apple", "model": "res://assets/models/env_nature/bushberries_1.glb", "scale": 0.8},
			{"name": "Bunga Tepi Danau", "xz": Vector2(-15, -24), "item": "potion_s", "model": "res://assets/models/env_nature/flowers.glb", "scale": 1.45},
		],
		"campfires": [{"name": "Api Unggun Pengembara", "xz": Vector2(-20, 9)}],
		"signposts": [{"title": "Persimpangan Padang", "xz": Vector2(-4, -8), "msg": "Barat: SunnyHarbor & Kincir | Timur: ShroomForest (Lv.25+) | Utara: Arena King Slime (Lv.22)", "rot": 0.0}],
		"portals": [
			{"target": "SunnyHarbor",  "label": "Kota SunnyHarbor",        "xz": Vector2(-56, 0), "tag": "from_meadow", "color": Color("#45D8FF"), "rot": -90.0},
			{"target": "ShroomForest", "label": "Shroom Forest (Lv.25-55)","xz": Vector2(56, 0),  "tag": "default",     "color": Color("#58E89A"), "rot": 90.0},
			{"target": "AmberGrove",   "label": "Amber Grove (Lv.35-48)",  "xz": Vector2(0, -56), "tag": "default",     "color": Color("#FFA94D"), "rot": 0.0},
		],
		"npcs": [
			{"name": "Bram", "role": "Petani Meadow", "xz": Vector2(-25, 13.5), "rot": 15.0, "model": "res://assets/models/npcs/npc_relic_trader.glb", "line": "King Slime raksasa sedang mengamuk di arena batu utara! Hati-hati bila belum mencapai Lv.20."},
		],
		"monsters": [
			{"id": "frog_meadow", "xz": Vector2(-6, 10),  "model": "res://assets/models/monsters/frog.glb", "name": "Meadow Frog"},
			{"id": "frog_meadow", "xz": Vector2(14, 10),  "model": "res://assets/models/monsters/frog.glb", "name": "Meadow Frog"},
			{"id": "rat_field",   "xz": Vector2(22, -6),  "model": "res://assets/models/monsters/rat.glb",  "name": "Field Rat"},
			{"id": "rat_field",   "xz": Vector2(18, -22), "model": "res://assets/models/monsters/rat.glb",  "name": "Field Rat"},
			{"id": "slime_king",  "xz": Vector2(0, -38),  "model": "res://assets/models/monsters/slime.glb","name": "King Slime (Mini-Boss)"},
		],
	}


static func _polish_shroom_forest(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 1) 210x210m UNIQUE Alien Bioluminescent Toadstool Basin:
	#    Jagged purple-emerald crystal canyon rim + 110 Giant Neon Umbrella Mushrooms (Magenta / Teal / Indigo) + Emerald Spore Crystals + 2 Bridges over Spore River!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4099
	var size: float = float(cfg.get("size", 210.0))
	var half: float = size * 0.5
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(-94.0, 0.0),  "r": 14.0}, # West -> SunnyMeadow
		{"xz": Vector2(94.0, 0.0),   "r": 14.0}, # East -> StarlightRuins
		{"xz": Vector2(6.0, 92.0),   "r": 14.0}, # South -> ViperCrypt Dungeon
	]

	# Jagged dark-slate + moss canyon rim walls framing 360° (distinct angular basalt spires, NOT round green hills!)
	var rim_root: Node3D = Node3D.new()
	rim_root.name = "ShroomCanyonCrystalRim"
	zone.add_child(rim_root)

	var basalt_mat: StandardMaterial3D = StandardMaterial3D.new()
	basalt_mat.albedo_color = Color("#243A47")
	basalt_mat.roughness = 0.86
	var spire_m: CylinderMesh = CylinderMesh.new()
	spire_m.radial_segments = 6 # Hexagonal basalt rock columns!
	spire_m.top_radius = 2.6
	spire_m.bottom_radius = 6.2
	spire_m.height = 1.0
	spire_m.material = basalt_mat

	var crys_teal_mat: StandardMaterial3D = StandardMaterial3D.new()
	crys_teal_mat.albedo_color = Color("#45FFCB")
	crys_teal_mat.emission_enabled = true
	crys_teal_mat.emission = Color("#1FE8B0")
	crys_teal_mat.emission_energy_multiplier = 2.2
	crys_teal_mat.roughness = 0.25
	var crys_mag_mat: StandardMaterial3D = StandardMaterial3D.new()
	crys_mag_mat.albedo_color = Color("#E879F9")
	crys_mag_mat.emission_enabled = true
	crys_mag_mat.emission = Color("#C026D3")
	crys_mag_mat.emission_energy_multiplier = 2.1
	crys_mag_mat.roughness = 0.25

	var crystal_mesh: CylinderMesh = CylinderMesh.new()
	crystal_mesh.radial_segments = 5
	crystal_mesh.top_radius = 0.05
	crystal_mesh.bottom_radius = 1.15
	crystal_mesh.height = 1.0
	crystal_mesh.material = crys_teal_mat

	var crys_mag_mesh: CylinderMesh = CylinderMesh.new()
	crys_mag_mesh.radial_segments = 5
	crys_mag_mesh.top_radius = 0.05
	crys_mag_mesh.bottom_radius = 1.05
	crys_mag_mesh.height = 1.0
	crys_mag_mesh.material = crys_mag_mat

	var spire_xforms: Array[Transform3D] = []
	var ct_xforms: Array[Transform3D] = []
	var cm_xforms: Array[Transform3D] = []

	for side: String in ["N", "S", "W", "E"]:
		for tier: int in range(2):
			var dist_edge: float = (half - 4.0) + float(tier) * 11.0
			for i: int in range(28):
				var coord: float = lerpf(-half - 6.0, half + 6.0, float(i) / 27.0)
				var px: float = coord if (side == "N" or side == "S") else (-dist_edge if side == "W" else dist_edge)
				var pz: float = (-dist_edge if side == "N" else dist_edge) if (side == "N" or side == "S") else coord
				var skip_g: bool = false
				for gg: Dictionary in gate_gaps:
					if Vector2(px, pz).distance_to(gg["xz"] as Vector2) < float(gg["r"]):
						skip_g = true; break
				if skip_g: continue
				var h_sp: float = rng.randf_range(16.0, 29.0) * (0.85 if tier == 0 else 1.25)
				var b_sp: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3(1, 0, 0), rng.randf_range(-0.16, 0.16)).scaled(Vector3(rng.randf_range(1.1, 1.8), h_sp, rng.randf_range(1.1, 1.8)))
				spire_xforms.append(Transform3D(b_sp, Vector3(px, h_sp * 0.42 - 1.5, pz)))
				if tier == 0 and i % 3 == 0:
					var ch: float = rng.randf_range(6.5, 13.5)
					var cb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3(0, 0, 1), rng.randf_range(-0.35, 0.35)).scaled(Vector3(1.1, ch, 1.1))
					if i % 6 == 0:
						ct_xforms.append(Transform3D(cb, Vector3(px * 0.94, ch * 0.42, pz * 0.94)))
					else:
						cm_xforms.append(Transform3D(cb, Vector3(px * 0.94, ch * 0.42, pz * 0.94)))

	_add_multimesh_node(rim_root, "MM_BasaltCanyonSpires", spire_m, spire_xforms)

	# 2) SIGNATURE GIANT BIOLUMINESCENT UMBRELLA TOADSTOOL CANOPIES (110 towering neon mushrooms 9m-19m tall — completely unique silhouette!)
	var stem_mat: StandardMaterial3D = StandardMaterial3D.new()
	stem_mat.albedo_color = Color("#DFECE7")
	stem_mat.roughness = 0.65
	var stem_mesh: CylinderMesh = CylinderMesh.new()
	stem_mesh.radial_segments = 10
	stem_mesh.top_radius = 0.42
	stem_mesh.bottom_radius = 0.95
	stem_mesh.height = 1.0
	stem_mesh.material = stem_mat

	var cap_mats: Array[StandardMaterial3D] = []
	for col_pair in [
		[Color("#9333EA"), Color("#C084FC")], # Royal Violet Glow
		[Color("#0EA5A4"), Color("#34F5C5")], # Bioluminescent Teal Glow
		[Color("#DB2777"), Color("#F472B6")], # Neon Magenta Glow
	]:
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = col_pair[0]
		m.emission_enabled = true
		m.emission = col_pair[1]
		m.emission_energy_multiplier = 0.72
		m.roughness = 0.42
		cap_mats.append(m)

	var cap_meshes: Array[SphereMesh] = []
	for cm_i: int in range(3):
		var sm: SphereMesh = SphereMesh.new()
		sm.radial_segments = 14
		sm.rings = 8
		sm.radius = 1.0
		sm.height = 0.95
		sm.material = cap_mats[cm_i]
		cap_meshes.append(sm)

	var gill_mat: StandardMaterial3D = StandardMaterial3D.new()
	gill_mat.albedo_color = Color("#A7FFE8")
	gill_mat.emission_enabled = true
	gill_mat.emission = Color("#5EFFD2")
	gill_mat.emission_energy_multiplier = 1.65
	var gill_mesh: CylinderMesh = CylinderMesh.new()
	gill_mesh.radial_segments = 12
	gill_mesh.top_radius = 0.86
	gill_mesh.bottom_radius = 0.45
	gill_mesh.height = 0.25
	gill_mesh.material = gill_mat

	var stems_xf: Array[Transform3D] = []
	var gills_xf: Array[Transform3D] = []
	var caps_xf: Array = [[], [], []]
	var roads: Array = cfg["roads"]
	var clearings: Array = cfg["clearings"]
	var water_cfg: Dictionary = cfg["water"]

	var placed_giant: int = 0
	var tries_g: int = 0
	while placed_giant < 115 and tries_g < 1800:
		tries_g += 1
		var gx: float = rng.randf_range(-(half - 9.0), half - 9.0)
		var gz: float = rng.randf_range(-(half - 9.0), half - 9.0)
		if _dist_to_polylines(gx, gz, roads) < 5.2:
			continue
		if _dist_to_water(gx, gz, water_cfg) < 2.8:
			continue
		var in_cl: bool = false
		for cl: Dictionary in clearings:
			if Vector2(gx, gz).distance_to(cl["xz"] as Vector2) < float(cl["r"]) * 0.85:
				in_cl = true; break
		if in_cl:
			continue
		var gy: float = _sample_height(gx, gz, cfg) - 0.25
		var mh: float = rng.randf_range(8.5, 17.5)
		var mr: float = rng.randf_range(3.2, 6.2)
		var tilt_x: float = rng.randf_range(-0.14, 0.14)
		var tilt_z: float = rng.randf_range(-0.14, 0.14)
		var rot_y: float = rng.randf_range(0.0, TAU)
		var tilt_b: Basis = Basis(Vector3.UP, rot_y).rotated(Vector3.RIGHT, tilt_x).rotated(Vector3.FORWARD, tilt_z)
		stems_xf.append(Transform3D(tilt_b.scaled(Vector3(mr * 0.22, mh, mr * 0.22)), Vector3(gx, gy + mh * 0.5, gz)))
		var top_pos: Vector3 = Vector3(gx, gy, gz) + tilt_b * Vector3(0.0, mh, 0.0)
		gills_xf.append(Transform3D(tilt_b.scaled(Vector3(mr * 0.85, mr * 0.24, mr * 0.85)), top_pos - Vector3(0.0, mr * 0.08, 0.0)))
		var variant: int = placed_giant % 3
		(caps_xf[variant] as Array).append(Transform3D(tilt_b.scaled(Vector3(mr, mr * 0.52, mr)), top_pos + Vector3(0.0, mr * 0.16, 0.0)))
		# Add scattered giant glowing emerald/magenta crystals around giant toadstool bases!
		if placed_giant % 3 == 0:
			var ch2: float = rng.randf_range(2.8, 6.2)
			var cb2: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, rng.randf_range(-0.3, 0.3)).scaled(Vector3(0.75, ch2, 0.75))
			var cpos: Vector3 = Vector3(gx + rng.randf_range(-2.6, 2.6), gy + ch2 * 0.42, gz + rng.randf_range(-2.6, 2.6))
			if placed_giant % 6 == 0:
				ct_xforms.append(Transform3D(cb2, cpos))
			else:
				cm_xforms.append(Transform3D(cb2, cpos))
		placed_giant += 1

	_add_multimesh_node(rim_root, "MM_GiantShroomStems", stem_mesh, stems_xf)
	_add_multimesh_node(rim_root, "MM_GiantShroomGills", gill_mesh, gills_xf)
	for v_i: int in range(3):
		var arr_t: Array[Transform3D] = []
		for xf in caps_xf[v_i]:
			arr_t.append(xf as Transform3D)
		_add_multimesh_node(rim_root, "MM_GiantShroomCaps_" + str(v_i), cap_meshes[v_i], arr_t)
	_add_multimesh_node(rim_root, "MM_SporeCrystalsTeal", crystal_mesh, ct_xforms)
	_add_multimesh_node(rim_root, "MM_SporeCrystalsMagenta", crys_mag_mesh, cm_xforms)
	zone.total_tree_instances += placed_giant

	# 3) Two Walkable Bridges spanning the Bioluminescent Spore River (West Crossing x=-34 & East Crossing x=+34)!
	for bx_c: Vector2 in [Vector2(-34.0, -15.2), Vector2(34.0, -0.8)]:
		_build_bridge_walkway_and_abutments(zone, Vector3(bx_c.x, -0.26, bx_c.y), 2.45)

	# 4) Alpha Viper Crater Arena (South: (6, 62)) — Ancient Pillar Ring + Glowing Crystal Spires + ViperCrypt Ruined Gateway!
	var lair_c: Vector2 = Vector2(6.0, 62.0)
	for ai: int in range(12):
		var ang: float = float(ai) * TAU / 12.0
		var ax: float = lair_c.x + cos(ang) * 18.0
		var az: float = lair_c.y + sin(ang) * 18.0
		if absf(ax - 6.0) < 6.0:
			continue
		var p_path: String = "res://assets/models/env_ruins/pillar_decorated.gltf" if ai % 2 == 0 else "res://assets/models/env_ruins/pillar.gltf"
		_spawn_static_prop(zone, p_path, Vector3(ax, _sample_height(ax, az, cfg) - 0.1, az), rad_to_deg(-ang), 1.55, false)

	var gate_props: Array[Dictionary] = [
		{"path": "res://assets/models/env_ruins/wall_arched.gltf",    "xz": Vector2(6.0, 86.0),   "rot": 0.0,   "scale": 1.85},
		{"path": "res://assets/models/env_ruins/wall_cracked.gltf",   "xz": Vector2(-5.0, 84.0),  "rot": -22.0, "scale": 1.60},
		{"path": "res://assets/models/env_ruins/wall_cracked.gltf",   "xz": Vector2(17.0, 84.0),  "rot": 22.0,  "scale": 1.60},
		{"path": "res://assets/models/env_ruins/banner_green.gltf",   "xz": Vector2(-1.5, 78.0),  "rot": 180.0, "scale": 1.45},
		{"path": "res://assets/models/env_ruins/banner_green.gltf",   "xz": Vector2(13.5, 78.0),  "rot": 180.0, "scale": 1.45},
		{"path": "res://assets/models/env_ruins/wall_arched.gltf",    "xz": Vector2(88.0, 0.0),   "rot": 90.0,  "scale": 1.75},
	]
	for gp: Dictionary in gate_props:
		var p2: Vector2 = gp["xz"] as Vector2
		_spawn_static_prop(zone, String(gp["path"]), Vector3(p2.x, _sample_height(p2.x, p2.y, cfg) - 0.1, p2.y), float(gp["rot"]), float(gp["scale"]), false)

	# 5) Atmospheric Bioluminescent Spore Lights along key hunting clearings & river bridges!
	for lp_i: int in range(6):
		var lpts: Array[Vector2] = [Vector2(-52, 6), Vector2(-34, -15), Vector2(34, -1), Vector2(-24, -52), Vector2(36, -46), Vector2(6, 62)]
		var lp2: Vector2 = lpts[lp_i]
		var ol: OmniLight3D = OmniLight3D.new()
		ol.position = Vector3(lp2.x, _sample_height(lp2.x, lp2.y, cfg) + 6.5, lp2.y)
		ol.light_color = Color("#48FFCC") if lp_i % 2 == 0 else Color("#DF88FF")
		ol.light_energy = 2.5
		ol.omni_range = 24.0
		rim_root.add_child(ol)


static func _cfg_shroom_forest() -> Dictionary:
	# 210x210m EXPANSIVE Bioluminescent Giant-Toadstool Basin (4 distinct hunting zones, Spore River w/ 2 bridges, 15 active monsters!)
	var r_south: PackedVector2Array = PackedVector2Array([Vector2(-86, 0), Vector2(-54, 10), Vector2(-34, 8), Vector2(0, 22), Vector2(34, 20), Vector2(62, 12), Vector2(86, 0)])
	var r_north: PackedVector2Array = PackedVector2Array([Vector2(-34, 8), Vector2(-34, -15), Vector2(-34, -44), Vector2(0, -56), Vector2(34, -42), Vector2(34, -1), Vector2(34, 20)])
	var r_viper: PackedVector2Array = PackedVector2Array([Vector2(0, 22), Vector2(4, 42), Vector2(6, 62), Vector2(6, 84)])
	return {
		"size": 210.0, "seed": 4004, "hill_amp": 2.6, "rim_height": 8.0,
		"custom_bounds": {"min_x": -88.0, "max_x": 88.0, "min_z": -88.0, "max_z": 86.0},
		"spawns": {"default": Vector3(-76, 0, 2)},
		"roads": [
			{"pts": r_south, "half_w": 3.8},
			{"pts": r_north, "half_w": 3.4},
			{"pts": r_viper, "half_w": 3.5},
		],
		"clearings": [
			{"xz": Vector2(-74, 2),   "r": 13.0}, # West Arrival & Sylva's Outpost
			{"xz": Vector2(-50, 28),  "r": 18.0}, # Hunting Zone 1: Southwest Spore Marsh
			{"xz": Vector2(-28, -50), "r": 20.0}, # Hunting Zone 2: Northwest Crystal Glade
			{"xz": Vector2(38, -46),  "r": 20.0}, # Hunting Zone 3: Northeast Violet Canopy
			{"xz": Vector2(54, 34),   "r": 18.0}, # Hunting Zone 4: Southeast Mossy Hollow
			{"xz": Vector2(6, 62),    "r": 22.0}, # Alpha Viper Boss Crater
			{"xz": Vector2(78, 0),    "r": 12.0}, # East Portal to StarlightRuins
		],
		"water": {
			"kind": "river_z", "z": -8.0, "bend": 9.0, "half_w": 4.2,
			"plane_size": Vector2(210.0, 34.0), "plane_pos": Vector3(0.0, -0.35, -8.0),
			"shallow": Color("#36FFD6"), "deep": Color("#0F6C7A")
		},
		"bridge_crossings": [
			{"xz": Vector2(-34.0, -15.2), "inner_z": 3.6, "bank_z": 5.3, "half_w": 3.6, "outer_w": 8.0, "bank_y": 0.06},
			{"xz": Vector2(34.0, -0.8),   "inner_z": 3.6, "bank_z": 5.3, "half_w": 3.6, "outer_w": 8.0, "bank_y": 0.06},
		],
		"terrain_pal": {
			"grass_a": Color("#1E594E"), "grass_b": Color("#307966"), "hill": Color("#2A3D58"),
			"road_a": Color("#9286AC"), "road_b": Color("#63597D"), "bank": Color("#468077"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#192948"), "sky_hor": Color("#4B7E8C"), "gnd_bot": Color("#1C4540"),
			"fog_col": Color("#3C6D7A"), "fog_dens": 0.0034, "amb": 0.82, "sun_energy": 1.24,
			"sun_col": Color("#D8FFF4"), "particle_col": Color("#76FFCA"), "particle_fall": false
		},
		"lantern_color": Color("#58FFCA"),
		"trees": [
			{"path": "res://assets/models/env_nature/mushroom_2.glb", "count": 90, "s_min": 6.5, "s_max": 12.0, "road_pad": 4.5},
			{"path": "res://assets/models/env_nature/mushroom_3.glb", "count": 85, "s_min": 6.0, "s_max": 11.5, "road_pad": 4.5},
			{"path": "res://assets/models/env_nature/willow_1.glb",   "count": 55, "s_min": 2.2, "s_max": 3.4,  "road_pad": 4.8},
		],
		"clutter": [
			{"path": "res://assets/models/env_nature/mushroom_1.glb",  "count": 180, "s_min": 1.6, "s_max": 3.2, "hug_road": true},
			{"path": "res://assets/models/env_nature/mushroom_4.glb",  "count": 150, "s_min": 1.5, "s_max": 3.0, "hug_road": true},
			{"path": "res://assets/models/env_nature/woodlog_moss.glb","count": 55,  "s_min": 1.2, "s_max": 1.9},
			{"path": "res://assets/models/env_nature/rock_2.glb",      "count": 70,  "s_min": 1.1, "s_max": 2.2},
		],
		"props": [
			# Two Grand Bridges spanning the Bioluminescent Spore River!
			{"path": "res://assets/models/env_town/town_bridge.glb",      "xz": Vector2(-34.0, -15.2), "rot": 90.0, "scale": 2.45, "flat_y": true, "y_off": -0.26},
			{"path": "res://assets/models/env_town/town_bridge.glb",      "xz": Vector2(34.0, -0.8),   "rot": 90.0, "scale": 2.45, "flat_y": true, "y_off": -0.26},
			# Sylva's Elf Researcher Camp (-66, 10)
			{"path": "res://assets/models/env_ruins/table_long.gltf",     "xz": Vector2(-66, 12), "rot": 20.0, "scale": 1.10},
			{"path": "res://assets/models/env_ruins/book_open.glb",       "xz": Vector2(-66, 12), "rot": 20.0, "scale": 0.90, "y_off": 0.94},
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb","xz": Vector2(-63, 13), "rot": 0.0,  "scale": 1.10},
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf", "xz": Vector2(-69, 10), "rot": 15.0, "scale": 1.10},
			{"path": "res://assets/models/env_ruins/barrel_large.gltf",   "xz": Vector2(-68, 8),  "rot": 0.0,  "scale": 1.05},
		],
		"chests": [
			{"id": "shroom_1", "name": "Peti Spora Kristal Utara", "xz": Vector2(-42, -62), "rarity": "epic", "gold": 290, "item": "potion_m", "qty": 3, "rot": 20.0},
			{"id": "shroom_2", "name": "Peti Sarang Alpha Viper",  "xz": Vector2(16, 70),   "rarity": "epic", "gold": 380, "item": "potion_l", "qty": 2, "rot": -40.0},
			{"id": "shroom_3", "name": "Peti Kanopi Ungu Timur",   "xz": Vector2(62, -52),  "rarity": "rare", "gold": 250, "item": "potion_m", "qty": 3, "rot": -25.0},
		],
		"gather_nodes": [
			{"name": "Jamur Bercahaya",  "xz": Vector2(-46, 18),  "item": "potion_m", "model": "res://assets/models/env_nature/mushroom_4.glb", "scale": 2.6, "gold": 30},
			{"name": "Jamur Spora Biru", "xz": Vector2(22, 24),   "item": "potion_m", "model": "res://assets/models/env_nature/mushroom_2.glb", "scale": 2.8, "gold": 30},
			{"name": "Batu Zamrud Hutan","xz": Vector2(-8, 42),   "item": "potion_m", "model": "res://assets/models/items/gem_emerald.glb",     "scale": 1.8, "gold": 45},
			{"name": "Spora Ungu Langka","xz": Vector2(-18, -56), "item": "potion_m", "model": "res://assets/models/env_nature/mushroom_3.glb", "scale": 2.6, "gold": 35},
			{"name": "Kristal Spora",    "xz": Vector2(46, -42),  "item": "potion_m", "model": "res://assets/models/items/gem_emerald.glb",     "scale": 1.8, "gold": 45},
		],
		"campfires": [
			{"name": "Api Unggun Kamp Peneliti", "xz": Vector2(-60, 8)},
			{"name": "Api Unggun Kanopi Utara",  "xz": Vector2(0, -52)},
		],
		"signposts": [{"title": "Peta Lembah Jamur", "xz": Vector2(-68, 4), "msg": "Utara: Lembah Kanopi Kristal (2 Jembatan) | Timur: Starlight Ruins (Lv.55+) | Selatan: Kawah Alpha Viper & Viper Crypt", "rot": 10.0}],
		"portals": [
			{"target": "SunnyMeadow",   "label": "Sunny Meadow (Lv.10-25)",     "xz": Vector2(-86, 0), "tag": "from_shroom", "color": Color("#86EFAC"), "rot": -90.0},
			{"target": "StarlightRuins","label": "Starlight Ruins (Lv.55-82)",  "xz": Vector2(86, 0),  "tag": "default",     "color": Color("#818CF8"), "rot": 90.0},
			{"target": "ViperCrypt",    "label": "Dungeon: Viper Crypt (Lv.55)","xz": Vector2(6, 84),  "tag": "default",     "color": Color("#34D399"), "rot": 180.0},
		],
		"npcs": [
			{"name": "Sylva", "role": "Peneliti Jamur Elf", "xz": Vector2(-63.5, 9.5), "rot": 25.0, "model": "res://assets/models/npcs/Elf_Female.glb", "line": "Lembah jamur ini sangat luas — seberangi dua jembatan sungai spora di utara atau buru Alpha Viper di kawah selatan!"},
		],
		# 15 Active Monsters spread across 4 rich hunting grounds + Alpha Viper Crater!
		"monsters": [
			# Zone 1: Southwest Spore Marsh
			{"id": "snake_green",   "xz": Vector2(-54, 26),  "model": "res://assets/models/monsters/snake.glb",      "name": "Forest Snake"},
			{"id": "snake_green",   "xz": Vector2(-42, 34),  "model": "res://assets/models/monsters/snake.glb",      "name": "Forest Snake"},
			{"id": "spider_shroom", "xz": Vector2(-24, 24),  "model": "res://assets/models/monsters/spider.glb",     "name": "Shroom Spider"},
			{"id": "frog_meadow",   "xz": Vector2(-48, 18),  "model": "res://assets/models/monsters/frog.glb",       "name": "Spore Frog"},
			# Zone 2: Northwest Crystal Glade (North of West Bridge)
			{"id": "spider_shroom", "xz": Vector2(-36, -46), "model": "res://assets/models/monsters/spider.glb",     "name": "Shroom Spider"},
			{"id": "spider_shroom", "xz": Vector2(-20, -54), "model": "res://assets/models/monsters/spider.glb",     "name": "Shroom Spider"},
			{"id": "wasp_giant",    "xz": Vector2(-14, -38), "model": "res://assets/models/monsters/wasp.glb",       "name": "Giant Wasp"},
			# Zone 3: Northeast Violet Canopy (North of East Bridge)
			{"id": "wasp_giant",    "xz": Vector2(28, -48),  "model": "res://assets/models/monsters/wasp.glb",       "name": "Giant Wasp"},
			{"id": "wasp_giant",    "xz": Vector2(46, -40),  "model": "res://assets/models/monsters/wasp.glb",       "name": "Giant Wasp"},
			{"id": "spider_shroom", "xz": Vector2(44, -56),  "model": "res://assets/models/monsters/spider.glb",     "name": "Canopy Spider"},
			# Zone 4: Southeast Mossy Hollow
			{"id": "snake_green",   "xz": Vector2(48, 30),   "model": "res://assets/models/monsters/snake.glb",      "name": "Venom Snake"},
			{"id": "wasp_giant",    "xz": Vector2(58, 20),   "model": "res://assets/models/monsters/wasp.glb",       "name": "Giant Wasp"},
			{"id": "spider_shroom", "xz": Vector2(42, 42),   "model": "res://assets/models/monsters/spider.glb",     "name": "Shroom Spider"},
			# Zone 5: South Alpha Viper Boss Crater
			{"id": "snake_green",   "xz": Vector2(-4, 58),   "model": "res://assets/models/monsters/snake.glb",      "name": "Viper Guard"},
			{"id": "snake_boss",    "xz": Vector2(6, 62),    "model": "res://assets/models/monsters/snake_boss.glb", "name": "Alpha Viper (Mini-Boss)"},
		],
	}


static func _polish_starlight_ruins(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 200x200m UNIQUE 3-TIER ANCIENT OBSIDIAN ACROPOLIS (ZERO blue-cone town walls!)
	# Tier 1 (y=0.0): Lower Moonlit Ruins & Twin Reflection Pools
	# Tier 2 (y=2.8): Mid Ruins Plaza + West Observatory Wing & East Sapphire Crystal Tomb
	# Tier 3 (y=5.6): Elevated Summit Starlight Drake Sanctuary ringed by 14 towering Glowing Obelisks!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5099
	var size: float = float(cfg.get("size", 200.0))
	var half: float = size * 0.5
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(0.0, 90.0),  "r": 12.0}, # South -> ShroomForest
		{"xz": Vector2(0.0, -90.0), "r": 14.0}, # North -> AstralSanctum
		{"xz": Vector2(-90.0, 0.0), "r": 12.0}, # West -> FrostpeakPass
	]

	var root: Node3D = Node3D.new()
	root.name = "StarlightAcropolisArchitecture"
	zone.add_child(root)

	# 1) UNIQUE 360° PERIMETER: Jagged Obsidian Cliff Monoliths + Colossal Glowing Sapphire/Amethyst Starlight Crystals!
	var obs_mat: StandardMaterial3D = StandardMaterial3D.new()
	obs_mat.albedo_color = Color("#242B42")
	obs_mat.roughness = 0.72
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color("#6D7B9C")
	stone_mat.roughness = 0.64
	var marble_mat: StandardMaterial3D = StandardMaterial3D.new()
	marble_mat.albedo_color = Color("#9BAAD0")
	marble_mat.roughness = 0.54
	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#F5C84B")
	gold_mat.metallic = 0.72
	gold_mat.roughness = 0.28
	var blue_rune: StandardMaterial3D = StandardMaterial3D.new()
	blue_rune.albedo_color = Color("#6CE4FF")
	blue_rune.emission_enabled = true
	blue_rune.emission = Color("#38C8FF")
	blue_rune.emission_energy_multiplier = 2.6
	var violet_rune: StandardMaterial3D = StandardMaterial3D.new()
	violet_rune.albedo_color = Color("#D8A6FF")
	violet_rune.emission_enabled = true
	violet_rune.emission = Color("#A855F7")
	violet_rune.emission_energy_multiplier = 2.4

	var obs_spire: CylinderMesh = CylinderMesh.new(); obs_spire.radial_segments = 5; obs_spire.top_radius = 1.6; obs_spire.bottom_radius = 6.5; obs_spire.height = 1.0; obs_spire.material = obs_mat
	var crys_b: CylinderMesh = CylinderMesh.new(); crys_b.radial_segments = 6; crys_b.top_radius = 0.08; crys_b.bottom_radius = 1.5; crys_b.height = 1.0; crys_b.material = blue_rune
	var crys_v: CylinderMesh = CylinderMesh.new(); crys_v.radial_segments = 6; crys_v.top_radius = 0.08; crys_v.bottom_radius = 1.4; crys_v.height = 1.0; crys_v.material = violet_rune

	var obs_xf: Array[Transform3D] = []
	var cb_xf: Array[Transform3D] = []
	var cv_xf: Array[Transform3D] = []

	for side: String in ["N", "S", "W", "E"]:
		for tier: int in range(2):
			var dist_e: float = (half - 6.0) + float(tier) * 11.0
			for i: int in range(26):
				var coord: float = lerpf(-half - 4.0, half + 4.0, float(i) / 25.0)
				var px: float = coord if (side == "N" or side == "S") else (-dist_e if side == "W" else dist_e)
				var pz: float = (-dist_e if side == "N" else dist_e) if (side == "N" or side == "S") else coord
				var skip_g: bool = false
				for gg: Dictionary in gate_gaps:
					if Vector2(px, pz).distance_to(gg["xz"] as Vector2) < float(gg["r"]):
						skip_g = true; break
				if skip_g: continue
				var py: float = _sample_height(px, pz, cfg)
				var sh: float = rng.randf_range(18.0, 32.0) * (0.85 if tier == 0 else 1.25)
				var sb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.RIGHT, rng.randf_range(-0.22, 0.22)).scaled(Vector3(rng.randf_range(1.1, 1.8), sh, rng.randf_range(1.1, 1.8)))
				obs_xf.append(Transform3D(sb, Vector3(px, py + sh * 0.40 - 2.5, pz)))
				if tier == 0 and i % 3 == 0:
					var ch: float = rng.randf_range(9.0, 17.0)
					var cb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, rng.randf_range(-0.34, 0.34)).scaled(Vector3(1.15, ch, 1.15))
					if i % 6 == 0:
						cb_xf.append(Transform3D(cb, Vector3(px * 0.93, py + ch * 0.40, pz * 0.93)))
					else:
						cv_xf.append(Transform3D(cb, Vector3(px * 0.93, py + ch * 0.40, pz * 0.93)))

	# Also place dramatic Sapphire Crystal Clusters inside the East Crystal Wing & around Tier Transitions!
	var wing_crystals: Array[Vector2] = [
		Vector2(44, -8), Vector2(56, -2), Vector2(62, -16), Vector2(36, 12), Vector2(54, 16),
		Vector2(-44, -14), Vector2(-56, 12), Vector2(-38, 42), Vector2(38, 42), Vector2(-46, -54), Vector2(46, -54),
	]
	for wc_i: int in range(wing_crystals.size()):
		var wc: Vector2 = wing_crystals[wc_i]
		var wpy: float = _sample_height(wc.x, wc.y, cfg)
		for k: int in range(3):
			var ch: float = rng.randf_range(4.2, 9.5)
			var cb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, rng.randf_range(-0.38, 0.38)).scaled(Vector3(0.85, ch, 0.85))
			var off: Vector3 = Vector3(rng.randf_range(-2.2, 2.2), ch * 0.42 - 0.3, rng.randf_range(-2.2, 2.2))
			if (wc_i + k) % 2 == 0:
				cb_xf.append(Transform3D(cb, Vector3(wc.x, wpy, wc.y) + off))
			else:
				cv_xf.append(Transform3D(cb, Vector3(wc.x, wpy, wc.y) + off))

	_add_multimesh_node(root, "MM_ObsidianPerimeterSpires", obs_spire, obs_xf)
	_add_multimesh_node(root, "MM_StarlightSapphireCrystals", crys_b, cb_xf)
	_add_multimesh_node(root, "MM_StarlightAmethystCrystals", crys_v, cv_xf)

	# 2) TWO GRAND MONUMENTAL ACROPOLIS STAIRCASES + RETAINING TERRACE WALLS (Tier 1->2 at z=24..14, Tier 2->3 at z=-24..-34!)
	for tr_idx: int in range(2):
		var z_bot: float = 24.0 if tr_idx == 0 else -24.0
		var z_top: float = 14.0 if tr_idx == 0 else -34.0
		var y_bot: float = 0.0 if tr_idx == 0 else 2.8
		var y_top: float = 2.8 if tr_idx == 0 else 5.6
		var stair_w: float = 15.0
		var n_st: int = 10
		var dz_st: float = (z_bot - z_top) / float(n_st)
		var dy_st: float = (y_top - y_bot) / float(n_st)
		# Crisp visual marble stair treads overlaid smoothly onto the sloped terrain ramp!
		for si: int in range(n_st):
			var sz: float = z_bot - (float(si) + 0.5) * dz_st
			var sy: float = y_bot + float(si + 1) * dy_st
			var st_m: BoxMesh = BoxMesh.new(); st_m.size = Vector3(stair_w, 0.34, dz_st + 0.25); st_m.material = marble_mat if si % 2 == 0 else stone_mat
			var st_mi: MeshInstance3D = MeshInstance3D.new(); st_mi.mesh = st_m; st_mi.position = Vector3(0.0, sy - 0.14, sz); root.add_child(st_mi)

		# Twin Rune Obelisk Gate Pillars flanking the top & bottom of BOTH Grand Staircases!
		var ob_m: BoxMesh = BoxMesh.new(); ob_m.size = Vector3(1.6, 8.5, 1.6); ob_m.material = obs_mat
		var ob_band: BoxMesh = BoxMesh.new(); ob_band.size = Vector3(1.75, 0.45, 1.75); ob_band.material = blue_rune if tr_idx == 0 else violet_rune
		var ob_tip: CylinderMesh = CylinderMesh.new(); ob_tip.radial_segments = 4; ob_tip.top_radius = 0.08; ob_tip.bottom_radius = 1.15; ob_tip.height = 2.0; ob_tip.material = gold_mat
		for sx: float in [-1.0, 1.0]:
			for end_i: int in range(2):
				var oz: float = z_bot if end_i == 0 else z_top
				var oy: float = y_bot if end_i == 0 else y_top
				var ox: float = sx * (stair_w * 0.5 + 1.2)
				var om: MeshInstance3D = MeshInstance3D.new(); om.mesh = ob_m; om.position = Vector3(ox, oy + 4.0, oz); root.add_child(om)
				var bm: MeshInstance3D = MeshInstance3D.new(); bm.mesh = ob_band; bm.position = Vector3(ox, oy + 6.5, oz); root.add_child(bm)
				var tm: MeshInstance3D = MeshInstance3D.new(); tm.mesh = ob_tip; tm.position = Vector3(ox, oy + 9.2, oz); root.add_child(tm)

		# Ruined retaining walls extending left & right of each terrace step
		for sx: float in [-1.0, 1.0]:
			var rw_m: BoxMesh = BoxMesh.new(); rw_m.size = Vector3(54.0, 3.2, 2.2); rw_m.material = stone_mat
			var rw_mi: MeshInstance3D = MeshInstance3D.new(); rw_mi.mesh = rw_m; rw_mi.position = Vector3(sx * 36.0, y_bot + 1.35, (z_bot + z_top) * 0.5); root.add_child(rw_mi)

	# 3) TWIN MOONLIT REFLECTION POOLS on Tier 1 Lower Courtyard (z = 44, x = ±24)!
	var pool_mat: ShaderMaterial = ShaderMaterial.new()
	pool_mat.shader = WATER_SHADER
	pool_mat.set_shader_parameter("shallow_color", Color("#38B6FF"))
	pool_mat.set_shader_parameter("deep_color", Color("#172C6E"))
	pool_mat.set_shader_parameter("alpha_val", 0.92)
	var pool_mesh: PlaneMesh = PlaneMesh.new(); pool_mesh.size = Vector2(20.0, 26.0); pool_mesh.material = pool_mat
	var rim_pool_m: BoxMesh = BoxMesh.new(); rim_pool_m.size = Vector3(21.4, 0.55, 27.4); rim_pool_m.material = stone_mat
	for sx: float in [-1.0, 1.0]:
		var pr: MeshInstance3D = MeshInstance3D.new(); pr.mesh = rim_pool_m; pr.position = Vector3(sx * 24.0, 0.16, 46.0); root.add_child(pr)
		var pw: MeshInstance3D = MeshInstance3D.new(); pw.mesh = pool_mesh; pw.position = Vector3(sx * 24.0, 0.45, 46.0); root.add_child(pw)

	# 4) SUMMIT SANCTUARY ALTAR FOR STARLIGHT DRAKE (Tier 3, y = 5.6m, center (0, -56)) — 14 Towering Rune Obelisks + Glowing Starlight Disc!
	var summit_y: float = 5.6
	var dais_m: CylinderMesh = CylinderMesh.new(); dais_m.radial_segments = 28; dais_m.top_radius = 22.0; dais_m.bottom_radius = 23.5; dais_m.height = 0.65; dais_m.material = stone_mat
	var dais_mi: MeshInstance3D = MeshInstance3D.new(); dais_mi.mesh = dais_m; dais_mi.position = Vector3(0.0, summit_y + 0.25, -56.0); root.add_child(dais_mi)
	var rune_ring: CylinderMesh = CylinderMesh.new(); rune_ring.radial_segments = 28; rune_ring.top_radius = 9.0; rune_ring.bottom_radius = 9.0; rune_ring.height = 0.08; rune_ring.material = blue_rune
	var rune_mi: MeshInstance3D = MeshInstance3D.new(); rune_mi.mesh = rune_ring; rune_mi.position = Vector3(0.0, summit_y + 0.60, -56.0); root.add_child(rune_mi)

	var tall_ob: BoxMesh = BoxMesh.new(); tall_ob.size = Vector3(1.8, 12.5, 1.8); tall_ob.material = obs_mat
	var tall_rune: BoxMesh = BoxMesh.new(); tall_rune.size = Vector3(2.0, 1.1, 2.0); tall_rune.material = blue_rune
	var tall_cap: CylinderMesh = CylinderMesh.new(); tall_cap.radial_segments = 4; tall_cap.top_radius = 0.1; tall_cap.bottom_radius = 1.3; tall_cap.height = 2.4; tall_cap.material = violet_rune
	for oi: int in range(14):
		var ang: float = float(oi) * TAU / 14.0
		var ox: float = cos(ang) * 23.8
		var oz: float = -56.0 + sin(ang) * 23.8
		if absf(ox) < 7.0:
			continue # Leave Grand South Stairway & North AstralSanctum Gate wide open!
		var omi: MeshInstance3D = MeshInstance3D.new(); omi.mesh = tall_ob; omi.position = Vector3(ox, summit_y + 6.0, oz); omi.rotation.y = -ang; root.add_child(omi)
		var rmi: MeshInstance3D = MeshInstance3D.new(); rmi.mesh = tall_rune; rmi.position = Vector3(ox, summit_y + 9.2, oz); rmi.rotation.y = -ang; root.add_child(rmi)
		var cmi: MeshInstance3D = MeshInstance3D.new(); cmi.mesh = tall_cap; cmi.position = Vector3(ox, summit_y + 13.4, oz); cmi.rotation.y = -ang; root.add_child(cmi)

	# Dramatic Moonlit & Crystal Lighting illuminating all 3 tiers clearly!
	for l_pos: Vector3 in [Vector3(0, 7.0, 46), Vector3(0, 9.5, -4), Vector3(-44, 9.5, -4), Vector3(44, 9.5, -4), Vector3(0, 15.0, -56)]:
		var ol: OmniLight3D = OmniLight3D.new()
		ol.position = l_pos
		ol.light_color = Color("#8EE6FF") if l_pos.z < -20.0 else Color("#B8D4FF")
		ol.light_energy = 2.8
		ol.omni_range = 34.0
		root.add_child(ol)


static func _cfg_starlight_ruins() -> Dictionary:
	# 200x200m MONUMENTAL 3-TIER ANCIENT OBSIDIAN ACROPOLIS (15 Active Monsters across Lower, Mid Observatory/Crystal Wings & Summit Drake Altar!)
	var r_main: PackedVector2Array = PackedVector2Array([Vector2(0, 84), Vector2(0, 46), Vector2(0, 14), Vector2(0, -10), Vector2(0, -36), Vector2(0, -56), Vector2(0, -84)])
	var r_mid_ew: PackedVector2Array = PackedVector2Array([Vector2(-82, -2), Vector2(-46, -4), Vector2(0, -4), Vector2(46, -4), Vector2(72, -10)])
	var r_low_loop: PackedVector2Array = PackedVector2Array([Vector2(-46, 46), Vector2(-24, 66), Vector2(0, 68), Vector2(24, 66), Vector2(46, 46)])
	return {
		"size": 200.0, "seed": 5005, "hill_amp": 1.6, "rim_height": 6.0, "is_ruins": true,
		"custom_bounds": {"min_x": -84.0, "max_x": 84.0, "min_z": -86.0, "max_z": 86.0},
		"elev_tiers": [
			{"z_start": 24.0,  "z_end": 14.0,  "dh": 2.8}, # Tier 1 (0m) -> Tier 2 (+2.8m)
			{"z_start": -24.0, "z_end": -34.0, "dh": 2.8}, # Tier 2 (+2.8m) -> Tier 3 Summit (+5.6m)
		],
		"spawns": {"default": Vector3(0, 0, 74)},
		"roads": [
			{"pts": r_main, "half_w": 5.2},
			{"pts": r_mid_ew, "half_w": 4.2},
			{"pts": r_low_loop, "half_w": 3.4},
		],
		"clearings": [
			{"xz": Vector2(0, 68),   "r": 22.0}, # Tier 1 Arrival & Archmage Camp
			{"xz": Vector2(-46, 46), "r": 18.0}, # Tier 1 West Ruins Hunting Yard
			{"xz": Vector2(46, 46),  "r": 18.0}, # Tier 1 East Ruins Hunting Yard
			{"xz": Vector2(0, -4),   "r": 20.0}, # Tier 2 Central Plaza
			{"xz": Vector2(-48, -4), "r": 20.0}, # Tier 2 West Observatory Wing
			{"xz": Vector2(50, -6),  "r": 20.0}, # Tier 2 East Sapphire Crystal Wing
			{"xz": Vector2(0, -56),  "r": 28.0}, # Tier 3 Summit Starlight Drake Sanctuary
		],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#232A45"), "grass_b": Color("#343F66"), "hill": Color("#1B2138"),
			"road_a": Color("#8B98BA"), "road_b": Color("#5B678A"), "bank": Color("#465072"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#0B112E"), "sky_hor": Color("#354C88"), "gnd_bot": Color("#171E38"),
			"fog_col": Color("#253766"), "fog_dens": 0.0028, "amb": 0.80, "sun_energy": 1.25,
			"sun_col": Color("#D8EAFF"), "particle_col": Color("#7CE6FF"), "particle_fall": false
		},
		"lantern_color": Color("#60D6FF"),
		"trees": [
			{"path": "res://assets/models/env_ruins/pillar_decorated.gltf", "count": 46, "s_min": 1.2, "s_max": 1.75, "road_pad": 5.5},
			{"path": "res://assets/models/env_ruins/wall_broken.gltf",      "count": 38, "s_min": 1.1, "s_max": 1.65, "road_pad": 6.0},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",      "count": 24, "s_min": 1.1, "s_max": 1.55, "road_pad": 6.5},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/rubble_large.gltf", "count": 65, "s_min": 0.65, "s_max": 1.25, "hug_road": true},
			{"path": "res://assets/models/env_ruins/rubble_half.gltf",  "count": 75, "s_min": 0.50, "s_max": 1.05, "hug_road": true},
			{"path": "res://assets/models/env_ruins/torch.gltf",        "count": 44, "s_min": 1.10, "s_max": 1.35, "hug_road": true},
		],
		"props": [
			# Grand North Astral Gateway on Tier 3 Summit (0, -82)
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(0, -81),   "rot": 0.0,   "scale": 2.05},
			{"path": "res://assets/models/env_ruins/wall_cracked.gltf",         "xz": Vector2(-13, -79), "rot": 18.0,  "scale": 1.75},
			{"path": "res://assets/models/env_ruins/wall_cracked.gltf",         "xz": Vector2(13, -79),  "rot": -18.0, "scale": 1.75},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf", "xz": Vector2(-7.5, -75),"rot": 0.0,   "scale": 1.50},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf", "xz": Vector2(7.5, -75), "rot": 0.0,   "scale": 1.50},
			# West FrostpeakPass Gate Arch on Tier 2 (-82, -2)
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(-83, -2),  "rot": 90.0,  "scale": 1.85},
			{"path": "res://assets/models/env_ruins/banner_shield_blue.gltf",   "xz": Vector2(-76, -8),  "rot": 90.0,  "scale": 1.35},
			{"path": "res://assets/models/env_ruins/banner_shield_blue.gltf",   "xz": Vector2(-76, 4),   "rot": 90.0,  "scale": 1.35},
			# Tier 2 Central Grand Archways flanking East & West wings
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(-24, -4),  "rot": 90.0,  "scale": 1.65},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(24, -4),   "rot": 90.0,  "scale": 1.65},
			{"path": "res://assets/models/env_ruins/banner_blue.gltf",          "xz": Vector2(-9, 8),    "rot": 0.0,   "scale": 1.35},
			{"path": "res://assets/models/env_ruins/banner_blue.gltf",          "xz": Vector2(9, 8),     "rot": 0.0,   "scale": 1.35},
			# Archmage Orion's Study Camp on Tier 1 (-10, 68)
			{"path": "res://assets/models/env_ruins/table_long.gltf",           "xz": Vector2(-12, 68),  "rot": 25.0,  "scale": 1.10},
			{"path": "res://assets/models/env_ruins/book_open.glb",             "xz": Vector2(-12, 68),  "rot": 25.0,  "scale": 0.90, "y_off": 0.94},
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb",      "xz": Vector2(-9, 70),   "rot": 0.0,   "scale": 1.25},
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf",       "xz": Vector2(-14, 64),  "rot": -15.0, "scale": 1.10},
		],
		"chests": [
			{"id": "sr_1", "name": "Peti Kuno Sayap Safir",   "xz": Vector2(66, -12),  "rarity": "epic",      "gold": 460, "item": "potion_l", "qty": 2, "rot": -45.0},
			{"id": "sr_2", "name": "Peti Naga Akropolis",     "xz": Vector2(16, -66),  "rarity": "legendary", "gold": 720, "item": "potion_l", "qty": 3, "rot": -25.0},
			{"id": "sr_3", "name": "Peti Observatorium Barat","xz": Vector2(-56, -18), "rarity": "epic",      "gold": 440, "item": "potion_l", "qty": 2, "rot": 35.0},
		],
		"gather_nodes": [
			{"name": "Starlight Stone Kuno", "xz": Vector2(-16, 48), "item": "potion_l", "model": "res://assets/models/items/starlight_stone.glb", "scale": 1.7, "gold": 55},
			{"name": "Kristal Safir",        "xz": Vector2(46, 4),   "item": "potion_l", "model": "res://assets/models/items/gem_sapphire.glb",    "scale": 1.8, "gold": 65},
			{"name": "Inti Bintang Kuno",    "xz": Vector2(-42, 4),  "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb",  "scale": 1.6, "gold": 75},
			{"name": "Kristal Berlian Malam","xz": Vector2(56, -18), "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb",     "scale": 1.7, "gold": 80},
		],
		"campfires": [
			{"name": "Api Unggun Reruntuhan",   "xz": Vector2(-8, 63)},
			{"name": "Api Unggun Plasa Tengah", "xz": Vector2(10, 4)},
		],
		"signposts": [{"title": "Prasasti Akropolis", "xz": Vector2(7.5, 68), "msg": "Naiki 2 Tangga Akropolis menuju Altar Starlight Drake (Boss T4) & Astral Sanctum | Barat Tier 2: Frostpeak Pass", "rot": 0.0}],
		"portals": [
			{"target": "ShroomForest",  "label": "Shroom Forest (Lv.25-55)",  "xz": Vector2(0, 84),   "tag": "default", "color": Color("#4ADE80"), "rot": 180.0},
			{"target": "AstralSanctum", "label": "Astral Sanctum (Lv.82-100)","xz": Vector2(0, -84),  "tag": "default", "color": Color("#C084FC"), "rot": 0.0},
			{"target": "FrostpeakPass", "label": "Frostpeak Pass (Lv.68-80)", "xz": Vector2(-80, -2), "tag": "default", "color": Color("#93C5FD"), "rot": -90.0},
		],
		"npcs": [
			{"name": "Archmage Orion", "role": "Penjaga Reruntuhan", "xz": Vector2(-9.5, 67.5), "rot": 35.0, "model": "res://assets/models/npcs/npc_arcane_elder.glb", "line": "Akropolis 3 tingkat ini dijaga pasukan tengkorak & kelelawar bintang. Kalahkan Starlight Drake di puncak untuk naik Tier 4!"},
		],
		# 15 Active Monsters across all 3 elevated Acropolis tiers!
		"monsters": [
			# Tier 1: Lower Moonlit Ruins & Reflection Pools (5 monsters)
			{"id": "bat_star",       "xz": Vector2(-42, 48), "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			{"id": "bat_star",       "xz": Vector2(42, 48),  "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-36, 34), "model": "res://assets/models/monsters/skeleton.glb", "name": "Ruin Skeleton"},
			{"id": "skeleton_guard", "xz": Vector2(36, 34),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Ruin Skeleton"},
			{"id": "bat_star",       "xz": Vector2(10, 38),  "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			# Tier 2: Mid Acropolis — West Observatory & East Sapphire Crystal Wing (7 monsters)
			{"id": "skeleton_guard", "xz": Vector2(-42, -6), "model": "res://assets/models/monsters/skeleton.glb", "name": "Observatory Guard"},
			{"id": "bat_star",       "xz": Vector2(-54, 4),  "model": "res://assets/models/monsters/bat.glb",      "name": "Astral Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-34, -16),"model": "res://assets/models/monsters/skeleton.glb", "name": "Ruin Skeleton"},
			{"id": "skeleton_guard", "xz": Vector2(44, -6),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Crystal Guard"},
			{"id": "bat_star",       "xz": Vector2(56, 2),   "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			{"id": "skeleton_guard", "xz": Vector2(50, -18), "model": "res://assets/models/monsters/skeleton.glb", "name": "Ruin Skeleton"},
			{"id": "bat_star",       "xz": Vector2(-12, -12),"model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			# Tier 3: Elevated Summit Sanctuary — Starlight Drake & 2 Royal Guards (3 monsters)
			{"id": "skeleton_guard", "xz": Vector2(-14, -50),"model": "res://assets/models/monsters/skeleton.glb", "name": "Royal Ruin Guard"},
			{"id": "skeleton_guard", "xz": Vector2(14, -50), "model": "res://assets/models/monsters/skeleton.glb", "name": "Royal Ruin Guard"},
			{"id": "drake_boss",     "xz": Vector2(0, -56),  "model": "res://assets/models/monsters/dragon.glb",   "name": "Starlight Drake (Boss T4)"},
		],
	}


static func _cfg_astral_sanctum() -> Dictionary:
	var r1: PackedVector2Array = PackedVector2Array([Vector2(0, 48), Vector2(0, 14), Vector2(0, -16), Vector2(0, -44)])
	return {
		"size": 130.0, "seed": 6006, "hill_amp": 1.6, "rim_height": 5.0, "is_ruins": true,
		"spawns": {"default": Vector3(0, 0, 42)},
		"roads": [{"pts": r1, "half_w": 5.0}],
		"clearings": [{"xz": Vector2(0, 0), "r": 36.0}, {"xz": Vector2(0, -28), "r": 24.0}],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#2E1D4A"), "grass_b": Color("#422B68"), "hill": Color("#23153A"),
			"road_a": Color("#8B76B8"), "road_b": Color("#5D4886"), "bank": Color("#4C3872"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#1A0A36"), "sky_hor": Color("#582E88"), "gnd_bot": Color("#24143E"),
			"fog_col": Color("#3C2066"), "fog_dens": 0.006, "amb": 0.72, "sun_energy": 1.25,
			"sun_col": Color("#FFE8B8"), "particle_col": Color("#FDE047"), "particle_fall": false
		},
		"lantern_color": Color("#FFD859"),
		"trees": [
			{"path": "res://assets/models/env_ruins/pillar_decorated.gltf", "count": 32, "s_min": 1.0, "s_max": 1.45, "road_pad": 5.5},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",      "count": 20, "s_min": 1.0, "s_max": 1.3, "road_pad": 6.5},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb",      "count": 32, "s_min": 1.0, "s_max": 1.35, "hug_road": true},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf", "count": 28, "s_min": 0.9, "s_max": 1.2, "hug_road": true},
			{"path": "res://assets/models/env_ruins/rubble_half.gltf",          "count": 30, "s_min": 0.4, "s_max": 0.75},
		],
		"props": [
			{"path": "res://assets/models/env_ruins/stairs_wide.gltf", "xz": Vector2(0, -10), "rot": 0.0, "scale": 1.05},
			{"path": "res://assets/models/env_town/Wonder_FirstAge_Level1.gltf", "xz": Vector2(0, -48), "rot": 0.0, "scale": 1.25},
		],
		"chests": [
			{"id": "as_mythic", "name": "Peti Kosmik Starlight Dragon", "xz": Vector2(-18, -32), "rarity": "legendary", "gold": 1200, "item": "potion_l", "qty": 5},
		],
		"gather_nodes": [
			{"name": "Starlight Core", "xz": Vector2(18, -14), "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb", "scale": 1.6, "gold": 120},
			{"name": "Berlian Starlight", "xz": Vector2(-18, 12), "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb", "scale": 1.6, "gold": 120},
		],
		"campfires": [{"name": "Api Suci Astral", "xz": Vector2(-10, 34)}],
		"signposts": [{"title": "Prasasti Puncak Langit", "xz": Vector2(8, 34), "msg": "Di hadapanmu bersemayam Celestial Starlight Dragon (Final Boss Lv.100)!", "rot": 0.0}],
		"portals": [
			{"target": "StarlightRuins", "label": "Starlight Ruins", "xz": Vector2(0, 48), "tag": "default", "color": Color("#60A5FA"), "rot": 180.0},
			{"target": "CelestialCitadel", "label": "Celestial Citadel Raid (Lv.90)", "xz": Vector2(36, 0), "tag": "default", "color": Color("#FACC15"), "rot": 90.0},
		],
		"npcs": [
			{"name": "Seraphina", "role": "Penjaga Altar Langit", "xz": Vector2(-8, 38), "rot": 30.0, "model": "res://assets/models/npcs/npc_tower_wizard.glb", "line": "Bersiaplah! Celestial Starlight Dragon menanti pahlawan terkuat dunia Starlight."},
		],
		"monsters": [
			{"id": "bat_astral",    "xz": Vector2(-14, 10), "model": "res://assets/models/monsters/bat.glb", "name": "Astral Wraith Bat"},
			{"id": "skeleton_lord", "xz": Vector2(14, 6), "model": "res://assets/models/monsters/skeleton.glb", "name": "Ancient Ruin Lord"},
			{"id": "dragon_boss",   "xz": Vector2(0, -28), "model": "res://assets/models/monsters/dragon.glb", "name": "Celestial Starlight Dragon (Lv.100)"},
		],
	}


static func _cfg_suncoast_oasis() -> Dictionary:
	var r1: PackedVector2Array = PackedVector2Array([Vector2(54, 0), Vector2(26, 8), Vector2(14, 18), Vector2(-14, 18), Vector2(-34, 4), Vector2(-46, -24)])
	return {
		"size": 140.0, "seed": 7007, "hill_amp": 2.6, "rim_height": 5.5,
		"spawns": {"default": Vector3(46, 0, 0)},
		"roads": [{"pts": r1, "half_w": 3.5}],
		"clearings": [{"xz": Vector2(46, 0), "r": 12.0}, {"xz": Vector2(0, -4), "r": 18.0}],
		"water": {
			"kind": "pond", "center": Vector2(0, -6), "radius": 14.5,
			"plane_size": Vector2(36.0, 36.0), "plane_pos": Vector3(0.0, -0.35, -6.0),
			"shallow": Color("#2AE6F8"), "deep": Color("#148EC2")
		},
		"terrain_pal": {
			"grass_a": Color("#E2C47E"), "grass_b": Color("#EED496"), "hill": Color("#C9A05B"),
			"road_a": Color("#B8925C"), "road_b": Color("#9A7544"), "bank": Color("#F2E0B0"), "cobble": 0.0
		},
		"env": {
			"sky_top": Color("#2E9CF0"), "sky_hor": Color("#D8F5FF"), "gnd_bot": Color("#D4B474"),
			"fog_col": Color("#EADBB8"), "fog_dens": 0.004, "amb": 0.88, "sun_energy": 1.55,
			"sun_col": Color("#FFF4D4"), "particle_col": Color("#FFE596"), "particle_fall": false
		},
		"trees": [
			{"path": "res://assets/models/env_biomes/desert/palmtree_1.glb", "count": 78, "s_min": 1.6, "s_max": 2.6, "road_pad": 3.6},
			{"path": "res://assets/models/env_biomes/desert/palmtree_2.glb", "count": 62, "s_min": 1.6, "s_max": 2.5, "road_pad": 3.6},
			{"path": "res://assets/models/env_biomes/desert/cactus_2.glb",   "count": 58, "s_min": 1.4, "s_max": 2.3, "road_pad": 3.4},
		],
		"clutter": [
			{"path": "res://assets/models/env_biomes/desert/cactus_1.glb",       "count": 65, "s_min": 0.9, "s_max": 1.5, "hug_road": true},
			{"path": "res://assets/models/env_biomes/desert/cactusflower_1.glb", "count": 75, "s_min": 0.9, "s_max": 1.4, "hug_road": true},
			{"path": "res://assets/models/env_biomes/desert/rock_1.glb",         "count": 48, "s_min": 1.0, "s_max": 1.9},
			{"path": "res://assets/models/env_biomes/desert/rock_2.glb",         "count": 42, "s_min": 1.0, "s_max": 1.7},
		],
		"props": [
			{"path": "res://assets/models/env_town/Market_FirstAge_Level1.gltf", "xz": Vector2(18, 22), "rot": -25.0, "scale": 0.95},
		],
		"chests": [{"id": "so_1", "name": "Peti Harta Oasis", "xz": Vector2(-42, -24), "rarity": "rare", "gold": 165, "item": "potion_m", "qty": 2}],
		"gather_nodes": [
			{"name": "Bunga Kaktus", "xz": Vector2(-18, 14), "item": "food_apple", "model": "res://assets/models/env_biomes/desert/cactusflower_1.glb", "scale": 1.3},
			{"name": "Batu Topaz Gurun", "xz": Vector2(10, -24), "item": "potion_m", "model": "res://assets/models/items/gem_topaz.glb", "scale": 1.6, "gold": 40},
		],
		"campfires": [{"name": "Api Unggun Tepi Oase", "xz": Vector2(14, 14)}],
		"signposts": [{"title": "Penunjuk Suncoast Oasis", "xz": Vector2(36, 4), "msg": "Timur: Kota SunnyHarbor | Ikuti jalan oase menuju harta karun gurun!", "rot": 0.0}],
		"portals": [{"target": "SunnyHarbor", "label": "Kota SunnyHarbor", "xz": Vector2(54, 0), "tag": "default", "color": Color("#45D8FF"), "rot": 90.0}],
		"npcs": [{"name": "Zara", "role": "Pedagang Oase", "xz": Vector2(16, 18), "rot": -35.0, "model": "res://assets/models/npcs/npc_potion_merchant.glb", "line": "Segarnya air oase Suncoast! Hati-hati dengan monster gurun di balik bukit pasir."}],
		"monsters": [
			{"id": "frog_meadow", "xz": Vector2(-22, 6), "model": "res://assets/models/monsters/puglin.glb", "name": "Oasis Puglin"},
			{"id": "rat_field",   "xz": Vector2(-10, -24), "model": "res://assets/models/monsters/spider.glb", "name": "Sand Spider"},
			{"id": "slime_blue",  "xz": Vector2(14, -22), "model": "res://assets/models/monsters/slime.glb", "name": "Oasis Slime"},
		],
	}


static func _cfg_amber_grove() -> Dictionary:
	var r1: PackedVector2Array = PackedVector2Array([Vector2(0, 54), Vector2(10, 24), Vector2(-6, 0), Vector2(8, -26), Vector2(0, -52)])
	return {
		"size": 140.0, "seed": 8008, "hill_amp": 3.2, "rim_height": 6.5,
		"spawns": {"default": Vector3(0, 0, 46)},
		"roads": [{"pts": r1, "half_w": 3.4}],
		"clearings": [{"xz": Vector2(0, 46), "r": 12.0}, {"xz": Vector2(-6, 0), "r": 14.0}, {"xz": Vector2(4, -32), "r": 14.0}],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#A86628"), "grass_b": Color("#C98334"), "hill": Color("#8A4E20"),
			"road_a": Color("#D4AE74"), "road_b": Color("#AA824C"), "bank": Color("#C89B5A"), "cobble": 0.0
		},
		"env": {
			"sky_top": Color("#C46636"), "sky_hor": Color("#FFBE7D"), "gnd_bot": Color("#8A4E22"),
			"fog_col": Color("#E5A264"), "fog_dens": 0.0055, "amb": 0.78, "sun_energy": 1.38,
			"sun_col": Color("#FFD699"), "particle_col": Color("#FF9234"), "particle_fall": true
		},
		"trees": [
			{"path": "res://assets/models/env_biomes/autumn/commontree_autumn_1.glb", "count": 105, "s_min": 2.0, "s_max": 3.3, "road_pad": 3.8},
			{"path": "res://assets/models/env_biomes/autumn/birchtree_autumn_1.glb",  "count": 88,  "s_min": 1.9, "s_max": 3.0, "road_pad": 3.8},
			{"path": "res://assets/models/env_biomes/autumn/pinetree_autumn_1.glb",   "count": 78,  "s_min": 2.0, "s_max": 3.3, "road_pad": 4.0},
			{"path": "res://assets/models/env_biomes/autumn/willow_autumn_1.glb",     "count": 42,  "s_min": 1.8, "s_max": 2.8, "road_pad": 4.0},
		],
		"clutter": [
			{"path": "res://assets/models/env_biomes/autumn/rock_moss_1.glb",    "count": 55, "s_min": 0.9, "s_max": 1.6, "hug_road": true},
			{"path": "res://assets/models/env_biomes/autumn/treestump_moss.glb", "count": 48, "s_min": 0.9, "s_max": 1.5},
			{"path": "res://assets/models/env_nature/bush_1.glb",                "count": 55, "s_min": 0.7, "s_max": 1.15},
			{"path": "res://assets/models/env_nature/mushroom_3.glb",            "count": 65, "s_min": 1.2, "s_max": 2.1, "hug_road": true},
		],
		"props": [],
		"chests": [{"id": "ag_1", "name": "Peti Musim Gugur", "xz": Vector2(-24, -18), "rarity": "epic", "gold": 310, "item": "potion_m", "qty": 3}],
		"gather_nodes": [
			{"name": "Batu Ruby Gugur", "xz": Vector2(18, -12), "item": "potion_m", "model": "res://assets/models/items/gem_ruby.glb", "scale": 1.6, "gold": 50},
			{"name": "Apel Musim Gugur", "xz": Vector2(-14, 18), "item": "food_apple", "model": "res://assets/models/env_crops/apple_crop.glb", "scale": 1.8},
		],
		"campfires": [{"name": "Api Unggun Amber Grove", "xz": Vector2(-10, 20)}],
		"signposts": [{"title": "Penunjuk Amber Grove", "xz": Vector2(6, 36), "msg": "Selatan: SunnyMeadow | Hati-hati Fire Imp di hutan gugur!", "rot": 0.0}],
		"portals": [{"target": "SunnyMeadow", "label": "Sunny Meadow (Lv.10-25)", "xz": Vector2(0, 54), "tag": "default", "color": Color("#86EFAC"), "rot": 180.0}],
		"npcs": [{"name": "Thorn", "role": "Penjaga Hutan Gugur", "xz": Vector2(-6, 38), "rot": 25.0, "model": "res://assets/models/npcs/npc_arena_captain.glb", "line": "Daun keemasan di Amber Grove menyembunyikan Fire Imp yang lincah."}],
		"monsters": [
			{"id": "snake_green",   "xz": Vector2(12, 4), "model": "res://assets/models/monsters/imp.glb", "name": "Fire Imp"},
			{"id": "spider_shroom", "xz": Vector2(-12, -10), "model": "res://assets/models/monsters/puglin.glb", "name": "Amber Puglin"},
			{"id": "wasp_giant",    "xz": Vector2(4, -30), "model": "res://assets/models/monsters/imp.glb", "name": "Elder Fire Imp"},
		],
	}


static func _cfg_frostpeak_pass() -> Dictionary:
	var r1: PackedVector2Array = PackedVector2Array([Vector2(54, 0), Vector2(24, -8), Vector2(0, 6), Vector2(-26, -6), Vector2(-50, 0)])
	return {
		"size": 140.0, "seed": 9009, "hill_amp": 3.8, "rim_height": 7.5,
		"spawns": {"default": Vector3(46, 0, 0)},
		"roads": [{"pts": r1, "half_w": 3.5}],
		"clearings": [{"xz": Vector2(46, 0), "r": 12.0}, {"xz": Vector2(0, 6), "r": 15.0}, {"xz": Vector2(-38, 0), "r": 14.0}],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#DAE8F6"), "grass_b": Color("#EEF6FF"), "hill": Color("#A8BED8"),
			"road_a": Color("#8FA4BE"), "road_b": Color("#6F839E"), "bank": Color("#C2D6EA"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#5686BE"), "sky_hor": Color("#D4E8FA"), "gnd_bot": Color("#B8CCE2"),
			"fog_col": Color("#D6E8F8"), "fog_dens": 0.006, "amb": 0.86, "sun_energy": 1.32,
			"sun_col": Color("#F0F8FF"), "particle_col": Color("#FFFFFF"), "particle_fall": true
		},
		"trees": [
			{"path": "res://assets/models/env_biomes/snow/pinetree_snow_1.glb",   "count": 115, "s_min": 2.0, "s_max": 3.4, "road_pad": 4.0},
			{"path": "res://assets/models/env_biomes/snow/pinetree_snow_2.glb",   "count": 88,  "s_min": 2.0, "s_max": 3.2, "road_pad": 4.0},
			{"path": "res://assets/models/env_biomes/snow/birchtree_snow_1.glb",  "count": 62,  "s_min": 1.8, "s_max": 2.8, "road_pad": 3.8},
			{"path": "res://assets/models/env_biomes/snow/commontree_snow_1.glb", "count": 50,  "s_min": 1.9, "s_max": 3.0, "road_pad": 4.0},
		],
		"clutter": [
			{"path": "res://assets/models/env_biomes/snow/bush_snow_1.glb",     "count": 65, "s_min": 0.75, "s_max": 1.25, "hug_road": true},
			{"path": "res://assets/models/env_biomes/snow/rock_snow_1.glb",     "count": 55, "s_min": 1.0, "s_max": 1.9},
			{"path": "res://assets/models/env_biomes/snow/rock_snow_2.glb",     "count": 45, "s_min": 0.9, "s_max": 1.7},
			{"path": "res://assets/models/env_biomes/snow/woodlog_snow.glb",    "count": 30, "s_min": 0.9, "s_max": 1.4, "hug_road": true},
		],
		"props": [],
		"chests": [{"id": "fp_1", "name": "Peti Kristal Es", "xz": Vector2(-38, -6), "rarity": "legendary", "gold": 520, "item": "potion_l", "qty": 3}],
		"gather_nodes": [
			{"name": "Kristal Safir Es", "xz": Vector2(-14, 14), "item": "potion_l", "model": "res://assets/models/items/gem_sapphire.glb", "scale": 1.6, "gold": 65},
		],
		"campfires": [{"name": "Api Unggun Penghangat Salju", "xz": Vector2(18, -12)}, {"name": "Perapian Lembah Es", "xz": Vector2(-24, 6)}],
		"signposts": [{"title": "Penunjuk Frostpeak", "xz": Vector2(36, -4), "msg": "Timur: Starlight Ruins | Tetap hangat dekat api unggun!", "rot": 0.0}],
		"portals": [{"target": "StarlightRuins", "label": "Starlight Ruins (Lv.55-82)", "xz": Vector2(54, 0), "tag": "default", "color": Color("#818CF8"), "rot": 90.0}],
		"npcs": [{"name": "Dain", "role": "Pandai Besi Kurcaci", "xz": Vector2(22, -14), "rot": -40.0, "model": "res://assets/models/npcs/npc_dwarf_smith.glb", "line": "Udara Frostpeak membekukan baja biasa, namun Starlight Stone tetap bersinar!"}],
		"monsters": [
			{"id": "skeleton_guard", "xz": Vector2(2, 10), "model": "res://assets/models/monsters/skeleton.glb", "name": "Frost Skeleton"},
			{"id": "bat_star",       "xz": Vector2(-18, -8), "model": "res://assets/models/monsters/bat.glb", "name": "Ice Wing Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-36, 4), "model": "res://assets/models/monsters/skeleton.glb", "name": "Frost Warden"},
		],
	}


static func _cfg_slime_cavern() -> Dictionary:
	var r1: PackedVector2Array = PackedVector2Array([Vector2(0, 42), Vector2(0, 14), Vector2(0, -16), Vector2(0, -36)])
	return {
		"size": 110.0, "seed": 1010, "hill_amp": 1.2, "rim_height": 7.5, "is_ruins": true,
		"spawns": {"default": Vector3(0, 0, 36)},
		"roads": [{"pts": r1, "half_w": 4.2}],
		"clearings": [{"xz": Vector2(0, 0), "r": 26.0}, {"xz": Vector2(0, -24), "r": 18.0}],
		"water": {
			"kind": "pond", "center": Vector2(0, -20), "radius": 13.0,
			"plane_size": Vector2(30.0, 30.0), "plane_pos": Vector3(0.0, -0.35, -20.0),
			"shallow": Color("#38E4FF"), "deep": Color("#1274A8")
		},
		"terrain_pal": {
			"grass_a": Color("#1E384A"), "grass_b": Color("#2A4B62"), "hill": Color("#162A38"),
			"road_a": Color("#54728A"), "road_b": Color("#3A5266"), "bank": Color("#2C5E7A"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#0B2030"), "sky_hor": Color("#1C4862"), "gnd_bot": Color("#122836"),
			"fog_col": Color("#183E54"), "fog_dens": 0.009, "amb": 0.72, "sun_energy": 1.0,
			"sun_col": Color("#B8F2FF"), "particle_col": Color("#67E8F9"), "particle_fall": false
		},
		"lantern_color": Color("#38E4FF"),
		"trees": [
			{"path": "res://assets/models/env_ruins/wall.gltf",   "count": 24, "s_min": 1.0, "s_max": 1.25, "road_pad": 6.0},
			{"path": "res://assets/models/env_ruins/pillar.gltf", "count": 22, "s_min": 0.9, "s_max": 1.3, "road_pad": 5.5},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/banner_blue.gltf", "count": 24, "s_min": 0.8, "s_max": 1.1, "hug_road": true},
			{"path": "res://assets/models/env_ruins/rubble_half.gltf", "count": 36, "s_min": 0.4, "s_max": 0.8},
			{"path": "res://assets/models/env_ruins/torch.gltf",       "count": 24, "s_min": 1.0, "s_max": 1.2, "hug_road": true},
		],
		"props": [
			{"path": "res://assets/models/env_ruins/wall_doorway.gltf", "xz": Vector2(0, -40), "rot": 0.0, "scale": 1.4},
			{"path": "res://assets/models/env_ruins/floor_tile_big_grate.gltf", "xz": Vector2(0, 8), "rot": 0.0, "scale": 1.2},
		],
		"chests": [{"id": "sc_boss", "name": "Peti Dungeon Slime Cavern", "xz": Vector2(12, -26), "rarity": "epic", "gold": 320, "item": "potion_m", "qty": 3}],
		"gather_nodes": [{"name": "Inti Slime Kristal", "xz": Vector2(-12, 12), "item": "potion_m", "model": "res://assets/models/items/starlight_stone.glb", "scale": 1.5, "gold": 40}],
		"campfires": [{"name": "Obor Pintu Gua", "xz": Vector2(-7, 30)}],
		"signposts": [{"title": "Info Dungeon Lv.25", "xz": Vector2(7, 30), "msg": "Slime Cavern — Kalahkan Aqua King Slime untuk drop Set Aqua & Starlight Stone!", "rot": 0.0}],
		"portals": [{"target": "SunnyHarbor", "label": "Kembali ke SunnyHarbor", "xz": Vector2(0, 42), "tag": "default", "color": Color("#45D8FF"), "rot": 180.0}],
		"npcs": [],
		"monsters": [
			{"id": "slime_blue", "xz": Vector2(-8, 10), "model": "res://assets/models/monsters/slime.glb", "name": "Cavern Slime"},
			{"id": "slime_blue", "xz": Vector2(8, 6), "model": "res://assets/models/monsters/slime_crimson.glb", "name": "Cavern Crimson Slime"},
			{"id": "slime_king", "xz": Vector2(0, -18), "model": "res://assets/models/monsters/slime.glb", "name": "Aqua King Slime (Dungeon Boss)"},
		],
	}


static func _cfg_viper_crypt() -> Dictionary:
	var r1: PackedVector2Array = PackedVector2Array([Vector2(0, 42), Vector2(-10, 18), Vector2(10, -8), Vector2(0, -34)])
	return {
		"size": 110.0, "seed": 1111, "hill_amp": 1.2, "rim_height": 7.5, "is_ruins": true,
		"spawns": {"default": Vector3(0, 0, 36)},
		"roads": [{"pts": r1, "half_w": 4.0}],
		"clearings": [{"xz": Vector2(0, 36), "r": 10.0}, {"xz": Vector2(0, -24), "r": 18.0}],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#1E2C22"), "grass_b": Color("#2A3D2F"), "hill": Color("#152018"),
			"road_a": Color("#556658"), "road_b": Color("#3C4A3E"), "bank": Color("#334436"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#0D1E14"), "sky_hor": Color("#1E422C"), "gnd_bot": Color("#142218"),
			"fog_col": Color("#1B3B28"), "fog_dens": 0.0095, "amb": 0.68, "sun_energy": 0.95,
			"sun_col": Color("#C2FFCC"), "particle_col": Color("#4ADE80"), "particle_fall": false
		},
		"lantern_color": Color("#4ADE80"),
		"trees": [
			{"path": "res://assets/models/env_ruins/wall_cracked.gltf", "count": 24, "s_min": 1.0, "s_max": 1.25, "road_pad": 5.5},
			{"path": "res://assets/models/env_ruins/pillar.gltf",       "count": 24, "s_min": 0.9, "s_max": 1.3, "road_pad": 5.0},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/banner_green.gltf",    "count": 24, "s_min": 0.85, "s_max": 1.15, "hug_road": true},
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb", "count": 24, "s_min": 0.9, "s_max": 1.25, "hug_road": true},
			{"path": "res://assets/models/env_ruins/rubble_half.gltf",     "count": 32, "s_min": 0.4, "s_max": 0.8},
		],
		"props": [
			{"path": "res://assets/models/env_ruins/wall_arched.gltf", "xz": Vector2(0, -38), "rot": 0.0, "scale": 1.4},
		],
		"chests": [{"id": "vc_boss", "name": "Peti Kripta Viper", "xz": Vector2(-12, -26), "rarity": "epic", "gold": 480, "item": "potion_l", "qty": 3}],
		"gather_nodes": [{"name": "Zamrud Kripta", "xz": Vector2(12, 8), "item": "potion_l", "model": "res://assets/models/items/gem_emerald.glb", "scale": 1.6, "gold": 70}],
		"campfires": [{"name": "Perapian Kripta", "xz": Vector2(-7, 30)}],
		"signposts": [{"title": "Info Viper Crypt Lv.55", "xz": Vector2(7, 30), "msg": "Viper Crypt — Waspadai racun Crypt Alpha Viper!", "rot": 0.0}],
		"portals": [{"target": "ShroomForest", "label": "Kembali ke ShroomForest", "xz": Vector2(0, 42), "tag": "default", "color": Color("#4ADE80"), "rot": 180.0}],
		"npcs": [],
		"monsters": [
			{"id": "snake_green",   "xz": Vector2(-8, 12), "model": "res://assets/models/monsters/snake.glb", "name": "Crypt Viper"},
			{"id": "spider_shroom", "xz": Vector2(10, -2), "model": "res://assets/models/monsters/spider.glb", "name": "Crypt Widow"},
			{"id": "snake_boss",    "xz": Vector2(0, -22), "model": "res://assets/models/monsters/snake_boss.glb", "name": "Crypt Alpha Viper (Boss)"},
		],
	}


static func _cfg_celestial_citadel() -> Dictionary:
	var r1: PackedVector2Array = PackedVector2Array([Vector2(0, 44), Vector2(0, 12), Vector2(0, -18), Vector2(0, -40)])
	return {
		"size": 120.0, "seed": 1212, "hill_amp": 1.2, "rim_height": 5.5, "is_ruins": true,
		"spawns": {"default": Vector3(0, 0, 38)},
		"roads": [{"pts": r1, "half_w": 5.2}],
		"clearings": [{"xz": Vector2(0, 0), "r": 32.0}, {"xz": Vector2(0, -22), "r": 22.0}],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#2E2448"), "grass_b": Color("#45366B"), "hill": Color("#221A38"),
			"road_a": Color("#C2B4DC"), "road_b": Color("#8B7AA8"), "bank": Color("#564878"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#1E103C"), "sky_hor": Color("#6E44A8"), "gnd_bot": Color("#261A42"),
			"fog_col": Color("#4A2C78"), "fog_dens": 0.0055, "amb": 0.78, "sun_energy": 1.35,
			"sun_col": Color("#FFF0C4"), "particle_col": Color("#FDE047"), "particle_fall": false
		},
		"lantern_color": Color("#FFD859"),
		"trees": [
			{"path": "res://assets/models/env_ruins/pillar_decorated.gltf", "count": 28, "s_min": 1.05, "s_max": 1.45, "road_pad": 6.0},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",      "count": 18, "s_min": 1.0, "s_max": 1.3, "road_pad": 6.5},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/banner_yellow.gltf",   "count": 26, "s_min": 0.9, "s_max": 1.2, "hug_road": true},
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb", "count": 24, "s_min": 1.0, "s_max": 1.3, "hug_road": true},
		],
		"props": [
			{"path": "res://assets/models/env_town/Barracks_SecondAge_Level3.gltf", "xz": Vector2(0, -44), "rot": 0.0, "scale": 1.35},
		],
		"chests": [
			{"id": "cc_1", "name": "Peti Raid Celestial", "xz": Vector2(-14, -26), "rarity": "legendary", "gold": 1500, "item": "potion_l", "qty": 5},
			{"id": "cc_2", "name": "Peti Menara Starlight", "xz": Vector2(14, -26), "rarity": "legendary", "gold": 1500, "item": "potion_l", "qty": 5},
		],
		"gather_nodes": [{"name": "Inti Kosmik Raid", "xz": Vector2(16, 10), "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb", "scale": 1.7, "gold": 150}],
		"campfires": [{"name": "Api Suci Benteng Raid", "xz": Vector2(-9, 30)}],
		"signposts": [{"title": "Gerbang Celestial Citadel", "xz": Vector2(9, 30), "msg": "Raid Endgame Lv.90–100 + Endless Starlight Tower (Lantai 1–50)!", "rot": 0.0}],
		"portals": [
			{"target": "AstralSanctum", "label": "Astral Sanctum", "xz": Vector2(0, 44), "tag": "default", "color": Color("#C084FC"), "rot": 180.0},
			{"target": "SunnyHarbor", "label": "Kota SunnyHarbor", "xz": Vector2(-34, 0), "tag": "default", "color": Color("#45D8FF"), "rot": -90.0},
		],
		"npcs": [{"name": "Commander Solaris", "role": "Penjaga Menara Endless", "xz": Vector2(-8, 34), "rot": 25.0, "model": "res://assets/models/npcs/npc_guild_master.glb", "line": "Selamat datang di Celestial Citadel & Starlight Tower! Hanya pahlawan sejati yang menaklukkan puncak ini."}],
		"monsters": [
			{"id": "skeleton_lord", "xz": Vector2(-12, 6), "model": "res://assets/models/monsters/skeleton.glb", "name": "Citadel Warden"},
			{"id": "bat_astral",    "xz": Vector2(12, 6), "model": "res://assets/models/monsters/bat.glb", "name": "Citadel Seraph Bat"},
			{"id": "dragon_boss",   "xz": Vector2(0, -20), "model": "res://assets/models/monsters/dragon.glb", "name": "Citadel Overlord Dragon (Raid Boss)"},
		],
	}
