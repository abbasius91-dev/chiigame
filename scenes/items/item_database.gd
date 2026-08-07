class_name ItemDatabase
extends RefCounted

const BACKPACK_CAPACITY := 20
const MAX_UPGRADE_LEVEL := 5
const RARITY_IDS: Array[String] = ["common", "quality", "rare", "epic"]

const ITEM_SCENES := {
	"health_helmet": preload("res://scenes/items/common/health_helmet.tscn"),
	"health_gloves": preload("res://scenes/items/common/health_gloves.tscn"),
	"healing_potion": preload("res://scenes/items/common/healing_potion.tscn"),
	"upgrade_tools": preload("res://scenes/items/quality/upgrade_tools.tscn"),
	"fire_resistance_potion": preload("res://scenes/items/quality/fire_resistance_potion.tscn"),
	"poison_resistance_potion": preload("res://scenes/items/quality/poison_resistance_potion.tscn"),
	"frost_resistance_potion": preload("res://scenes/items/quality/frost_resistance_potion.tscn"),
	"health_armor": preload("res://scenes/items/quality/health_armor.tscn"),
	"health_boots": preload("res://scenes/items/quality/health_boots.tscn"),
	"shield": preload("res://scenes/items/rare/shield.tscn"),
	"short_sword": preload("res://scenes/items/rare/short_sword.tscn"),
	"greatsword": preload("res://scenes/items/epic/greatsword.tscn"),
}

const SLOT_NAMES := {
	"head": "ГОЛОВА",
	"chest": "ТЕЛО",
	"hands": "РУКИ",
	"legs": "НОГИ",
	"main_hand": "ОРУЖИЕ",
	"off_hand": "ВТОРАЯ РУКА",
	"ring_left": "КОЛЬЦО 1",
	"ring_right": "КОЛЬЦО 2",
	"necklace": "ОЖЕРЕЛЬЕ",
}


static func get_item(item_id: String) -> Dictionary:
	if not ITEM_SCENES.has(item_id):
		return {}
	var item_scene := ITEM_SCENES[item_id] as PackedScene
	var item_definition := item_scene.instantiate()
	var item_data: Dictionary = item_definition.call("to_item_data")
	item_definition.free()
	return item_data


static func create_reward_pools() -> Dictionary:
	var pools := {}
	for rarity_id: String in RARITY_IDS:
		pools[rarity_id] = [] as Array[String]
	for item_id: String in ITEM_SCENES.keys():
		var item := get_item(item_id)
		var rarity_id := String(item.get("rarity", "common"))
		var pool: Array[String] = pools[rarity_id]
		pool.append(item_id)
		pools[rarity_id] = pool
	return pools


static func get_reward_text(item_id: String) -> String:
	var item := get_item(item_id)
	return "%s\n\n%s" % [String(item.get("name", item_id)).to_upper(), String(item.get("description", ""))]
