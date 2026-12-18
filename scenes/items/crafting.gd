extends RefCounted

const RECIPES := {
	"healing_potion": ["monster_blood", "undead_ash"],
	"sharpening_stone": ["weapon_shard", "weapon_shard", "weapon_shard", "weapon_shard"],
	"light_elixir": ["beast_eye", "beast_eye", "beast_eye", "beast_eye"],
}
const ANIMALS := ["prison_rat", "rat_swarm", "hound", "infected_wolf"]
const ORCS := ["orc", "fat_orc"]
const ARMED := ["armored_guard", "shield_bearer", "royal_executioner", "blacksmith", "jailer", "torchbearer"]


static func roll_loot(enemy_id: String, chance: float) -> Array[String]:
	var drops: Array[String] = []
	if chance <= 0:
		return drops
	var skeleton := enemy_id.begins_with("skeleton_")
	if randf() < chance:
		drops.append("recipe_" + str(RECIPES.keys().pick_random()))
	if (enemy_id in ANIMALS or enemy_id in ORCS) and randf() < chance:
		drops.append("monster_blood")
	if skeleton and randf() < chance:
		drops.append("undead_ash")
	if (skeleton or enemy_id in ORCS or enemy_id in ARMED) and randf() < chance:
		drops.append("weapon_shard")
	if enemy_id in ANIMALS and randf() < chance:
		drops.append("beast_eye")
	return drops
