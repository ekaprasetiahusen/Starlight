class_name EquipmentSetData
extends Resource

## Defines 2-piece and 4-piece Armor Set Bonuses per 5-level tier (Lv. 1, 5, 10, ..., 100)
@export var id: String = ""
@export var display_name: String = ""
@export var required_level: int = 1
@export var tier_index: int = 1
@export var base_job_id: String = "fighter"
@export var rarity: String = "common"

## Keys supported: "def", "max_hp", "max_mp", "patk", "matk", "str", "agi", "int", "vit",
## "crit_rate", "def_pct", "max_hp_pct", "patk_pct", "matk_pct", "move_speed_pct", "attack_speed_pct"
@export var bonus_2pc_desc: String = ""
@export var bonus_2pc_stats: Dictionary = {}
@export var bonus_4pc_desc: String = ""
@export var bonus_4pc_stats: Dictionary = {}
