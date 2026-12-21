extends RefCounted

const ATLAS := preload("res://assets/ui/items.png")
const KEY_ATLAS := preload("res://assets/ui/boss_keys.svg")
const CRAFT_ATLAS := preload("res://assets/ui/crafting.svg")
const CRAFT_CELLS := ["monster_blood","undead_ash","weapon_shard","beast_eye","recipe_healing_potion","recipe_sharpening_stone","recipe_light_elixir","open_scroll","crafting_kit",
	"poison_sample", "fire_essence", "unmelting_ice", "recipe_poison_resistance_potion", "recipe_fire_resistance_potion", "recipe_frost_resistance_potion"
]
const KEY_CELLS := {"jailer_key": 0, "blacksmith_key": 1, "necromancer_key": 2}
const SIDE := 16
const CELLS := {
	"dull_knife": 0,
	"rusty_dagger": 1,
	"rusty_sword": 2,
	"throwing_dagger": 3, # Ветхий лук сохранил старый ID.
	"short_sword": 4,
	"duelist_sword": 5,
	"flame_blade": 6,
	"fang_blade": 7,
	"bow": 8,
	"golden_bow": 9,
	"frost_bow": 10,
	"ice_hammer": 11,
	"titan_hammer": 12,
	"ebonite_knuckles": 13,
	"shield": 14,
	"health_ring": 15,
	"accuracy_ring": 16,
	"protection_ring": 17,
	"range_ring": 18,
	"weight_ring": 19,
	"dash_ring": 20,
	"frost_ring": 21,
	"heat_ring": 22,
	"toxin_ring": 23,
	"wind_ring": 24,
	"recovery_ring": 25,
	"sight_ring": 26,
	"moon_necklace": 27,
	"strength_necklace": 28,
	"hunter_necklace": 29,
	"miasma_necklace": 30,
	"onslaught_necklace": 31,
	"flame_amulet": 32,
	"serpent_amulet": 33,
	"winter_amulet": 34,
	"healing_potion": 35,
	"greater_healing_potion": 36,
	"light_elixir": 37,
	"endurance_elixir": 38,
	"active_attack_potion": 39,
	"active_attack_projectile_potion": 40,
	"auto_attack_potion": 41,
	"speed_potion": 42,
	"dash_potion": 43,
	"fire_resistance_potion": 44,
	"frost_resistance_potion": 45,
	"poison_resistance_potion": 46,
	"fire_oil": 47,
	"throwing_poison": 48,
	"worn_helmet": 49,
	"worn_armor": 50,
	"worn_gloves": 51,
	"worn_boots": 52,
	"health_helmet": 53,
	"health_armor": 54,
	"health_gloves": 55,
	"health_boots": 56,
	"guard_helmet": 57,
	"guard_armor": 58,
	"ice_helmet": 59,
	"ice_armor": 60,
	"hunter_hood": 61,
	"hunter_cloak": 62,
	"shadow_hood": 63,
	"shadow_cloak": 64,
	"shadow_boots": 65,
	"shadow_gloves": 66,
	"messenger_boots": 67,
	"messenger_gloves": 68,
	"ranger_boots": 69,
	"ranger_cloak": 70,
	"fang_gloves": 71,
	"alchemist_gloves": 72,
	"duelist_gloves": 73,
	"titan_armor": 74,
	"flame_ring_mail": 75,
	"plague_mask": 76,
	"sharpening_stone": 77,
	"soul_stone": 78,
	"upgrade_tools": 79,
	"gold_reward": 80,
}


static func get_icon(item_id: String) -> AtlasTexture:
	var icon := AtlasTexture.new()
	var index := CRAFT_CELLS.find(item_id)
	if item_id == "portal_stone":
		icon.atlas = preload("res://assets/portal_stone.svg")
		index = 0
	elif item_id == "warden_axe":
		icon.atlas = preload("res://assets/ui/warden_axe.svg")
		index = 0
	elif item_id == "warden_skull":
		icon.atlas = preload("res://assets/ui/warden_skull.svg")
		index = 0
	elif index >= 0:
		icon.atlas = CRAFT_ATLAS
	elif KEY_CELLS.has(item_id):
		icon.atlas = KEY_ATLAS
		index = KEY_CELLS[item_id]
	else:
		icon.atlas = ATLAS
		index = CELLS[item_id]
	var columns := icon.atlas.get_width() / SIDE
	icon.region = Rect2(index % columns * SIDE, index / columns * SIDE, SIDE, SIDE)
	icon.filter_clip = true
	return icon
