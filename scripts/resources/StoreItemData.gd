class_name StoreItemData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
# "cosmetics", "pet_skins", "bundles"
@export var tab: String = "cosmetics"
@export var description: String = ""
@export var price_gold: int = 0
@export var price_starlight_coins: int = 0
@export var cosmetic_slot: String = ""
@export var model_path: String = ""
# Each entry: {"item_id": String, "qty": int}
@export var grant_items: Array[Dictionary] = []
@export var is_one_time: bool = true
@export var icon: Texture2D
