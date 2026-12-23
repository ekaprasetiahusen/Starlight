extends RefCounted
class_name WorldMapBuilder

const TERRAIN_SHADER: Shader = preload("res://assets/materials/terrain_road_blend.gdshader")
const WATER_SHADER: Shader = preload("res://assets/materials/stylized_water.gdshader")

const ZONE_CATALOG: Dictionary = {
	"StarlightForest":  {"name": "Hutan Starlight",          "lv": "Lv. 1–10",   "size": 150.0, "bgm": "StarlightForest"},
	"SunnyHarbor":      {"name": "Kota SunnyHarbor",         "lv": "Safe Zone",  "size": 160.0, "bgm": "SunnyHarbor"},
	"SunnyMeadow":      {"name": "Sunny Meadow",             "lv": "Lv. 10–25",  "size": 150.0, "bgm": "SunnyMeadow"},
	"ShroomForest":     {"name": "Shroom Forest",            "lv": "Lv. 25–55",  "size": 260.0, "bgm": "ShroomForest"},
	"StarlightRuins":   {"name": "Starlight Ruins",          "lv": "Lv. 55–82",  "size": 260.0, "bgm": "StarlightRuins"},
	"AstralSanctum":    {"name": "Astral Sanctum",           "lv": "Lv. 82–100", "size": 220.0, "bgm": "AstralSanctum"},
	"SuncoastOasis":    {"name": "Suncoast Oasis",           "lv": "Lv. 15–22",  "size": 240.0, "bgm": "SuncoastOasis"},
	"AmberGrove":       {"name": "Amber Grove",              "lv": "Lv. 35–48",  "size": 280.0, "bgm": "AmberGrove"},
	"FrostpeakPass":    {"name": "Frostpeak Pass",           "lv": "Lv. 68–80",  "size": 280.0, "bgm": "FrostpeakPass"},
	"SlimeCavern":      {"name": "Dungeon: Slime Cavern",    "lv": "Lv. 25",     "size": 220.0, "bgm": "DungeonSlimeCavern"},
	"ViperCrypt":       {"name": "Dungeon: Viper Crypt",     "lv": "Lv. 55",     "size": 240.0, "bgm": "DungeonViperCrypt"},
	"CelestialCitadel": {"name": "Celestial Citadel & Tower","lv": "Lv. 90–100", "size": 300.0, "bgm": "DungeonCelestialCitadel"},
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
	zone.monster_packs.clear()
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

	# 8. Live Monsters, Same-Species Packs & Pack Leaders (positioned accurately on contoured terrain!)
	_spawn_monster_packs(zone, cfg)

	# Snap spawn points to exact terrain height + 0.25m
	for sk: String in zone.spawn_points.keys():
		var sv: Vector3 = zone.spawn_points[sk] as Vector3
		zone.spawn_points[sk] = Vector3(sv.x, _sample_height(sv.x, sv.z, cfg) + 0.25, sv.z)


static func _spawn_monster_packs(zone: WorldZoneScene, cfg: Dictionary) -> void:
	var raw_monsters: Array = cfg.get("monsters", [])
	if raw_monsters.is_empty():
		return

	var water_cfg: Dictionary = cfg.get("water", {})
	var half_limit: float = float(cfg.get("size", 150.0)) * 0.5 - 10.0
	var clusters: Array[Dictionary] = []
	var boss_entries: Array[Dictionary] = []

	# 1. Separate Bosses/Mini-Bosses and spatially cluster same-species regular monsters into packs
	for ms_var in raw_monsters:
		var ms: Dictionary = ms_var as Dictionary
		var md: MonsterData = DataRegistry.get_monster(String(ms["id"]))
		if md == null:
			md = DataRegistry.get_monster("slime_blue")
		if md == null:
			continue
		var model_str: String = String(ms.get("model", ""))
		var name_str: String = String(ms.get("name", ""))
		var xz: Vector2 = ms["xz"] as Vector2
		if md.is_boss or md.is_mini_boss or not md.pack_enabled:
			boss_entries.append({"md": md, "xz": xz, "model": model_str, "name": name_str})
			continue

		var species_key: String = "%s|%s|%s" % [md.id, model_str, name_str]
		var placed: bool = false
		for cl: Dictionary in clusters:
			if String(cl["species_key"]) == species_key and (cl["anchor_xz"] as Vector2).distance_to(xz) <= 28.0:
				(cl["entries"] as Array).append({"md": md, "xz": xz, "model": model_str, "name": name_str})
				placed = true
				break
		if not placed:
			clusters.append({
				"species_key": species_key,
				"md": md,
				"model": model_str,
				"name": name_str,
				"anchor_xz": xz,
				"entries": [{"md": md, "xz": xz, "model": model_str, "name": name_str}],
			})

	# 2. Spawn each same-species MonsterPack (1 golden-crowned Pack Leader + 2-3 same-species Pack Members)
	var pack_idx: int = 0
	var compact_mode: bool = clusters.size() >= 6
	for cl: Dictionary in clusters:
		pack_idx += 1
		var md: MonsterData = cl["md"] as MonsterData
		var model_str: String = String(cl["model"])
		var name_str: String = String(cl["name"])
		var shown_species: String = name_str if not name_str.is_empty() else md.display_name
		var anchor_xz: Vector2 = cl["anchor_xz"] as Vector2
		var leader_y: float = _sample_height(anchor_xz.x, anchor_xz.y, cfg) + 0.15
		var leader_pos: Vector3 = Vector3(anchor_xz.x, leader_y, anchor_xz.y)

		var pack: MonsterPack = MonsterPack.new()
		pack.setup("%s_%d" % [md.id, pack_idx], md.id, shown_species, leader_pos)
		zone.add_child(pack)
		zone.monster_packs.append(pack)

		# Spawn Pack Leader at camp center
		var leader_mob: TrainingMonster = TrainingMonster.new()
		leader_mob.setup(md, leader_pos, model_str, name_str)
		pack.register_monster(leader_mob, true, Vector3.ZERO)
		zone.add_child(leader_mob)
		zone.spawned_monsters.append(leader_mob)

		# Determine total same-species pack size (min 3 = 1 Leader + 2 Members; up to 4 on smaller zones)
		var existing_cnt: int = (cl["entries"] as Array).size()
		var min_sz: int = clampi(md.pack_min_size, 3, 5)
		var max_sz: int = clampi(md.pack_max_size, min_sz, 5)
		var desired_total: int = clampi(maxi(existing_cnt, min_sz), 3, 3 if compact_mode else max_sz)
		var follower_count: int = maxi(2, desired_total - 1)

		var base_ang: float = float(pack_idx) * 1.15
		for fi: int in range(follower_count):
			var ang: float = base_ang + (TAU * float(fi) / float(follower_count))
			var ring_r: float = 2.85 + float(fi % 2) * 0.75
			var off_xz: Vector2 = Vector2(cos(ang) * ring_r, sin(ang) * ring_r)
			var m_xz: Vector2 = Vector2(
				clampf(anchor_xz.x + off_xz.x, -half_limit, half_limit),
				clampf(anchor_xz.y + off_xz.y, -half_limit, half_limit)
			)
			# Keep packmate out of water if camp is near shoreline
			if not water_cfg.is_empty() and _dist_to_water(m_xz.x, m_xz.y, water_cfg) < 1.2:
				off_xz = -off_xz
				m_xz = Vector2(
					clampf(anchor_xz.x + off_xz.x, -half_limit, half_limit),
					clampf(anchor_xz.y + off_xz.y, -half_limit, half_limit)
				)
			var my: float = _sample_height(m_xz.x, m_xz.y, cfg) + 0.15
			var member_pos: Vector3 = Vector3(m_xz.x, my, m_xz.y)
			var form_off: Vector3 = Vector3(m_xz.x - anchor_xz.x, 0.0, m_xz.y - anchor_xz.y)

			var member_mob: TrainingMonster = TrainingMonster.new()
			member_mob.setup(md, member_pos, model_str, name_str)
			pack.register_monster(member_mob, false, form_off)
			zone.add_child(member_mob)
			zone.spawned_monsters.append(member_mob)

	# 3. Spawn standalone Bosses & Mini-Bosses cleanly (with leader crown/aura visual prestige!)
	for b: Dictionary in boss_entries:
		var bmd: MonsterData = b["md"] as MonsterData
		var bxz: Vector2 = b["xz"] as Vector2
		var by: float = _sample_height(bxz.x, bxz.y, cfg) + 0.15
		var boss_mob: TrainingMonster = TrainingMonster.new()
		boss_mob.setup(bmd, Vector3(bxz.x, by, bxz.y), String(b["model"]), String(b["name"]))
		boss_mob.is_pack_leader = true
		zone.add_child(boss_mob)
		zone.spawned_monsters.append(boss_mob)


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
	var is_south_harbor: bool = String(water_cfg_early.get("kind", "")) == "harbor_south" or bool(cfg.get("south_ocean", false))
	var edge_d: float = maxf(absf(x), absf(z)) / half
	if is_south_harbor and z > float(cfg.get("south_ocean_z", water_cfg_early.get("shore_z", 48.0))) - 12.0:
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
	var segs: int = 144 if size >= 240.0 else (128 if size >= 190.0 else 112)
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
			if bool(cfg.get("south_ocean", false)) and pz > float(cfg.get("south_ocean_z", 83.0)) - 9.0:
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
			if bool(cfg.get("south_ocean", false)) and pz > float(cfg.get("south_ocean_z", 83.0)) - 7.5:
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
	sun.directional_shadow_max_distance = 180.0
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
		"AstralSanctum":
			_polish_astral_sanctum(zone, cfg)
		"SuncoastOasis":
			_polish_suncoast_oasis(zone, cfg)
		"AmberGrove":
			_polish_amber_grove(zone, cfg)
		"FrostpeakPass":
			_polish_frostpeak_pass(zone, cfg)
		"SlimeCavern":
			_polish_slime_cavern(zone, cfg)
		"ViperCrypt":
			_polish_viper_crypt(zone, cfg)
		"CelestialCitadel":
			_polish_celestial_citadel(zone, cfg)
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


static func _build_organic_shroom_cap_mesh(cap_col: Color, rim_col: Color) -> ArrayMesh:
	# Smooth sculpted fantasy mushroom dome cap (10 rings x 20 radial segments, soft scalloped rim, vertex-shaded organic pastel!)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.62
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: int = 10
	var segs: int = 20
	var rows: Array = []

	for r_i: int in range(rings + 1):
		var t: float = float(r_i) / float(rings) # 0 = bottom ruffled rim, 1 = smooth rounded apex
		var ang_el: float = t * PI * 0.5
		var base_rad: float = cos(ang_el)
		# Gentle bell-curve mushroom silhouette (slightly flared graceful rim + smooth plush dome!)
		var y: float = sin(ang_el) * 0.56 + 0.05 * sin(t * PI)
		var row: Array = []
		for s_i: int in range(segs):
			var a: float = float(s_i) * TAU / float(segs)
			var ruffle: float = (1.0 - t) * (0.07 * sin(a * 5.0) + 0.04 * cos(a * 3.0))
			var rad: float = base_rad * (1.0 + ruffle)
			var vy: float = y + (1.0 - t) * 0.045 * sin(a * 5.0)
			var col: Color = rim_col.lerp(cap_col, smoothstep(0.0, 0.72, t))
			row.append({"pos": Vector3(cos(a) * rad, vy, sin(a) * rad), "col": col})
		rows.append(row)

	for r_i: int in range(rings):
		var r0: Array = rows[r_i]
		var r1: Array = rows[r_i + 1]
		for s_i: int in range(segs):
			var sn: int = (s_i + 1) % segs
			var a: Dictionary = r0[s_i]
			var b: Dictionary = r0[sn]
			var c: Dictionary = r1[sn]
			var d: Dictionary = r1[s_i]
			st.set_color(a["col"]); st.add_vertex(a["pos"])
			st.set_color(b["col"]); st.add_vertex(b["pos"])
			st.set_color(c["col"]); st.add_vertex(c["pos"])
			st.set_color(a["col"]); st.add_vertex(a["pos"])
			st.set_color(c["col"]); st.add_vertex(c["pos"])
			st.set_color(d["col"]); st.add_vertex(d["pos"])
	st.index()
	st.generate_normals()
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, mat)
	return m


static func _build_organic_shroom_stem_mesh() -> ArrayMesh:
	# Smooth gracefully curved & tapered ivory mushroom stem (10 rings x 12 radial segments, organic S-bend + rooted base!)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.78

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: int = 10
	var segs: int = 12
	var rows: Array = []
	var root_col: Color = Color("#A89E8E")
	var mid_col: Color = Color("#DDD6C7")
	var neck_col: Color = Color("#ECE7DC")

	for r_i: int in range(rings + 1):
		var t: float = float(r_i) / float(rings)
		var y: float = t
		# Graceful natural S-curve lean + wider rooted base tapering toward cap neck
		var cx: float = sin(t * PI * 1.15) * 0.14
		var cz: float = cos(t * PI * 0.85) * 0.05 - 0.05
		var rad: float = lerpf(0.24, 0.105, smoothstep(0.0, 0.82, t)) + 0.04 * pow(1.0 - t, 3.0)
		var col: Color = root_col.lerp(mid_col, smoothstep(0.0, 0.35, t)).lerp(neck_col, smoothstep(0.6, 1.0, t))
		var row: Array = []
		for s_i: int in range(segs):
			var a: float = float(s_i) * TAU / float(segs)
			row.append({"pos": Vector3(cx + cos(a) * rad, y, cz + sin(a) * rad), "col": col})
		rows.append(row)

	for r_i: int in range(rings):
		var r0: Array = rows[r_i]
		var r1: Array = rows[r_i + 1]
		for s_i: int in range(segs):
			var sn: int = (s_i + 1) % segs
			var a: Dictionary = r0[s_i]
			var b: Dictionary = r0[sn]
			var c: Dictionary = r1[sn]
			var d: Dictionary = r1[s_i]
			st.set_color(a["col"]); st.add_vertex(a["pos"])
			st.set_color(b["col"]); st.add_vertex(b["pos"])
			st.set_color(c["col"]); st.add_vertex(c["pos"])
			st.set_color(a["col"]); st.add_vertex(a["pos"])
			st.set_color(c["col"]); st.add_vertex(c["pos"])
			st.set_color(d["col"]); st.add_vertex(d["pos"])
	st.index()
	st.generate_normals()
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, mat)
	return m


static func _polish_shroom_forest(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 260x260m EXPANSIVE, SMOOTH & LIVING ENCHANTED MUSHROOM VALLEY (zero neon balloons, zero jagged prisms!)
	# Smooth misty mossy canyon cliffs + sculpted organic pastel giant mushroom canopies + serene Spore River & 2 bridges + Elf Research Village + 22 monsters!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4099
	var size: float = float(cfg.get("size", 260.0))
	var half: float = size * 0.5
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(-118.0, 0.0), "r": 16.0}, # West -> SunnyMeadow
		{"xz": Vector2(118.0, 0.0),  "r": 16.0}, # East -> StarlightRuins
		{"xz": Vector2(6.0, 118.0),  "r": 16.0}, # South -> ViperCrypt Dungeon
	]

	# 1) 360° Smooth Organic Mossy Canyon Cliffs (soft natural valley framing, zero sharp polygon spikes!)
	MapBoundaryBuilder.build_cliff_ring(zone, 254.0, ["N", "S", "W", "E"], Color("#2D484B"), Color("#306B55"), 18.0, 30.0, 4041, gate_gaps)

	# 2) Dense Outer Perimeter Woodland Wall (175 Willows, Pines & Large Natural Mushrooms hugging the valley slopes)
	var wil_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/willow_1.glb")
	var pine_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/pinetree_1.glb")
	var sh2_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/mushroom_2.glb")
	if not wil_ex.is_empty() and not pine_ex.is_empty() and not sh2_ex.is_empty():
		var w_xf: Array[Transform3D] = []
		var p_xf: Array[Transform3D] = []
		var s_xf: Array[Transform3D] = []
		var lw: Transform3D = wil_ex["xform"] as Transform3D
		var lp: Transform3D = pine_ex["xform"] as Transform3D
		var ls: Transform3D = sh2_ex["xform"] as Transform3D
		for i: int in range(175):
			var side_i: int = i % 4
			var px: float = 0.0
			var pz: float = 0.0
			if side_i == 0:
				px = rng.randf_range(-116.0, 116.0); pz = rng.randf_range(-124.0, -108.0)
			elif side_i == 1:
				px = rng.randf_range(-116.0, 116.0); pz = rng.randf_range(108.0, 124.0)
				if absf(px - 6.0) < 14.0: continue
			elif side_i == 2:
				px = rng.randf_range(-124.0, -108.0); pz = rng.randf_range(-114.0, 114.0)
				if absf(pz) < 14.0: continue
			else:
				px = rng.randf_range(108.0, 124.0); pz = rng.randf_range(-114.0, 114.0)
				if absf(pz) < 14.0: continue
			var py: float = _sample_height(px, pz, cfg) - 0.25
			var ry: float = rng.randf_range(0.0, TAU)
			if i % 3 == 0:
				w_xf.append(Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * rng.randf_range(2.8, 4.2)), Vector3(px, py, pz)) * lw)
			elif i % 3 == 1:
				p_xf.append(Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * rng.randf_range(2.8, 4.3)), Vector3(px, py, pz)) * lp)
			else:
				s_xf.append(Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * rng.randf_range(9.5, 14.5)), Vector3(px, py, pz)) * ls)
		_add_multimesh_node(zone, "MM_ShroomPerimeterWillows", wil_ex["mesh"] as Mesh, w_xf)
		_add_multimesh_node(zone, "MM_ShroomPerimeterPines", pine_ex["mesh"] as Mesh, p_xf)
		_add_multimesh_node(zone, "MM_ShroomPerimeterNatural", sh2_ex["mesh"] as Mesh, s_xf)
		zone.total_tree_instances += w_xf.size() + p_xf.size() + s_xf.size()

	# 3) SCULPTED ORGANIC FANTASY MUSHROOM CANOPIES (88 graceful pastel giant mushrooms — NO blinding neon balloons!)
	var canopy_root: Node3D = Node3D.new()
	canopy_root.name = "ShroomOrganicCanopies"
	zone.add_child(canopy_root)

	var stem_mesh: ArrayMesh = _build_organic_shroom_stem_mesh()
	var cap_meshes: Array[ArrayMesh] = [
		_build_organic_shroom_cap_mesh(Color("#76639A"), Color("#A994C8")), # Soft Dusty Lavender
		_build_organic_shroom_cap_mesh(Color("#3C7E8C"), Color("#78B8BD")), # Serene Forest Teal
		_build_organic_shroom_cap_mesh(Color("#9A6D5E"), Color("#C8A28E")), # Warm Woodland Amber-Clay
	]

	# Soft, understated under-cap bioluminescent gill glow (low emission 0.38 — gentle fantasy magic!)
	var gill_mat: StandardMaterial3D = StandardMaterial3D.new()
	gill_mat.albedo_color = Color("#BCEFE0")
	gill_mat.emission_enabled = true
	gill_mat.emission = Color("#7CE0C6")
	gill_mat.emission_energy_multiplier = 0.38
	gill_mat.roughness = 0.65
	var gill_mesh: CylinderMesh = CylinderMesh.new()
	gill_mesh.radial_segments = 16
	gill_mesh.top_radius = 0.88
	gill_mesh.bottom_radius = 0.25
	gill_mesh.height = 0.14
	gill_mesh.material = gill_mat

	var stems_xf: Array[Transform3D] = []
	var gills_xf: Array[Transform3D] = []
	var caps_xf: Array = [[], [], []]
	var roads: Array = cfg["roads"]
	var clearings: Array = cfg["clearings"]
	var water_cfg: Dictionary = cfg["water"]

	var placed_giant: int = 0
	var tries_g: int = 0
	while placed_giant < 88 and tries_g < 1800:
		tries_g += 1
		var gx: float = rng.randf_range(-108.0, 108.0)
		var gz: float = rng.randf_range(-108.0, 108.0)
		if _dist_to_polylines(gx, gz, roads) < 6.0:
			continue
		if _dist_to_water(gx, gz, water_cfg) < 3.5:
			continue
		var in_cl: bool = false
		for cl: Dictionary in clearings:
			if Vector2(gx, gz).distance_to(cl["xz"] as Vector2) < float(cl["r"]) * 0.88:
				in_cl = true; break
		if in_cl:
			continue
		var gy: float = _sample_height(gx, gz, cfg) - 0.22
		var mh: float = rng.randf_range(7.2, 13.8)
		var mr: float = rng.randf_range(3.0, 5.4)
		var ry: float = rng.randf_range(0.0, TAU)
		var rot_b: Basis = Basis(Vector3.UP, ry)
		stems_xf.append(Transform3D(rot_b.scaled(Vector3(mr * 0.85, mh, mr * 0.85)), Vector3(gx, gy, gz)))
		# Align dome cap cleanly on top of curved stem tip (x_offset = sin(1.15*PI)*0.14*mr*0.85 ~ -0.054, z_offset ~ -0.095)
		var tip_local: Vector3 = Vector3(sin(PI * 1.15) * 0.14 * mr * 0.85, mh * 0.96, (cos(PI * 0.85) * 0.05 - 0.05) * mr * 0.85)
		var tip_world: Vector3 = Vector3(gx, gy, gz) + rot_b * tip_local
		gills_xf.append(Transform3D(rot_b.scaled(Vector3(mr * 0.88, mr * 0.24, mr * 0.88)), tip_world - Vector3(0.0, 0.15, 0.0)))
		(caps_xf[placed_giant % 3] as Array).append(Transform3D(rot_b.scaled(Vector3(mr, mr * 0.72, mr)), tip_world - Vector3(0.0, 0.18, 0.0)))
		placed_giant += 1

	_add_multimesh_node(canopy_root, "MM_OrganicShroomStems", stem_mesh, stems_xf)
	_add_multimesh_node(canopy_root, "MM_OrganicShroomGills", gill_mesh, gills_xf)
	for v_i: int in range(3):
		var arr_t: Array[Transform3D] = []
		for xf in caps_xf[v_i]:
			arr_t.append(xf as Transform3D)
		_add_multimesh_node(canopy_root, "MM_OrganicShroomCaps_" + str(v_i), cap_meshes[v_i], arr_t)
	zone.total_tree_instances += placed_giant

	# 4) Serene Spore Riverbank Dressing: mossy boulders, ferns, riverside flowers & 18 graceful weeping willows + 2 seamless bridges!
	var rock_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/rock_2.glb")
	var bush_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/bush_1.glb")
	var flw_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/flowers.glb")
	if not rock_ex.is_empty() and not bush_ex.is_empty():
		var rxforms: Array[Transform3D] = []
		var bxforms: Array[Transform3D] = []
		var fxforms: Array[Transform3D] = []
		var wxforms: Array[Transform3D] = []
		var r_lxf: Transform3D = rock_ex["xform"] as Transform3D
		var b_lxf: Transform3D = bush_ex["xform"] as Transform3D
		var f_lxf: Transform3D = flw_ex["xform"] as Transform3D if not flw_ex.is_empty() else Transform3D.IDENTITY
		var w_lxf2: Transform3D = wil_ex["xform"] as Transform3D if not wil_ex.is_empty() else Transform3D.IDENTITY
		for step_i: int in range(-48, 49):
			var rx: float = float(step_i) * 2.4 + rng.randf_range(-0.5, 0.5)
			if absf(rx - (-46.0)) < 8.5 or absf(rx - 46.0) < 8.5:
				continue # Keep both bridge approaches wide open & clean!
			var rz_c: float = float(water_cfg["z"]) + sin(rx * 0.065) * float(water_cfg["bend"])
			for bank_s: float in [-1.0, 1.0]:
				var rz: float = rz_c + bank_s * rng.randf_range(4.8, 6.8)
				var py: float = _sample_height(rx, rz, cfg) - 0.12
				rxforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.0, 2.1)), Vector3(rx, py, rz)) * r_lxf)
				if rng.randf() < 0.50:
					var bz: float = rz + bank_s * rng.randf_range(1.2, 2.5)
					bxforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.85, 1.45)), Vector3(rx, _sample_height(rx, bz, cfg) - 0.08, bz)) * b_lxf)
				if not flw_ex.is_empty() and rng.randf() < 0.40:
					var fz: float = rz + bank_s * rng.randf_range(1.5, 3.2)
					fxforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.0, 1.5)), Vector3(rx + rng.randf_range(-0.8, 0.8), _sample_height(rx, fz, cfg) - 0.02, fz)) * f_lxf)
			if not wil_ex.is_empty() and step_i % 6 == 0:
				var side_w: float = 1.0 if (step_i % 12 == 0) else -1.0
				var wz: float = rz_c + side_w * rng.randf_range(7.8, 10.5)
				wxforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(2.3, 3.2)), Vector3(rx, _sample_height(rx, wz, cfg) - 0.10, wz)) * w_lxf2)
		_add_multimesh_node(canopy_root, "MM_SporeRiverRocks", rock_ex["mesh"] as Mesh, rxforms)
		_add_multimesh_node(canopy_root, "MM_SporeRiverBushes", bush_ex["mesh"] as Mesh, bxforms)
		if not fxforms.is_empty():
			_add_multimesh_node(canopy_root, "MM_SporeRiverFlowers", flw_ex["mesh"] as Mesh, fxforms)
		if not wxforms.is_empty():
			_add_multimesh_node(canopy_root, "MM_SporeRiverWillows", wil_ex["mesh"] as Mesh, wxforms)
			zone.total_tree_instances += wxforms.size()
		zone.total_clutter_instances += rxforms.size() + bxforms.size() + fxforms.size()

	# Two seamless walkable bridges spanning the Spore River at x=-46 & x=+46!
	for bx_c: Vector2 in [Vector2(-46.0, -13.81), Vector2(46.0, -10.19)]:
		_build_bridge_walkway_and_abutments(zone, Vector3(bx_c.x, -0.26, bx_c.y), 2.45)

	# 5) Subtle Emerald Crystal Accents (ONLY ~14 small tasteful clusters near river & boss crater — 80% fewer than before!)
	var crys_mat: StandardMaterial3D = StandardMaterial3D.new()
	crys_mat.albedo_color = Color("#5FD4B8")
	crys_mat.emission_enabled = true
	crys_mat.emission = Color("#34B89A")
	crys_mat.emission_energy_multiplier = 0.55
	crys_mat.roughness = 0.32
	var crys_m: CylinderMesh = CylinderMesh.new(); crys_m.radial_segments = 6; crys_m.top_radius = 0.06; crys_m.bottom_radius = 0.55; crys_m.height = 1.0; crys_m.material = crys_mat
	var crys_xf: Array[Transform3D] = []
	for cp: Vector2 in [
		Vector2(-38, -22), Vector2(-54, -6), Vector2(38, -2), Vector2(54, -18),
		Vector2(-12, 72), Vector2(24, 72), Vector2(-8, 92), Vector2(20, 92),
		Vector2(-6, -68), Vector2(10, -72), Vector2(-78, 22), Vector2(72, 18),
	]:
		var py: float = _sample_height(cp.x, cp.y, cfg)
		for k: int in range(2):
			var ch: float = rng.randf_range(1.6, 3.0)
			var cb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, rng.randf_range(-0.28, 0.28)).scaled(Vector3(0.85, ch, 0.85))
			crys_xf.append(Transform3D(cb, Vector3(cp.x + rng.randf_range(-1.2, 1.2), py + ch * 0.38, cp.y + rng.randf_range(-1.2, 1.2))))
	_add_multimesh_node(canopy_root, "MM_SubtleEmeraldAccents", crys_m, crys_xf)

	# 6) Cozy Wooden Fence around West Elf Researcher Village (x: -94..-72, z: 6..24) + Warm Lanterns!
	var wood_m: StandardMaterial3D = StandardMaterial3D.new(); wood_m.albedo_color = Color("#7A5432"); wood_m.roughness = 0.74
	var f_post: CylinderMesh = CylinderMesh.new(); f_post.top_radius = 0.09; f_post.bottom_radius = 0.11; f_post.height = 1.15; f_post.material = wood_m
	var f_rail: BoxMesh = BoxMesh.new(); f_rail.size = Vector3(3.1, 0.12, 0.09); f_rail.material = wood_m
	var village_segs: Array = [
		[Vector2(-93, 24), Vector2(-74, 24)],
		[Vector2(-93, 8),  Vector2(-93, 24)],
		[Vector2(-74, 16), Vector2(-74, 24)],
	]
	for seg in village_segs:
		var a: Vector2 = seg[0] as Vector2
		var b: Vector2 = seg[1] as Vector2
		var steps_f: int = maxi(1, int(round(a.distance_to(b) / 3.0)))
		var ang_f: float = -atan2(b.y - a.y, b.x - a.x)
		for k: int in range(steps_f + 1):
			var p: Vector2 = a.lerp(b, float(k) / float(steps_f))
			var py: float = _sample_height(p.x, p.y, cfg)
			var po: MeshInstance3D = MeshInstance3D.new(); po.mesh = f_post; po.position = Vector3(p.x, py + 0.55, p.y); canopy_root.add_child(po)
			if k < steps_f:
				var p2: Vector2 = a.lerp(b, float(k + 1) / float(steps_f))
				var mid: Vector2 = p.lerp(p2, 0.5)
				for ry_o: float in [0.40, 0.80]:
					var rl: MeshInstance3D = MeshInstance3D.new(); rl.mesh = f_rail
					rl.position = Vector3(mid.x, py + ry_o, mid.y); rl.rotation.y = ang_f; canopy_root.add_child(rl)

	# 7) Natural Alpha Viper Crater Arena (South: (6, 80)) — Mossy Boulders, Ancient Pillars & ViperCrypt Arch Gate!
	var lair_c: Vector2 = Vector2(6.0, 80.0)
	for ai: int in range(12):
		var ang: float = float(ai) * TAU / 12.0
		var ax: float = lair_c.x + cos(ang) * 20.0
		var az: float = lair_c.y + sin(ang) * 20.0
		if absf(ax - 6.0) < 6.5:
			continue
		var p_path: String = "res://assets/models/env_ruins/pillar_decorated.gltf" if ai % 2 == 0 else "res://assets/models/env_ruins/pillar.gltf"
		_spawn_static_prop(zone, p_path, Vector3(ax, _sample_height(ax, az, cfg) - 0.1, az), rad_to_deg(-ang), 1.48, false)

	var gate_props: Array[Dictionary] = [
		{"path": "res://assets/models/env_ruins/wall_arched.gltf",  "xz": Vector2(6.0, 108.0),  "rot": 0.0,   "scale": 1.85},
		{"path": "res://assets/models/env_ruins/wall_cracked.gltf", "xz": Vector2(-5.5, 106.0), "rot": -22.0, "scale": 1.55},
		{"path": "res://assets/models/env_ruins/wall_cracked.gltf", "xz": Vector2(17.5, 106.0), "rot": 22.0,  "scale": 1.55},
		{"path": "res://assets/models/env_ruins/banner_green.gltf", "xz": Vector2(-2.0, 99.0),  "rot": 180.0, "scale": 1.45},
		{"path": "res://assets/models/env_ruins/banner_green.gltf", "xz": Vector2(14.0, 99.0),  "rot": 180.0, "scale": 1.45},
		{"path": "res://assets/models/env_ruins/wall_arched.gltf",  "xz": Vector2(110.0, 0.0),  "rot": 90.0,  "scale": 1.75},
	]
	for gp: Dictionary in gate_props:
		var p2: Vector2 = gp["xz"] as Vector2
		_spawn_static_prop(zone, String(gp["path"]), Vector3(p2.x, _sample_height(p2.x, p2.y, cfg) - 0.1, p2.y), float(gp["rot"]), float(gp["scale"]), false)

	# Gentle warm-teal ambient point lights at key landmarks (Elf Village, Bridges, North Camp, Viper Crater)
	for lp_i: int in range(5):
		var lpts: Array[Vector2] = [Vector2(-82, 14), Vector2(-46, -14), Vector2(46, -10), Vector2(0, -70), Vector2(6, 80)]
		var lp2: Vector2 = lpts[lp_i]
		var ol: OmniLight3D = OmniLight3D.new()
		ol.position = Vector3(lp2.x, _sample_height(lp2.x, lp2.y, cfg) + 5.5, lp2.y)
		ol.light_color = Color("#FFE3A8") if (lp_i == 0 or lp_i == 3) else Color("#8CF2DA")
		ol.light_energy = 1.9
		ol.omni_range = 24.0
		canopy_root.add_child(ol)


static func _cfg_shroom_forest() -> Dictionary:
	# 260x260m EXPANSIVE, SMOOTH & LIVING ENCHANTED MUSHROOM VALLEY (Elf Research Village, 2 Bridges over Spore River, 5 Hunting Zones, 22 Active Monsters!)
	var r_south: PackedVector2Array = PackedVector2Array([
		Vector2(-108, 0), Vector2(-82, 10), Vector2(-46, 12), Vector2(0, 26),
		Vector2(46, 22), Vector2(78, 12), Vector2(108, 0)
	])
	var r_north: PackedVector2Array = PackedVector2Array([
		Vector2(-46, 12), Vector2(-46, -13.8), Vector2(-46, -54), Vector2(0, -70),
		Vector2(46, -52), Vector2(46, -10.2), Vector2(46, 22)
	])
	var r_viper: PackedVector2Array = PackedVector2Array([
		Vector2(0, 26), Vector2(4, 52), Vector2(6, 80), Vector2(6, 106)
	])
	var r_sw_loop: PackedVector2Array = PackedVector2Array([
		Vector2(-82, 10), Vector2(-66, 42), Vector2(-34, 54), Vector2(4, 52)
	])
	return {
		"size": 260.0, "seed": 4004, "hill_amp": 2.4, "rim_height": 8.5,
		"custom_bounds": {"min_x": -112.0, "max_x": 112.0, "min_z": -112.0, "max_z": 112.0},
		"spawns": {"default": Vector3(-96, 0, 2)},
		"roads": [
			{"pts": r_south,   "half_w": 4.0},
			{"pts": r_north,   "half_w": 3.6},
			{"pts": r_viper,   "half_w": 3.8},
			{"pts": r_sw_loop, "half_w": 2.8},
		],
		"clearings": [
			{"xz": Vector2(-84, 14),  "r": 18.0}, # West Elf Researcher Village (Sylva & Theron)
			{"xz": Vector2(-58, 48),  "r": 20.0}, # Hunting Zone 1: Southwest Mossy Marsh
			{"xz": Vector2(-44, -66), "r": 22.0}, # Hunting Zone 2: Northwest Lavender Canopy Glade
			{"xz": Vector2(0, -70),   "r": 15.0}, # North Traveler's Rest Camp
			{"xz": Vector2(54, -60),  "r": 22.0}, # Hunting Zone 3: Northeast Willow Hollow
			{"xz": Vector2(68, 42),   "r": 22.0}, # Hunting Zone 4: Southeast Amber Shroom Grove
			{"xz": Vector2(6, 80),    "r": 24.0}, # Hunting Zone 5: Alpha Viper Boss Crater
			{"xz": Vector2(98, 0),    "r": 14.0}, # East Portal to StarlightRuins
		],
		"water": {
			"kind": "river_z", "z": -12.0, "bend": 12.0, "half_w": 4.5,
			"plane_size": Vector2(260.0, 42.0), "plane_pos": Vector3(0.0, -0.35, -12.0),
			"shallow": Color("#46C9C9"), "deep": Color("#1D6478")
		},
		"bridge_crossings": [
			{"xz": Vector2(-46.0, -13.81), "inner_z": 3.6, "bank_z": 5.3, "half_w": 3.6, "outer_w": 8.2, "bank_y": 0.06},
			{"xz": Vector2(46.0, -10.19),  "inner_z": 3.6, "bank_z": 5.3, "half_w": 3.6, "outer_w": 8.2, "bank_y": 0.06},
		],
		"terrain_pal": {
			"grass_a": Color("#2A6350"), "grass_b": Color("#3F8064"), "hill": Color("#254B46"),
			"road_a": Color("#9A958E"), "road_b": Color("#706B68"), "bank": Color("#5B7F73"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#224156"), "sky_hor": Color("#6FA4A4"), "gnd_bot": Color("#255246"),
			"fog_col": Color("#5B8E90"), "fog_dens": 0.0028, "amb": 0.84, "sun_energy": 1.30,
			"sun_col": Color("#E6FFF6"), "particle_col": Color("#C4FFE8"), "particle_fall": false
		},
		"lantern_color": Color("#9EFFDF"),
		"trees": [
			{"path": "res://assets/models/env_nature/willow_1.glb",   "count": 88, "s_min": 2.2, "s_max": 3.5,  "road_pad": 4.8},
			{"path": "res://assets/models/env_nature/mushroom_2.glb", "count": 96, "s_min": 5.8, "s_max": 10.5, "road_pad": 4.6},
			{"path": "res://assets/models/env_nature/mushroom_3.glb", "count": 88, "s_min": 5.5, "s_max": 10.0, "road_pad": 4.6},
			{"path": "res://assets/models/env_nature/pinetree_1.glb", "count": 64, "s_min": 2.2, "s_max": 3.4,  "road_pad": 5.0},
		],
		"clutter": [
			{"path": "res://assets/models/env_nature/mushroom_1.glb",  "count": 210, "s_min": 1.5, "s_max": 2.8, "hug_road": true},
			{"path": "res://assets/models/env_nature/mushroom_4.glb",  "count": 170, "s_min": 1.4, "s_max": 2.6, "hug_road": true},
			{"path": "res://assets/models/env_nature/bush_1.glb",      "count": 110, "s_min": 0.9, "s_max": 1.6},
			{"path": "res://assets/models/env_nature/flowers.glb",     "count": 130, "s_min": 1.0, "s_max": 1.5, "hug_road": true},
			{"path": "res://assets/models/env_nature/woodlog_moss.glb","count": 65,  "s_min": 1.2, "s_max": 1.9},
			{"path": "res://assets/models/env_nature/rock_2.glb",      "count": 85,  "s_min": 1.1, "s_max": 2.2},
		],
		"props": [
			# Two Seamless Walkable Bridges spanning the Spore River!
			{"path": "res://assets/models/env_town/town_bridge.glb",      "xz": Vector2(-46.0, -13.81), "rot": 90.0, "scale": 2.45, "flat_y": true, "y_off": -0.26},
			{"path": "res://assets/models/env_town/town_bridge.glb",      "xz": Vector2(46.0, -10.19),  "rot": 90.0, "scale": 2.45, "flat_y": true, "y_off": -0.26},
			# West Elf Researcher Village (living outpost with cottage, warehouse, well, research desk & crates!)
			{"path": "res://assets/models/env_town/Houses_FirstAge_2_Level1.gltf", "xz": Vector2(-88, 19), "rot": 25.0, "scale": 1.15, "collider": true},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level1.gltf",  "xz": Vector2(-89, 11), "rot": 65.0, "scale": 1.05, "collider": true},
			{"path": "res://assets/models/env_town/town_well.glb",                 "xz": Vector2(-78, 19), "rot": 0.0,  "scale": 1.02},
			{"path": "res://assets/models/env_ruins/table_long.gltf",              "xz": Vector2(-81, 14), "rot": 15.0, "scale": 1.10},
			{"path": "res://assets/models/env_ruins/book_open.glb",                "xz": Vector2(-81, 14), "rot": 15.0, "scale": 0.90, "y_off": 0.94},
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb",         "xz": Vector2(-78.5,14.5),"rot":0.0, "scale": 1.10},
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf",          "xz": Vector2(-85, 11), "rot": 15.0, "scale": 1.08},
			{"path": "res://assets/models/env_ruins/barrel_large.gltf",            "xz": Vector2(-83, 9.5),"rot": 0.0,  "scale": 1.05},
			# North & East Traveler Rest Waypoints
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf",          "xz": Vector2(-4, -74), "rot": 20.0, "scale": 1.05},
			{"path": "res://assets/models/env_ruins/barrel_large.gltf",            "xz": Vector2(4, -74),  "rot": 0.0,  "scale": 1.05},
			{"path": "res://assets/models/env_town/Houses_FirstAge_1_Level1.gltf", "xz": Vector2(74, 24),  "rot": -45.0,"scale": 1.08, "collider": true},
			{"path": "res://assets/models/env_town/Barrel.gltf",                   "xz": Vector2(69, 20),  "rot": 0.0,  "scale": 1.05},
		],
		"chests": [
			{"id": "shroom_1", "name": "Peti Kanopi Barat Laut",  "xz": Vector2(-62, -78), "rarity": "epic", "gold": 290, "item": "potion_m", "qty": 3, "rot": 25.0},
			{"id": "shroom_2", "name": "Peti Sarang Alpha Viper", "xz": Vector2(18, 90),   "rarity": "epic", "gold": 390, "item": "potion_l", "qty": 2, "rot": -40.0},
			{"id": "shroom_3", "name": "Peti Lembah Willow Timur","xz": Vector2(78, -72),  "rarity": "rare", "gold": 260, "item": "potion_m", "qty": 3, "rot": -25.0},
			{"id": "shroom_4", "name": "Peti Rawa Lumut Barat",   "xz": Vector2(-74, 62),  "rarity": "rare", "gold": 250, "item": "potion_m", "qty": 3, "rot": 45.0},
		],
		"gather_nodes": [
			{"name": "Jamur Bercahaya",   "xz": Vector2(-62, 26),  "item": "potion_m", "model": "res://assets/models/env_nature/mushroom_4.glb", "scale": 2.5, "gold": 30},
			{"name": "Jamur Spora Biru",  "xz": Vector2(26, 28),   "item": "potion_m", "model": "res://assets/models/env_nature/mushroom_2.glb", "scale": 2.7, "gold": 30},
			{"name": "Batu Zamrud Hutan", "xz": Vector2(-10, 56),  "item": "potion_m", "model": "res://assets/models/items/gem_emerald.glb",     "scale": 1.7, "gold": 45},
			{"name": "Spora Ungu Langka", "xz": Vector2(-24, -68), "item": "potion_m", "model": "res://assets/models/env_nature/mushroom_3.glb", "scale": 2.5, "gold": 35},
			{"name": "Kristal Sungai",    "xz": Vector2(24, -46),  "item": "potion_m", "model": "res://assets/models/items/gem_emerald.glb",     "scale": 1.7, "gold": 45},
			{"name": "Jamur Rimba Timur", "xz": Vector2(64, 34),   "item": "potion_m", "model": "res://assets/models/env_nature/mushroom_4.glb", "scale": 2.5, "gold": 35},
			{"name": "Bunga Spora Halus", "xz": Vector2(-30, -24), "item": "food_apple","model":"res://assets/models/env_nature/flowers.glb",    "scale": 1.6, "gold": 25},
			{"name": "Jamur Gua Selatan", "xz": Vector2(20, 68),   "item": "potion_m", "model": "res://assets/models/env_nature/mushroom_2.glb", "scale": 2.6, "gold": 40},
		],
		"campfires": [
			{"name": "Api Unggun Desa Peneliti Elf", "xz": Vector2(-76, 12)},
			{"name": "Api Unggun Kemah Utara",       "xz": Vector2(0, -70)},
			{"name": "Api Unggun Pos Rimba Timur",   "xz": Vector2(66, 22)},
		],
		"signposts": [
			{"title": "Peta Lembah Jamur", "xz": Vector2(-72, 6), "msg": "Utara: Lembah Kanopi (2 Jembatan) | Timur: Starlight Ruins (Lv.55+) | Selatan: Kawah Alpha Viper & Viper Crypt", "rot": 10.0},
			{"title": "Persimpangan Kawah", "xz": Vector2(-6, 32), "msg": "Selatan: Kawah Alpha Viper (Mini-Boss) & Dungeon Viper Crypt | Barat: Desa Peneliti Elf", "rot": -15.0},
		],
		"portals": [
			{"target": "SunnyMeadow",   "label": "Sunny Meadow (Lv.10-25)",     "xz": Vector2(-108, 0), "tag": "from_shroom", "color": Color("#86EFAC"), "rot": -90.0},
			{"target": "StarlightRuins","label": "Starlight Ruins (Lv.55-82)",  "xz": Vector2(108, 0),  "tag": "default",     "color": Color("#818CF8"), "rot": 90.0},
			{"target": "ViperCrypt",    "label": "Dungeon: Viper Crypt (Lv.55)","xz": Vector2(6, 106),  "tag": "default",     "color": Color("#34D399"), "rot": 180.0},
		],
		"npcs": [
			{"name": "Sylva",  "role": "Peneliti Jamur Elf", "xz": Vector2(-80, 11.5), "rot": 25.0,  "model": "res://assets/models/npcs/Elf_Female.glb", "line": "Selamat datang di Desa Peneliti Lembah Jamur! Seberangi dua jembatan sungai spora di utara untuk menjelajahi kanopi kuno."},
			{"name": "Theron", "role": "Penjaga Pos Rimba",  "xz": Vector2(-75, 16.5), "rot": -30.0, "model": "res://assets/models/npcs/Elf_Male.glb",   "line": "Monster semakin banyak di sisi utara dan timur lembah. Pastikan bekal potion cukup sebelum menuju Kawah Alpha Viper!"},
		],
		# 22 Active Monsters organized across 5 spacious hunting zones!
		"monsters": [
			# Zone 1: Southwest Mossy Marsh (4 mobs)
			{"id": "snake_green",   "xz": Vector2(-64, 42),  "model": "res://assets/models/monsters/snake.glb",      "name": "Forest Snake"},
			{"id": "snake_green",   "xz": Vector2(-50, 52),  "model": "res://assets/models/monsters/snake.glb",      "name": "Forest Snake"},
			{"id": "frog_meadow",   "xz": Vector2(-42, 34),  "model": "res://assets/models/monsters/frog.glb",       "name": "Spore Frog"},
			{"id": "spider_shroom", "xz": Vector2(-30, 48),  "model": "res://assets/models/monsters/spider.glb",     "name": "Shroom Spider"},
			# Zone 2: Northwest Lavender Canopy Glade (4 mobs)
			{"id": "spider_shroom", "xz": Vector2(-54, -56), "model": "res://assets/models/monsters/spider.glb",     "name": "Shroom Spider"},
			{"id": "spider_shroom", "xz": Vector2(-36, -68), "model": "res://assets/models/monsters/spider.glb",     "name": "Canopy Spider"},
			{"id": "wasp_giant",    "xz": Vector2(-24, -46), "model": "res://assets/models/monsters/wasp.glb",       "name": "Giant Wasp"},
			{"id": "snake_green",   "xz": Vector2(-62, -40), "model": "res://assets/models/monsters/snake.glb",      "name": "Moss Viper"},
			# Zone 3: Northeast Willow & Spore Hollow (5 mobs)
			{"id": "wasp_giant",    "xz": Vector2(34, -58),  "model": "res://assets/models/monsters/wasp.glb",       "name": "Giant Wasp"},
			{"id": "wasp_giant",    "xz": Vector2(58, -50),  "model": "res://assets/models/monsters/wasp.glb",       "name": "Giant Wasp"},
			{"id": "spider_shroom", "xz": Vector2(64, -68),  "model": "res://assets/models/monsters/spider.glb",     "name": "Canopy Spider"},
			{"id": "spider_shroom", "xz": Vector2(24, -36),  "model": "res://assets/models/monsters/spider.glb",     "name": "Shroom Spider"},
			{"id": "frog_meadow",   "xz": Vector2(66, -34),  "model": "res://assets/models/monsters/frog.glb",       "name": "Spore Frog"},
			# Zone 4: Southeast Amber Shroom Grove (5 mobs)
			{"id": "snake_green",   "xz": Vector2(54, 42),   "model": "res://assets/models/monsters/snake.glb",      "name": "Venom Snake"},
			{"id": "wasp_giant",    "xz": Vector2(72, 48),   "model": "res://assets/models/monsters/wasp.glb",       "name": "Giant Wasp"},
			{"id": "spider_shroom", "xz": Vector2(44, 54),   "model": "res://assets/models/monsters/spider.glb",     "name": "Shroom Spider"},
			{"id": "snake_green",   "xz": Vector2(36, 36),   "model": "res://assets/models/monsters/snake.glb",      "name": "Venom Snake"},
			{"id": "wasp_giant",    "xz": Vector2(82, 34),   "model": "res://assets/models/monsters/wasp.glb",       "name": "Giant Wasp"},
			# Zone 5: South Alpha Viper Boss Crater (4 mobs)
			{"id": "snake_green",   "xz": Vector2(-8, 76),   "model": "res://assets/models/monsters/snake.glb",      "name": "Viper Guard"},
			{"id": "snake_green",   "xz": Vector2(20, 76),   "model": "res://assets/models/monsters/snake.glb",      "name": "Viper Guard"},
			{"id": "spider_shroom", "xz": Vector2(6, 66),    "model": "res://assets/models/monsters/spider.glb",     "name": "Crater Weaver"},
			{"id": "snake_boss",    "xz": Vector2(6, 82),    "model": "res://assets/models/monsters/snake_boss.glb", "name": "Alpha Viper (Mini-Boss)"},
		],
	}


static func _polish_starlight_ruins(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 260x260m SERENE, SMOOTH & MONUMENTAL 3-TIER ANCIENT TEMPLE ACROPOLIS (ZERO blocky black obelisks, ZERO over-glow neon crystals!)
	# Smooth misty moonlit mountains + ancient broken aqueduct arches + 2 graceful stone staircases + Twin Moonlit Reflection Pools + Archmage Camp + 22 monsters!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5099
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(0.0, 118.0),  "r": 16.0}, # South -> ShroomForest
		{"xz": Vector2(0.0, -118.0), "r": 16.0}, # North -> AstralSanctum
		{"xz": Vector2(-118.0, -4.0),"r": 16.0}, # West -> FrostpeakPass
	]

	# 1) 360° Smooth Misty Moonlit Mountain Ridge Ring (organic rolling stone cliffs — NO jagged prism spikes, NO town castle walls!)
	MapBoundaryBuilder.build_cliff_ring(zone, 254.0, ["N", "S", "W", "E"], Color("#26314A"), Color("#3D4E74"), 20.0, 34.0, 5051, gate_gaps)

	# 2) Outer Silhouette of Moonlit Pines & Distant Broken Aqueduct Arches hugging the mountain rim
	var pine_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/pinetree_1.glb")
	var arch_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_ruins/wall_arched.gltf")
	if not pine_ex.is_empty():
		var pxforms: Array[Transform3D] = []
		var p_lxf: Transform3D = pine_ex["xform"] as Transform3D
		for i: int in range(135):
			var side_i: int = i % 4
			var px: float = 0.0
			var pz: float = 0.0
			if side_i == 0: px = rng.randf_range(-114.0, 114.0); pz = rng.randf_range(-122.0, -108.0)
			elif side_i == 1: px = rng.randf_range(-114.0, 114.0); pz = rng.randf_range(108.0, 122.0)
			elif side_i == 2: px = rng.randf_range(-122.0, -108.0); pz = rng.randf_range(-112.0, 112.0)
			else: px = rng.randf_range(108.0, 122.0); pz = rng.randf_range(-112.0, 112.0)
			if absf(px) < 13.0 or absf(pz) < 13.0:
				continue
			var py: float = _sample_height(px, pz, cfg) - 0.25
			pxforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(2.6, 4.2)), Vector3(px, py, pz)) * p_lxf)
		_add_multimesh_node(zone, "MM_RuinsPerimeterPines", pine_ex["mesh"] as Mesh, pxforms)
		zone.total_tree_instances += pxforms.size()

	if not arch_ex.is_empty():
		var axforms: Array[Transform3D] = []
		var a_lxf: Transform3D = arch_ex["xform"] as Transform3D
		for side_i: int in range(4):
			for k: int in range(9):
				var coord: float = lerpf(-96.0, 96.0, float(k) / 8.0)
				if absf(coord) < 18.0:
					continue
				var px: float = coord if side_i < 2 else (-106.0 if side_i == 2 else 106.0)
				var pz: float = (-106.0 if side_i == 0 else 106.0) if side_i < 2 else coord
				var rot_y: float = 0.0 if side_i < 2 else PI * 0.5
				var py: float = _sample_height(px, pz, cfg) - 0.15
				axforms.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3.ONE * rng.randf_range(1.75, 2.25)), Vector3(px, py, pz)) * a_lxf)
		_add_multimesh_node(zone, "MM_PerimeterBrokenAqueducts", arch_ex["mesh"] as Mesh, axforms)

	var root: Node3D = Node3D.new()
	root.name = "StarlightAcropolisTemple"
	zone.add_child(root)

	var stone_mat: StandardMaterial3D = StandardMaterial3D.new(); stone_mat.albedo_color = Color("#7A87A6"); stone_mat.roughness = 0.68
	var marble_mat: StandardMaterial3D = StandardMaterial3D.new(); marble_mat.albedo_color = Color("#A8B6D4"); marble_mat.roughness = 0.58
	var soft_rune: StandardMaterial3D = StandardMaterial3D.new()
	soft_rune.albedo_color = Color("#7AD2F8")
	soft_rune.emission_enabled = true
	soft_rune.emission = Color("#58B8EE")
	soft_rune.emission_energy_multiplier = 0.95 # Calm, regal starlight glow (zero blinding glare!)
	var warm_flame: StandardMaterial3D = StandardMaterial3D.new()
	warm_flame.albedo_color = Color("#FFE49E")
	warm_flame.emission_enabled = true
	warm_flame.emission = Color("#FFBE55")
	warm_flame.emission_energy_multiplier = 2.0
	var flame_orb: SphereMesh = SphereMesh.new(); flame_orb.radius = 0.24; flame_orb.height = 0.44; flame_orb.material = warm_flame

	# 3) TWO GRACEFUL MARBLE TEMPLE STAIRCASES + RUINED RETAINING WALLS (Tier 1->2 at z=32..20, Tier 2->3 at z=-32..-44!)
	for tr_idx: int in range(2):
		var z_bot: float = 32.0 if tr_idx == 0 else -32.0
		var z_top: float = 20.0 if tr_idx == 0 else -44.0
		var y_bot: float = 0.0 if tr_idx == 0 else 2.8
		var y_top: float = 2.8 if tr_idx == 0 else 5.6
		var stair_w: float = 16.0
		var n_st: int = 11
		var dz_st: float = (z_bot - z_top) / float(n_st)
		var dy_st: float = (y_top - y_bot) / float(n_st)
		for si: int in range(n_st):
			var sz: float = z_bot - (float(si) + 0.5) * dz_st
			var sy: float = y_bot + float(si + 1) * dy_st
			var st_m: BoxMesh = BoxMesh.new(); st_m.size = Vector3(stair_w, 0.30, dz_st + 0.28); st_m.material = marble_mat if si % 2 == 0 else stone_mat
			var st_mi: MeshInstance3D = MeshInstance3D.new(); st_mi.mesh = st_m; st_mi.position = Vector3(0.0, sy - 0.14, sz); root.add_child(st_mi)

		# Authentic Carved Temple Pillars + Warm Candelabrum Torches framing BOTH staircases (NO black block obelisks!)
		for sx: float in [-1.0, 1.0]:
			for end_i: int in range(2):
				var oz: float = z_bot + 1.0 if end_i == 0 else z_top - 1.0
				var oy: float = y_bot if end_i == 0 else y_top
				var ox: float = sx * (stair_w * 0.5 + 1.4)
				_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(ox, oy - 0.1, oz), 0.0, 1.85, false)
				_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(sx * (stair_w * 0.5 + 0.3), oy, oz), 0.0, 1.25, false)
				var fl: MeshInstance3D = MeshInstance3D.new(); fl.mesh = flame_orb; fl.position = Vector3(sx * (stair_w * 0.5 + 0.3), oy + 2.35, oz); root.add_child(fl)
			# Natural ancient ruined terrace walls extending gently left & right (wall_cracked + wall_broken)
			var mid_z: float = (z_bot + z_top) * 0.5
			for wk: int in range(6):
				var wx: float = sx * (15.5 + float(wk) * 11.5)
				var w_path: String = "res://assets/models/env_ruins/wall_cracked.gltf" if wk % 2 == 0 else "res://assets/models/env_ruins/wall_broken.gltf"
				_spawn_static_prop(zone, w_path, Vector3(wx, y_bot - 0.1, mid_z), 0.0, 1.55, false)

	# 4) TWIN MOONLIT REFLECTION POOLS on Tier 1 (x = ±30, z = 58) framed by smooth stone curbs, warm lanterns & night pines!
	var pool_mat: ShaderMaterial = ShaderMaterial.new()
	pool_mat.shader = WATER_SHADER
	pool_mat.set_shader_parameter("shallow_color", Color("#4AA8E8"))
	pool_mat.set_shader_parameter("deep_color", Color("#1C356E"))
	pool_mat.set_shader_parameter("alpha_val", 0.90)
	var pool_mesh: PlaneMesh = PlaneMesh.new(); pool_mesh.size = Vector2(22.0, 28.0); pool_mesh.material = pool_mat
	var rim_m: BoxMesh = BoxMesh.new(); rim_m.size = Vector3(23.6, 0.48, 29.6); rim_m.material = stone_mat
	for sx: float in [-1.0, 1.0]:
		var px: float = sx * 30.0
		var pr: MeshInstance3D = MeshInstance3D.new(); pr.mesh = rim_m; pr.position = Vector3(px, 0.14, 58.0); root.add_child(pr)
		var pw: MeshInstance3D = MeshInstance3D.new(); pw.mesh = pool_mesh; pw.position = Vector3(px, 0.40, 58.0); root.add_child(pw)
		for cx_o: float in [-11.5, 11.5]:
			for cz_o: float in [-14.5, 14.5]:
				_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(px + cx_o, 0.36, 58.0 + cz_o), 0.0, 1.15, false)
				var fl: MeshInstance3D = MeshInstance3D.new(); fl.mesh = flame_orb; fl.position = Vector3(px + cx_o, 2.55, 58.0 + cz_o); root.add_child(fl)

	# 5) SUBTLE SAPPHIRE CRYSTAL ACCENTS (80% fewer than before — ONLY tasteful clusters in East Crystal Mine & Altar corners!)
	var pale_crys: StandardMaterial3D = StandardMaterial3D.new()
	pale_crys.albedo_color = Color("#74C8F2")
	pale_crys.emission_enabled = true
	pale_crys.emission = Color("#4CA8E0")
	pale_crys.emission_energy_multiplier = 0.65
	pale_crys.roughness = 0.30
	var crys_m: CylinderMesh = CylinderMesh.new(); crys_m.radial_segments = 6; crys_m.top_radius = 0.06; crys_m.bottom_radius = 0.65; crys_m.height = 1.0; crys_m.material = pale_crys
	var crys_xf: Array[Transform3D] = []
	for wc: Vector2 in [
		Vector2(62, -12), Vector2(74, -4), Vector2(68, -22), Vector2(54, 8),
		Vector2(-68, -14), Vector2(-34, -74), Vector2(34, -74),
	]:
		var wpy: float = _sample_height(wc.x, wc.y, cfg)
		for k: int in range(2):
			var ch: float = rng.randf_range(2.2, 4.4)
			var cb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, rng.randf_range(-0.28, 0.28)).scaled(Vector3(0.85, ch, 0.85))
			crys_xf.append(Transform3D(cb, Vector3(wc.x + rng.randf_range(-1.8, 1.8), wpy + ch * 0.38, wc.y + rng.randf_range(-1.8, 1.8))))
	_add_multimesh_node(root, "MM_TastefulSapphireAccents", crys_m, crys_xf)

	# 6) REGAL SUMMIT ALTAR FOR STARLIGHT DRAKE (Tier 3, y = 5.6m, center (0, -74)) — Carved Marble Dais, Soft Rune Ring & Authentic Ruined Temple Arches!
	var sy: float = 5.6
	var dais_m: CylinderMesh = CylinderMesh.new(); dais_m.radial_segments = 32; dais_m.top_radius = 23.5; dais_m.bottom_radius = 25.0; dais_m.height = 0.58; dais_m.material = stone_mat
	var dais_mi: MeshInstance3D = MeshInstance3D.new(); dais_mi.mesh = dais_m; dais_mi.position = Vector3(0.0, sy + 0.24, -74.0); root.add_child(dais_mi)
	var inner_dais: CylinderMesh = CylinderMesh.new(); inner_dais.radial_segments = 32; inner_dais.top_radius = 18.0; inner_dais.bottom_radius = 18.5; inner_dais.height = 0.14; inner_dais.material = marble_mat
	var id_mi: MeshInstance3D = MeshInstance3D.new(); id_mi.mesh = inner_dais; id_mi.position = Vector3(0.0, sy + 0.56, -74.0); root.add_child(id_mi)
	var rune_disc: CylinderMesh = CylinderMesh.new(); rune_disc.radial_segments = 32; rune_disc.top_radius = 7.5; rune_disc.bottom_radius = 7.5; rune_disc.height = 0.05; rune_disc.material = soft_rune
	var rd_mi: MeshInstance3D = MeshInstance3D.new(); rd_mi.mesh = rune_disc; rd_mi.position = Vector3(0.0, sy + 0.64, -74.0); root.add_child(rd_mi)

	# 12 Authentic Ancient Temple Arches & Carved Pillars gracefully framing the Summit Boss Altar
	for ai: int in range(12):
		var ang: float = float(ai) * TAU / 12.0
		var ax: float = cos(ang) * 25.5
		var az: float = -74.0 + sin(ang) * 25.5
		if absf(ax) < 8.0:
			continue # Wide South Stair entrance & North AstralSanctum Gate!
		var a_path: String = "res://assets/models/env_ruins/wall_arched.gltf" if ai % 2 == 0 else "res://assets/models/env_ruins/wall_cracked.gltf"
		_spawn_static_prop(zone, a_path, Vector3(ax, sy - 0.1, az), rad_to_deg(-ang) + 90.0, 1.72, false)
		var px_i: float = cos(ang) * 21.8
		var pz_i: float = -74.0 + sin(ang) * 21.8
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(px_i, sy, pz_i), 0.0, 1.65, false)
		if ai % 2 == 0:
			_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(cos(ang) * 19.6, sy + 0.5, -74.0 + sin(ang) * 19.6), 0.0, 1.25, false)
			var fl: MeshInstance3D = MeshInstance3D.new(); fl.mesh = flame_orb; fl.position = Vector3(cos(ang) * 19.6, sy + 2.85, -74.0 + sin(ang) * 19.6); root.add_child(fl)

	# Calm, Balanced Moonlit & Warm Torch Illumination across all 3 Tiers!
	for l_def in [
		[Vector3(-12, 5.5, 86), Color("#FFE2A8"), 2.0, 22.0], # Archaeologist Camp warm glow
		[Vector3(0, 8.5, 58),   Color("#B8DCFF"), 2.1, 32.0], # Reflection Pools moonlight
		[Vector3(0, 10.0, -4),  Color("#BFD8FF"), 2.2, 34.0], # Tier 2 Central Plaza
		[Vector3(-60, 9.0, -4), Color("#B8DCFF"), 1.9, 28.0], # West Observatory Wing
		[Vector3(60, 9.0, -6),  Color("#B8DCFF"), 1.9, 28.0], # East Temple Garden & Mine
		[Vector3(0, 15.0, -74), Color("#C2E4FF"), 2.8, 38.0], # Tier 3 Summit Altar
	]:
		var ol: OmniLight3D = OmniLight3D.new()
		ol.position = l_def[0]
		ol.light_color = l_def[1]
		ol.light_energy = float(l_def[2])
		ol.omni_range = float(l_def[3])
		root.add_child(ol)


static func _cfg_starlight_ruins() -> Dictionary:
	# 260x260m SMOOTH & MONUMENTAL 3-TIER ANCIENT TEMPLE ACROPOLIS (Archaeologist Camp w/ 2 NPCs, 5 Hunting Zones, 22 Active Monsters!)
	var r_main: PackedVector2Array = PackedVector2Array([
		Vector2(0, 108), Vector2(0, 84), Vector2(0, 58), Vector2(0, 26),
		Vector2(0, -4), Vector2(0, -38), Vector2(0, -74), Vector2(0, -108)
	])
	var r_mid_ew: PackedVector2Array = PackedVector2Array([
		Vector2(-106, -4), Vector2(-62, -6), Vector2(0, -4), Vector2(62, -6), Vector2(92, -12)
	])
	var r_low_ew: PackedVector2Array = PackedVector2Array([
		Vector2(-74, 58), Vector2(-56, 84), Vector2(0, 88), Vector2(56, 84), Vector2(74, 58)
	])
	var r_ne_spur: PackedVector2Array = PackedVector2Array([
		Vector2(62, -6), Vector2(72, -26), Vector2(56, -46)
	])
	return {
		"size": 260.0, "seed": 5005, "hill_amp": 1.6, "rim_height": 6.5, "is_ruins": true,
		"custom_bounds": {"min_x": -112.0, "max_x": 112.0, "min_z": -112.0, "max_z": 112.0},
		"elev_tiers": [
			{"z_start": 32.0,  "z_end": 20.0,  "dh": 2.8}, # Tier 1 (0.0m) -> Tier 2 (+2.8m)
			{"z_start": -32.0, "z_end": -44.0, "dh": 2.8}, # Tier 2 (+2.8m) -> Tier 3 Summit (+5.6m)
		],
		"spawns": {"default": Vector3(0, 0, 96)},
		"roads": [
			{"pts": r_main,    "half_w": 5.4},
			{"pts": r_mid_ew,  "half_w": 4.4},
			{"pts": r_low_ew,  "half_w": 3.6},
			{"pts": r_ne_spur, "half_w": 3.0},
		],
		"clearings": [
			{"xz": Vector2(0, 88),    "r": 24.0}, # Tier 1 Arrival & Archaeologist Expedition Camp
			{"xz": Vector2(-30, 58),  "r": 18.0}, # Tier 1 West Moonlit Reflection Pool (flat & tree-free!)
			{"xz": Vector2(30, 58),   "r": 18.0}, # Tier 1 East Moonlit Reflection Pool (flat & tree-free!)
			{"xz": Vector2(-66, 62),  "r": 22.0}, # Hunting Zone 1: Tier 1 Southwest Pillar Court
			{"xz": Vector2(66, 62),   "r": 22.0}, # Hunting Zone 2: Tier 1 Southeast Temple Garden
			{"xz": Vector2(0, -4),    "r": 22.0}, # Tier 2 Central Grand Crossroads
			{"xz": Vector2(-64, -6),  "r": 24.0}, # Hunting Zone 3: Tier 2 West Observatory Wing
			{"xz": Vector2(64, -10),  "r": 24.0}, # Hunting Zone 4: Tier 2 East Crystal Mine & Tombs
			{"xz": Vector2(0, -74),   "r": 32.0}, # Hunting Zone 5: Tier 3 Summit Starlight Drake Altar
		],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#2A3550"), "grass_b": Color("#3C4B6E"), "hill": Color("#212940"),
			"road_a": Color("#94A0BA"), "road_b": Color("#687492"), "bank": Color("#4C5876"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#131E40"), "sky_hor": Color("#445D94"), "gnd_bot": Color("#1E2845"),
			"fog_col": Color("#314474"), "fog_dens": 0.0024, "amb": 0.84, "sun_energy": 1.28,
			"sun_col": Color("#DDEAFF"), "particle_col": Color("#B8E6FF"), "particle_fall": false
		},
		"lantern_color": Color("#FFD98A"),
		"trees": [
			{"path": "res://assets/models/env_nature/pinetree_1.glb",       "count": 78, "s_min": 2.0, "s_max": 3.3,  "road_pad": 5.5},
			{"path": "res://assets/models/env_ruins/pillar_decorated.gltf", "count": 46, "s_min": 1.25,"s_max": 1.75, "road_pad": 5.8},
			{"path": "res://assets/models/env_ruins/wall_broken.gltf",      "count": 36, "s_min": 1.15,"s_max": 1.65, "road_pad": 6.2},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",      "count": 24, "s_min": 1.15,"s_max": 1.55, "road_pad": 6.5},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/rubble_large.gltf", "count": 65,  "s_min": 0.65, "s_max": 1.25, "hug_road": true},
			{"path": "res://assets/models/env_ruins/rubble_half.gltf",  "count": 80,  "s_min": 0.50, "s_max": 1.05, "hug_road": true},
			{"path": "res://assets/models/env_nature/flowers.glb",      "count": 110, "s_min": 1.0,  "s_max": 1.5,  "hug_road": true},
			{"path": "res://assets/models/env_nature/rock_1.glb",       "count": 75,  "s_min": 1.1,  "s_max": 2.1},
			{"path": "res://assets/models/env_ruins/torch.gltf",        "count": 44,  "s_min": 1.1,  "s_max": 1.35, "hug_road": true},
		],
		"props": [
			# Grand North AstralSanctum Gateway on Tier 3 Summit (0, -106)
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(0, -106),  "rot": 0.0,   "scale": 2.15},
			{"path": "res://assets/models/env_ruins/wall_cracked.gltf",         "xz": Vector2(-14, -104),"rot": 18.0,  "scale": 1.80},
			{"path": "res://assets/models/env_ruins/wall_cracked.gltf",         "xz": Vector2(14, -104), "rot": -18.0, "scale": 1.80},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf", "xz": Vector2(-8, -98),  "rot": 0.0,   "scale": 1.55},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf", "xz": Vector2(8, -98),   "rot": 0.0,   "scale": 1.55},
			# West FrostpeakPass Gate Arch on Tier 2 (-106, -4)
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(-107, -4), "rot": 90.0,  "scale": 1.90},
			{"path": "res://assets/models/env_ruins/banner_shield_blue.gltf",   "xz": Vector2(-98, -10), "rot": 90.0,  "scale": 1.40},
			{"path": "res://assets/models/env_ruins/banner_shield_blue.gltf",   "xz": Vector2(-98, 2),   "rot": 90.0,  "scale": 1.40},
			# Tier 2 Grand Crossroads Archways & Banners
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(-26, -4),  "rot": 90.0,  "scale": 1.75},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(26, -4),   "rot": 90.0,  "scale": 1.75},
			{"path": "res://assets/models/env_ruins/banner_blue.gltf",          "xz": Vector2(-10, 10),  "rot": 0.0,   "scale": 1.40},
			{"path": "res://assets/models/env_ruins/banner_blue.gltf",          "xz": Vector2(10, 10),   "rot": 0.0,   "scale": 1.40},
			# Living Archaeologist Expedition Camp on Tier 1 (-22..-8, 82..94)!
			{"path": "res://assets/models/env_town/Houses_FirstAge_1_Level1.gltf","xz": Vector2(-20, 88),"rot": 25.0,  "scale": 1.12, "collider": true},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level1.gltf", "xz": Vector2(-22, 80),"rot": 70.0,  "scale": 1.05, "collider": true},
			{"path": "res://assets/models/env_ruins/table_long.gltf",           "xz": Vector2(-13, 87),  "rot": 20.0,  "scale": 1.12},
			{"path": "res://assets/models/env_ruins/book_open.glb",             "xz": Vector2(-13, 87),  "rot": 20.0,  "scale": 0.92, "y_off": 0.94},
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb",      "xz": Vector2(-10.5,88), "rot": 0.0,   "scale": 1.25},
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf",       "xz": Vector2(-15, 81),  "rot": -15.0, "scale": 1.10},
			{"path": "res://assets/models/env_ruins/barrel_large.gltf",         "xz": Vector2(-17, 83),  "rot": 0.0,   "scale": 1.05},
			# Tier 2 West Observatory & East Relic Shelter ruins
			{"path": "res://assets/models/env_ruins/table_long.gltf",           "xz": Vector2(-58, -16), "rot": 15.0,  "scale": 1.10},
			{"path": "res://assets/models/env_ruins/book_open.glb",             "xz": Vector2(-58, -16), "rot": 15.0,  "scale": 0.90, "y_off": 0.94},
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf",       "xz": Vector2(58, 6),    "rot": -20.0, "scale": 1.10},
		],
		"chests": [
			{"id": "sr_1", "name": "Peti Tambang Safir Timur", "xz": Vector2(88, -16),  "rarity": "epic",      "gold": 480, "item": "potion_l", "qty": 2, "rot": -45.0},
			{"id": "sr_2", "name": "Peti Naga Akropolis",      "xz": Vector2(18, -86),  "rarity": "legendary", "gold": 750, "item": "potion_l", "qty": 3, "rot": -25.0},
			{"id": "sr_3", "name": "Peti Observatorium Barat", "xz": Vector2(-72, -22), "rarity": "epic",      "gold": 450, "item": "potion_l", "qty": 2, "rot": 35.0},
			{"id": "sr_4", "name": "Peti Taman Kuil Tenggara", "xz": Vector2(78, 68),   "rarity": "rare",      "gold": 380, "item": "potion_l", "qty": 2, "rot": -35.0},
		],
		"gather_nodes": [
			{"name": "Starlight Stone Kuno", "xz": Vector2(-24, 68), "item": "potion_l", "model": "res://assets/models/items/starlight_stone.glb", "scale": 1.7, "gold": 55},
			{"name": "Kristal Safir",        "xz": Vector2(58, -2),  "item": "potion_l", "model": "res://assets/models/items/gem_sapphire.glb",    "scale": 1.8, "gold": 65},
			{"name": "Inti Bintang Kuno",    "xz": Vector2(-52, 6),  "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb",  "scale": 1.6, "gold": 75},
			{"name": "Kristal Berlian Malam","xz": Vector2(74, -22), "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb",     "scale": 1.7, "gold": 80},
			{"name": "Batu Bintang Selatan", "xz": Vector2(46, 72),  "item": "potion_l", "model": "res://assets/models/items/starlight_stone.glb", "scale": 1.7, "gold": 55},
			{"name": "Kristal Makam Utara",  "xz": Vector2(54, -44), "item": "potion_l", "model": "res://assets/models/items/gem_sapphire.glb",    "scale": 1.8, "gold": 70},
		],
		"campfires": [
			{"name": "Api Unggun Kamp Arkeolog",   "xz": Vector2(-9, 82)},
			{"name": "Api Unggun Plasa Tengah",    "xz": Vector2(12, 4)},
			{"name": "Api Unggun Pos Observatorium","xz": Vector2(-54, -12)},
		],
		"signposts": [
			{"title": "Prasasti Akropolis", "xz": Vector2(8.5, 86), "msg": "Naiki 2 Tangga Marmer menuju Puncak Altar Starlight Drake (Boss T4) & Astral Sanctum | Barat Tier 2: Frostpeak Pass", "rot": 0.0},
			{"title": "Petunjuk Sayap Kuil","xz": Vector2(-10, -14),"msg": "Utara: Puncak Altar Starlight Drake | Barat: Observatorium & Frostpeak Pass | Timur: Tambang Kristal Safir", "rot": 15.0},
		],
		"portals": [
			{"target": "ShroomForest",  "label": "Shroom Forest (Lv.25-55)",  "xz": Vector2(0, 108),   "tag": "default", "color": Color("#4ADE80"), "rot": 180.0},
			{"target": "AstralSanctum", "label": "Astral Sanctum (Lv.82-100)","xz": Vector2(0, -108),  "tag": "default", "color": Color("#C084FC"), "rot": 0.0},
			{"target": "FrostpeakPass", "label": "Frostpeak Pass (Lv.68-80)", "xz": Vector2(-104, -4), "tag": "default", "color": Color("#93C5FD"), "rot": -90.0},
		],
		"npcs": [
			{"name": "Archmage Orion", "role": "Penjaga Reruntuhan",       "xz": Vector2(-10.5, 86.5), "rot": 30.0,  "model": "res://assets/models/npcs/npc_arcane_elder.glb",    "line": "Akropolis 3 tingkat ini dulunya pusat observasi bintang. Kalahkan Starlight Drake di puncak untuk ujian naik Tier 4!"},
			{"name": "Lyra",           "role": "Penjaga Suplai Ekspedisi", "xz": Vector2(-15.5, 84.0), "rot": 45.0,  "model": "res://assets/models/npcs/npc_potion_merchant.glb", "line": "Beristirahatlah di api unggun kamp sebelum naik ke Tier 2 atau menantang naga di puncak altar."},
		],
		# 22 Active Monsters spread across 5 rich Acropolis hunting sectors!
		"monsters": [
			# Zone 1: Tier 1 Southwest Pillar Court (4 mobs)
			{"id": "bat_star",       "xz": Vector2(-58, 62),  "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-72, 54),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Ruin Skeleton"},
			{"id": "bat_star",       "xz": Vector2(-50, 44),  "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-64, 72),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Pillar Guard"},
			# Zone 2: Tier 1 Southeast Temple Garden (4 mobs)
			{"id": "bat_star",       "xz": Vector2(58, 62),   "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			{"id": "skeleton_guard", "xz": Vector2(72, 54),   "model": "res://assets/models/monsters/skeleton.glb", "name": "Ruin Skeleton"},
			{"id": "skeleton_guard", "xz": Vector2(52, 44),   "model": "res://assets/models/monsters/skeleton.glb", "name": "Garden Guard"},
			{"id": "bat_star",       "xz": Vector2(66, 74),   "model": "res://assets/models/monsters/bat.glb",      "name": "Night Bat"},
			# Zone 3: Tier 2 West Observatory Wing (5 mobs)
			{"id": "skeleton_guard", "xz": Vector2(-46, -4),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Observatory Guard"},
			{"id": "bat_star",       "xz": Vector2(-66, 6),   "model": "res://assets/models/monsters/bat.glb",      "name": "Astral Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-74, -12), "model": "res://assets/models/monsters/skeleton.glb", "name": "Ruin Skeleton"},
			{"id": "bat_star",       "xz": Vector2(-44, -20), "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-28, -16), "model": "res://assets/models/monsters/skeleton.glb", "name": "Ruin Guard"},
			# Zone 4: Tier 2 East Crystal Mine & Tombs (5 mobs)
			{"id": "skeleton_guard", "xz": Vector2(46, -6),   "model": "res://assets/models/monsters/skeleton.glb", "name": "Crystal Guard"},
			{"id": "bat_star",       "xz": Vector2(68, 4),    "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Bat"},
			{"id": "skeleton_guard", "xz": Vector2(74, -14),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Tomb Skeleton"},
			{"id": "skeleton_guard", "xz": Vector2(62, -28),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Crypt Guard"},
			{"id": "bat_star",       "xz": Vector2(44, -20),  "model": "res://assets/models/monsters/bat.glb",      "name": "Astral Bat"},
			# Zone 5: Tier 3 Elevated Summit Starlight Drake Altar (4 mobs)
			{"id": "skeleton_guard", "xz": Vector2(-16, -64), "model": "res://assets/models/monsters/skeleton.glb", "name": "Royal Ruin Guard"},
			{"id": "skeleton_guard", "xz": Vector2(16, -64),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Royal Ruin Guard"},
			{"id": "bat_star",       "xz": Vector2(0, -56),   "model": "res://assets/models/monsters/bat.glb",      "name": "Drake Herald"},
			{"id": "drake_boss",     "xz": Vector2(0, -74),   "model": "res://assets/models/monsters/dragon.glb",   "name": "Starlight Drake (Boss T4)"},
		],
	}

static func _polish_astral_sanctum(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 220x220m FLOATING SKY TEMPLE ISLAND ABOVE AN ENDLESS COSMIC CLOUD SEA!
	# Soft marble balustrades + subtle lavender-gold Astral Barrier + billowing 3D sky clouds + 2 golden marble staircases + Celestial Starlight Dragon Summit!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6099

	# 1) 360° Floating Sky Island Astral Barrier + Marble Balustrades + 3D Billowing Clouds + Vast 760x760 Cosmic Cloud Sea!
	MapBoundaryBuilder.build_astral_barrier(zone, 212.0, Color("#C69CF6"), Color("#3B2264"))

	var root: Node3D = Node3D.new()
	root.name = "AstralSkyTempleArchitecture"
	zone.add_child(root)

	var marble_mat: StandardMaterial3D = StandardMaterial3D.new(); marble_mat.albedo_color = Color("#EDE6F6"); marble_mat.roughness = 0.46
	var lilac_stone: StandardMaterial3D = StandardMaterial3D.new(); lilac_stone.albedo_color = Color("#C2B5DB"); lilac_stone.roughness = 0.56
	var gold_mat: StandardMaterial3D = StandardMaterial3D.new(); gold_mat.albedo_color = Color("#F5CE5C"); gold_mat.metallic = 0.72; gold_mat.roughness = 0.26
	var gold_carpet: StandardMaterial3D = StandardMaterial3D.new(); gold_carpet.albedo_color = Color("#7A3EB8"); gold_carpet.roughness = 0.54
	var soft_star_glow: StandardMaterial3D = StandardMaterial3D.new()
	soft_star_glow.albedo_color = Color("#FFF0B8")
	soft_star_glow.emission_enabled = true
	soft_star_glow.emission = Color("#FFD46B")
	soft_star_glow.emission_energy_multiplier = 1.15
	var orb_mesh: SphereMesh = SphereMesh.new(); orb_mesh.radius = 0.28; orb_mesh.height = 0.52; orb_mesh.material = soft_star_glow

	# 2) TWO GRAND GOLDEN-MARBLE CEREMONIAL STAIRCASES (Tier 1->2 at z=36..24, Tier 2->3 Summit at z=-18..-30!)
	for tr_idx: int in range(2):
		var z_bot: float = 36.0 if tr_idx == 0 else -18.0
		var z_top: float = 24.0 if tr_idx == 0 else -30.0
		var y_bot: float = 0.0 if tr_idx == 0 else 2.4
		var y_top: float = 2.4 if tr_idx == 0 else 4.8
		var stair_w: float = 16.0
		var n_st: int = 10
		var dz_st: float = (z_bot - z_top) / float(n_st)
		var dy_st: float = (y_top - y_bot) / float(n_st)
		for si: int in range(n_st):
			var sz: float = z_bot - (float(si) + 0.5) * dz_st
			var sy: float = y_bot + float(si + 1) * dy_st
			var st_m: BoxMesh = BoxMesh.new(); st_m.size = Vector3(stair_w, 0.28, dz_st + 0.26); st_m.material = marble_mat if si % 2 == 0 else lilac_stone
			var st_mi: MeshInstance3D = MeshInstance3D.new(); st_mi.mesh = st_m; st_mi.position = Vector3(0.0, sy - 0.14, sz); root.add_child(st_mi)
			var cp_m: BoxMesh = BoxMesh.new(); cp_m.size = Vector3(6.2, 0.05, dz_st + 0.28); cp_m.material = gold_carpet
			var cp_mi: MeshInstance3D = MeshInstance3D.new(); cp_mi.mesh = cp_m; cp_mi.position = Vector3(0.0, sy + 0.02, sz); root.add_child(cp_mi)

		# Twin Marble Temple Pillars, Golden Trim & Warm Candelabrum Flames flanking both ceremonial staircases!
		for sx: float in [-1.0, 1.0]:
			for end_i: int in range(2):
				var oz: float = z_bot + 1.0 if end_i == 0 else z_top - 1.0
				var oy: float = y_bot if end_i == 0 else y_top
				var ox: float = sx * (stair_w * 0.5 + 1.5)
				_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(ox, oy - 0.1, oz), 0.0, 1.85, false)
				_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(sx * (stair_w * 0.5 + 0.2), oy, oz), 0.0, 1.30, false)
				var om: MeshInstance3D = MeshInstance3D.new(); om.mesh = orb_mesh; om.position = Vector3(sx * (stair_w * 0.5 + 0.2), oy + 2.45, oz); root.add_child(om)
			# Graceful low golden-marble terrace parapet walls extending left & right
			var mid_z: float = (z_bot + z_top) * 0.5
			for wk: int in range(5):
				var wx: float = sx * (16.5 + float(wk) * 12.0)
				_spawn_static_prop(zone, "res://assets/models/env_ruins/wall_arched.gltf" if wk % 2 == 0 else "res://assets/models/env_ruins/wall.gltf", Vector3(wx, y_bot - 0.1, mid_z), 0.0, 1.48, false)

	# 3) TWIN STARLIGHT FOUNTAIN BASINS on Tier 1 Courtyard (x = ±24, z = 58) — smooth gilded marble rims + luminous azure pools!
	var pool_mat: ShaderMaterial = ShaderMaterial.new()
	pool_mat.shader = WATER_SHADER
	pool_mat.set_shader_parameter("shallow_color", Color("#8CD8FF"))
	pool_mat.set_shader_parameter("deep_color", Color("#4B3494"))
	pool_mat.set_shader_parameter("alpha_val", 0.90)
	var pool_m: CylinderMesh = CylinderMesh.new(); pool_m.radial_segments = 24; pool_m.top_radius = 9.0; pool_m.bottom_radius = 9.0; pool_m.height = 0.08; pool_m.material = pool_mat
	var rim_m: CylinderMesh = CylinderMesh.new(); rim_m.radial_segments = 24; rim_m.top_radius = 10.2; rim_m.bottom_radius = 10.6; rim_m.height = 0.52; rim_m.material = marble_mat
	var gold_ring: CylinderMesh = CylinderMesh.new(); gold_ring.radial_segments = 24; gold_ring.top_radius = 10.3; gold_ring.bottom_radius = 10.3; gold_ring.height = 0.10; gold_ring.material = gold_mat
	var f_ped: CylinderMesh = CylinderMesh.new(); f_ped.radial_segments = 14; f_ped.top_radius = 1.1; f_ped.bottom_radius = 1.6; f_ped.height = 1.8; f_ped.material = marble_mat
	var f_orb: SphereMesh = SphereMesh.new(); f_orb.radius = 0.65; f_orb.height = 1.3; f_orb.material = soft_star_glow
	for sx: float in [-1.0, 1.0]:
		var px: float = sx * 24.0
		var rmi: MeshInstance3D = MeshInstance3D.new(); rmi.mesh = rim_m; rmi.position = Vector3(px, 0.22, 58.0); root.add_child(rmi)
		var gmi: MeshInstance3D = MeshInstance3D.new(); gmi.mesh = gold_ring; gmi.position = Vector3(px, 0.42, 58.0); root.add_child(gmi)
		var pmi: MeshInstance3D = MeshInstance3D.new(); pmi.mesh = pool_m; pmi.position = Vector3(px, 0.52, 58.0); root.add_child(pmi)
		var cped: MeshInstance3D = MeshInstance3D.new(); cped.mesh = f_ped; cped.position = Vector3(px, 1.25, 58.0); root.add_child(cped)
		var corb: MeshInstance3D = MeshInstance3D.new(); corb.mesh = f_orb; corb.position = Vector3(px, 2.55, 58.0); root.add_child(corb)

	# 4) CELESTIAL STARLIGHT DRAGON SUMMIT ALTAR (Tier 3, y = 4.8m, center (0, -58)) — Layered White-Gold Marble Dais + Temple Colonnade!
	var sy: float = 4.8
	var dais1: CylinderMesh = CylinderMesh.new(); dais1.radial_segments = 36; dais1.top_radius = 26.0; dais1.bottom_radius = 27.6; dais1.height = 0.55; dais1.material = lilac_stone
	var d1_mi: MeshInstance3D = MeshInstance3D.new(); d1_mi.mesh = dais1; d1_mi.position = Vector3(0.0, sy + 0.24, -58.0); root.add_child(d1_mi)
	var dais2: CylinderMesh = CylinderMesh.new(); dais2.radial_segments = 36; dais2.top_radius = 20.5; dais2.bottom_radius = 21.2; dais2.height = 0.16; dais2.material = marble_mat
	var d2_mi: MeshInstance3D = MeshInstance3D.new(); d2_mi.mesh = dais2; d2_mi.position = Vector3(0.0, sy + 0.56, -58.0); root.add_child(d2_mi)
	var gold_disc: CylinderMesh = CylinderMesh.new(); gold_disc.radial_segments = 36; gold_disc.top_radius = 9.5; gold_disc.bottom_radius = 9.5; gold_disc.height = 0.05; gold_disc.material = soft_star_glow
	var gd_mi: MeshInstance3D = MeshInstance3D.new(); gd_mi.mesh = gold_disc; gd_mi.position = Vector3(0.0, sy + 0.65, -58.0); root.add_child(gd_mi)

	# Semicircular Sacred Temple Arches, Golden Banners & Decorated Pillars ringing the Final Boss Summit!
	for ai: int in range(14):
		var ang: float = float(ai) * TAU / 14.0
		var ax: float = cos(ang) * 28.0
		var az: float = -58.0 + sin(ang) * 28.0
		if absf(ax) < 8.5 and az > -58.0:
			continue # Wide ceremonial stair entrance on South side!
		if absf(ax) < 9.5 and az < -58.0:
			continue # Leave clear frame for Grand Celestial Wonder Monument on North!
		_spawn_static_prop(zone, "res://assets/models/env_ruins/wall_arched.gltf", Vector3(ax, sy - 0.1, az), rad_to_deg(-ang) + 90.0, 1.80, false)
		var px_i: float = cos(ang) * 23.8
		var pz_i: float = -58.0 + sin(ang) * 23.8
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(px_i, sy, pz_i), 0.0, 1.72, false)
		if ai % 2 == 0:
			_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(cos(ang) * 21.6, sy + 0.5, -58.0 + sin(ang) * 21.6), 0.0, 1.32, false)
			var om: MeshInstance3D = MeshInstance3D.new(); om.mesh = orb_mesh; om.position = Vector3(cos(ang) * 21.6, sy + 2.95, -58.0 + sin(ang) * 21.6); root.add_child(om)

	# Warm Golden-Sunset & Soft Violet Celestial Lighting across all 3 Temple Tiers!
	for l_def in [
		[Vector3(0, 8.5, 68),   Color("#FFE6B3"), 2.2, 34.0],
		[Vector3(0, 10.5, 2),   Color("#EAD6FF"), 2.4, 38.0],
		[Vector3(-56, 9.5, 2),  Color("#FFE4B8"), 2.0, 28.0],
		[Vector3(56, 9.5, 2),   Color("#FFE4B8"), 2.0, 28.0],
		[Vector3(0, 15.0, -58), Color("#FFF0C2"), 3.0, 44.0],
	]:
		var ol: OmniLight3D = OmniLight3D.new()
		ol.position = l_def[0]
		ol.light_color = l_def[1]
		ol.light_energy = float(l_def[2])
		ol.omni_range = float(l_def[3])
		root.add_child(ol)


static func _cfg_astral_sanctum() -> Dictionary:
	# 220x220m FLOATING CELESTIAL SKY TEMPLE (3 Golden-Marble Tiers above Endless Cloud Sea, 2 NPCs, 18 Endgame Monsters & Final Boss Lv.100!)
	var r_main: PackedVector2Array = PackedVector2Array([
		Vector2(0, 92), Vector2(0, 58), Vector2(0, 24), Vector2(0, 2), Vector2(0, -32), Vector2(0, -58)
	])
	var r_mid_ew: PackedVector2Array = PackedVector2Array([
		Vector2(-78, 2), Vector2(-42, 2), Vector2(0, 2), Vector2(42, 2), Vector2(88, 2)
	])
	var r_south_ew: PackedVector2Array = PackedVector2Array([
		Vector2(-56, 58), Vector2(-24, 72), Vector2(0, 74), Vector2(24, 72), Vector2(56, 58)
	])
	return {
		"size": 220.0, "seed": 6006, "hill_amp": 0.9, "rim_height": 1.2, "is_ruins": true,
		"custom_bounds": {"min_x": -96.0, "max_x": 96.0, "min_z": -96.0, "max_z": 96.0},
		"elev_tiers": [
			{"z_start": 36.0,  "z_end": 24.0,  "dh": 2.4}, # Tier 1 (0.0m) -> Tier 2 (+2.4m)
			{"z_start": -18.0, "z_end": -30.0, "dh": 2.4}, # Tier 2 (+2.4m) -> Tier 3 Summit (+4.8m)
		],
		"spawns": {"default": Vector3(0, 0, 82)},
		"roads": [
			{"pts": r_main,     "half_w": 6.0},
			{"pts": r_mid_ew,   "half_w": 4.8},
			{"pts": r_south_ew, "half_w": 3.8},
		],
		"clearings": [
			{"xz": Vector2(0, 76),   "r": 22.0}, # Tier 1 Arrival & Sanctuary Outpost
			{"xz": Vector2(-24, 58), "r": 14.0}, # West Starlight Basin (flat!)
			{"xz": Vector2(24, 58),  "r": 14.0}, # East Starlight Basin (flat!)
			{"xz": Vector2(-56, 58), "r": 18.0}, # Tier 1 Southwest Wing
			{"xz": Vector2(56, 58),  "r": 18.0}, # Tier 1 Southeast Wing
			{"xz": Vector2(0, 2),    "r": 24.0}, # Tier 2 Central Astral Courtyard
			{"xz": Vector2(-58, 2),  "r": 22.0}, # Tier 2 West Starlight Library Wing
			{"xz": Vector2(58, 2),   "r": 22.0}, # Tier 2 East Celestial Citadel Gate Wing
			{"xz": Vector2(0, -58),  "r": 34.0}, # Tier 3 Final Boss Dragon Summit
		],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#46356D"), "grass_b": Color("#5B478A"), "hill": Color("#38285C"),
			"road_a": Color("#CFC4E6"), "road_b": Color("#9F8EC4"), "bank": Color("#74639C"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#231347"), "sky_hor": Color("#9466B8"), "gnd_bot": Color("#382060"),
			"fog_col": Color("#6B4696"), "fog_dens": 0.0020, "amb": 0.88, "sun_energy": 1.38,
			"sun_col": Color("#FFF0CC"), "particle_col": Color("#FFE680"), "particle_fall": false
		},
		"lantern_color": Color("#FFD86B"),
		"trees": [
			{"path": "res://assets/models/env_ruins/pillar_decorated.gltf", "count": 48, "s_min": 1.25, "s_max": 1.75, "road_pad": 6.2},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",      "count": 28, "s_min": 1.25, "s_max": 1.65, "road_pad": 6.8},
			{"path": "res://assets/models/env_nature/birchtree_2.glb",      "count": 32, "s_min": 1.8,  "s_max": 2.6,  "road_pad": 6.5},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb",      "count": 42, "s_min": 1.05, "s_max": 1.38, "hug_road": true},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf", "count": 36, "s_min": 1.0,  "s_max": 1.35, "hug_road": true},
			{"path": "res://assets/models/env_nature/flowers.glb",              "count": 90, "s_min": 1.0,  "s_max": 1.5,  "hug_road": true},
			{"path": "res://assets/models/env_ruins/rubble_half.gltf",          "count": 35, "s_min": 0.45, "s_max": 0.85},
		],
		"props": [
			# Grand Celestial Monument crowning the North Summit behind Final Boss Dragon!
			{"path": "res://assets/models/env_town/Wonder_FirstAge_Level1.gltf", "xz": Vector2(0, -88),   "rot": 0.0,   "scale": 1.85},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf",  "xz": Vector2(-12, -80), "rot": 0.0,   "scale": 1.65},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf",  "xz": Vector2(12, -80),  "rot": 0.0,   "scale": 1.65},
			# Tier 2 West Astral Library & East Celestial Citadel Raid Gateway!
			{"path": "res://assets/models/env_town/Temple_FirstAge_Level1.gltf", "xz": Vector2(-72, 2),   "rot": 90.0,  "scale": 1.25, "collider": true},
			{"path": "res://assets/models/env_ruins/table_long.gltf",            "xz": Vector2(-60, -6),  "rot": 15.0,  "scale": 1.15},
			{"path": "res://assets/models/env_ruins/book_open.glb",              "xz": Vector2(-60, -6),  "rot": 15.0,  "scale": 0.95, "y_off": 0.95},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",           "xz": Vector2(88, 2),    "rot": -90.0, "scale": 1.95},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf",  "xz": Vector2(82, -5),   "rot": -90.0, "scale": 1.45},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf",  "xz": Vector2(82, 9),    "rot": -90.0, "scale": 1.45},
			# Tier 1 Sanctuary Outpost (Seraphina & Paladin Kael)
			{"path": "res://assets/models/env_ruins/table_long.gltf",            "xz": Vector2(-14, 78),  "rot": 20.0,  "scale": 1.12},
			{"path": "res://assets/models/env_ruins/book_open.glb",              "xz": Vector2(-14, 78),  "rot": 20.0,  "scale": 0.92, "y_off": 0.94},
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf",        "xz": Vector2(-16, 73),  "rot": -15.0, "scale": 1.10},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",           "xz": Vector2(0, 92),    "rot": 0.0,   "scale": 1.90},
		],
		"chests": [
			{"id": "as_mythic", "name": "Peti Kosmik Starlight Dragon", "xz": Vector2(-22, -68), "rarity": "legendary", "gold": 1200, "item": "potion_l", "qty": 5, "rot": 30.0},
			{"id": "as_lib",    "name": "Peti Pustaka Bintang Barat",   "xz": Vector2(-64, 14),  "rarity": "epic",      "gold": 780,  "item": "potion_l", "qty": 3, "rot": 45.0},
			{"id": "as_raid",   "name": "Peti Penjaga Gerbang Raid",    "xz": Vector2(72, -14),  "rarity": "epic",      "gold": 820,  "item": "potion_l", "qty": 3, "rot": -40.0},
		],
		"gather_nodes": [
			{"name": "Starlight Core",      "xz": Vector2(36, 12),   "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb", "scale": 1.7, "gold": 120},
			{"name": "Berlian Starlight",   "xz": Vector2(-36, 12),  "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb",    "scale": 1.7, "gold": 120},
			{"name": "Kristal Langit Barat","xz": Vector2(-46, 56),  "item": "potion_l", "model": "res://assets/models/items/gem_sapphire.glb",   "scale": 1.7, "gold": 110},
			{"name": "Inti Kosmik Timur",   "xz": Vector2(46, 56),   "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb", "scale": 1.7, "gold": 120},
			{"name": "Berlian Altar Naga",  "xz": Vector2(22, -68),  "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb",    "scale": 1.8, "gold": 150},
		],
		"campfires": [
			{"name": "Api Suci Astral",          "xz": Vector2(-10, 74)},
			{"name": "Api Suci Pelataran Tengah","xz": Vector2(14, 12)},
		],
		"signposts": [
			{"title": "Prasasti Puncak Langit", "xz": Vector2(10, 76), "msg": "Utara: Altar Celestial Starlight Dragon (Final Boss Lv.100) | Timur Tier 2: Celestial Citadel Raid (Lv.90)", "rot": 0.0},
		],
		"portals": [
			{"target": "StarlightRuins",   "label": "Starlight Ruins (Lv.55-82)",    "xz": Vector2(0, 90),  "tag": "default", "color": Color("#60A5FA"), "rot": 180.0},
			{"target": "CelestialCitadel", "label": "Celestial Citadel Raid (Lv.90)","xz": Vector2(84, 2),  "tag": "default", "color": Color("#FACC15"), "rot": 90.0},
		],
		"npcs": [
			{"name": "Seraphina",    "role": "Penjaga Altar Langit", "xz": Vector2(-11, 78.5), "rot": 25.0,  "model": "res://assets/models/npcs/npc_tower_wizard.glb", "line": "Selamat datang di pulau langit Astral Sanctum! Celestial Starlight Dragon menanti pahlawan terkuat di puncak utara."},
			{"name": "Paladin Kael", "role": "Ksatria Penjaga Raid", "xz": Vector2(11, 78.5),  "rot": -25.0, "model": "res://assets/models/npcs/npc_town_guard.glb",   "line": "Naiklah ke Tier 2 lalu belok timur bila kamu ingin menantang Raid Celestial Citadel!"},
		],
		# 18 Active Endgame Monsters across 4 Sanctum Wings + Final Boss Summit!
		"monsters": [
			# Tier 1 Southwest & Southeast Courtyard Wings (6 mobs)
			{"id": "bat_astral",    "xz": Vector2(-52, 54), "model": "res://assets/models/monsters/bat.glb",      "name": "Astral Wraith Bat"},
			{"id": "skeleton_lord", "xz": Vector2(-62, 64), "model": "res://assets/models/monsters/skeleton.glb", "name": "Ancient Ruin Lord"},
			{"id": "bat_astral",    "xz": Vector2(-42, 44), "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Seraph Bat"},
			{"id": "bat_astral",    "xz": Vector2(52, 54),  "model": "res://assets/models/monsters/bat.glb",      "name": "Astral Wraith Bat"},
			{"id": "skeleton_lord", "xz": Vector2(62, 64),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Ancient Ruin Lord"},
			{"id": "skeleton_lord", "xz": Vector2(44, 42),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Sanctum Templar"},
			# Tier 2 West Starlight Library & East Raid Gate Wings (7 mobs)
			{"id": "skeleton_lord", "xz": Vector2(-44, 4),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Library Warden"},
			{"id": "bat_astral",    "xz": Vector2(-56, -8), "model": "res://assets/models/monsters/bat.glb",      "name": "Astral Wraith Bat"},
			{"id": "skeleton_lord", "xz": Vector2(-36, -12),"model": "res://assets/models/monsters/skeleton.glb", "name": "Ancient Ruin Lord"},
			{"id": "skeleton_lord", "xz": Vector2(44, 4),   "model": "res://assets/models/monsters/skeleton.glb", "name": "Citadel Vanguard"},
			{"id": "bat_astral",    "xz": Vector2(58, -8),  "model": "res://assets/models/monsters/bat.glb",      "name": "Astral Wraith Bat"},
			{"id": "skeleton_lord", "xz": Vector2(66, 12),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Ancient Ruin Lord"},
			{"id": "bat_astral",    "xz": Vector2(22, -10), "model": "res://assets/models/monsters/bat.glb",      "name": "Astral Wraith Bat"},
			# Tier 3 Elevated Final Boss Summit (5 mobs including Final Boss Lv.100!)
			{"id": "skeleton_lord", "xz": Vector2(-18, -48),"model": "res://assets/models/monsters/skeleton.glb", "name": "Celestial Royal Guard"},
			{"id": "skeleton_lord", "xz": Vector2(18, -48), "model": "res://assets/models/monsters/skeleton.glb", "name": "Celestial Royal Guard"},
			{"id": "bat_astral",    "xz": Vector2(-16, -68),"model": "res://assets/models/monsters/bat.glb",      "name": "Dragon Familiar"},
			{"id": "bat_astral",    "xz": Vector2(16, -68), "model": "res://assets/models/monsters/bat.glb",      "name": "Dragon Familiar"},
			{"id": "dragon_boss",   "xz": Vector2(0, -58),  "model": "res://assets/models/monsters/dragon.glb",   "name": "Celestial Starlight Dragon (Lv.100)"},
		],
	}


static func _polish_suncoast_oasis(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 240x240m SUNNY TROPICAL BEACH & GOLDEN DESERT OASIS!
	# Endless Turquoise Ocean on South + Central Palm-Ringed Oasis Lagoon + Desert Caravan Bazaar + Ancient Stepped Sandstone Pyramid + 20 Monsters!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7099
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(110.0, 0.0), "r": 16.0}, # East -> SunnyHarbor Coastal Road
	]

	# 1) 360° Natural Boundaries:
	#    - SOUTH: Endless 680x680 Turquoise Tropical Ocean + Coastal Pier Railing + Flanking Sandstone Reefs!
	#    - NORTH, WEST, EAST: Smooth Sculpted Golden-Terracotta Desert Mesa Cliffs (18m-30m)!
	var pier_gaps: Array[Dictionary] = [
		{"xz": Vector2(0.0, 79.4), "r": 6.0},
		{"xz": Vector2(36.0, 79.4),"r": 6.0},
	]
	MapBoundaryBuilder.build_ocean_horizon(zone, -0.45, Color("#24E4F8"), Color("#1178B8"), "S", 83.0, 210.0, pier_gaps)
	MapBoundaryBuilder.build_cliff_ring(zone, 234.0, ["N", "W", "E"], Color("#C4834E"), Color("#E6BE7A"), 18.0, 30.0, 7071, gate_gaps)

	# 2) Outer Palm Groves & Desert Rocks hugging the sandstone mesa slopes + Oasis Lagoon shoreline palms & rocks!
	var palm1_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/desert/palmtree_1.glb")
	var palm2_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/desert/palmtree_2.glb")
	var palm3_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/desert/palmtree_3.glb")
	var drock_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/desert/rock_1.glb")
	var cflw_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/desert/cactusflower_1.glb")

	var detail_root: Node3D = Node3D.new()
	detail_root.name = "SuncoastOasisLandmarks"
	zone.add_child(detail_root)

	# Lush Palm Ring & Sandstone Boulders right around the Central Oasis Lagoon (center: (-10, -10), r = 18m)!
	var oasis_c: Vector2 = Vector2(-10.0, -10.0)
	if not palm1_ex.is_empty() and not drock_ex.is_empty():
		var op_xf: Array[Transform3D] = []
		var or_xf: Array[Transform3D] = []
		var of_xf: Array[Transform3D] = []
		var lp1: Transform3D = palm1_ex["xform"] as Transform3D
		var lr1: Transform3D = drock_ex["xform"] as Transform3D
		var lf1: Transform3D = cflw_ex["xform"] as Transform3D if not cflw_ex.is_empty() else Transform3D.IDENTITY
		for oi: int in range(28):
			var ang: float = float(oi) * TAU / 28.0
			var rr: float = rng.randf_range(18.5, 22.0)
			var ox: float = oasis_c.x + cos(ang) * rr
			var oz: float = oasis_c.y + sin(ang) * rr
			var py: float = _sample_height(ox, oz, cfg) - 0.12
			or_xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.1, 2.2)), Vector3(ox, py, oz)) * lr1)
			if oi % 2 == 0:
				var pr: float = rr + rng.randf_range(2.2, 4.5)
				var px: float = oasis_c.x + cos(ang) * pr
				var pz: float = oasis_c.y + sin(ang) * pr
				op_xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(2.2, 3.2)), Vector3(px, _sample_height(px, pz, cfg) - 0.1, pz)) * lp1)
			if not cflw_ex.is_empty() and oi % 2 == 1:
				of_xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.1, 1.6)), Vector3(ox + rng.randf_range(-1.5, 1.5), py + 0.05, oz + rng.randf_range(-1.5, 1.5))) * lf1)
		# Plus 24 Tropical Beach Palms lining the golden Southern Shoreline (z = 66..75)!
		for bi: int in range(24):
			var bx: float = lerpf(-94.0, 94.0, float(bi) / 23.0) + rng.randf_range(-2.0, 2.0)
			if absf(bx) < 8.0 or absf(bx - 36.0) < 8.0:
				continue
			var bz: float = rng.randf_range(66.0, 74.5)
			op_xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(2.4, 3.4)), Vector3(bx, _sample_height(bx, bz, cfg) - 0.1, bz)) * lp1)
		_add_multimesh_node(detail_root, "MM_OasisAndBeachPalms", palm1_ex["mesh"] as Mesh, op_xf)
		_add_multimesh_node(detail_root, "MM_OasisShoreRocks", drock_ex["mesh"] as Mesh, or_xf)
		if not of_xf.is_empty():
			_add_multimesh_node(detail_root, "MM_OasisFlowers", cflw_ex["mesh"] as Mesh, of_xf)
		zone.total_tree_instances += op_xf.size()
		zone.total_clutter_instances += or_xf.size() + of_xf.size()

	# 3) ANCIENT STEPPED SANDSTONE PYRAMID TEMPLE in Northwest Desert (center: (-68, -62)) — 4 Sandstone Tiers + Walkable Front Staircase!
	var pyr_root: Node3D = Node3D.new()
	pyr_root.name = "AncientSandstonePyramid"
	pyr_root.position = Vector3(-68.0, _sample_height(-68.0, -62.0, cfg), -62.0)
	detail_root.add_child(pyr_root)

	var sand_stone: StandardMaterial3D = StandardMaterial3D.new(); sand_stone.albedo_color = Color("#DFB97A"); sand_stone.roughness = 0.72
	var sand_trim: StandardMaterial3D = StandardMaterial3D.new(); sand_trim.albedo_color = Color("#C49654"); sand_trim.roughness = 0.68
	var gold_cap: StandardMaterial3D = StandardMaterial3D.new(); gold_cap.albedo_color = Color("#F5C84B"); gold_cap.metallic = 0.70; gold_cap.roughness = 0.28

	var tier_widths: Array[float] = [28.0, 21.0, 14.5, 8.5]
	var tier_h: float = 2.6
	for ti: int in range(4):
		var tw: float = tier_widths[ti]
		var tm: BoxMesh = BoxMesh.new(); tm.size = Vector3(tw, tier_h, tw); tm.material = sand_stone if ti % 2 == 0 else sand_trim
		var tmi: MeshInstance3D = MeshInstance3D.new(); tmi.mesh = tm; tmi.position = Vector3(0.0, (float(ti) + 0.5) * tier_h - 0.2, 0.0); pyr_root.add_child(tmi)
	# Golden Sun Capstone + Corner Brazier Pillars at base!
	var cap_m: CylinderMesh = CylinderMesh.new(); cap_m.radial_segments = 4; cap_m.top_radius = 0.2; cap_m.bottom_radius = 4.2; cap_m.height = 3.2; cap_m.material = gold_cap
	var cmi: MeshInstance3D = MeshInstance3D.new(); cmi.mesh = cap_m; cmi.position = Vector3(0.0, 4.0 * tier_h + 1.3, 0.0); cmi.rotation_degrees.y = 45.0; pyr_root.add_child(cmi)
	# Grand Front Pyramid Staircase on South face (z = +5 .. +17)
	for si: int in range(12):
		var cur_h: float = float(12 - si) * (4.0 * tier_h / 12.0)
		var sm: BoxMesh = BoxMesh.new(); sm.size = Vector3(6.2, cur_h, 1.25); sm.material = sand_stone if si % 2 == 0 else sand_trim
		var smi: MeshInstance3D = MeshInstance3D.new(); smi.mesh = sm; smi.position = Vector3(0.0, cur_h * 0.5 - 0.1, 4.2 + float(si) * 1.12); pyr_root.add_child(smi)

	# 4) TWO TROPICAL WOODEN BEACH PIERS extending from the Southern Promenade cleanly out over the Turquoise Sea!
	var wood_mat: StandardMaterial3D = StandardMaterial3D.new(); wood_mat.albedo_color = Color("#A87540"); wood_mat.roughness = 0.70
	var dark_w: StandardMaterial3D = StandardMaterial3D.new(); dark_w.albedo_color = Color("#6D4826"); dark_w.roughness = 0.76
	var warm_glow: StandardMaterial3D = StandardMaterial3D.new(); warm_glow.albedo_color = Color("#FFE699"); warm_glow.emission_enabled = true; warm_glow.emission = Color("#FFCA55"); warm_glow.emission_energy_multiplier = 2.4
	var p_orb: SphereMesh = SphereMesh.new(); p_orb.radius = 0.24; p_orb.height = 0.44; p_orb.material = warm_glow
	var piling: CylinderMesh = CylinderMesh.new(); piling.top_radius = 0.18; piling.bottom_radius = 0.22; piling.height = 2.8; piling.material = dark_w
	for pier_x: float in [0.0, 36.0]:
		var deck: BoxMesh = BoxMesh.new(); deck.size = Vector3(7.2, 0.32, 11.5); deck.material = wood_mat
		var dmi: MeshInstance3D = MeshInstance3D.new(); dmi.mesh = deck; dmi.position = Vector3(pier_x, 0.04, 78.2 + 5.75); detail_root.add_child(dmi)
		for sx: float in [-1.0, 1.0]:
			for pz_o: float in [2.4, 10.6]:
				var pil: MeshInstance3D = MeshInstance3D.new(); pil.mesh = piling; pil.position = Vector3(pier_x + sx * 3.1, -0.35, 78.2 + pz_o); detail_root.add_child(pil)
			var lp: MeshInstance3D = MeshInstance3D.new(); lp.mesh = piling; lp.position = Vector3(pier_x + sx * 3.1, 1.25, 78.2 + 10.6); detail_root.add_child(lp)
			var ob: MeshInstance3D = MeshInstance3D.new(); ob.mesh = p_orb; ob.position = Vector3(pier_x + sx * 3.1, 2.65, 78.2 + 10.6); detail_root.add_child(ob)

	# 5) East Desert Border Watchtowers framing the Portal Road to SunnyHarbor (106, 0)!
	for sz: float in [-8.0, 8.0]:
		_spawn_static_prop(zone, "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", Vector3(106.0, _sample_height(106.0, sz, cfg) - 0.1, sz), -90.0, 1.32, false)
		_spawn_static_prop(zone, "res://assets/models/env_town/town_banner_2017.glb", Vector3(100.0, _sample_height(100.0, sz * 0.6, cfg), sz * 0.6), -90.0, 1.22, false)


static func _cfg_suncoast_oasis() -> Dictionary:
	# 240x240m SUNNY TROPICAL COAST & DESERT OASIS (Turquoise Ocean South, Central Palm Oasis Lagoon, Caravan Bazaar w/ 2 NPCs, Sandstone Pyramid, 20 Monsters!)
	var r_main: PackedVector2Array = PackedVector2Array([
		Vector2(104, 0), Vector2(64, 10), Vector2(30, 22), Vector2(0, 26),
		Vector2(-32, 16), Vector2(-50, -14), Vector2(-64, -44)
	])
	var r_coast: PackedVector2Array = PackedVector2Array([
		Vector2(-68, 64), Vector2(-30, 68), Vector2(0, 72), Vector2(36, 72), Vector2(72, 62), Vector2(82, 24), Vector2(64, 10)
	])
	var r_north: PackedVector2Array = PackedVector2Array([
		Vector2(30, 22), Vector2(34, -18), Vector2(20, -56), Vector2(-24, -64), Vector2(-56, -48)
	])
	return {
		"size": 240.0, "seed": 7007, "hill_amp": 2.4, "rim_height": 7.5,
		"south_ocean": true, "south_ocean_z": 83.0,
		"custom_bounds": {"min_x": -104.0, "max_x": 104.0, "min_z": -104.0, "max_z": 78.2},
		"elev_tiers": [
			{"z_start": 78.5, "z_end": 86.5, "dh": -1.25}, # Smooth golden beach drop cleanly behind the stone coastal quay (z=79.4)!
		],
		"spawns": {"default": Vector3(92, 0, 2)},
		"roads": [
			{"pts": r_main,  "half_w": 4.0},
			{"pts": r_coast, "half_w": 3.8},
			{"pts": r_north, "half_w": 3.2},
		],
		"clearings": [
			{"xz": Vector2(92, 0),    "r": 14.0}, # East Coastal Gate from SunnyHarbor
			{"xz": Vector2(32, 24),   "r": 22.0}, # Desert Caravan Bazaar & Oasis Outpost
			{"xz": Vector2(-10, -10), "r": 24.0}, # Central Oasis Lagoon Basin
			{"xz": Vector2(-68, -62), "r": 26.0}, # Ancient Sandstone Pyramid Court
			{"xz": Vector2(0, 70),    "r": 22.0}, # South Tropical Beach Promenade
			{"xz": Vector2(36, 70),   "r": 18.0}, # South Fishing Pier & Port
			{"xz": Vector2(46, -50),  "r": 20.0}, # Northeast Cactus Dune Hunting Ground
			{"xz": Vector2(-68, 36),  "r": 20.0}, # Southwest Beach Dunes Hunting Ground
		],
		"water": {
			"kind": "pond", "center": Vector2(-10, -10), "radius": 17.5,
			"plane_size": Vector2(44.0, 44.0), "plane_pos": Vector3(-10.0, -0.35, -10.0),
			"shallow": Color("#2BE8FA"), "deep": Color("#1388BF")
		},
		"terrain_pal": {
			"grass_a": Color("#E4C782"), "grass_b": Color("#F0D89B"), "hill": Color("#C99E59"),
			"road_a": Color("#BD965E"), "road_b": Color("#9A7544"), "bank": Color("#F4E4B6"), "cobble": 0.0
		},
		"env": {
			"sky_top": Color("#2B98EE"), "sky_hor": Color("#D6F4FF"), "gnd_bot": Color("#D8B878"),
			"fog_col": Color("#E8DFC2"), "fog_dens": 0.0024, "amb": 0.88, "sun_energy": 1.50,
			"sun_col": Color("#FFF5D6"), "particle_col": Color("#FFE89E"), "particle_fall": false
		},
		"trees": [
			{"path": "res://assets/models/env_biomes/desert/palmtree_1.glb", "count": 96, "s_min": 1.9, "s_max": 3.0, "road_pad": 4.2},
			{"path": "res://assets/models/env_biomes/desert/palmtree_2.glb", "count": 82, "s_min": 1.9, "s_max": 2.9, "road_pad": 4.2},
			{"path": "res://assets/models/env_biomes/desert/palmtree_3.glb", "count": 64, "s_min": 1.8, "s_max": 2.8, "road_pad": 4.2},
			{"path": "res://assets/models/env_biomes/desert/cactus_2.glb",   "count": 72, "s_min": 1.4, "s_max": 2.4, "road_pad": 3.8},
		],
		"clutter": [
			{"path": "res://assets/models/env_biomes/desert/cactus_1.glb",       "count": 95,  "s_min": 0.9, "s_max": 1.6, "hug_road": true},
			{"path": "res://assets/models/env_biomes/desert/cactus_3.glb",       "count": 75,  "s_min": 1.0, "s_max": 1.7},
			{"path": "res://assets/models/env_biomes/desert/cactusflower_1.glb", "count": 115, "s_min": 0.95,"s_max": 1.5, "hug_road": true},
			{"path": "res://assets/models/env_biomes/desert/rock_1.glb",         "count": 75,  "s_min": 1.1, "s_max": 2.2},
			{"path": "res://assets/models/env_biomes/desert/rock_2.glb",         "count": 68,  "s_min": 1.1, "s_max": 2.0},
		],
		"props": [
			# Living Desert Caravan Bazaar & Oasis Village (x: 18..46, z: 14..36)
			{"path": "res://assets/models/env_town/Market_FirstAge_Level3.gltf",  "xz": Vector2(28, 28),   "rot": -25.0, "scale": 1.12},
			{"path": "res://assets/models/env_town/Market_SecondAge_Level2.gltf", "xz": Vector2(38, 22),   "rot": 15.0,  "scale": 1.10},
			{"path": "res://assets/models/env_town/Market_FirstAge_Level1.gltf",  "xz": Vector2(20, 32),   "rot": 10.0,  "scale": 1.06},
			{"path": "res://assets/models/env_town/Houses_FirstAge_1_Level1.gltf","xz": Vector2(44, 30),   "rot": -40.0, "scale": 1.12, "collider": true},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level1.gltf", "xz": Vector2(42, 14),   "rot": -15.0, "scale": 1.08, "collider": true},
			{"path": "res://assets/models/env_town/town_well.glb",                "xz": Vector2(24, 18),   "rot": 0.0,   "scale": 1.05},
			{"path": "res://assets/models/env_town/Barrel.gltf",                  "xz": Vector2(33, 25),   "rot": 0.0,   "scale": 1.05},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf",            "xz": Vector2(35, 24),   "rot": 20.0,  "scale": 1.05},
			# South Tropical Beach Port & Fisherman's Hut
			{"path": "res://assets/models/env_town/Port_FirstAge_Level1.gltf",    "xz": Vector2(36, 84.5), "rot": 180.0, "scale": 1.15, "flat_y": true, "y_off": 0.08},
			{"path": "res://assets/models/env_town/Houses_FirstAge_3_Level1.gltf","xz": Vector2(-18, 66),  "rot": 15.0,  "scale": 1.08, "collider": true},
			{"path": "res://assets/models/env_town/Barrel.gltf",                  "xz": Vector2(-12, 68),  "rot": 0.0,   "scale": 1.05},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf",            "xz": Vector2(28, 70),   "rot": -25.0, "scale": 1.05},
			# Ancient Pyramid Guardian Pillars
			{"path": "res://assets/models/env_ruins/pillar_decorated.gltf",       "xz": Vector2(-74, -44), "rot": 0.0,   "scale": 1.45},
			{"path": "res://assets/models/env_ruins/pillar_decorated.gltf",       "xz": Vector2(-62, -44), "rot": 0.0,   "scale": 1.45},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf",   "xz": Vector2(-72, -40), "rot": 0.0,   "scale": 1.30},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf",   "xz": Vector2(-64, -40), "rot": 0.0,   "scale": 1.30},
		],
		"chests": [
			{"id": "so_1", "name": "Peti Harta Piramida Pasir",  "xz": Vector2(-68, -42), "rarity": "epic", "gold": 280, "item": "potion_m", "qty": 3, "rot": 0.0},
			{"id": "so_2", "name": "Peti Dermaga Suncoast",      "xz": Vector2(-28, 70),  "rarity": "rare", "gold": 175, "item": "potion_m", "qty": 2, "rot": 25.0},
			{"id": "so_3", "name": "Peti Bukit Kaktus Timur",    "xz": Vector2(62, -62),  "rarity": "rare", "gold": 190, "item": "potion_m", "qty": 2, "rot": -40.0},
			{"id": "so_4", "name": "Peti Tepi Oase Utara",       "xz": Vector2(-10, -34), "rarity": "uncommon","gold":140,"item":"food_apple","qty":4,"rot":15.0},
		],
		"gather_nodes": [
			{"name": "Bunga Kaktus",       "xz": Vector2(-34, 14),  "item": "food_apple", "model": "res://assets/models/env_biomes/desert/cactusflower_1.glb", "scale": 1.4},
			{"name": "Batu Topaz Gurun",   "xz": Vector2(12, -32),  "item": "potion_m",   "model": "res://assets/models/items/gem_topaz.glb",                  "scale": 1.7, "gold": 40},
			{"name": "Jeruk Oase Segar",   "xz": Vector2(14, -4),   "item": "food_apple", "model": "res://assets/models/env_crops/orange_3.glb",               "scale": 1.05},
			{"name": "Semangka Pantai",    "xz": Vector2(-8, 66),   "item": "food_apple", "model": "res://assets/models/env_crops/watermelon_3.glb",           "scale": 1.3},
			{"name": "Batu Topaz Piramida","xz": Vector2(-52, -56), "item": "potion_m",   "model": "res://assets/models/items/gem_topaz.glb",                  "scale": 1.7, "gold": 45},
			{"name": "Bunga Gurun Timur",  "xz": Vector2(54, -22),  "item": "food_apple", "model": "res://assets/models/env_biomes/desert/cactusflower_1.glb", "scale": 1.4},
		],
		"campfires": [
			{"name": "Api Unggun Pasar Oase",  "xz": Vector2(26, 22)},
			{"name": "Api Unggun Pantai Tropis","xz": Vector2(-6, 68)},
		],
		"signposts": [
			{"title": "Penunjuk Suncoast Oasis", "xz": Vector2(72, 6), "msg": "Timur: Kota SunnyHarbor | Barat: Pasar Oase & Piramida Pasir | Selatan: Pantai Tropis & Dermaga", "rot": 0.0},
		],
		"portals": [
			{"target": "SunnyHarbor", "label": "Kota SunnyHarbor (Safe)", "xz": Vector2(102, 0), "tag": "default", "color": Color("#45D8FF"), "rot": 90.0},
		],
		"npcs": [
			{"name": "Zara",  "role": "Pedagang Pasar Oase",    "xz": Vector2(27, 25), "rot": -35.0, "model": "res://assets/models/npcs/npc_potion_merchant.glb", "line": "Selamat datang di Pasar Oase Suncoast! Nikmati angin laut selatan dan hati-hati di sekitar Piramida barat laut."},
			{"name": "Farid", "role": "Pemandu Karavan Gurun",  "xz": Vector2(35, 20), "rot": 25.0,  "model": "res://assets/models/npcs/npc_relic_trader.glb",    "line": "Konon ada peti harta kuno di depan tangga Piramida Batu Pasir — tapi dijaga kawanan Sand Spider & Desert Imp!"},
		],
		# 20 Active Desert & Tropical Coast Monsters across 5 spacious zones!
		"monsters": [
			# Zone 1: Central Oasis Rim (4 mobs)
			{"id": "frog_meadow", "xz": Vector2(-30, -4),  "model": "res://assets/models/monsters/puglin.glb", "name": "Oasis Puglin"},
			{"id": "slime_blue",  "xz": Vector2(12, -24),  "model": "res://assets/models/monsters/slime.glb",  "name": "Oasis Slime"},
			{"id": "frog_meadow", "xz": Vector2(-18, 14),  "model": "res://assets/models/monsters/frog.glb",   "name": "Lagoon Frog"},
			{"id": "slime_blue",  "xz": Vector2(-28, -26), "model": "res://assets/models/monsters/slime.glb",  "name": "Aqua Slime"},
			# Zone 2: Southwest Beach Dunes (4 mobs)
			{"id": "frog_meadow", "xz": Vector2(-58, 36),  "model": "res://assets/models/monsters/puglin.glb", "name": "Beach Puglin"},
			{"id": "rat_field",   "xz": Vector2(-74, 24),  "model": "res://assets/models/monsters/rat.glb",    "name": "Dune Rat"},
			{"id": "slime_blue",  "xz": Vector2(-46, 56),  "model": "res://assets/models/monsters/slime.glb",  "name": "Coast Slime"},
			{"id": "frog_meadow", "xz": Vector2(-66, 50),  "model": "res://assets/models/monsters/puglin.glb", "name": "Beach Puglin"},
			# Zone 3: Northeast Cactus Dunes (4 mobs)
			{"id": "rat_field",   "xz": Vector2(46, -44),  "model": "res://assets/models/monsters/spider.glb", "name": "Sand Spider"},
			{"id": "rat_field",   "xz": Vector2(62, -32),  "model": "res://assets/models/monsters/rat.glb",    "name": "Desert Rat"},
			{"id": "frog_meadow", "xz": Vector2(36, -64),  "model": "res://assets/models/monsters/imp.glb",    "name": "Sun Imp"},
			{"id": "rat_field",   "xz": Vector2(58, -58),  "model": "res://assets/models/monsters/spider.glb", "name": "Sand Spider"},
			# Zone 4: North Canyon Dunes (4 mobs)
			{"id": "rat_field",   "xz": Vector2(-4, -62),  "model": "res://assets/models/monsters/spider.glb", "name": "Sand Spider"},
			{"id": "frog_meadow", "xz": Vector2(-26, -72), "model": "res://assets/models/monsters/imp.glb",    "name": "Sun Imp"},
			{"id": "rat_field",   "xz": Vector2(18, -74),  "model": "res://assets/models/monsters/rat.glb",    "name": "Dune Rat"},
			{"id": "frog_meadow", "xz": Vector2(-44, -28), "model": "res://assets/models/monsters/puglin.glb", "name": "Dune Puglin"},
			# Zone 5: Northwest Ancient Pyramid Court (4 mobs)
			{"id": "rat_field",   "xz": Vector2(-60, -34), "model": "res://assets/models/monsters/spider.glb", "name": "Pyramid Spider"},
			{"id": "rat_field",   "xz": Vector2(-78, -36), "model": "res://assets/models/monsters/spider.glb", "name": "Pyramid Spider"},
			{"id": "frog_meadow", "xz": Vector2(-68, -28), "model": "res://assets/models/monsters/imp.glb",    "name": "Sandstone Imp"},
			{"id": "frog_meadow", "xz": Vector2(-50, -48), "model": "res://assets/models/monsters/imp.glb",    "name": "Tomb Guardian Imp"},
		],
	}

static func _polish_amber_grove(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 280x280m GRAND GOLDEN AUTUMN VALLEY:
	# Smooth crimson-ochre mountain ridges + 210 outer autumn pines/birches + Sunset River w/ 2 seamless bridges + Apple/Pumpkin Lumber Village + Sacred Maple Shrine + 24 Monsters!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8099
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(0.0, 128.0), "r": 16.0}, # South -> SunnyMeadow
	]

	# 1) 360° Smooth Golden-Crimson Autumn Mountain Cliffs (20m-34m)!
	MapBoundaryBuilder.build_cliff_ring(zone, 274.0, ["N", "S", "W", "E"], Color("#7A462E"), Color("#CC7A30"), 20.0, 34.0, 8081, gate_gaps)

	# 2) Dense Outer Autumn Forest Belt (210 towering autumn pines, birches & oaks hugging the cliffs!)
	var p_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/autumn/pinetree_autumn_1.glb")
	var b_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/autumn/birchtree_autumn_2.glb")
	var c_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/autumn/commontree_autumn_2.glb")
	if not p_ex.is_empty() and not b_ex.is_empty() and not c_ex.is_empty():
		var px: Array[Transform3D] = []; var bx: Array[Transform3D] = []; var cx: Array[Transform3D] = []
		var lp: Transform3D = p_ex["xform"] as Transform3D
		var lb: Transform3D = b_ex["xform"] as Transform3D
		var lc: Transform3D = c_ex["xform"] as Transform3D
		for i: int in range(210):
			var s_i: int = i % 4
			var x: float = 0.0; var z: float = 0.0
			if s_i == 0: x = rng.randf_range(-124.0, 124.0); z = rng.randf_range(-132.0, -116.0)
			elif s_i == 1:
				x = rng.randf_range(-124.0, 124.0); z = rng.randf_range(116.0, 132.0)
				if absf(x) < 15.0: continue
			elif s_i == 2: x = rng.randf_range(-132.0, -116.0); z = rng.randf_range(-122.0, 122.0)
			else: x = rng.randf_range(116.0, 132.0); z = rng.randf_range(-122.0, 122.0)
			var py: float = _sample_height(x, z, cfg) - 0.25
			var sc: float = rng.randf_range(2.8, 4.4)
			var xf: Transform3D = Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc), Vector3(x, py, z))
			if i % 3 == 0: px.append(xf * lp)
			elif i % 3 == 1: bx.append(xf * lb)
			else: cx.append(xf * lc)
		_add_multimesh_node(zone, "MM_AmberPerimeterPines", p_ex["mesh"] as Mesh, px)
		_add_multimesh_node(zone, "MM_AmberPerimeterBirches", b_ex["mesh"] as Mesh, bx)
		_add_multimesh_node(zone, "MM_AmberPerimeterOaks", c_ex["mesh"] as Mesh, cx)
		zone.total_tree_instances += px.size() + bx.size() + cx.size()

	# 3) Sunset Riverbank Dressing (mossy autumn boulders + autumn willows) + 2 Seamless Walkable Bridges at x=-54 & x=+54!
	var rock_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/autumn/rock_moss_1.glb")
	var wil_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/autumn/willow_autumn_1.glb")
	var water_cfg: Dictionary = cfg["water"]
	if not rock_ex.is_empty():
		var rx_f: Array[Transform3D] = []; var wx_f: Array[Transform3D] = []
		var lr: Transform3D = rock_ex["xform"] as Transform3D
		var lw: Transform3D = wil_ex["xform"] as Transform3D if not wil_ex.is_empty() else Transform3D.IDENTITY
		for step_i: int in range(-50, 51):
			var rx: float = float(step_i) * 2.5 + rng.randf_range(-0.5, 0.5)
			if absf(rx - (-54.0)) < 9.0 or absf(rx - 54.0) < 9.0:
				continue
			var rz_c: float = float(water_cfg["z"]) + sin(rx * 0.065) * float(water_cfg["bend"])
			for bs: float in [-1.0, 1.0]:
				var rz: float = rz_c + bs * rng.randf_range(4.8, 6.8)
				rx_f.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.1, 2.2)), Vector3(rx, _sample_height(rx, rz, cfg) - 0.12, rz)) * lr)
			if not wil_ex.is_empty() and step_i % 6 == 0:
				var sw: float = 1.0 if step_i % 12 == 0 else -1.0
				var wz: float = rz_c + sw * rng.randf_range(8.2, 11.2)
				wx_f.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(2.4, 3.4)), Vector3(rx, _sample_height(rx, wz, cfg) - 0.10, wz)) * lw)
		_add_multimesh_node(zone, "MM_AmberRiverRocks", rock_ex["mesh"] as Mesh, rx_f)
		if not wx_f.is_empty():
			_add_multimesh_node(zone, "MM_AmberRiverWillows", wil_ex["mesh"] as Mesh, wx_f)
			zone.total_tree_instances += wx_f.size()
		zone.total_clutter_instances += rx_f.size()

	for bx_c: Vector2 in [Vector2(-54.0, -4.96), Vector2(54.0, -15.04)]:
		_build_bridge_walkway_and_abutments(zone, Vector3(bx_c.x, -0.26, bx_c.y), 2.45)

	# 4) Harvest Pumpkin & Apple Orchard Patch around the Southwest Autumn Village (x: -74..-36, z: 58..82) + Cozy Wooden Fence!
	var pump_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_crops/pumpkin_crop.glb")
	var apple_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_crops/apple_crop.glb")
	if not pump_ex.is_empty():
		var pm_xf: Array[Transform3D] = []
		var lp_m: Transform3D = pump_ex["xform"] as Transform3D
		for gx: int in range(8):
			for gz: int in range(6):
				var px: float = -72.0 + float(gx) * 3.0 + rng.randf_range(-0.4, 0.4)
				var pz: float = 62.0 + float(gz) * 2.8 + rng.randf_range(-0.4, 0.4)
				pm_xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.1, 1.65)), Vector3(px, _sample_height(px, pz, cfg) - 0.03, pz)) * lp_m)
		_add_multimesh_node(zone, "MM_AmberOrchardPumpkins", pump_ex["mesh"] as Mesh, pm_xf)
		zone.total_clutter_instances += pm_xf.size()
	if not apple_ex.is_empty():
		var ap_xf: Array[Transform3D] = []
		var la_m: Transform3D = apple_ex["xform"] as Transform3D
		for i: int in range(16):
			var ax: float = -46.0 + float(i % 4) * 4.0 + rng.randf_range(-0.4, 0.4)
			var az: float = 64.0 + float(i / 4) * 4.0 + rng.randf_range(-0.4, 0.4)
			ap_xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.8, 2.4)), Vector3(ax, _sample_height(ax, az, cfg) - 0.05, az)) * la_m)
		_add_multimesh_node(zone, "MM_AmberAppleOrchard", apple_ex["mesh"] as Mesh, ap_xf)
		zone.total_clutter_instances += ap_xf.size()

	# 5) SACRED GIANT AUTUMN TREE SHRINE in North Clearing (center: (0, -82)) — Mossy Stone Dais, 10 Pillars, Golden Lanterns & Colossal Sacred Tree!
	var shrine_root: Node3D = Node3D.new()
	shrine_root.name = "SacredAutumnShrine"
	zone.add_child(shrine_root)
	var sy: float = _sample_height(0.0, -82.0, cfg)
	var stone_m: StandardMaterial3D = StandardMaterial3D.new(); stone_m.albedo_color = Color("#9B866E"); stone_m.roughness = 0.76
	var dais_m: CylinderMesh = CylinderMesh.new(); dais_m.radial_segments = 28; dais_m.top_radius = 18.0; dais_m.bottom_radius = 19.5; dais_m.height = 0.55; dais_m.material = stone_m
	var dmi: MeshInstance3D = MeshInstance3D.new(); dmi.mesh = dais_m; dmi.position = Vector3(0.0, sy + 0.22, -82.0); shrine_root.add_child(dmi)
	# Colossal Sacred Autumn Maple Tree crowning the center of the shrine!
	_spawn_static_prop(zone, "res://assets/models/env_biomes/autumn/commontree_autumn_1.glb", Vector3(0.0, sy + 0.45, -82.0), 15.0, 5.2, false)
	for ai: int in range(10):
		var ang: float = float(ai) * TAU / 10.0
		var ax: float = cos(ang) * 20.5
		var az: float = -82.0 + sin(ang) * 20.5
		if absf(ax) < 6.0 and az > -82.0:
			continue
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf" if ai % 2 == 0 else "res://assets/models/env_ruins/pillar.gltf", Vector3(ax, _sample_height(ax, az, cfg) - 0.1, az), rad_to_deg(-ang), 1.48, false)
	for bx_b: float in [-7.5, 7.5]:
		_spawn_static_prop(zone, "res://assets/models/env_ruins/banner_red.gltf", Vector3(bx_b, _sample_height(bx_b, -64.0, cfg), -64.0), 0.0, 1.45, false)
	var shrine_light: OmniLight3D = OmniLight3D.new()
	shrine_light.position = Vector3(0.0, sy + 10.0, -82.0)
	shrine_light.light_color = Color("#FFBF66")
	shrine_light.light_energy = 2.6
	shrine_light.omni_range = 34.0
	shrine_root.add_child(shrine_light)


static func _cfg_amber_grove() -> Dictionary:
	# 280x280m GRAND GOLDEN AUTUMN VALLEY (2 Bridges over Sunset River, Orchard Lumber Village w/ 2 NPCs, Sacred Maple Shrine, 24 Active Monsters!)
	var r_main: PackedVector2Array = PackedVector2Array([
		Vector2(0, 118), Vector2(0, 84), Vector2(-18, 52), Vector2(-54, 24),
		Vector2(-54, -5), Vector2(-54, -52), Vector2(0, -64), Vector2(0, -82)
	])
	var r_east_loop: PackedVector2Array = PackedVector2Array([
		Vector2(0, 84), Vector2(44, 58), Vector2(54, 22), Vector2(54, -15),
		Vector2(54, -54), Vector2(0, -64)
	])
	var r_village: PackedVector2Array = PackedVector2Array([
		Vector2(-18, 52), Vector2(-44, 52), Vector2(-68, 46), Vector2(-54, 24)
	])
	return {
		"size": 280.0, "seed": 8008, "hill_amp": 2.6, "rim_height": 8.5,
		"custom_bounds": {"min_x": -120.0, "max_x": 120.0, "min_z": -120.0, "max_z": 120.0},
		"spawns": {"default": Vector3(0, 0, 106)},
		"roads": [
			{"pts": r_main,      "half_w": 4.0},
			{"pts": r_east_loop, "half_w": 3.8},
			{"pts": r_village,   "half_w": 3.2},
		],
		"clearings": [
			{"xz": Vector2(0, 102),   "r": 16.0}, # South Arrival from SunnyMeadow
			{"xz": Vector2(-50, 58),  "r": 26.0}, # Southwest Autumn Orchard & Lumber Village
			{"xz": Vector2(-58, -56), "r": 24.0}, # Hunting Zone 2: Northwest Maple Glade
			{"xz": Vector2(64, -56),  "r": 24.0}, # Hunting Zone 3: Northeast Golden Pine Ridge
			{"xz": Vector2(64, 54),   "r": 24.0}, # Hunting Zone 4: Southeast Crimson Hollow
			{"xz": Vector2(0, -82),   "r": 26.0}, # Hunting Zone 5: Sacred Giant Maple Shrine
		],
		"water": {
			"kind": "river_z", "z": -10.0, "bend": 14.0, "half_w": 4.5,
			"plane_size": Vector2(280.0, 46.0), "plane_pos": Vector3(0.0, -0.35, -10.0),
			"shallow": Color("#48BBD6"), "deep": Color("#1E6484")
		},
		"bridge_crossings": [
			{"xz": Vector2(-54.0, -4.96),  "inner_z": 3.6, "bank_z": 5.3, "half_w": 3.6, "outer_w": 8.2, "bank_y": 0.06},
			{"xz": Vector2(54.0, -15.04),  "inner_z": 3.6, "bank_z": 5.3, "half_w": 3.6, "outer_w": 8.2, "bank_y": 0.06},
		],
		"terrain_pal": {
			"grass_a": Color("#AA6A2C"), "grass_b": Color("#CC8738"), "hill": Color("#8B4F22"),
			"road_a": Color("#D8B47A"), "road_b": Color("#AC844E"), "bank": Color("#CBA060"), "cobble": 0.0
		},
		"env": {
			"sky_top": Color("#C26436"), "sky_hor": Color("#FFC282"), "gnd_bot": Color("#8D5124"),
			"fog_col": Color("#E8A76B"), "fog_dens": 0.0024, "amb": 0.84, "sun_energy": 1.38,
			"sun_col": Color("#FFD89E"), "particle_col": Color("#FF9436"), "particle_fall": true
		},
		"lantern_color": Color("#FFC466"),
		"trees": [
			{"path": "res://assets/models/env_biomes/autumn/commontree_autumn_1.glb", "count": 135, "s_min": 2.1, "s_max": 3.5, "road_pad": 4.6},
			{"path": "res://assets/models/env_biomes/autumn/commontree_autumn_2.glb", "count": 110, "s_min": 2.1, "s_max": 3.4, "road_pad": 4.6},
			{"path": "res://assets/models/env_biomes/autumn/birchtree_autumn_1.glb",  "count": 110, "s_min": 2.0, "s_max": 3.2, "road_pad": 4.4},
			{"path": "res://assets/models/env_biomes/autumn/pinetree_autumn_2.glb",   "count": 95,  "s_min": 2.1, "s_max": 3.5, "road_pad": 4.8},
			{"path": "res://assets/models/env_biomes/autumn/willow_autumn_1.glb",     "count": 55,  "s_min": 2.0, "s_max": 3.1, "road_pad": 4.8},
		],
		"clutter": [
			{"path": "res://assets/models/env_biomes/autumn/rock_moss_1.glb",    "count": 95,  "s_min": 1.0, "s_max": 1.9, "hug_road": true},
			{"path": "res://assets/models/env_biomes/autumn/treestump_moss.glb", "count": 85,  "s_min": 1.0, "s_max": 1.7},
			{"path": "res://assets/models/env_nature/bushberries_1.glb",         "count": 95,  "s_min": 0.85,"s_max": 1.4},
			{"path": "res://assets/models/env_nature/mushroom_3.glb",            "count": 115, "s_min": 1.3, "s_max": 2.3, "hug_road": true},
			{"path": "res://assets/models/env_nature/flowers.glb",               "count": 110, "s_min": 1.0, "s_max": 1.5, "hug_road": true},
		],
		"props": [
			# Two Seamless Walkable Bridges over the Sunset River!
			{"path": "res://assets/models/env_town/town_bridge.glb",      "xz": Vector2(-54.0, -4.96), "rot": 90.0, "scale": 2.45, "flat_y": true, "y_off": -0.26},
			{"path": "res://assets/models/env_town/town_bridge.glb",      "xz": Vector2(54.0, -15.04), "rot": 90.0, "scale": 2.45, "flat_y": true, "y_off": -0.26},
			# Living Southwest Autumn Orchard & Lumber Village
			{"path": "res://assets/models/env_town/Windmill_FirstAge.gltf",       "xz": Vector2(-62, 50), "rot": 20.0,  "scale": 1.28, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_2_Level1.gltf","xz": Vector2(-46, 46), "rot": 10.0,  "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_1_Level1.gltf","xz":Vector2(-32, 54), "rot": -25.0, "scale": 1.16, "collider": true},
			{"path": "res://assets/models/env_town/Farm_SecondAge_Level1.gltf",   "xz": Vector2(-56, 58), "rot": 15.0,  "scale": 1.12, "collider": true},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level2.gltf", "xz": Vector2(-72, 42), "rot": 50.0,  "scale": 1.12, "collider": true},
			{"path": "res://assets/models/env_town/town_well.glb",                "xz": Vector2(-42, 54), "rot": 0.0,   "scale": 1.06},
			{"path": "res://assets/models/env_town/Barrel.gltf",                  "xz": Vector2(-50, 49), "rot": 0.0,   "scale": 1.06},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf",            "xz": Vector2(-52, 48), "rot": 20.0,  "scale": 1.06},
			# East Woodsman Rest Cabin
			{"path": "res://assets/models/env_town/Houses_FirstAge_1_Level1.gltf","xz": Vector2(68, 22),  "rot": -45.0, "scale": 1.14, "collider": true},
			{"path": "res://assets/models/env_town/Barrel.gltf",                  "xz": Vector2(63, 20),  "rot": 0.0,   "scale": 1.05},
			# South Border Gate Banners
			{"path": "res://assets/models/env_town/town_banner_2017.glb",         "xz": Vector2(-6.5, 112),"rot": 180.0,"scale": 1.25},
			{"path": "res://assets/models/env_town/town_banner_2017.glb",         "xz": Vector2(6.5, 112), "rot": 180.0,"scale": 1.25},
		],
		"chests": [
			{"id": "ag_1", "name": "Peti Kuil Maple Suci",    "xz": Vector2(14, -90),  "rarity": "epic", "gold": 360, "item": "potion_m", "qty": 3, "rot": -25.0},
			{"id": "ag_2", "name": "Peti Hutan Gugur Barat",  "xz": Vector2(-84, -64), "rarity": "rare", "gold": 280, "item": "potion_m", "qty": 3, "rot": 35.0},
			{"id": "ag_3", "name": "Peti Puncak Pinus Timur", "xz": Vector2(86, -68),  "rarity": "epic", "gold": 340, "item": "potion_l", "qty": 2, "rot": -40.0},
			{"id": "ag_4", "name": "Peti Kebun Labu Selatan", "xz": Vector2(-78, 76),  "rarity": "rare", "gold": 240, "item": "food_apple","qty": 5, "rot": 15.0},
		],
		"gather_nodes": [
			{"name": "Batu Ruby Gugur",   "xz": Vector2(36, -34),  "item": "potion_m",   "model": "res://assets/models/items/gem_ruby.glb",     "scale": 1.7, "gold": 50},
			{"name": "Apel Musim Gugur",  "xz": Vector2(-38, 66),  "item": "food_apple", "model": "res://assets/models/env_crops/apple_crop.glb","scale": 1.9},
			{"name": "Labu Senja Besar",  "xz": Vector2(-60, 68),  "item": "food_apple", "model": "res://assets/models/env_crops/pumpkin_crop.glb","scale": 1.35},
			{"name": "Ruby Lembah Barat", "xz": Vector2(-62, -40), "item": "potion_m",   "model": "res://assets/models/items/gem_ruby.glb",     "scale": 1.7, "gold": 55},
			{"name": "Jamur Gugur Emas",  "xz": Vector2(56, 42),   "item": "potion_m",   "model": "res://assets/models/env_nature/mushroom_3.glb","scale": 2.4, "gold": 35},
			{"name": "Starlight Stone",   "xz": Vector2(-16, -72), "item": "potion_m",   "model": "res://assets/models/items/starlight_stone.glb","scale": 1.6,"gold": 60},
			{"name": "Beri Merah Gugur",  "xz": Vector2(22, 66),   "item": "food_apple", "model": "res://assets/models/env_nature/bushberries_1.glb","scale": 0.9},
			{"name": "Ruby Bukit Timur",  "xz": Vector2(76, -42),  "item": "potion_m",   "model": "res://assets/models/items/gem_ruby.glb",     "scale": 1.7, "gold": 55},
		],
		"campfires": [
			{"name": "Api Unggun Desa Kebun Gugur", "xz": Vector2(-38, 50)},
			{"name": "Api Unggun Pos Rimba Timur",  "xz": Vector2(62, 24)},
			{"name": "Api Unggun Jalan Kuil Utara", "xz": Vector2(-14, -56)},
		],
		"signposts": [
			{"title": "Peta Amber Grove", "xz": Vector2(7, 94), "msg": "Barat: Desa Kebun Apel & Labu | Utara (2 Jembatan): Kuil Pohon Maple Suci | Selatan: SunnyMeadow", "rot": 0.0},
		],
		"portals": [
			{"target": "SunnyMeadow", "label": "Sunny Meadow (Lv.10-25)", "xz": Vector2(0, 116), "tag": "default", "color": Color("#86EFAC"), "rot": 180.0},
		],
		"npcs": [
			{"name": "Thorn",    "role": "Penjaga Hutan Gugur", "xz": Vector2(-7, 96),   "rot": 25.0,  "model": "res://assets/models/npcs/npc_arena_captain.glb", "line": "Lembah Amber Grove luas dan indah, tapi Fire Imp & Amber Puglin semakin agresif dekat Kuil Maple di utara!"},
			{"name": "Bramwell", "role": "Petani Apel & Labu",  "xz": Vector2(-44, 51),  "rot": -20.0, "model": "res://assets/models/npcs/npc_village_elder.glb", "line": "Panen apel dan labu musim gugur kami melimpah! Beristirahatlah di api unggun desa sebelum menyeberangi jembatan."},
		],
		# 24 Active Autumn Valley Monsters across 5 spacious hunting sectors!
		"monsters": [
			# Zone 1: Southwest Forest Perimeter (4 mobs)
			{"id": "snake_green",   "xz": Vector2(-84, 34),  "model": "res://assets/models/monsters/imp.glb",    "name": "Fire Imp"},
			{"id": "spider_shroom", "xz": Vector2(-76, 16),  "model": "res://assets/models/monsters/puglin.glb", "name": "Amber Puglin"},
			{"id": "snake_green",   "xz": Vector2(-34, 28),  "model": "res://assets/models/monsters/imp.glb",    "name": "Fire Imp"},
			{"id": "wasp_giant",    "xz": Vector2(-16, 22),  "model": "res://assets/models/monsters/wasp.glb",   "name": "Autumn Hornet"},
			# Zone 2: Southeast Crimson Hollow (5 mobs)
			{"id": "snake_green",   "xz": Vector2(46, 56),   "model": "res://assets/models/monsters/imp.glb",    "name": "Fire Imp"},
			{"id": "spider_shroom", "xz": Vector2(68, 62),   "model": "res://assets/models/monsters/puglin.glb", "name": "Amber Puglin"},
			{"id": "wasp_giant",    "xz": Vector2(78, 44),   "model": "res://assets/models/monsters/wasp.glb",   "name": "Autumn Hornet"},
			{"id": "snake_green",   "xz": Vector2(36, 40),   "model": "res://assets/models/monsters/imp.glb",    "name": "Fire Imp"},
			{"id": "spider_shroom", "xz": Vector2(82, 68),   "model": "res://assets/models/monsters/puglin.glb", "name": "Crimson Puglin"},
			# Zone 3: Northwest Maple Glade (5 mobs)
			{"id": "spider_shroom", "xz": Vector2(-62, -46), "model": "res://assets/models/monsters/puglin.glb", "name": "Amber Puglin"},
			{"id": "snake_green",   "xz": Vector2(-78, -56), "model": "res://assets/models/monsters/imp.glb",    "name": "Fire Imp"},
			{"id": "wasp_giant",    "xz": Vector2(-46, -68), "model": "res://assets/models/monsters/wasp.glb",   "name": "Autumn Hornet"},
			{"id": "snake_green",   "xz": Vector2(-32, -40), "model": "res://assets/models/monsters/imp.glb",    "name": "Fire Imp"},
			{"id": "spider_shroom", "xz": Vector2(-72, -32), "model": "res://assets/models/monsters/puglin.glb", "name": "Maple Puglin"},
			# Zone 4: Northeast Golden Pine Ridge (5 mobs)
			{"id": "snake_green",   "xz": Vector2(60, -48),  "model": "res://assets/models/monsters/imp.glb",    "name": "Fire Imp"},
			{"id": "wasp_giant",    "xz": Vector2(78, -58),  "model": "res://assets/models/monsters/wasp.glb",   "name": "Autumn Hornet"},
			{"id": "spider_shroom", "xz": Vector2(52, -72),  "model": "res://assets/models/monsters/puglin.glb", "name": "Amber Puglin"},
			{"id": "snake_green",   "xz": Vector2(36, -46),  "model": "res://assets/models/monsters/imp.glb",    "name": "Fire Imp"},
			{"id": "wasp_giant",    "xz": Vector2(84, -36),  "model": "res://assets/models/monsters/wasp.glb",   "name": "Autumn Hornet"},
			# Zone 5: North Sacred Giant Maple Shrine (5 mobs)
			{"id": "snake_green",   "xz": Vector2(-14, -76), "model": "res://assets/models/monsters/imp.glb",    "name": "Shrine Fire Imp"},
			{"id": "snake_green",   "xz": Vector2(14, -76),  "model": "res://assets/models/monsters/imp.glb",    "name": "Shrine Fire Imp"},
			{"id": "spider_shroom", "xz": Vector2(-12, -92), "model": "res://assets/models/monsters/puglin.glb", "name": "Guardian Puglin"},
			{"id": "spider_shroom", "xz": Vector2(12, -92),  "model": "res://assets/models/monsters/puglin.glb", "name": "Guardian Puglin"},
			{"id": "wasp_giant",    "xz": Vector2(0, -82),   "model": "res://assets/models/monsters/imp.glb",    "name": "Elder Fire Imp (Elite)"},
		],
	}


static func _polish_frostpeak_pass(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 280x280m GRAND GLACIAL MOUNTAIN PASS:
	# Towering Snow-Capped Alpine Peaks 360° + 210 Snow Pines + Frozen Glacier Lake + East Snow Watch Fort w/ 2 NPCs + Elevated North Ice Temple Plateau + 24 Monsters!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9099
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(128.0, 0.0), "r": 16.0}, # East -> StarlightRuins
	]

	# 1) 360° Towering Snow-Capped Glacial Peaks (24m-38m smooth alpine cliffs!)
	MapBoundaryBuilder.build_cliff_ring(zone, 274.0, ["N", "S", "W", "E"], Color("#6C86A8"), Color("#EFF7FF"), 24.0, 38.0, 9091, gate_gaps)

	# 2) Dense Outer Snow-Laden Pine Forest hugging the alpine slopes (210 giant snow pines!)
	var p1_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/snow/pinetree_snow_1.glb")
	var p2_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/snow/pinetree_snow_2.glb")
	if not p1_ex.is_empty() and not p2_ex.is_empty():
		var px1: Array[Transform3D] = []; var px2: Array[Transform3D] = []
		var l1: Transform3D = p1_ex["xform"] as Transform3D
		var l2: Transform3D = p2_ex["xform"] as Transform3D
		for i: int in range(210):
			var s_i: int = i % 4
			var x: float = 0.0; var z: float = 0.0
			if s_i == 0: x = rng.randf_range(-124.0, 124.0); z = rng.randf_range(-132.0, -116.0)
			elif s_i == 1: x = rng.randf_range(-124.0, 124.0); z = rng.randf_range(116.0, 132.0)
			elif s_i == 2: x = rng.randf_range(-132.0, -116.0); z = rng.randf_range(-122.0, 122.0)
			else:
				x = rng.randf_range(116.0, 132.0); z = rng.randf_range(-122.0, 122.0)
				if absf(z) < 15.0: continue
			var py: float = _sample_height(x, z, cfg) - 0.25
			var sc: float = rng.randf_range(2.8, 4.5)
			var xf: Transform3D = Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc), Vector3(x, py, z))
			if i % 2 == 0: px1.append(xf * l1)
			else: px2.append(xf * l2)
		_add_multimesh_node(zone, "MM_FrostPerimeterPines1", p1_ex["mesh"] as Mesh, px1)
		_add_multimesh_node(zone, "MM_FrostPerimeterPines2", p2_ex["mesh"] as Mesh, px2)
		zone.total_tree_instances += px1.size() + px2.size()

	var root: Node3D = Node3D.new()
	root.name = "FrostpeakArchitecture"
	zone.add_child(root)

	# 3) GLACIAL LAKE SHORELINE (center: (-42, 42), r = 22m) — Snowy Boulders + Cozy Wooden Snow Jetty!
	var srock_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_biomes/snow/rock_snow_1.glb")
	if not srock_ex.is_empty():
		var sr_xf: Array[Transform3D] = []
		var lsr: Transform3D = srock_ex["xform"] as Transform3D
		for i: int in range(32):
			var ang: float = float(i) * TAU / 32.0
			if ang > -0.35 and ang < 0.35:
				continue # Keep East lakeside dock landing clear!
			var rr: float = rng.randf_range(22.5, 25.5)
			var rx: float = -42.0 + cos(ang) * rr
			var rz: float = 42.0 + sin(ang) * rr
			sr_xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.4, 2.6)), Vector3(rx, _sample_height(rx, rz, cfg) - 0.14, rz)) * lsr)
		_add_multimesh_node(root, "MM_GlacierLakeRocks", srock_ex["mesh"] as Mesh, sr_xf)
		zone.total_clutter_instances += sr_xf.size()

	var wood_m: StandardMaterial3D = StandardMaterial3D.new(); wood_m.albedo_color = Color("#7A5D46"); wood_m.roughness = 0.76
	var warm_glow: StandardMaterial3D = StandardMaterial3D.new(); warm_glow.albedo_color = Color("#FFE3A3"); warm_glow.emission_enabled = true; warm_glow.emission = Color("#FFB84D"); warm_glow.emission_energy_multiplier = 2.4
	var orb_m: SphereMesh = SphereMesh.new(); orb_m.radius = 0.24; orb_m.height = 0.44; orb_m.material = warm_glow
	var jetty_m: BoxMesh = BoxMesh.new(); jetty_m.size = Vector3(8.5, 0.30, 4.2); jetty_m.material = wood_m
	var jmi: MeshInstance3D = MeshInstance3D.new(); jmi.mesh = jetty_m; jmi.position = Vector3(-19.5, 0.04, 42.0); root.add_child(jmi)

	# 4) GRAND SNOW-STONE STAIRCASE ascending to the Elevated North Glacier Plateau (z = -24 .. -38, y = 0.0 -> +3.2m)!
	var stone_m: StandardMaterial3D = StandardMaterial3D.new(); stone_m.albedo_color = Color("#9CB2CC"); stone_m.roughness = 0.65
	var frost_m: StandardMaterial3D = StandardMaterial3D.new(); frost_m.albedo_color = Color("#DCEBFF"); frost_m.roughness = 0.56
	var stair_w: float = 16.0
	var n_st: int = 12
	var dz_s: float = 14.0 / float(n_st)
	var dy_s: float = 3.2 / float(n_st)
	for si: int in range(n_st):
		var sz: float = -24.0 - (float(si) + 0.5) * dz_s
		var sy: float = float(si + 1) * dy_s
		var sm: BoxMesh = BoxMesh.new(); sm.size = Vector3(stair_w, 0.30, dz_s + 0.28); sm.material = frost_m if si % 2 == 0 else stone_m
		var smi: MeshInstance3D = MeshInstance3D.new(); smi.mesh = sm; smi.position = Vector3(-4.0, sy - 0.14, sz); root.add_child(smi)
	for sx: float in [-1.0, 1.0]:
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(-4.0 + sx * 9.5, -0.1, -23.0), 0.0, 1.80, false)
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(-4.0 + sx * 9.5, 3.1, -39.0), 0.0, 1.80, false)
		_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(-4.0 + sx * 8.2, 0.0, -23.0), 0.0, 1.25, false)
		var om1: MeshInstance3D = MeshInstance3D.new(); om1.mesh = orb_m; om1.position = Vector3(-4.0 + sx * 8.2, 2.35, -23.0); root.add_child(om1)
		_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(-4.0 + sx * 8.2, 3.2, -39.0), 0.0, 1.25, false)
		var om2: MeshInstance3D = MeshInstance3D.new(); om2.mesh = orb_m; om2.position = Vector3(-4.0 + sx * 8.2, 5.55, -39.0); root.add_child(om2)

	# 5) ANCIENT ICE TEMPLE SANCTUARY on North Glacier Plateau (center: (-4, -84), y = +3.2m)!
	var ty: float = 3.2
	var ice_glow: StandardMaterial3D = StandardMaterial3D.new()
	ice_glow.albedo_color = Color("#9BE8FF"); ice_glow.emission_enabled = true; ice_glow.emission = Color("#5ECFFF"); ice_glow.emission_energy_multiplier = 0.85
	var dais_m: CylinderMesh = CylinderMesh.new(); dais_m.radial_segments = 32; dais_m.top_radius = 22.0; dais_m.bottom_radius = 23.5; dais_m.height = 0.55; dais_m.material = stone_m
	var dmi: MeshInstance3D = MeshInstance3D.new(); dmi.mesh = dais_m; dmi.position = Vector3(-4.0, ty + 0.24, -84.0); root.add_child(dmi)
	var disc_m: CylinderMesh = CylinderMesh.new(); disc_m.radial_segments = 32; disc_m.top_radius = 8.5; disc_m.bottom_radius = 8.5; disc_m.height = 0.06; disc_m.material = ice_glow
	var dsc_mi: MeshInstance3D = MeshInstance3D.new(); dsc_mi.mesh = disc_m; dsc_mi.position = Vector3(-4.0, ty + 0.56, -84.0); root.add_child(dsc_mi)
	for ai: int in range(12):
		var ang: float = float(ai) * TAU / 12.0
		var ax: float = -4.0 + cos(ang) * 24.0
		var az: float = -84.0 + sin(ang) * 24.0
		if absf(ax + 4.0) < 7.5 and az > -84.0:
			continue
		_spawn_static_prop(zone, "res://assets/models/env_ruins/wall_arched.gltf" if ai % 2 == 0 else "res://assets/models/env_ruins/wall_cracked.gltf", Vector3(ax, ty - 0.1, az), rad_to_deg(-ang) + 90.0, 1.68, false)
		if ai % 2 == 0:
			_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(-4.0 + cos(ang) * 19.5, ty + 0.45, -84.0 + sin(ang) * 19.5), 0.0, 1.25, false)
			var fl: MeshInstance3D = MeshInstance3D.new(); fl.mesh = orb_m; fl.position = Vector3(-4.0 + cos(ang) * 19.5, ty + 2.8, -84.0 + sin(ang) * 19.5); root.add_child(fl)

	# Tasteful Pale Ice Crystal Accents around the Ice Temple & Glacier Lake
	var crys_m: CylinderMesh = CylinderMesh.new(); crys_m.radial_segments = 6; crys_m.top_radius = 0.08; crys_m.bottom_radius = 0.72; crys_m.height = 1.0; crys_m.material = ice_glow
	var c_xf: Array[Transform3D] = []
	for cp: Vector2 in [Vector2(-30, -84), Vector2(22, -84), Vector2(-64, 42), Vector2(-42, 66), Vector2(-78, -56), Vector2(68, -60)]:
		var py: float = _sample_height(cp.x, cp.y, cfg)
		for k: int in range(2):
			var ch: float = rng.randf_range(2.6, 5.2)
			var cb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, rng.randf_range(-0.30, 0.30)).scaled(Vector3(0.95, ch, 0.95))
			c_xf.append(Transform3D(cb, Vector3(cp.x + rng.randf_range(-2.0, 2.0), py + ch * 0.40, cp.y + rng.randf_range(-2.0, 2.0))))
	_add_multimesh_node(root, "MM_GlacialIceCrystals", crys_m, c_xf)

	# Warm contrasting lantern lights at East Snow Fort, Glacier Dock & North Ice Temple!
	for ld in [[Vector3(64, 6.0, -4), Color("#FFD996"), 2.2, 30.0], [Vector3(-4, 11.0, -84), Color("#B8E8FF"), 2.4, 34.0]]:
		var ol: OmniLight3D = OmniLight3D.new(); ol.position = ld[0]; ol.light_color = ld[1]; ol.light_energy = float(ld[2]); ol.omni_range = float(ld[3]); root.add_child(ol)


static func _cfg_frostpeak_pass() -> Dictionary:
	# 280x280m GRAND GLACIAL MOUNTAIN PASS (East Snow Fort w/ 2 NPCs, Frozen Glacier Lake, Stepped North Ice Temple Plateau, 24 Active Monsters!)
	var r_main: PackedVector2Array = PackedVector2Array([
		Vector2(118, 0), Vector2(68, -4), Vector2(24, 4), Vector2(-4, 0), Vector2(-56, -4), Vector2(-94, 4)
	])
	var r_north: PackedVector2Array = PackedVector2Array([
		Vector2(-4, 0), Vector2(-4, -24), Vector2(-4, -44), Vector2(-4, -84)
	])
	var r_south_lake: PackedVector2Array = PackedVector2Array([
		Vector2(68, -4), Vector2(46, 42), Vector2(10, 48), Vector2(-14, 42), Vector2(-4, 0)
	])
	var r_high_ew: PackedVector2Array = PackedVector2Array([
		Vector2(-72, -56), Vector2(-36, -54), Vector2(-4, -52), Vector2(36, -54), Vector2(72, -56)
	])
	return {
		"size": 280.0, "seed": 9009, "hill_amp": 2.8, "rim_height": 9.0,
		"custom_bounds": {"min_x": -120.0, "max_x": 120.0, "min_z": -120.0, "max_z": 120.0},
		"elev_tiers": [
			{"z_start": -24.0, "z_end": -38.0, "dh": 3.2}, # Elevated North Glacier Temple Plateau (+3.2m)!
		],
		"spawns": {"default": Vector3(104, 0, 0)},
		"roads": [
			{"pts": r_main,       "half_w": 4.2},
			{"pts": r_north,      "half_w": 4.5},
			{"pts": r_south_lake, "half_w": 3.4},
			{"pts": r_high_ew,    "half_w": 3.4},
		],
		"clearings": [
			{"xz": Vector2(104, 0),   "r": 14.0}, # East Portal from StarlightRuins
			{"xz": Vector2(66, -4),   "r": 24.0}, # East Snow Watch Fort & Dwarf Forge
			{"xz": Vector2(-42, 42),  "r": 28.0}, # Southwest Frozen Glacier Lake Basin
			{"xz": Vector2(36, 56),   "r": 22.0}, # Hunting Zone 1: Southeast Snowy Pines
			{"xz": Vector2(-78, 4),   "r": 24.0}, # Hunting Zone 2: West Frost Pass
			{"xz": Vector2(-68, -58), "r": 24.0}, # Hunting Zone 3: Northwest Glacier Ridge
			{"xz": Vector2(68, -58),  "r": 24.0}, # Hunting Zone 4: Northeast Ice Cavern Slope
			{"xz": Vector2(-4, -84),  "r": 30.0}, # Hunting Zone 5: Elevated North Ice Temple
		],
		"water": {
			"kind": "pond", "center": Vector2(-42, 42), "radius": 22.0,
			"plane_size": Vector2(46.0, 46.0), "plane_pos": Vector3(-42.0, -0.35, 42.0),
			"shallow": Color("#78E8FF"), "deep": Color("#206BA6")
		},
		"terrain_pal": {
			"grass_a": Color("#DAE8F6"), "grass_b": Color("#F0F8FF"), "hill": Color("#A9C0DA"),
			"road_a": Color("#8FA4BE"), "road_b": Color("#6E829E"), "bank": Color("#C6DAF0"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#4E82BE"), "sky_hor": Color("#D6EAFC"), "gnd_bot": Color("#B8CCE2"),
			"fog_col": Color("#D6E9FA"), "fog_dens": 0.0028, "amb": 0.88, "sun_energy": 1.32,
			"sun_col": Color("#F2F9FF"), "particle_col": Color("#FFFFFF"), "particle_fall": true
		},
		"lantern_color": Color("#FFD680"),
		"trees": [
			{"path": "res://assets/models/env_biomes/snow/pinetree_snow_1.glb",   "count": 145, "s_min": 2.1, "s_max": 3.6, "road_pad": 4.6},
			{"path": "res://assets/models/env_biomes/snow/pinetree_snow_2.glb",   "count": 120, "s_min": 2.1, "s_max": 3.5, "road_pad": 4.6},
			{"path": "res://assets/models/env_biomes/snow/birchtree_snow_1.glb",  "count": 85,  "s_min": 1.9, "s_max": 3.0, "road_pad": 4.4},
			{"path": "res://assets/models/env_biomes/snow/commontree_snow_1.glb", "count": 70,  "s_min": 2.0, "s_max": 3.2, "road_pad": 4.6},
		],
		"clutter": [
			{"path": "res://assets/models/env_biomes/snow/bush_snow_1.glb",    "count": 110, "s_min": 0.85, "s_max": 1.4, "hug_road": true},
			{"path": "res://assets/models/env_biomes/snow/rock_snow_1.glb",    "count": 95,  "s_min": 1.1,  "s_max": 2.2},
			{"path": "res://assets/models/env_biomes/snow/rock_snow_2.glb",    "count": 85,  "s_min": 1.0,  "s_max": 1.9},
			{"path": "res://assets/models/env_biomes/snow/woodlog_snow.glb",   "count": 55,  "s_min": 1.0,  "s_max": 1.6, "hug_road": true},
			{"path": "res://assets/models/env_biomes/snow/treestump_snow.glb", "count": 50,  "s_min": 1.0,  "s_max": 1.6},
		],
		"props": [
			# East Snow Watch Fort & Dwarf Forge Village (x: 54..84, z: -22..+20)
			{"path": "res://assets/models/env_town/Barracks_FirstAge_Level2.gltf",  "xz": Vector2(68, -18), "rot": 0.0,   "scale": 1.24, "collider": true},
			{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf","xz": Vector2(84, -12), "rot": -90.0, "scale": 1.32, "collider": true},
			{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf","xz": Vector2(84, 10),  "rot": -90.0, "scale": 1.32, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_1_Level1.gltf", "xz": Vector2(56, -14), "rot": 25.0,  "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_2_Level1.gltf", "xz": Vector2(60, 14),  "rot": -25.0, "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Storage_FirstAge_Level2.gltf",   "xz": Vector2(74, 14),  "rot": -45.0, "scale": 1.12, "collider": true},
			{"path": "res://assets/models/env_town/Barrel.gltf",                    "xz": Vector2(64, -10), "rot": 0.0,   "scale": 1.06},
			{"path": "res://assets/models/env_town/Crate_Stack1.gltf",              "xz": Vector2(62, -9),  "rot": 20.0,  "scale": 1.06},
			{"path": "res://assets/models/env_town/town_banner_2017.glb",           "xz": Vector2(106, -6), "rot": -90.0, "scale": 1.28},
			{"path": "res://assets/models/env_town/town_banner_2017.glb",           "xz": Vector2(106, 6),  "rot": -90.0, "scale": 1.28},
			# Western Frost Pass Lookout Cabin
			{"path": "res://assets/models/env_town/Houses_FirstAge_2_Level1.gltf",  "xz": Vector2(-86, 16), "rot": 40.0,  "scale": 1.14, "collider": true},
			{"path": "res://assets/models/env_town/Barrel.gltf",                    "xz": Vector2(-81, 13), "rot": 0.0,   "scale": 1.05},
			# Ice Temple Banners
			{"path": "res://assets/models/env_ruins/banner_shield_blue.gltf",       "xz": Vector2(-12, -62),"rot": 0.0,   "scale": 1.45},
			{"path": "res://assets/models/env_ruins/banner_shield_blue.gltf",       "xz": Vector2(4, -62),  "rot": 0.0,   "scale": 1.45},
		],
		"chests": [
			{"id": "fp_1", "name": "Peti Legendaris Kuil Es",  "xz": Vector2(-4, -96),  "rarity": "legendary", "gold": 580, "item": "potion_l", "qty": 3, "rot": 0.0},
			{"id": "fp_2", "name": "Peti Gletser Barat Laut",  "xz": Vector2(-84, -64), "rarity": "epic",      "gold": 440, "item": "potion_l", "qty": 2, "rot": 35.0},
			{"id": "fp_3", "name": "Peti Danau Beku Selatan",  "xz": Vector2(-42, 74),  "rarity": "epic",      "gold": 420, "item": "potion_l", "qty": 2, "rot": 15.0},
			{"id": "fp_4", "name": "Peti Puncak Salju Timur",  "xz": Vector2(84, -66),  "rarity": "epic",      "gold": 460, "item": "potion_l", "qty": 2, "rot": -40.0},
		],
		"gather_nodes": [
			{"name": "Kristal Safir Es",      "xz": Vector2(-14, 16),  "item": "potion_l", "model": "res://assets/models/items/gem_sapphire.glb",    "scale": 1.7, "gold": 65},
			{"name": "Berlian Gletser",       "xz": Vector2(-62, -52), "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb",     "scale": 1.7, "gold": 75},
			{"name": "Starlight Stone Salju", "xz": Vector2(58, -54),  "item": "potion_l", "model": "res://assets/models/items/starlight_stone.glb", "scale": 1.7, "gold": 65},
			{"name": "Kristal Danau Es",      "xz": Vector2(-14, 52),  "item": "potion_l", "model": "res://assets/models/items/gem_sapphire.glb",    "scale": 1.7, "gold": 65},
			{"name": "Inti Bintang Beku",     "xz": Vector2(14, -76),  "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb",  "scale": 1.6, "gold": 80},
			{"name": "Kristal Lereng Barat",  "xz": Vector2(-78, -14), "item": "potion_l", "model": "res://assets/models/items/gem_sapphire.glb",    "scale": 1.7, "gold": 65},
			{"name": "Berlian Selatan",       "xz": Vector2(44, 62),   "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb",     "scale": 1.7, "gold": 75},
		],
		"campfires": [
			{"name": "Api Unggun Benteng Salju",  "xz": Vector2(64, -8)},
			{"name": "Perapian Tepi Danau Beku",  "xz": Vector2(-12, 38)},
			{"name": "Perapian Tangga Kuil Es",   "xz": Vector2(10, -46)},
		],
		"signposts": [
			{"title": "Penunjuk Frostpeak Pass", "xz": Vector2(92, -6), "msg": "Timur: Starlight Ruins | Barat: Danau Gletser & Jalur Salju | Utara: Tangga Dataran Tinggi Kuil Es!", "rot": 0.0},
		],
		"portals": [
			{"target": "StarlightRuins", "label": "Starlight Ruins (Lv.55-82)", "xz": Vector2(116, 0), "tag": "default", "color": Color("#818CF8"), "rot": 90.0},
		],
		"npcs": [
			{"name": "Dain",  "role": "Pandai Besi Kurcaci",  "xz": Vector2(62, -12), "rot": -35.0, "model": "res://assets/models/npcs/npc_dwarf_smith.glb", "line": "Udara Frostpeak membekukan baja biasa, namun Starlight Stone tetap bersinar terang di bengkel kami!"},
			{"name": "Freya", "role": "Komandan Pos Salju",   "xz": Vector2(70, 4),   "rot": -60.0, "model": "res://assets/models/npcs/npc_town_guard.glb",  "line": "Naiki tangga batu utara menuju Kuil Es Gletser jika kamu cukup kuat menghadapi Frost Warden!"},
		],
		# 24 Active Glacial & Frost Monsters across 5 spacious alpine zones!
		"monsters": [
			# Zone 1: Southeast Snowy Pines (5 mobs)
			{"id": "skeleton_guard", "xz": Vector2(36, 48),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Frost Skeleton"},
			{"id": "bat_star",       "xz": Vector2(54, 62),  "model": "res://assets/models/monsters/bat.glb",      "name": "Ice Wing Bat"},
			{"id": "skeleton_guard", "xz": Vector2(22, 62),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Snow Soldier"},
			{"id": "bat_star",       "xz": Vector2(64, 42),  "model": "res://assets/models/monsters/bat.glb",      "name": "Blizzard Bat"},
			{"id": "skeleton_guard", "xz": Vector2(10, 32),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Frost Skeleton"},
			# Zone 2: Southwest Frozen Lake Perimeter (4 mobs)
			{"id": "bat_star",       "xz": Vector2(-16, 62), "model": "res://assets/models/monsters/bat.glb",      "name": "Ice Wing Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-72, 46), "model": "res://assets/models/monsters/skeleton.glb", "name": "Glacier Guard"},
			{"id": "bat_star",       "xz": Vector2(-62, 68), "model": "res://assets/models/monsters/bat.glb",      "name": "Ice Wing Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-42, 70), "model": "res://assets/models/monsters/skeleton.glb", "name": "Frozen Skeleton"},
			# Zone 3: West Frost Pass (5 mobs)
			{"id": "skeleton_guard", "xz": Vector2(-66, 2),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Frost Skeleton"},
			{"id": "bat_star",       "xz": Vector2(-82, -10),"model": "res://assets/models/monsters/bat.glb",      "name": "Ice Wing Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-46, -12),"model": "res://assets/models/monsters/skeleton.glb", "name": "Frost Warden"},
			{"id": "bat_star",       "xz": Vector2(-92, 6),  "model": "res://assets/models/monsters/bat.glb",      "name": "Blizzard Bat"},
			{"id": "skeleton_guard", "xz": Vector2(-28, 12), "model": "res://assets/models/monsters/skeleton.glb", "name": "Frost Skeleton"},
			# Zone 4: North Plateau — West & East Ridges (5 mobs)
			{"id": "skeleton_guard", "xz": Vector2(-62, -56),"model": "res://assets/models/monsters/skeleton.glb", "name": "Frost Warden"},
			{"id": "bat_star",       "xz": Vector2(-76, -68),"model": "res://assets/models/monsters/bat.glb",      "name": "Glacier Bat"},
			{"id": "skeleton_guard", "xz": Vector2(58, -56), "model": "res://assets/models/monsters/skeleton.glb", "name": "Frost Warden"},
			{"id": "bat_star",       "xz": Vector2(74, -66), "model": "res://assets/models/monsters/bat.glb",      "name": "Blizzard Bat"},
			{"id": "skeleton_guard", "xz": Vector2(36, -54), "model": "res://assets/models/monsters/skeleton.glb", "name": "Ice Sentinel"},
			# Zone 5: Elevated North Ice Temple Sanctuary (5 mobs)
			{"id": "skeleton_guard", "xz": Vector2(-18, -76),"model": "res://assets/models/monsters/skeleton.glb", "name": "Ice Temple Warden"},
			{"id": "skeleton_guard", "xz": Vector2(10, -76), "model": "res://assets/models/monsters/skeleton.glb", "name": "Ice Temple Warden"},
			{"id": "bat_star",       "xz": Vector2(-14, -92),"model": "res://assets/models/monsters/bat.glb",      "name": "Frost Herald"},
			{"id": "bat_star",       "xz": Vector2(6, -92),  "model": "res://assets/models/monsters/bat.glb",      "name": "Frost Herald"},
			{"id": "skeleton_lord",  "xz": Vector2(-4, -84), "model": "res://assets/models/monsters/skeleton.glb", "name": "Frostpeak Sovereign (Elite)"},
		],
	}

static func _polish_slime_cavern(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 220x220m ENCLOSED SUBTERRANEAN AQUA CRYSTAL CAVERN DUNGEON!
	# Full 360° high cavern rock walls + glowing aqua stalagmites & crystal clusters + Central Underground Lake + Aqua King Slime Throne Chamber!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1019

	# 1) 360° Enclosed Subterranean Cavern Rock Rim (22m-28m tall dark aqua-slate cavern walls!)
	MapBoundaryBuilder.build_cavern_walls(zone, 214.0, Color("#243D4F"), Color("#182C3B"), 22.0, 1011)

	var root: Node3D = Node3D.new()
	root.name = "SlimeCavernDetails"
	zone.add_child(root)

	# 2) Tasteful Glowing Aqua Crystal Clusters & Cavern Boulders ringing the Underground Lake (center: (0, -8), r = 21m) & Cavern Perimeter!
	var crys_mat: StandardMaterial3D = StandardMaterial3D.new()
	crys_mat.albedo_color = Color("#5CE6FF")
	crys_mat.emission_enabled = true
	crys_mat.emission = Color("#2EC8F0")
	crys_mat.emission_energy_multiplier = 0.78
	crys_mat.roughness = 0.28
	var crys_m: CylinderMesh = CylinderMesh.new(); crys_m.radial_segments = 6; crys_m.top_radius = 0.08; crys_m.bottom_radius = 0.85; crys_m.height = 1.0; crys_m.material = crys_mat

	var crys_xf: Array[Transform3D] = []
	var lake_c: Vector2 = Vector2(0.0, -8.0)
	for i: int in range(18):
		var ang: float = float(i) * TAU / 18.0
		var rr: float = rng.randf_range(22.5, 25.0)
		var cx: float = lake_c.x + cos(ang) * rr
		var cz: float = lake_c.y + sin(ang) * rr
		var py: float = _sample_height(cx, cz, cfg)
		for k: int in range(2):
			var ch: float = rng.randf_range(2.2, 4.6)
			var cb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, rng.randf_range(-0.32, 0.32)).scaled(Vector3(0.85, ch, 0.85))
			crys_xf.append(Transform3D(cb, Vector3(cx + rng.randf_range(-1.5, 1.5), py + ch * 0.40, cz + rng.randf_range(-1.5, 1.5))))
	# Plus 24 Perimeter Cavern Crystal Formations lighting the outer cavern walls softly
	for ci: int in range(24):
		var ang: float = float(ci) * TAU / 24.0
		var px: float = cos(ang) * 92.0
		var pz: float = sin(ang) * 92.0
		var py: float = _sample_height(px, pz, cfg)
		var ch: float = rng.randf_range(4.5, 8.5)
		var cb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, rng.randf_range(-0.30, 0.30)).scaled(Vector3(1.15, ch, 1.15))
		crys_xf.append(Transform3D(cb, Vector3(px, py + ch * 0.40, pz)))
	_add_multimesh_node(root, "MM_CavernAquaCrystals", crys_m, crys_xf)

	# Lake shoreline cavern rocks
	var rock_ex: Dictionary = _extract_mesh_and_xform("res://assets/models/env_nature/rock_2.glb")
	if not rock_ex.is_empty():
		var rx_f: Array[Transform3D] = []
		var lr: Transform3D = rock_ex["xform"] as Transform3D
		for i: int in range(30):
			var ang: float = float(i) * TAU / 30.0
			var rr: float = rng.randf_range(21.5, 24.5)
			var rx: float = lake_c.x + cos(ang) * rr
			var rz: float = lake_c.y + sin(ang) * rr
			rx_f.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.2, 2.5)), Vector3(rx, _sample_height(rx, rz, cfg) - 0.14, rz)) * lr)
		_add_multimesh_node(root, "MM_CavernLakeRocks", rock_ex["mesh"] as Mesh, rx_f)
		zone.total_clutter_instances += rx_f.size()

	# 3) AQUA KING SLIME BOSS THRONE CHAMBER (North: (0, -68)) — Flush Stone Floor + Wide Open Heroic Entrance + Glowing Aqua Rune Pool!
	var by: float = _sample_height(0.0, -68.0, cfg)
	var stone_m: StandardMaterial3D = StandardMaterial3D.new(); stone_m.albedo_color = Color("#46647A"); stone_m.roughness = 0.72
	var rune_soft: StandardMaterial3D = StandardMaterial3D.new()
	rune_soft.albedo_color = Color("#6CE6FF"); rune_soft.emission_enabled = true; rune_soft.emission = Color("#36C4EE"); rune_soft.emission_energy_multiplier = 0.62; rune_soft.roughness = 0.32
	var dais_m: CylinderMesh = CylinderMesh.new(); dais_m.radial_segments = 32; dais_m.top_radius = 20.0; dais_m.bottom_radius = 20.6; dais_m.height = 0.10; dais_m.material = stone_m
	var dmi: MeshInstance3D = MeshInstance3D.new(); dmi.mesh = dais_m; dmi.position = Vector3(0.0, by + 0.03, -68.0); root.add_child(dmi)
	var rune_m: CylinderMesh = CylinderMesh.new(); rune_m.radial_segments = 32; rune_m.top_radius = 7.2; rune_m.bottom_radius = 7.2; rune_m.height = 0.04; rune_m.material = rune_soft
	var rmi: MeshInstance3D = MeshInstance3D.new(); rmi.mesh = rune_m; rmi.position = Vector3(0.0, by + 0.09, -68.0); root.add_child(rmi)

	for ai: int in range(12):
		var ang: float = float(ai) * TAU / 12.0
		var ax: float = cos(ang) * 22.0
		var az: float = -68.0 + sin(ang) * 22.0
		if absf(ax) < 13.5 and az > -68.0:
			continue
		_spawn_static_prop(zone, "res://assets/models/env_ruins/wall_arched.gltf" if ai % 2 == 0 else "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(ax, by - 0.1, az), rad_to_deg(-ang) + 90.0, 1.55, false)
	for sx: float in [-1.0, 1.0]:
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(sx * 12.2, by - 0.1, -48.5), 0.0, 1.78, false)

	# Cavern Chamber Lighting (cool aqua crystal bounce + warm entrance torches)
	for ld in [
		[Vector3(0, 7.0, 72),   Color("#FFD996"), 2.1, 28.0],
		[Vector3(-54, 7.5, 4),  Color("#6CE6FF"), 2.2, 32.0],
		[Vector3(54, 7.5, 4),   Color("#6CE6FF"), 2.2, 32.0],
		[Vector3(0, 10.0, -8),  Color("#76EEFF"), 2.5, 36.0],
		[Vector3(0, 11.0, -68), Color("#6CE6FF"), 2.8, 36.0],
	]:
		var ol: OmniLight3D = OmniLight3D.new(); ol.position = ld[0]; ol.light_color = ld[1]; ol.light_energy = float(ld[2]); ol.omni_range = float(ld[3]); root.add_child(ol)


static func _cfg_slime_cavern() -> Dictionary:
	# 220x220m ENCLOSED AQUA CRYSTAL CAVERN DUNGEON (Central Underground Lake, West & East Slime Halls, North Aqua King Slime Chamber, 18 Monsters!)
	var r_south: PackedVector2Array = PackedVector2Array([Vector2(0, 88), Vector2(0, 52), Vector2(0, 26)])
	var r_west: PackedVector2Array = PackedVector2Array([Vector2(0, 26), Vector2(-46, 22), Vector2(-56, -8), Vector2(-44, -42), Vector2(0, -48)])
	var r_east: PackedVector2Array = PackedVector2Array([Vector2(0, 26), Vector2(46, 22), Vector2(56, -8), Vector2(44, -42), Vector2(0, -48)])
	var r_boss: PackedVector2Array = PackedVector2Array([Vector2(0, -48), Vector2(0, -68)])
	return {
		"size": 220.0, "seed": 1010, "hill_amp": 1.4, "rim_height": 9.0, "is_ruins": true,
		"custom_bounds": {"min_x": -94.0, "max_x": 94.0, "min_z": -94.0, "max_z": 94.0},
		"spawns": {"default": Vector3(0, 0, 78)},
		"roads": [
			{"pts": r_south, "half_w": 4.8},
			{"pts": r_west,  "half_w": 4.2},
			{"pts": r_east,  "half_w": 4.2},
			{"pts": r_boss,  "half_w": 5.0},
		],
		"clearings": [
			{"xz": Vector2(0, 76),   "r": 18.0}, # Entrance Cavern Hall
			{"xz": Vector2(0, -8),   "r": 27.0}, # Central Underground Crystal Lake
			{"xz": Vector2(-56, -8), "r": 22.0}, # West Slime Breeding Hall
			{"xz": Vector2(56, -8),  "r": 22.0}, # East Crimson Slime Hall
			{"xz": Vector2(0, -68),  "r": 26.0}, # North Aqua King Slime Boss Chamber
		],
		"water": {
			"kind": "pond", "center": Vector2(0, -8), "radius": 21.0,
			"plane_size": Vector2(44.0, 44.0), "plane_pos": Vector3(0.0, -0.35, -8.0),
			"shallow": Color("#42E6FF"), "deep": Color("#136FA4")
		},
		"terrain_pal": {
			"grass_a": Color("#1E394B"), "grass_b": Color("#2C4F66"), "hill": Color("#172C3B"),
			"road_a": Color("#5D7D96"), "road_b": Color("#405B70"), "bank": Color("#306480"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#133045"), "sky_hor": Color("#2A6082"), "gnd_bot": Color("#183447"),
			"fog_col": Color("#24526E"), "fog_dens": 0.0040, "amb": 0.90, "sun_energy": 1.22,
			"sun_col": Color("#CCF6FF"), "particle_col": Color("#74EEFF"), "particle_fall": false
		},
		"lantern_color": Color("#4CE6FF"),
		"trees": [
			{"path": "res://assets/models/env_ruins/wall.gltf",         "count": 36, "s_min": 1.15, "s_max": 1.55, "road_pad": 6.5},
			{"path": "res://assets/models/env_ruins/pillar.gltf",       "count": 42, "s_min": 1.1,  "s_max": 1.55, "road_pad": 5.8},
			{"path": "res://assets/models/env_nature/mushroom_2.glb",   "count": 38, "s_min": 4.2,  "s_max": 7.5,  "road_pad": 5.5},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/banner_blue.gltf",  "count": 36, "s_min": 0.95, "s_max": 1.3,  "hug_road": true},
			{"path": "res://assets/models/env_ruins/rubble_half.gltf",  "count": 55, "s_min": 0.5,  "s_max": 1.0},
			{"path": "res://assets/models/env_ruins/torch.gltf",        "count": 40, "s_min": 1.05, "s_max": 1.3,  "hug_road": true},
			{"path": "res://assets/models/env_nature/mushroom_4.glb",   "count": 65, "s_min": 1.4,  "s_max": 2.4,  "hug_road": true},
		],
		"props": [
			{"path": "res://assets/models/env_ruins/wall_doorway.gltf",         "xz": Vector2(0, 90),    "rot": 0.0,   "scale": 1.85},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(0, -48),   "rot": 0.0,   "scale": 1.75},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(-46, 22),  "rot": 90.0,  "scale": 1.60},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(46, 22),   "rot": 90.0,  "scale": 1.60},
			{"path": "res://assets/models/env_ruins/floor_tile_big_grate.gltf", "xz": Vector2(0, 38),    "rot": 0.0,   "scale": 1.50},
			{"path": "res://assets/models/env_ruins/floor_tile_big_grate.gltf", "xz": Vector2(-56, -8),  "rot": 0.0,   "scale": 1.50},
			{"path": "res://assets/models/env_ruins/floor_tile_big_grate.gltf", "xz": Vector2(56, -8),   "rot": 0.0,   "scale": 1.50},
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf",       "xz": Vector2(-12, 74),  "rot": 20.0,  "scale": 1.12},
			{"path": "res://assets/models/env_ruins/barrel_large.gltf",         "xz": Vector2(-10, 70),  "rot": 0.0,   "scale": 1.08},
			{"path": "res://assets/models/env_ruins/banner_shield_blue.gltf",   "xz": Vector2(-8, -50),  "rot": 0.0,   "scale": 1.45},
			{"path": "res://assets/models/env_ruins/banner_shield_blue.gltf",   "xz": Vector2(8, -50),   "rot": 0.0,   "scale": 1.45},
		],
		"chests": [
			{"id": "sc_boss", "name": "Peti Dungeon Aqua King Slime", "xz": Vector2(14, -76),  "rarity": "epic", "gold": 360, "item": "potion_m", "qty": 3, "rot": -30.0},
			{"id": "sc_west", "name": "Peti Gua Barat",               "xz": Vector2(-72, -14), "rarity": "rare", "gold": 240, "item": "potion_m", "qty": 2, "rot": 40.0},
			{"id": "sc_east", "name": "Peti Kristal Timur",           "xz": Vector2(72, -14),  "rarity": "rare", "gold": 250, "item": "potion_m", "qty": 2, "rot": -40.0},
		],
		"gather_nodes": [
			{"name": "Inti Slime Kristal",   "xz": Vector2(-16, 48),  "item": "potion_m", "model": "res://assets/models/items/starlight_stone.glb", "scale": 1.6, "gold": 40},
			{"name": "Kristal Safir Gua",    "xz": Vector2(-54, 10),  "item": "potion_m", "model": "res://assets/models/items/gem_sapphire.glb",    "scale": 1.7, "gold": 50},
			{"name": "Kristal Gua Timur",    "xz": Vector2(54, 10),   "item": "potion_m", "model": "res://assets/models/items/gem_sapphire.glb",    "scale": 1.7, "gold": 50},
			{"name": "Starlight Stone Gua",  "xz": Vector2(-24, -46), "item": "potion_m", "model": "res://assets/models/items/starlight_stone.glb", "scale": 1.6, "gold": 45},
			{"name": "Batu Kristal Utara",   "xz": Vector2(24, -46),  "item": "potion_m", "model": "res://assets/models/items/starlight_core.glb",  "scale": 1.5, "gold": 60},
		],
		"campfires": [
			{"name": "Obor Pintu Gua",     "xz": Vector2(-9, 72)},
			{"name": "Obor Gerbang Boss",  "xz": Vector2(-10, -44)},
		],
		"signposts": [
			{"title": "Info Dungeon Lv.25", "xz": Vector2(9, 72), "msg": "Slime Cavern — Bersihkan Aula Barat & Timur, lalu kalahkan Aqua King Slime di utara!", "rot": 0.0},
		],
		"portals": [
			{"target": "SunnyHarbor", "label": "Kembali ke SunnyHarbor", "xz": Vector2(0, 88), "tag": "default", "color": Color("#45D8FF"), "rot": 180.0},
		],
		"npcs": [],
		# 18 Active Cavern Dungeon Monsters across 4 Halls + Boss Throne!
		"monsters": [
			# Hall 1: Entrance Corridor (3 mobs)
			{"id": "slime_blue",  "xz": Vector2(-10, 44), "model": "res://assets/models/monsters/slime.glb",         "name": "Cavern Slime"},
			{"id": "slime_blue",  "xz": Vector2(10, 40),  "model": "res://assets/models/monsters/slime_crimson.glb", "name": "Cavern Crimson Slime"},
			{"id": "frog_meadow", "xz": Vector2(0, 26),   "model": "res://assets/models/monsters/frog.glb",          "name": "Cavern Toad"},
			# Hall 2: West Slime Breeding Hall (5 mobs)
			{"id": "slime_blue",  "xz": Vector2(-46, 16), "model": "res://assets/models/monsters/slime.glb",         "name": "Cavern Slime"},
			{"id": "slime_blue",  "xz": Vector2(-60, -2), "model": "res://assets/models/monsters/slime.glb",         "name": "Aqua Gel Slime"},
			{"id": "slime_blue",  "xz": Vector2(-50, -18),"model": "res://assets/models/monsters/slime_crimson.glb", "name": "Cavern Crimson Slime"},
			{"id": "frog_meadow", "xz": Vector2(-64, -22),"model": "res://assets/models/monsters/frog.glb",          "name": "Deep Cavern Frog"},
			{"id": "slime_blue",  "xz": Vector2(-40, -38),"model": "res://assets/models/monsters/slime.glb",         "name": "Cavern Slime"},
			# Hall 3: East Crimson Slime Hall (5 mobs)
			{"id": "slime_blue",  "xz": Vector2(46, 16),  "model": "res://assets/models/monsters/slime_crimson.glb", "name": "Cavern Crimson Slime"},
			{"id": "slime_blue",  "xz": Vector2(60, -2),  "model": "res://assets/models/monsters/slime_crimson.glb", "name": "Ruby Gel Slime"},
			{"id": "slime_blue",  "xz": Vector2(50, -18), "model": "res://assets/models/monsters/slime.glb",         "name": "Cavern Slime"},
			{"id": "frog_meadow", "xz": Vector2(64, -22), "model": "res://assets/models/monsters/frog.glb",          "name": "Deep Cavern Frog"},
			{"id": "slime_blue",  "xz": Vector2(40, -38), "model": "res://assets/models/monsters/slime_crimson.glb", "name": "Cavern Crimson Slime"},
			# Hall 4: North Aqua King Slime Boss Chamber (5 mobs)
			{"id": "slime_blue",  "xz": Vector2(-14, -60),"model": "res://assets/models/monsters/slime.glb",         "name": "Royal Aqua Slime"},
			{"id": "slime_blue",  "xz": Vector2(14, -60), "model": "res://assets/models/monsters/slime_crimson.glb", "name": "Royal Crimson Slime"},
			{"id": "slime_blue",  "xz": Vector2(-12, -76),"model": "res://assets/models/monsters/slime.glb",         "name": "Royal Aqua Slime"},
			{"id": "slime_blue",  "xz": Vector2(12, -76), "model": "res://assets/models/monsters/slime.glb",         "name": "Royal Aqua Slime"},
			{"id": "slime_king",  "xz": Vector2(0, -68),  "model": "res://assets/models/monsters/slime.glb",         "name": "Aqua King Slime (Dungeon Boss)"},
		],
	}


static func _polish_viper_crypt(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 240x240m ENCLOSED TWO-TIER ANCIENT EMERALD CRYPT DUNGEON!
	# Full 360° dark mossy stone crypt walls + Twin Emerald Venom Basins + Grand Crypt Staircase to Elevated Boss Sanctum + 20 Monsters!
	MapBoundaryBuilder.build_cavern_walls(zone, 234.0, Color("#1F3326"), Color("#15241A"), 23.0, 1111)

	var root: Node3D = Node3D.new()
	root.name = "ViperCryptArchitecture"
	zone.add_child(root)

	var stone_m: StandardMaterial3D = StandardMaterial3D.new(); stone_m.albedo_color = Color("#586A5C"); stone_m.roughness = 0.74
	var slab_m: StandardMaterial3D = StandardMaterial3D.new(); slab_m.albedo_color = Color("#748878"); slab_m.roughness = 0.66
	var emerald_glow: StandardMaterial3D = StandardMaterial3D.new()
	emerald_glow.albedo_color = Color("#5EE896")
	emerald_glow.emission_enabled = true
	emerald_glow.emission = Color("#2FD47A")
	emerald_glow.emission_energy_multiplier = 0.85
	var torch_orb: SphereMesh = SphereMesh.new(); torch_orb.radius = 0.24; torch_orb.height = 0.44; torch_orb.material = emerald_glow

	# 1) TWIN EMERALD VENOM BASINS in Lower Crypt Hall (x = ±28, z = 44) with architectural 4-sided stone coping rim & green torches!
	var venom_mat: ShaderMaterial = ShaderMaterial.new()
	venom_mat.shader = WATER_SHADER
	venom_mat.set_shader_parameter("shallow_color", Color("#3AE084"))
	venom_mat.set_shader_parameter("deep_color", Color("#10482A"))
	venom_mat.set_shader_parameter("alpha_val", 0.92)
	var pool_m: PlaneMesh = PlaneMesh.new(); pool_m.size = Vector2(19.6, 25.6); pool_m.material = venom_mat
	var rim_ns: BoxMesh = BoxMesh.new(); rim_ns.size = Vector3(21.4, 0.56, 0.95); rim_ns.material = slab_m
	var rim_ew: BoxMesh = BoxMesh.new(); rim_ew.size = Vector3(0.95, 0.56, 27.4); rim_ew.material = slab_m
	var floor_b: BoxMesh = BoxMesh.new(); floor_b.size = Vector3(20.6, 0.20, 26.6); floor_b.material = stone_m
	for sx: float in [-1.0, 1.0]:
		var px: float = sx * 28.0
		var fb: MeshInstance3D = MeshInstance3D.new(); fb.mesh = floor_b; fb.position = Vector3(px, 0.08, 44.0); root.add_child(fb)
		var pm: MeshInstance3D = MeshInstance3D.new(); pm.mesh = pool_m; pm.position = Vector3(px, 0.34, 44.0); root.add_child(pm)
		for sz_r: float in [-13.2, 13.2]:
			var rns: MeshInstance3D = MeshInstance3D.new(); rns.mesh = rim_ns; rns.position = Vector3(px, 0.28, 44.0 + sz_r); root.add_child(rns)
		for sx_r: float in [-10.2, 10.2]:
			var rew: MeshInstance3D = MeshInstance3D.new(); rew.mesh = rim_ew; rew.position = Vector3(px + sx_r, 0.28, 44.0); root.add_child(rew)
		for cx_o: float in [-10.4, 10.4]:
			for cz_o: float in [-13.4, 13.4]:
				_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(px + cx_o, 0.54, 44.0 + cz_o), 0.0, 1.15, false)
				var orb: MeshInstance3D = MeshInstance3D.new(); orb.mesh = torch_orb; orb.position = Vector3(px + cx_o, 2.75, 44.0 + cz_o); root.add_child(orb)

	# 2) GRAND CRYPT STAIRCASE ascending to Upper Sanctum (z = -18 .. -30, y = 0.0 -> +2.8m)!
	var stair_w: float = 15.0
	var n_st: int = 11
	var dz_s: float = 12.0 / float(n_st)
	var dy_s: float = 2.8 / float(n_st)
	for si: int in range(n_st):
		var sz: float = -18.0 - (float(si) + 0.5) * dz_s
		var sy: float = float(si + 1) * dy_s
		var sm: BoxMesh = BoxMesh.new(); sm.size = Vector3(stair_w, 0.30, dz_s + 0.28); sm.material = slab_m if si % 2 == 0 else stone_m
		var smi: MeshInstance3D = MeshInstance3D.new(); smi.mesh = sm; smi.position = Vector3(0.0, sy - 0.14, sz); root.add_child(smi)
	for sx: float in [-1.0, 1.0]:
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(sx * 9.0, -0.1, -17.0), 0.0, 1.80, false)
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(sx * 9.0, 2.7, -31.0), 0.0, 1.80, false)
		for wk: int in range(5):
			var wx: float = sx * (15.5 + float(wk) * 11.5)
			_spawn_static_prop(zone, "res://assets/models/env_ruins/wall_cracked.gltf" if wk % 2 == 0 else "res://assets/models/env_ruins/wall.gltf", Vector3(wx, -0.1, -24.0), 0.0, 1.60, false)

	# 3) ELEVATED CRYPT ALPHA VIPER ALTAR CHAMBER (center: (0, -70), y = +2.8m) — Flush Stone Floor + Wide Open Heroic Entrance!
	var ay: float = 2.8
	var em_rune: StandardMaterial3D = StandardMaterial3D.new()
	em_rune.albedo_color = Color("#5AE694"); em_rune.emission_enabled = true; em_rune.emission = Color("#24B866"); em_rune.emission_energy_multiplier = 0.60; em_rune.roughness = 0.34
	var dais_m: CylinderMesh = CylinderMesh.new(); dais_m.radial_segments = 32; dais_m.top_radius = 22.0; dais_m.bottom_radius = 22.8; dais_m.height = 0.10; dais_m.material = stone_m
	var dmi: MeshInstance3D = MeshInstance3D.new(); dmi.mesh = dais_m; dmi.position = Vector3(0.0, ay + 0.03, -70.0); root.add_child(dmi)
	var disc_m: CylinderMesh = CylinderMesh.new(); disc_m.radial_segments = 32; disc_m.top_radius = 6.8; disc_m.bottom_radius = 6.8; disc_m.height = 0.04; disc_m.material = em_rune
	var rmi: MeshInstance3D = MeshInstance3D.new(); rmi.mesh = disc_m; rmi.position = Vector3(0.0, ay + 0.09, -70.0); root.add_child(rmi)
	for ai: int in range(12):
		var ang: float = float(ai) * TAU / 12.0
		var ax: float = cos(ang) * 24.0
		var az: float = -70.0 + sin(ang) * 24.0
		if absf(ax) < 15.0 and az > -70.0:
			continue
		_spawn_static_prop(zone, "res://assets/models/env_ruins/wall_arched.gltf" if ai % 2 == 0 else "res://assets/models/env_ruins/wall_cracked.gltf", Vector3(ax, ay - 0.1, az), rad_to_deg(-ang) + 90.0, 1.68, false)
		if ai % 2 == 0:
			_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(cos(ang) * 19.5, ay + 0.08, -70.0 + sin(ang) * 19.5), 0.0, 1.25, false)
			var orb: MeshInstance3D = MeshInstance3D.new(); orb.mesh = torch_orb; orb.position = Vector3(cos(ang) * 19.5, ay + 2.45, -70.0 + sin(ang) * 19.5); root.add_child(orb)
	for sx: float in [-1.0, 1.0]:
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(sx * 13.5, ay - 0.1, -49.5), 0.0, 1.85, false)

	# Crypt Torch & Emerald Chamber Lighting
	for ld in [
		[Vector3(0, 7.5, 80),   Color("#FFD996"), 2.0, 28.0],
		[Vector3(-62, 7.5, 8),  Color("#6EF0A4"), 2.2, 32.0],
		[Vector3(62, 7.5, 8),   Color("#6EF0A4"), 2.2, 32.0],
		[Vector3(0, 11.0, -70), Color("#7CF5AE"), 2.8, 38.0],
	]:
		var ol: OmniLight3D = OmniLight3D.new(); ol.position = ld[0]; ol.light_color = ld[1]; ol.light_energy = float(ld[2]); ol.omni_range = float(ld[3]); root.add_child(ol)


static func _cfg_viper_crypt() -> Dictionary:
	# 240x240m TWO-TIER ANCIENT EMERALD CRYPT DUNGEON (Twin Venom Basins, West Tomb Wing, East Forbidden Archive Wing, Elevated Alpha Viper Altar, 20 Monsters!)
	var r_main: PackedVector2Array = PackedVector2Array([Vector2(0, 96), Vector2(0, 44), Vector2(0, 8), Vector2(0, -24), Vector2(0, -70)])
	var r_ew: PackedVector2Array = PackedVector2Array([Vector2(-78, 8), Vector2(-42, 8), Vector2(0, 8), Vector2(42, 8), Vector2(78, 8)])
	var r_upper_ew: PackedVector2Array = PackedVector2Array([Vector2(-60, -48), Vector2(0, -44), Vector2(60, -48)])
	return {
		"size": 240.0, "seed": 1111, "hill_amp": 1.2, "rim_height": 9.0, "is_ruins": true,
		"custom_bounds": {"min_x": -102.0, "max_x": 102.0, "min_z": -102.0, "max_z": 102.0},
		"elev_tiers": [
			{"z_start": -18.0, "z_end": -30.0, "dh": 2.8}, # Elevated Upper Crypt Boss Sanctum (+2.8m)!
		],
		"spawns": {"default": Vector3(0, 0, 86)},
		"roads": [
			{"pts": r_main,     "half_w": 4.8},
			{"pts": r_ew,       "half_w": 4.2},
			{"pts": r_upper_ew, "half_w": 3.4},
		],
		"clearings": [
			{"xz": Vector2(0, 84),   "r": 18.0}, # Entrance Crypt Vestibule
			{"xz": Vector2(-28, 44), "r": 16.0}, # West Venom Basin (flat!)
			{"xz": Vector2(28, 44),  "r": 16.0}, # East Venom Basin (flat!)
			{"xz": Vector2(-64, 8),  "r": 22.0}, # West Tomb Hall
			{"xz": Vector2(64, 8),   "r": 22.0}, # East Forbidden Archive Wing
			{"xz": Vector2(0, -70),  "r": 28.0}, # Elevated Crypt Alpha Viper Boss Sanctum
		],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#203326"), "grass_b": Color("#2E4636"), "hill": Color("#17251B"),
			"road_a": Color("#627666"), "road_b": Color("#445447"), "bank": Color("#384B3C"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#142D1E"), "sky_hor": Color("#2C5D3F"), "gnd_bot": Color("#1A3022"),
			"fog_col": Color("#245036"), "fog_dens": 0.0038, "amb": 0.90, "sun_energy": 1.18,
			"sun_col": Color("#D4FFDD"), "particle_col": Color("#5EE896"), "particle_fall": false
		},
		"lantern_color": Color("#5EE896"),
		"trees": [
			{"path": "res://assets/models/env_ruins/wall_cracked.gltf", "count": 46, "s_min": 1.15, "s_max": 1.55, "road_pad": 6.2},
			{"path": "res://assets/models/env_ruins/pillar.gltf",       "count": 48, "s_min": 1.1,  "s_max": 1.55, "road_pad": 5.8},
			{"path": "res://assets/models/env_ruins/wall_broken.gltf",  "count": 28, "s_min": 1.1,  "s_max": 1.5,  "road_pad": 6.4},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/banner_green.gltf",    "count": 42, "s_min": 0.95, "s_max": 1.3,  "hug_road": true},
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb", "count": 40, "s_min": 1.0,  "s_max": 1.35, "hug_road": true},
			{"path": "res://assets/models/env_ruins/rubble_half.gltf",     "count": 55, "s_min": 0.5,  "s_max": 1.0},
			{"path": "res://assets/models/env_ruins/rubble_large.gltf",    "count": 38, "s_min": 0.65, "s_max": 1.2},
		],
		"props": [
			{"path": "res://assets/models/env_ruins/wall_doorway.gltf",         "xz": Vector2(0, 98),   "rot": 0.0,  "scale": 1.90},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(-34, 8),  "rot": 90.0, "scale": 1.70},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",          "xz": Vector2(34, 8),   "rot": 90.0, "scale": 1.70},
			{"path": "res://assets/models/env_ruins/floor_tile_big_grate.gltf", "xz": Vector2(0, 8),    "rot": 0.0,  "scale": 1.65},
			{"path": "res://assets/models/env_ruins/table_long.gltf",           "xz": Vector2(68, 16),  "rot": -25.0,"scale": 1.15},
			{"path": "res://assets/models/env_ruins/book_open.glb",             "xz": Vector2(68, 16),  "rot": -25.0,"scale": 0.95, "y_off": 0.95},
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf",       "xz": Vector2(-68, 16), "rot": 20.0, "scale": 1.15},
			{"path": "res://assets/models/env_ruins/barrel_large.gltf",         "xz": Vector2(-12, 82), "rot": 0.0,  "scale": 1.08},
			{"path": "res://assets/models/env_ruins/banner_green.gltf",         "xz": Vector2(-9, -34), "rot": 0.0,  "scale": 1.45},
			{"path": "res://assets/models/env_ruins/banner_green.gltf",         "xz": Vector2(9, -34),  "rot": 0.0,  "scale": 1.45},
		],
		"chests": [
			{"id": "vc_boss", "name": "Peti Tahta Crypt Alpha Viper", "xz": Vector2(-14, -78), "rarity": "epic", "gold": 540, "item": "potion_l", "qty": 3, "rot": 30.0},
			{"id": "vc_west", "name": "Peti Makam Kripta Barat",      "xz": Vector2(-78, 10),  "rarity": "epic", "gold": 380, "item": "potion_l", "qty": 2, "rot": 90.0},
			{"id": "vc_east", "name": "Peti Arsip Terlarang Timur",   "xz": Vector2(78, 10),   "rarity": "epic", "gold": 400, "item": "potion_l", "qty": 2, "rot": -90.0},
		],
		"gather_nodes": [
			{"name": "Zamrud Kripta",       "xz": Vector2(18, 18),   "item": "potion_l", "model": "res://assets/models/items/gem_emerald.glb",     "scale": 1.7, "gold": 70},
			{"name": "Zamrud Makam Barat",  "xz": Vector2(-58, -4),  "item": "potion_l", "model": "res://assets/models/items/gem_emerald.glb",     "scale": 1.7, "gold": 75},
			{"name": "Zamrud Arsip Timur",  "xz": Vector2(58, -4),   "item": "potion_l", "model": "res://assets/models/items/gem_emerald.glb",     "scale": 1.7, "gold": 75},
			{"name": "Starlight Stone Gua", "xz": Vector2(-42, -48), "item": "potion_l", "model": "res://assets/models/items/starlight_stone.glb", "scale": 1.6, "gold": 65},
			{"name": "Inti Racun Zamrud",   "xz": Vector2(42, -48),  "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb",  "scale": 1.6, "gold": 80},
		],
		"campfires": [
			{"name": "Perapian Gerbang Kripta", "xz": Vector2(-9, 80)},
			{"name": "Perapian Tangga Altar",   "xz": Vector2(10, -10)},
		],
		"signposts": [
			{"title": "Info Viper Crypt Lv.55", "xz": Vector2(9, 80), "msg": "Viper Crypt — Jelajahi Sayap Makam Barat & Timur lalu naiki tangga utara menghadapi Crypt Alpha Viper!", "rot": 0.0},
		],
		"portals": [
			{"target": "ShroomForest", "label": "Kembali ke ShroomForest", "xz": Vector2(0, 96), "tag": "default", "color": Color("#4ADE80"), "rot": 180.0},
		],
		"npcs": [],
		# 20 Active Crypt Dungeon Monsters across 5 Chambers!
		"monsters": [
			# Chamber 1: Lower Entrance & Venom Basins (4 mobs)
			{"id": "snake_green",    "xz": Vector2(-10, 56), "model": "res://assets/models/monsters/snake.glb",      "name": "Crypt Viper"},
			{"id": "snake_green",    "xz": Vector2(10, 52),  "model": "res://assets/models/monsters/snake.glb",      "name": "Crypt Viper"},
			{"id": "spider_shroom",  "xz": Vector2(-10, 24), "model": "res://assets/models/monsters/spider.glb",     "name": "Crypt Widow"},
			{"id": "skeleton_guard", "xz": Vector2(10, 20),  "model": "res://assets/models/monsters/skeleton.glb",   "name": "Crypt Sentinel"},
			# Chamber 2: West Tomb Hall (4 mobs)
			{"id": "snake_green",    "xz": Vector2(-46, 12), "model": "res://assets/models/monsters/snake.glb",      "name": "Tomb Viper"},
			{"id": "spider_shroom",  "xz": Vector2(-64, 4),  "model": "res://assets/models/monsters/spider.glb",     "name": "Crypt Widow"},
			{"id": "skeleton_guard", "xz": Vector2(-70, -6), "model": "res://assets/models/monsters/skeleton.glb",   "name": "Crypt Skeleton"},
			{"id": "snake_green",    "xz": Vector2(-54, 18), "model": "res://assets/models/monsters/snake.glb",      "name": "Venom Fang"},
			# Chamber 3: East Forbidden Archive Wing (4 mobs)
			{"id": "spider_shroom",  "xz": Vector2(46, 12),  "model": "res://assets/models/monsters/spider.glb",     "name": "Crypt Widow"},
			{"id": "skeleton_guard", "xz": Vector2(64, 4),   "model": "res://assets/models/monsters/skeleton.glb",   "name": "Archive Guard"},
			{"id": "snake_green",    "xz": Vector2(70, -6),  "model": "res://assets/models/monsters/snake.glb",      "name": "Crypt Viper"},
			{"id": "spider_shroom",  "xz": Vector2(54, 18),  "model": "res://assets/models/monsters/spider.glb",     "name": "Shadow Weaver"},
			# Chamber 4: Upper Crypt Wings (4 mobs)
			{"id": "skeleton_guard", "xz": Vector2(-44, -46),"model": "res://assets/models/monsters/skeleton.glb",   "name": "Upper Crypt Guard"},
			{"id": "snake_green",    "xz": Vector2(-56, -54),"model": "res://assets/models/monsters/snake.glb",      "name": "Elder Crypt Viper"},
			{"id": "skeleton_guard", "xz": Vector2(44, -46), "model": "res://assets/models/monsters/skeleton.glb",   "name": "Upper Crypt Guard"},
			{"id": "spider_shroom",  "xz": Vector2(56, -54), "model": "res://assets/models/monsters/spider.glb",     "name": "Elder Crypt Widow"},
			# Chamber 5: Elevated Boss Sanctum (4 mobs)
			{"id": "snake_green",    "xz": Vector2(-14, -62),"model": "res://assets/models/monsters/snake.glb",      "name": "Royal Venom Guard"},
			{"id": "snake_green",    "xz": Vector2(14, -62), "model": "res://assets/models/monsters/snake.glb",      "name": "Royal Venom Guard"},
			{"id": "spider_shroom",  "xz": Vector2(0, -54),  "model": "res://assets/models/monsters/spider.glb",     "name": "Sanctum Widow"},
			{"id": "snake_boss",     "xz": Vector2(0, -70),  "model": "res://assets/models/monsters/snake_boss.glb", "name": "Crypt Alpha Viper (Boss)"},
		],
	}


static func _polish_celestial_citadel(zone: WorldZoneScene, cfg: Dictionary) -> void:
	# 300x300m GRAND FINALE SKY RAID CITADEL & ENDLESS STARLIGHT TOWER!
	# Towering Ivory-Gold & Royal-Violet 4-Sided Citadel Walls + Endless Golden-Violet Cloud Sea + 3 Grand Stepped Courtyards + Twin Starlight Fountains + Raid Dragon Throne + 26 Endgame Monsters!
	var gate_gaps: Array[Dictionary] = [
		{"xz": Vector2(0.0, 134.0),   "r": 12.0}, # South Gate -> AstralSanctum
		{"xz": Vector2(-134.0, 76.0), "r": 12.0}, # West Gate -> SunnyHarbor Return
	]

	# 1) 360° Colossal Sky Citadel Fortress Walls (11.5m tall Ivory Marble + Royal Violet Cones & Gold Finials!)
	MapBoundaryBuilder.build_castle_wall_ring(zone, 292.0, ["N", "S", "W", "E"], gate_gaps, Color("#DFD9EC"), Color("#6E3EC8"), 11.5)

	var root: Node3D = Node3D.new()
	root.name = "CelestialCitadelArchitecture"
	zone.add_child(root)

	# Endless Golden-Violet Cloud Sea stretching 1500m to horizon far below the 300m Sky Citadel!
	var cloud_mi: MeshInstance3D = MeshInstance3D.new()
	var cpm: PlaneMesh = PlaneMesh.new(); cpm.size = Vector2(1500.0, 1500.0)
	var cmat: ShaderMaterial = ShaderMaterial.new(); cmat.shader = WATER_SHADER
	cmat.set_shader_parameter("shallow_color", Color("#B98CF5"))
	cmat.set_shader_parameter("deep_color", Color("#321A5E"))
	cmat.set_shader_parameter("foam_color", Color("#FFE8A6"))
	cmat.set_shader_parameter("wave_speed", 0.25)
	cmat.set_shader_parameter("wave_scale", 0.10)
	cmat.set_shader_parameter("alpha_val", 0.94)
	cpm.material = cmat; cloud_mi.mesh = cpm; cloud_mi.position = Vector3(0.0, -6.5, 0.0)
	root.add_child(cloud_mi)

	var marble_m: StandardMaterial3D = StandardMaterial3D.new(); marble_m.albedo_color = Color("#F0EAF8"); marble_m.roughness = 0.44
	var stone_m: StandardMaterial3D = StandardMaterial3D.new(); stone_m.albedo_color = Color("#BEB2D6"); stone_m.roughness = 0.56
	var gold_m: StandardMaterial3D = StandardMaterial3D.new(); gold_m.albedo_color = Color("#F5CE5C"); gold_m.metallic = 0.78; gold_m.roughness = 0.24
	var royal_carpet: StandardMaterial3D = StandardMaterial3D.new(); royal_carpet.albedo_color = Color("#A82C5C"); royal_carpet.roughness = 0.52
	var star_glow: StandardMaterial3D = StandardMaterial3D.new()
	star_glow.albedo_color = Color("#FFF2BE"); star_glow.emission_enabled = true; star_glow.emission = Color("#FFD466"); star_glow.emission_energy_multiplier = 1.25
	var orb_m: SphereMesh = SphereMesh.new(); orb_m.radius = 0.30; orb_m.height = 0.56; orb_m.material = star_glow

	# 2) TWO GRAND ROYAL CITADEL STAIRCASES (Tier 1->2 at z=42..28, Tier 2->3 Summit at z=-34..-48, width = 18m!)
	for tr_idx: int in range(2):
		var z_bot: float = 42.0 if tr_idx == 0 else -34.0
		var z_top: float = 28.0 if tr_idx == 0 else -48.0
		var y_bot: float = 0.0 if tr_idx == 0 else 3.0
		var y_top: float = 3.0 if tr_idx == 0 else 6.0
		var stair_w: float = 18.0
		var n_st: int = 12
		var dz_s: float = (z_bot - z_top) / float(n_st)
		var dy_s: float = (y_top - y_bot) / float(n_st)
		for si: int in range(n_st):
			var sz: float = z_bot - (float(si) + 0.5) * dz_s
			var sy: float = y_bot + float(si + 1) * dy_s
			var sm: BoxMesh = BoxMesh.new(); sm.size = Vector3(stair_w, 0.32, dz_s + 0.28); sm.material = marble_m if si % 2 == 0 else stone_m
			var smi: MeshInstance3D = MeshInstance3D.new(); smi.mesh = sm; smi.position = Vector3(0.0, sy - 0.14, sz); root.add_child(smi)
			var cp: BoxMesh = BoxMesh.new(); cp.size = Vector3(7.2, 0.05, dz_s + 0.30); cp.material = royal_carpet
			var cpi: MeshInstance3D = MeshInstance3D.new(); cpi.mesh = cp; cpi.position = Vector3(0.0, sy + 0.02, sz); root.add_child(cpi)

		for sx: float in [-1.0, 1.0]:
			for end_i: int in range(2):
				var oz: float = z_bot + 1.2 if end_i == 0 else z_top - 1.2
				var oy: float = y_bot if end_i == 0 else y_top
				_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(sx * (stair_w * 0.5 + 1.6), oy - 0.1, oz), 0.0, 1.95, false)
				_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(sx * (stair_w * 0.5 + 0.3), oy, oz), 0.0, 1.35, false)
				var om: MeshInstance3D = MeshInstance3D.new(); om.mesh = orb_m; om.position = Vector3(sx * (stair_w * 0.5 + 0.3), oy + 2.55, oz); root.add_child(om)
			# Continuous Regal Marble Terrace Retaining Balustrade + Carved Arches extending left & right!
			var mid_z: float = (z_bot + z_top) * 0.5
			var bala_m: BoxMesh = BoxMesh.new(); bala_m.size = Vector3(122.0, 2.8, 1.4); bala_m.material = stone_m
			var bm: MeshInstance3D = MeshInstance3D.new(); bm.mesh = bala_m; bm.position = Vector3(sx * 73.0, y_bot + 1.35, mid_z); root.add_child(bm)
			var cap_m: BoxMesh = BoxMesh.new(); cap_m.size = Vector3(122.0, 0.34, 1.85); cap_m.material = marble_m
			var cm_b: MeshInstance3D = MeshInstance3D.new(); cm_b.mesh = cap_m; cm_b.position = Vector3(sx * 73.0, y_bot + 2.88, mid_z); root.add_child(cm_b)
			for wk: int in range(7):
				var wx: float = sx * (20.0 + float(wk) * 18.0)
				_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(wx, y_bot + 0.1, mid_z), 0.0, 1.55, false)

	# 3) TWIN GOLDEN STARLIGHT FOUNTAINS on Tier 1 Grand Forecourt (x = ±34, z = 82)!
	var pool_mat: ShaderMaterial = ShaderMaterial.new(); pool_mat.shader = WATER_SHADER
	pool_mat.set_shader_parameter("shallow_color", Color("#80DCFF"))
	pool_mat.set_shader_parameter("deep_color", Color("#3E2C8A"))
	pool_mat.set_shader_parameter("alpha_val", 0.92)
	var pool_m: CylinderMesh = CylinderMesh.new(); pool_m.radial_segments = 28; pool_m.top_radius = 10.5; pool_m.bottom_radius = 10.5; pool_m.height = 0.08; pool_m.material = pool_mat
	var rim_m: CylinderMesh = CylinderMesh.new(); rim_m.radial_segments = 28; rim_m.top_radius = 11.8; rim_m.bottom_radius = 12.2; rim_m.height = 0.54; rim_m.material = marble_m
	var g_ring: CylinderMesh = CylinderMesh.new(); g_ring.radial_segments = 28; g_ring.top_radius = 11.9; g_ring.bottom_radius = 11.9; g_ring.height = 0.10; g_ring.material = gold_m
	var f_ped: CylinderMesh = CylinderMesh.new(); f_ped.radial_segments = 16; f_ped.top_radius = 1.2; f_ped.bottom_radius = 1.8; f_ped.height = 2.0; f_ped.material = marble_m
	var f_orb: SphereMesh = SphereMesh.new(); f_orb.radius = 0.72; f_orb.height = 1.44; f_orb.material = star_glow
	for sx: float in [-1.0, 1.0]:
		var px: float = sx * 34.0
		var rmi: MeshInstance3D = MeshInstance3D.new(); rmi.mesh = rim_m; rmi.position = Vector3(px, 0.22, 82.0); root.add_child(rmi)
		var gmi: MeshInstance3D = MeshInstance3D.new(); gmi.mesh = g_ring; gmi.position = Vector3(px, 0.42, 82.0); root.add_child(gmi)
		var pmi: MeshInstance3D = MeshInstance3D.new(); pmi.mesh = pool_m; pmi.position = Vector3(px, 0.52, 82.0); root.add_child(pmi)
		var ped: MeshInstance3D = MeshInstance3D.new(); ped.mesh = f_ped; ped.position = Vector3(px, 1.35, 82.0); root.add_child(ped)
		var ob: MeshInstance3D = MeshInstance3D.new(); ob.mesh = f_orb; ob.position = Vector3(px, 2.75, 82.0); root.add_child(ob)

	# 4) TIER 3 GRAND RAID DRAGON THRONE & ENDLESS STARLIGHT TOWER (center: (0, -82), y = +6.0m) — Flush Royal Medallion + Wide Open Approach!
	var sy: float = 6.0
	var soft_gold_glow: StandardMaterial3D = StandardMaterial3D.new()
	soft_gold_glow.albedo_color = Color("#FFE394"); soft_gold_glow.emission_enabled = true; soft_gold_glow.emission = Color("#E8B442"); soft_gold_glow.emission_energy_multiplier = 0.68; soft_gold_glow.roughness = 0.32
	var dais1: CylinderMesh = CylinderMesh.new(); dais1.radial_segments = 36; dais1.top_radius = 29.0; dais1.bottom_radius = 29.8; dais1.height = 0.10; dais1.material = stone_m
	var d1: MeshInstance3D = MeshInstance3D.new(); d1.mesh = dais1; d1.position = Vector3(0.0, sy + 0.03, -82.0); root.add_child(d1)
	var dais2: CylinderMesh = CylinderMesh.new(); dais2.radial_segments = 36; dais2.top_radius = 22.5; dais2.bottom_radius = 23.0; dais2.height = 0.06; dais2.material = marble_m
	var d2: MeshInstance3D = MeshInstance3D.new(); d2.mesh = dais2; d2.position = Vector3(0.0, sy + 0.09, -82.0); root.add_child(d2)
	var gdisc: CylinderMesh = CylinderMesh.new(); gdisc.radial_segments = 36; gdisc.top_radius = 9.8; gdisc.bottom_radius = 9.8; gdisc.height = 0.03; gdisc.material = soft_gold_glow
	var gd: MeshInstance3D = MeshInstance3D.new(); gd.mesh = gdisc; gd.position = Vector3(0.0, sy + 0.13, -82.0); root.add_child(gd)

	for ai: int in range(14):
		var ang: float = float(ai) * TAU / 14.0
		var ax: float = cos(ang) * 31.5
		var az: float = -82.0 + sin(ang) * 31.5
		if absf(ax) < 18.0 and az > -82.0:
			continue
		if absf(ax) < 12.0 and az < -82.0:
			continue
		_spawn_static_prop(zone, "res://assets/models/env_ruins/wall_arched.gltf", Vector3(ax, sy - 0.1, az), rad_to_deg(-ang) + 90.0, 1.90, false)
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(cos(ang) * 26.8, sy, -82.0 + sin(ang) * 26.8), 0.0, 1.85, false)
		if ai % 2 == 0:
			_spawn_static_prop(zone, "res://assets/models/env_ruins/candelabrum_tall.glb", Vector3(cos(ang) * 24.5, sy + 0.10, -82.0 + sin(ang) * 24.5), 0.0, 1.38, false)
			var fl: MeshInstance3D = MeshInstance3D.new(); fl.mesh = orb_m; fl.position = Vector3(cos(ang) * 24.5, sy + 2.65, -82.0 + sin(ang) * 24.5); root.add_child(fl)
	for sx: float in [-1.0, 1.0]:
		_spawn_static_prop(zone, "res://assets/models/env_ruins/pillar_decorated.gltf", Vector3(sx * 16.5, sy - 0.1, -55.0), 0.0, 2.05, false)

	# Regal Golden & Violet Celestial Illumination across all 300m!
	for ld in [
		[Vector3(0, 10.0, 96),   Color("#FFE8B6"), 2.4, 42.0],
		[Vector3(0, 13.0, -4),   Color("#EBD8FF"), 2.6, 46.0],
		[Vector3(-76, 11.0, -4), Color("#FFE4B8"), 2.2, 36.0],
		[Vector3(76, 11.0, -4),  Color("#FFE4B8"), 2.2, 36.0],
		[Vector3(0, 18.0, -82),  Color("#FFF0C2"), 3.2, 52.0],
	]:
		var ol: OmniLight3D = OmniLight3D.new(); ol.position = ld[0]; ol.light_color = ld[1]; ol.light_energy = float(ld[2]); ol.omni_range = float(ld[3]); root.add_child(ol)


static func _cfg_celestial_citadel() -> Dictionary:
	# 300x300m GRAND FINALE SKY RAID CITADEL & ENDLESS STARLIGHT TOWER (3 Monumental Tiers, 2 NPCs, 4 Legendary Chests, 26 Endgame Monsters!)
	var r_main: PackedVector2Array = PackedVector2Array([
		Vector2(0, 126), Vector2(0, 82), Vector2(0, 34), Vector2(0, -4), Vector2(0, -42), Vector2(0, -82), Vector2(0, -112)
	])
	var r_t1_ew: PackedVector2Array = PackedVector2Array([
		Vector2(-126, 76), Vector2(-72, 78), Vector2(0, 82), Vector2(72, 78), Vector2(106, 76)
	])
	var r_t2_ew: PackedVector2Array = PackedVector2Array([
		Vector2(-104, -4), Vector2(-56, -4), Vector2(0, -4), Vector2(56, -4), Vector2(104, -4)
	])
	var r_t2_loop_w: PackedVector2Array = PackedVector2Array([Vector2(-76, 18), Vector2(-76, -4), Vector2(-76, -24)])
	var r_t2_loop_e: PackedVector2Array = PackedVector2Array([Vector2(76, 18), Vector2(76, -4), Vector2(76, -24)])
	return {
		"size": 300.0, "seed": 1212, "hill_amp": 0.8, "rim_height": 1.0, "is_ruins": true, "auto_pave_buildings": true,
		"custom_bounds": {"min_x": -128.0, "max_x": 128.0, "min_z": -128.0, "max_z": 128.0},
		"elev_tiers": [
			{"z_start": 42.0,  "z_end": 28.0,  "dh": 3.0}, # Tier 1 (0.0m) -> Tier 2 (+3.0m)
			{"z_start": -34.0, "z_end": -48.0, "dh": 3.0}, # Tier 2 (+3.0m) -> Tier 3 Summit (+6.0m)
		],
		"spawns": {"default": Vector3(0, 0, 114)},
		"roads": [
			{"pts": r_main,      "half_w": 6.5},
			{"pts": r_t1_ew,     "half_w": 5.0},
			{"pts": r_t2_ew,     "half_w": 5.2},
			{"pts": r_t2_loop_w, "half_w": 4.2},
			{"pts": r_t2_loop_e, "half_w": 4.2},
		],
		"clearings": [
			{"xz": Vector2(0, 102),   "r": 26.0}, # Tier 1 Grand Forecourt & Garrison
			{"xz": Vector2(-34, 82),  "r": 16.0}, # West Golden Fountain (flat!)
			{"xz": Vector2(34, 82),   "r": 16.0}, # East Golden Fountain (flat!)
			{"xz": Vector2(-82, 76),  "r": 24.0}, # Tier 1 West Garrison Wing
			{"xz": Vector2(82, 76),   "r": 24.0}, # Tier 1 East Garrison Wing
			{"xz": Vector2(0, -4),    "r": 28.0}, # Tier 2 Grand Battle Courtyard
			{"xz": Vector2(-78, -4),  "r": 28.0}, # Tier 2 Hall of Valor (West)
			{"xz": Vector2(78, -4),   "r": 28.0}, # Tier 2 Hall of Starlight (East)
			{"xz": Vector2(0, -82),   "r": 38.0}, # Tier 3 Summit Raid Boss Throne & Endless Tower
		],
		"water": {},
		"terrain_pal": {
			"grass_a": Color("#382C5C"), "grass_b": Color("#4E3E7D"), "hill": Color("#2A2048"),
			"road_a": Color("#D8CEE8"), "road_b": Color("#A696C4"), "bank": Color("#6B5B94"), "cobble": 1.0
		},
		"env": {
			"sky_top": Color("#221244"), "sky_hor": Color("#8A5CC0"), "gnd_bot": Color("#2E1D52"),
			"fog_col": Color("#5E3C92"), "fog_dens": 0.0018, "amb": 0.88, "sun_energy": 1.40,
			"sun_col": Color("#FFF2CA"), "particle_col": Color("#FFE678"), "particle_fall": false
		},
		"lantern_color": Color("#FFD86B"),
		"trees": [
			{"path": "res://assets/models/env_ruins/pillar_decorated.gltf", "count": 56, "s_min": 1.3,  "s_max": 1.85, "road_pad": 6.8},
			{"path": "res://assets/models/env_ruins/wall_arched.gltf",      "count": 32, "s_min": 1.3,  "s_max": 1.75, "road_pad": 7.2},
			{"path": "res://assets/models/env_nature/birchtree_2.glb",      "count": 36, "s_min": 1.9,  "s_max": 2.8,  "road_pad": 7.0},
		],
		"clutter": [
			{"path": "res://assets/models/env_ruins/banner_yellow.gltf",        "count": 48, "s_min": 1.05, "s_max": 1.4,  "hug_road": true},
			{"path": "res://assets/models/env_ruins/banner_shield_yellow.gltf", "count": 42, "s_min": 1.05, "s_max": 1.4,  "hug_road": true},
			{"path": "res://assets/models/env_ruins/candelabrum_tall.glb",      "count": 48, "s_min": 1.1,  "s_max": 1.42, "hug_road": true},
			{"path": "res://assets/models/env_nature/flowers.glb",              "count": 100,"s_min": 1.0,  "s_max": 1.5,  "hug_road": true},
		],
		"props": [
			# === TIER 3 NORTH SUMMIT: ENDLESS STARLIGHT TOWER MONUMENTAL COMPLEX (z = -114) ===
			{"path": "res://assets/models/env_town/Wonder_FirstAge_Level1.gltf",     "xz": Vector2(0, -118),   "rot": 0.0,   "scale": 2.10},
			{"path": "res://assets/models/env_town/Barracks_SecondAge_Level3.gltf",  "xz": Vector2(-24, -110), "rot": 15.0,  "scale": 1.45, "collider": true},
			{"path": "res://assets/models/env_town/Barracks_SecondAge_Level3.gltf",  "xz": Vector2(24, -110),  "rot": -15.0, "scale": 1.45, "collider": true},
			{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-42, -102), "rot": 25.0,  "scale": 1.55},
			{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(42, -102),  "rot": -25.0, "scale": 1.55},
			# === TIER 2 GRAND BATTLE COURTYARD: HALL OF VALOR (WEST) & HALL OF STARLIGHT (EAST) ===
			{"path": "res://assets/models/env_town/Barracks_SecondAge_Level3.gltf",  "xz": Vector2(-96, -4),   "rot": 90.0,  "scale": 1.50, "collider": true},
			{"path": "res://assets/models/env_town/TownCenter_SecondAge_Level3.gltf","xz": Vector2(96, -4),    "rot": -90.0, "scale": 1.50, "collider": true},
			{"path": "res://assets/models/env_town/Archery_SecondAge_Level1.gltf",   "xz": Vector2(-82, 20),   "rot": 45.0,  "scale": 1.25, "collider": true},
			{"path": "res://assets/models/env_town/Temple_FirstAge_Level1.gltf",     "xz": Vector2(82, 20),    "rot": -45.0, "scale": 1.25, "collider": true},
			{"path": "res://assets/models/env_town/WallTowers_FirstAge.gltf",        "xz": Vector2(-84, -24),  "rot": 120.0, "scale": 1.40},
			{"path": "res://assets/models/env_town/WallTowers_FirstAge.gltf",        "xz": Vector2(84, -24),   "rot": -120.0,"scale": 1.40},
			# === TIER 1 GARRISON FORECOURT: BARRACKS, COTTAGES, WATCHTOWERS & SUPPLY CAMP ===
			{"path": "res://assets/models/env_town/Barracks_FirstAge_Level3.gltf",   "xz": Vector2(-76, 98),   "rot": 20.0,  "scale": 1.28, "collider": true},
			{"path": "res://assets/models/env_town/Barracks_FirstAge_Level3.gltf",   "xz": Vector2(76, 98),    "rot": -20.0, "scale": 1.28, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_1_Level1.gltf",  "xz": Vector2(-56, 108),  "rot": 10.0,  "scale": 1.20, "collider": true},
			{"path": "res://assets/models/env_town/Houses_SecondAge_2_Level1.gltf",  "xz": Vector2(56, 108),   "rot": -10.0, "scale": 1.20, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_2_Level1.gltf",   "xz": Vector2(-94, 56),   "rot": 70.0,  "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/Houses_FirstAge_3_Level1.gltf",   "xz": Vector2(94, 56),    "rot": -70.0, "scale": 1.18, "collider": true},
			{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-12, 124),  "rot": 180.0, "scale": 1.45},
			{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(12, 124),   "rot": 180.0, "scale": 1.45},
			{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-122, 66),  "rot": 90.0,  "scale": 1.40},
			{"path": "res://assets/models/env_town/WatchTower_FirstAge_Level1.gltf", "xz": Vector2(-122, 86),  "rot": 90.0,  "scale": 1.40},
			{"path": "res://assets/models/env_ruins/table_long.gltf",                "xz": Vector2(-16, 104),  "rot": 15.0,  "scale": 1.15},
			{"path": "res://assets/models/env_ruins/book_open.glb",                  "xz": Vector2(-16, 104),  "rot": 15.0,  "scale": 0.95, "y_off": 0.95},
			{"path": "res://assets/models/env_ruins/crates_stacked.gltf",            "xz": Vector2(16, 104),   "rot": -20.0, "scale": 1.15},
		],
		"chests": [
			{"id": "cc_1", "name": "Peti Legendaris Raid Barat",   "xz": Vector2(-24, -92), "rarity": "legendary", "gold": 1500, "item": "potion_l", "qty": 5, "rot": 25.0},
			{"id": "cc_2", "name": "Peti Menara Starlight Timur",  "xz": Vector2(24, -92),  "rarity": "legendary", "gold": 1500, "item": "potion_l", "qty": 5, "rot": -25.0},
			{"id": "cc_3", "name": "Peti Hall of Valor",           "xz": Vector2(-84, -18), "rarity": "legendary", "gold": 1100, "item": "potion_l", "qty": 4, "rot": 45.0},
			{"id": "cc_4", "name": "Peti Hall of Starlight",       "xz": Vector2(84, -18),  "rarity": "legendary", "gold": 1100, "item": "potion_l", "qty": 4, "rot": -45.0},
		],
		"gather_nodes": [
			{"name": "Inti Kosmik Raid",       "xz": Vector2(26, 14),   "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb", "scale": 1.8, "gold": 150},
			{"name": "Berlian Citadel Barat",  "xz": Vector2(-26, 14),  "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb",    "scale": 1.8, "gold": 150},
			{"name": "Inti Hall of Valor",     "xz": Vector2(-64, 16),  "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb", "scale": 1.8, "gold": 150},
			{"name": "Berlian Hall Starlight", "xz": Vector2(64, 16),   "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb",    "scale": 1.8, "gold": 150},
			{"name": "Berlian Tahta Naga",     "xz": Vector2(-28, -70), "item": "potion_l", "model": "res://assets/models/items/gem_diamond.glb",    "scale": 1.9, "gold": 180},
			{"name": "Inti Menara Abadi",      "xz": Vector2(28, -70),  "item": "potion_l", "model": "res://assets/models/items/starlight_core.glb", "scale": 1.9, "gold": 180},
		],
		"campfires": [
			{"name": "Api Suci Benteng Raid",    "xz": Vector2(-12, 98)},
			{"name": "Api Suci Halaman Tengah",  "xz": Vector2(18, 12)},
			{"name": "Api Suci Gerbang Tahta",   "xz": Vector2(-16, -54)},
		],
		"signposts": [
			{"title": "Gerbang Celestial Citadel", "xz": Vector2(12, 102), "msg": "Raid Endgame Lv.90–100 + Endless Starlight Tower! Naiki 2 Tangga Emas menuju Tahta Citadel Overlord Dragon!", "rot": 0.0},
		],
		"portals": [
			{"target": "AstralSanctum", "label": "Astral Sanctum (Lv.82-100)", "xz": Vector2(0, 124),   "tag": "default", "color": Color("#C084FC"), "rot": 180.0},
			{"target": "SunnyHarbor",   "label": "Kota SunnyHarbor (Safe)",    "xz": Vector2(-120, 76), "tag": "default", "color": Color("#45D8FF"), "rot": -90.0},
		],
		"npcs": [
			{"name": "Commander Solaris", "role": "Penjaga Menara Endless",    "xz": Vector2(-12, 105), "rot": 25.0,  "model": "res://assets/models/npcs/npc_guild_master.glb",    "line": "Selamat datang di Celestial Citadel & Starlight Tower! Hanya pahlawan terkuat yang sanggup menaklukkan 3 tingkat kastil raid ini."},
			{"name": "Vaelen",            "role": "Quartermaster Raid Endgame","xz": Vector2(12, 105),  "rot": -25.0, "model": "res://assets/models/npcs/npc_potion_merchant.glb", "line": "Pastikan perlengkapan +7 dan persediaan HP/MP Potion penuh sebelum menantang Citadel Overlord Dragon di puncak!"},
		],
		# 26 Active Endgame Raid Monsters across all 3 Monumental Sky Citadel Tiers!
		"monsters": [
			# Tier 1 West & East Garrison Forecourts (8 mobs)
			{"id": "skeleton_lord", "xz": Vector2(-64, 72), "model": "res://assets/models/monsters/skeleton.glb", "name": "Citadel Warden"},
			{"id": "bat_astral",    "xz": Vector2(-84, 82), "model": "res://assets/models/monsters/bat.glb",      "name": "Citadel Seraph Bat"},
			{"id": "skeleton_lord", "xz": Vector2(-56, 56), "model": "res://assets/models/monsters/skeleton.glb", "name": "Forecourt Knight"},
			{"id": "bat_astral",    "xz": Vector2(-94, 68), "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Wraith"},
			{"id": "skeleton_lord", "xz": Vector2(64, 72),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Citadel Warden"},
			{"id": "bat_astral",    "xz": Vector2(84, 82),  "model": "res://assets/models/monsters/bat.glb",      "name": "Citadel Seraph Bat"},
			{"id": "skeleton_lord", "xz": Vector2(56, 56),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Forecourt Knight"},
			{"id": "bat_astral",    "xz": Vector2(94, 68),  "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Wraith"},
			# Tier 2 West Hall of Valor (5 mobs)
			{"id": "skeleton_lord", "xz": Vector2(-56, -4), "model": "res://assets/models/monsters/skeleton.glb", "name": "Valor Champion"},
			{"id": "bat_astral",    "xz": Vector2(-72, 8),  "model": "res://assets/models/monsters/bat.glb",      "name": "Citadel Seraph Bat"},
			{"id": "skeleton_lord", "xz": Vector2(-76, -16),"model": "res://assets/models/monsters/skeleton.glb", "name": "Royal Dragon Guard"},
			{"id": "skeleton_lord", "xz": Vector2(-42, -18),"model": "res://assets/models/monsters/skeleton.glb", "name": "Citadel Warden"},
			{"id": "bat_astral",    "xz": Vector2(-34, 6),  "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Wraith"},
			# Tier 2 East Hall of Starlight (5 mobs)
			{"id": "skeleton_lord", "xz": Vector2(56, -4),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Starlight Champion"},
			{"id": "bat_astral",    "xz": Vector2(72, 8),   "model": "res://assets/models/monsters/bat.glb",      "name": "Citadel Seraph Bat"},
			{"id": "skeleton_lord", "xz": Vector2(76, -16), "model": "res://assets/models/monsters/skeleton.glb", "name": "Royal Dragon Guard"},
			{"id": "skeleton_lord", "xz": Vector2(42, -18), "model": "res://assets/models/monsters/skeleton.glb", "name": "Citadel Warden"},
			{"id": "bat_astral",    "xz": Vector2(34, 6),   "model": "res://assets/models/monsters/bat.glb",      "name": "Starlight Wraith"},
			# Tier 2 Center Courtyard Vanguard (2 mobs)
			{"id": "skeleton_lord", "xz": Vector2(-14, -14),"model": "res://assets/models/monsters/skeleton.glb", "name": "Citadel Vanguard"},
			{"id": "skeleton_lord", "xz": Vector2(14, -14), "model": "res://assets/models/monsters/skeleton.glb", "name": "Citadel Vanguard"},
			# Tier 3 Grand Raid Boss Throne & Endless Tower Summit (6 mobs!)
			{"id": "skeleton_lord", "xz": Vector2(-20, -68),"model": "res://assets/models/monsters/skeleton.glb", "name": "Overlord Royal Guard"},
			{"id": "skeleton_lord", "xz": Vector2(20, -68), "model": "res://assets/models/monsters/skeleton.glb", "name": "Overlord Royal Guard"},
			{"id": "bat_astral",    "xz": Vector2(-22, -92),"model": "res://assets/models/monsters/bat.glb",      "name": "Celestial Familiar"},
			{"id": "bat_astral",    "xz": Vector2(22, -92), "model": "res://assets/models/monsters/bat.glb",      "name": "Celestial Familiar"},
			{"id": "skeleton_lord", "xz": Vector2(0, -64),  "model": "res://assets/models/monsters/skeleton.glb", "name": "Tower Gatekeeper"},
			{"id": "dragon_boss",   "xz": Vector2(0, -82),  "model": "res://assets/models/monsters/dragon.glb",   "name": "Citadel Overlord Dragon (Raid Boss)"},
		],
	}
