class_name EquipmentData
extends Resource

## 8 Equipment Slots:
## "weapon", "offhand", "head", "body", "pants", "hands", "accessory_1", "accessory_2"
const VALID_SLOTS: PackedStringArray = [
	"weapon", "offhand", "head", "body", "pants", "hands", "accessory_1", "accessory_2"
]

const RARITY_COLORS: Dictionary = {
	"common": Color("#D9E2EC"),
	"uncommon": Color("#4ADE80"),
	"rare": Color("#38BDF8"),
	"epic": Color("#C084FC"),
	"legendary": Color("#FACC15"),
}

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var slot: String = "weapon"
@export var required_level: int = 1
@export var tier_index: int = 1
@export var rarity: String = "common"
@export var allowed_base_jobs: Array[String] = ["all"]
@export var set_id: String = ""

@export var price_gold: int = 50
@export var sell_gold: int = 20
@export var can_enhance: bool = true

# Base combat & primary stat bonuses (scaled by +8% per enhance level!)
@export var patk: int = 0
@export var matk: int = 0
@export var def: int = 0
@export var max_hp: int = 0
@export var max_mp: int = 0
@export var bonus_str: int = 0
@export var bonus_agi: int = 0
@export var bonus_int: int = 0
@export var bonus_vit: int = 0
@export var crit_rate: float = 0.0
@export var attack_speed_pct: float = 0.0
@export var move_speed_pct: float = 0.0

# Visual 3D mapping
@export var mesh_path: String = ""
@export var armor_tint: Color = Color(1.0, 1.0, 1.0, 1.0)


func is_allowed_for_base_job(base_job_id: String) -> bool:
	if allowed_base_jobs.is_empty():
		return true
	return ("all" in allowed_base_jobs) or (base_job_id in allowed_base_jobs)


func get_rarity_color() -> Color:
	return RARITY_COLORS.get(rarity, RARITY_COLORS["common"]) as Color


func get_enhanced_multiplier(enhance_level: int) -> float:
	var lv: int = clampi(enhance_level, 0, 10)
	return 1.0 + float(lv) * 0.08


func get_scaled_stats(enhance_level: int = 0) -> Dictionary:
	var mult: float = get_enhanced_multiplier(enhance_level)
	return {
		"patk": int(round(float(patk) * mult)),
		"matk": int(round(float(matk) * mult)),
		"def": int(round(float(def) * mult)),
		"max_hp": int(round(float(max_hp) * mult)),
		"max_mp": int(round(float(max_mp) * mult)),
		"str": int(round(float(bonus_str) * mult)),
		"agi": int(round(float(bonus_agi) * mult)),
		"int": int(round(float(bonus_int) * mult)),
		"vit": int(round(float(bonus_vit) * mult)),
		"crit_rate": crit_rate * mult,
		"attack_speed_pct": attack_speed_pct * mult,
		"move_speed_pct": move_speed_pct * mult,
	}
