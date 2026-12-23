class_name MonsterData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var zone_id: String = "StarlightForest"
@export var level: int = 1
@export var is_mini_boss: bool = false
@export var is_boss: bool = false

@export var max_hp: int = 85
@export var atk: int = 10
@export var def: int = 3
@export var exp_reward: int = 42
@export var gold_reward: int = 12
@export var starlight_coins_reward: int = 0
@export var starlight_coins_chance: float = 0.0

@export var model_path: String = ""
@export var model_scale: float = 1.0
@export var aggro_radius: float = 6.0
@export var leash_radius: float = 18.0
@export var respawn_time: float = 8.0
@export var aoe_telegraph_duration: float = 1.8
@export var aoe_multiplier: float = 2.3

# Pack / Squad settings (same-species group led by 1 Pack Leader)
@export var pack_enabled: bool = true
@export var pack_min_size: int = 3
@export var pack_max_size: int = 4
@export var leader_title_prefix: String = "Alpha"

# Each entry: {"item_id": String, "chance": float (0..1), "min_qty": int, "max_qty": int}
@export var drops: Array[Dictionary] = []
