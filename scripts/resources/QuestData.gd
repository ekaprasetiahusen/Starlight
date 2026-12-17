class_name QuestData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
# "main", "side", "daily"
@export var quest_category: String = "main"
# "story", "guild", "government", "guild_government"
@export var issuer_type: String = "story"
@export var issuer_npc_id: String = ""
@export var zone_id: String = "StarlightForest"
@export var required_level: int = 1
@export var recommended_level: int = 1
@export var prerequisite_quest_id: String = ""
@export var is_repeatable: bool = false
@export var description: String = ""

# Each objective: {"type": "kill"|"talk"|"visit"|"deliver"|"enhance"|"pet_evolve", "target_id": String, "required": int}
@export var objectives: Array[Dictionary] = []

@export var reward_exp: int = 0
@export var reward_gold: int = 0
@export var reward_starlight_coins: int = 0
@export var guild_exp_reward: int = 0
@export var gov_rep_reward: int = 0
# Each item: {"item_id": String, "qty": int}
@export var reward_items: Array[Dictionary] = []
@export var reward_guild_rank: String = ""
@export var reward_citizen_title: String = ""
@export var unlocks_zone_id: String = ""
@export var advances_job_tier: int = 0

# Story & Dialogue fields (06_STORY_LORE_AND_DIALOGUES.md)
@export var story_act: int = 0
# Each line: {"speaker": String, "npc_id": String, "emotion": String, "text": String}
@export var accept_dialogue: Array[Dictionary] = []
@export var progress_dialogue: Array[Dictionary] = []
@export var complete_dialogue: Array[Dictionary] = []
