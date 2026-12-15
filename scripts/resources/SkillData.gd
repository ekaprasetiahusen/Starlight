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
@export var effects: Dictionary = {}
@export var description: String = ""
@export var icon: Texture2D


func get_effective_multiplier(skill_level: int) -> float:
	var clamped_lv: int = clampi(skill_level, 1, max_level)
	return multiplier * (1.0 + float(clamped_lv - 1) * scaling_per_level)
