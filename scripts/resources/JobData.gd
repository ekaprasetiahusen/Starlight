class_name JobData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var role_summary: String = ""
@export_range(1, 4) var tier: int = 1
@export var parent_job_id: String = ""
@export var base_job_id: String = "fighter"
@export var required_level: int = 1
@export var required_quest_id: String = ""
@export var advancement_cost_gold: int = 0

@export var weapon_type: String = "sword"
@export var weapon_mesh_path: String = ""
@export var offhand_mesh_path: String = ""
@export var weapon_has_starlight_glow: bool = false
@export var weapon_patk: int = 0
@export var weapon_matk: int = 0
@export var armor_def: int = 0

@export var bonus_str: int = 0
@export var bonus_agi: int = 0
@export var bonus_int: int = 0
@export var bonus_vit: int = 0

@export var passive_id: String = ""
@export var passive_name: String = ""
@export var passive_description: String = ""
@export var passive_modifiers: Dictionary = {}

@export var unlocked_skill_ids: Array[String] = []
@export var icon: Texture2D
