class_name FeatureFlags
extends Resource

@export var enable_auto_battle: bool = true
@export var enable_pet_mount: bool = true
@export var enable_store: bool = true
@export var enable_repeatable_quests: bool = true
@export var enable_starlight_styled_model: bool = false
@export var enable_debug_overlay: bool = false
@export var custom_flags: Dictionary = {}


func is_enabled(flag_name: String) -> bool:
	if custom_flags.has(flag_name):
		return bool(custom_flags[flag_name])
	var prop_val: Variant = get(flag_name)
	if prop_val is bool:
		return prop_val
	return false
