class_name PetData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var theme: String = ""
# Empty array means universal — usable by all 21 Jobs!
@export var allowed_jobs: Array[String] = []
@export var egg_item_id: String = ""
@export var shop_price_gold: int = 250

@export var passive_stat_type: String = "hp_vit"
@export var passive_base_pct: float = 0.06
@export var passive_max_pct: float = 0.24
@export var passive_description: String = ""

@export var active_skill_name: String = ""
@export var active_skill_description: String = ""
@export var active_skill_cooldown: float = 10.0
@export var active_skill_effects: Dictionary = {}

@export var stage_names: Array[String] = []
@export var stage_model_paths: Array[String] = []
@export var evolve_level_stage2: int = 25
@export var evolve_level_stage3: int = 60
@export var aura_level: int = 90
@export var mount_unlock_stage: int = 2
@export var mount_speed_bonus_stage2: float = 0.45
@export var mount_speed_bonus_stage3: float = 0.75
@export var mount_motion_style: String = "bounce"


func is_allowed_for_job(job_id: String) -> bool:
	return allowed_jobs.is_empty() or job_id in allowed_jobs


func get_passive_pct(pet_level: int, affinity: float) -> float:
	var lv_ratio: float = clampf(float(pet_level - 1) / 99.0, 0.0, 1.0)
	var pct: float = lerpf(passive_base_pct, passive_max_pct, lv_ratio)
	if affinity >= 80.0:
		pct *= 1.20
	return pct


func get_stage_for_level(pet_level: int) -> int:
	if pet_level >= evolve_level_stage3:
		return 3
	if pet_level >= evolve_level_stage2:
		return 2
	return 1


func get_mount_speed_bonus(stage: int) -> float:
	if stage >= 3:
		return mount_speed_bonus_stage3
	if stage >= mount_unlock_stage:
		return mount_speed_bonus_stage2
	return 0.0
