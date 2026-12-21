extends RefCounted

const RECIPES := {
	"healing_potion": ["monster_blood", "undead_ash"],
	"sharpening_stone": ["weapon_shard", "weapon_shard", "weapon_shard", "weapon_shard"],
	"light_elixir": ["beast_eye", "beast_eye", "beast_eye", "beast_eye"],
	"poison_resistance_potion": ["monster_blood", "poison_sample"],
	"fire_resistance_potion": ["monster_blood", "fire_essence"],
	"frost_resistance_potion": ["unmelting_ice"],
}
const RESISTANCE_POTIONS := ["poison_resistance_potion", "fire_resistance_potion", "frost_resistance_potion"]
const ANIMALS := ["prison_rat", "rat_swarm", "hound", "infected_wolf"]
const ORCS := ["orc", "fat_orc", "warden"]
const ARMED := ["armored_guard", "shield_bearer", "royal_executioner", "blacksmith", "jailer", "torchbearer"]


static func material_chances(enemy_id: String, chance: float, effects: Array[Dictionary]) -> Dictionary:
	var skeleton := enemy_id.begins_with("skeleton_")
	var chances := {}
	if not skeleton and enemy_id not in ["ghost", "exploding_corpse", "stone_golem"]:
		chances["monster_blood"] = 0.03
	if skeleton:
		chances["undead_ash"] = chance
		chances["unmelting_ice"] = 0.01
	if skeleton or enemy_id in ORCS or enemy_id in ARMED:
		chances["weapon_shard"] = chance
	if enemy_id in ANIMALS:
		chances["beast_eye"] = chance
	if enemy_id == "plague_bearer":
		chances["poison_sample"] = 0.5
	for effect in effects:
		match effect.get("type"):
			"poison": chances["poison_sample"] = 0.5
			"fire":
				if enemy_id != "blacksmith":
					chances["fire_essence"] = 0.5
			"frost": chances["unmelting_ice"] = 0.3
	return chances


static func roll_loot(enemy_id: String, chance: float, effects: Array[Dictionary] = []) -> Array[String]:
	var drops: Array[String] = []
	if chance <= 0:
		return drops
	if randf() < chance:
		drops.append("recipe_" + str(RECIPES.keys().pick_random()))
	for potion in RESISTANCE_POTIONS:
		if randf() < 0.01:
			drops.append(potion)
	var chances := material_chances(enemy_id, chance, effects)
	for material in chances:
		if randf() < chances[material]:
			drops.append(material)
	if enemy_id == "blacksmith":
		for i in 5:
			drops.append("fire_essence")
	return drops
