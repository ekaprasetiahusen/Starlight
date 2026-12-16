extends Node3D
class_name LootBeam

# Vertical glowing rarity pillar for Monster Hunting Loot Drops (6 Rarity Tiers)
const RARITY_COLORS: Dictionary = {
	"common": Color("#E2E8F0"),
	"uncommon": Color("#4EC96B"),
	"rare": Color("#3B9EFF"),
	"epic": Color("#9B5DE5"),
	"legendary": Color("#FFD859"),
	"mythic": Color("#FF85F3"),
}

var _pillar: MeshInstance3D
var _ring: MeshInstance3D
var _t: float = 0.0


func setup(rarity: String = "rare") -> void:
	var rkey: String = rarity.to_lower()
	var col: Color = RARITY_COLORS.get(rkey, Color("#3B9EFF")) as Color
	var h: float = 0.6
	if rkey == "uncommon":
		h = 1.6
	elif rkey == "rare":
		h = 3.0
	elif rkey == "epic":
		h = 4.4
	elif rkey == "legendary":
		h = 6.0
	elif rkey == "mythic":
		h = 7.5

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.34)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.6 if rkey in ["legendary", "mythic"] else 1.7
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_pillar = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.24
	cyl.height = h
	cyl.material = mat
	_pillar.mesh = cyl
	_pillar.position = Vector3(0.0, h * 0.5, 0.0)
	add_child(_pillar)

	_ring = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 0.28
	tor.outer_radius = 0.38
	tor.material = mat
	_ring.mesh = tor
	_ring.position = Vector3(0.0, 0.05, 0.0)
	add_child(_ring)


func _process(delta: float) -> void:
	_t += delta
	if _ring != null:
		var s: float = 0.92 + 0.14 * sin(_t * 4.5)
		_ring.scale = Vector3(s, 1.0, s)
	if _pillar != null:
		_pillar.rotate_y(delta * 1.5)
