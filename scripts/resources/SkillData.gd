class_name SkillData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var job_id: String = ""
@export_range(1, 4) var tier: int = 1
@export var is_ultimate: bool = false
@export var skill_type: String = "melee_single"
@export var is_magic: bool = false
@export var multiplier: float = 1.0
@export var mp_cost: int = 0
@export var cooldown: float = 3.0
@export var range_m: float = 2.5
@export var aoe_radius: float = 0.0
@export var max_level: int = 10
@export var scaling_per_level: float = 0.10
# Tiap level skill di atas Lv.1 memotong cooldown & biaya MP (persentase dari nilai dasar).
@export var cooldown_reduction_per_level: float = 0.03
@export var mp_cost_reduction_per_level: float = 0.02
@export var effects: Dictionary = {}
@export var description: String = ""
@export var icon: Texture2D
@export var icon_path: String = ""
@export var sfx_path: String = ""


func get_icon_texture() -> Texture2D:
	if icon != null:
		return icon
	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		var res: Resource = load(icon_path)
		if res is Texture2D:
			return res as Texture2D
	return null


func get_effective_multiplier(skill_level: int) -> float:
	var clamped_lv: int = clampi(skill_level, 1, max_level)
	return multiplier * (1.0 + float(clamped_lv - 1) * scaling_per_level)


# Cooldown dasar setelah bonus level skill (Lv.10 default: -27%).
func get_effective_cooldown(skill_level: int) -> float:
	var clamped_lv: int = clampi(skill_level, 1, max_level)
	return cooldown * maxf(0.4, 1.0 - float(clamped_lv - 1) * cooldown_reduction_per_level)


# Biaya MP dasar setelah bonus level skill (Lv.10 default: -18%).
func get_effective_mp_cost(skill_level: int) -> int:
	var clamped_lv: int = clampi(skill_level, 1, max_level)
	return maxi(0, int(round(float(mp_cost) * maxf(0.4, 1.0 - float(clamped_lv - 1) * mp_cost_reduction_per_level))))
