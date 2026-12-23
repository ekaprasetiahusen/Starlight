extends Node3D
class_name WorldZoneScene

@export var zone_id: String = "StarlightForest"
@export var display_name: String = "Hutan Starlight"
@export var level_range: String = "Lv. 1–10"
@export var map_size: float = 150.0

var spawn_points: Dictionary = {"default": Vector3(0.0, 0.3, 46.0)}
var spawned_monsters: Array[TrainingMonster] = []
var monster_packs: Array[MonsterPack] = []
var total_tree_instances: int = 0
var total_clutter_instances: int = 0
var has_roads: bool = false
var has_water: bool = false


func _ready() -> void:
	WorldMapBuilder.populate_zone(self, zone_id)


func get_spawn_position(spawn_tag: String = "default") -> Vector3:
	if spawn_points.has(spawn_tag):
		return spawn_points[spawn_tag] as Vector3
	if spawn_points.has("default"):
		return spawn_points["default"] as Vector3
	return Vector3(0.0, 0.4, 0.0)
