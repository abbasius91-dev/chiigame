class_name ItemDatabase
extends RefCounted

const BACKPACK_CAPACITY := 20
const MAX_UPGRADE_LEVEL := 5
const RARITY_IDS: Array[String] = ["common", "quality", "rare", "epic"]
const UPGRADE_TOOLS_PRICE := 100

const ITEM_SCENES := {
	"health_helmet": preload("res://scenes/items/common/health_helmet.tscn"),
	"health_gloves": preload("res://scenes/items/common/health_gloves.tscn"),
	"healing_potion": preload("res://scenes/items/common/healing_potion.tscn"),
	"upgrade_tools": preload("res://scenes/items/quality/upgrade_tools.tscn"),
	"fire_resistance_potion": preload("res://scenes/items/quality/fire_resistance_potion.tscn"),
	"poison_resistance_potion": preload("res://scenes/items/quality/poison_resistance_potion.tscn"),
	"frost_resistance_potion": preload("res://scenes/items/quality/frost_resistance_potion.tscn"),
	"health_armor": preload("res://scenes/items/common/health_armor.tscn"),
	"health_boots": preload("res://scenes/items/common/health_boots.tscn"),
	"shield": preload("res://scenes/items/rare/shield.tscn"),
	"short_sword": preload("res://scenes/items/rare/short_sword.tscn"),
	"greatsword": preload("res://scenes/items/epic/greatsword.tscn"),
}

# Content that does not need a unique script is stored as data and behaves like
# an inherited BaseItemDefinition scene. Unique visual scenes can replace any
# entry later without changing inventory or reward code.
const CATALOG_ITEMS := {
	# Rings.
	"health_ring": {"name": "Кольцо здоровья", "short_name": "КОЛЬЦО HP", "rarity": "common", "slot": "ring", "max_health": 10.0},
	"accuracy_ring": {"name": "Кольцо точности", "short_name": "ТОЧНОСТЬ", "rarity": "quality", "slot": "ring", "quick_attack_damage": 5.0, "set_id": "duelist"},
	"weight_ring": {"name": "Кольцо тяжести", "short_name": "ТЯЖЕСТЬ", "rarity": "quality", "slot": "ring", "heavy_attack_damage": 8.0, "set_id": "titan"},
	"range_ring": {"name": "Кольцо дальности", "short_name": "ДАЛЬНОСТЬ", "rarity": "quality", "slot": "ring", "ranged_attack_range": 25.0, "set_id": "ranger"},
	"wind_ring": {"name": "Кольцо ветра", "short_name": "ВЕТЕР", "rarity": "rare", "slot": "ring", "dash_speed": 50.0, "set_id": "messenger"},
	"protection_ring": {"name": "Кольцо защиты", "short_name": "ЗАЩИТА", "rarity": "quality", "slot": "ring", "max_health": 15.0, "set_id": "gate_guard"},
	"heat_ring": {"name": "Кольцо жара", "short_name": "ЖАР", "rarity": "rare", "slot": "ring", "resistances": ["fire"], "set_id": "castle_flame"},
	"frost_ring": {"name": "Кольцо инея", "short_name": "ИНЕЙ", "rarity": "rare", "slot": "ring", "resistances": ["frost"], "set_id": "ice_guard"},
	"toxin_ring": {"name": "Кольцо токсина", "short_name": "ТОКСИН", "rarity": "rare", "slot": "ring", "resistances": ["poison"], "set_id": "poison_fang"},
	"sight_ring": {"name": "Кольцо зрения", "short_name": "ЗРЕНИЕ", "rarity": "epic", "slot": "ring", "vision_radius": 50.0, "ranged_attack_range": 50.0, "set_id": "night_hunter"},
	"recovery_ring": {"name": "Кольцо восстановления", "short_name": "ЛЕЧЕНИЕ", "rarity": "epic", "slot": "ring", "on_kill_heal": 3.0},
	"dash_ring": {"name": "Кольцо рывка", "short_name": "РЫВОК", "rarity": "rare", "slot": "ring", "dash_cooldown_reduction": 0.12},
	# Necklaces.
	"strength_necklace": {"name": "Ожерелье силы", "short_name": "СИЛА", "rarity": "quality", "slot": "necklace", "heavy_attack_damage": 6.0, "set_id": "titan"},
	"onslaught_necklace": {"name": "Ожерелье натиска", "short_name": "НАТИСК", "rarity": "rare", "slot": "necklace", "quick_attack_damage": 6.0, "set_id": "duelist"},
	"hunter_necklace": {"name": "Ожерелье охотника", "short_name": "ОХОТНИК", "rarity": "quality", "slot": "necklace", "ranged_attack_damage": 5.0, "set_id": "ranger"},
	"flame_amulet": {"name": "Амулет пламени", "short_name": "ПЛАМЯ", "rarity": "rare", "slot": "necklace", "quick_attack_damage": 4.0, "resistances": ["fire"], "set_id": "castle_flame"},
	"winter_amulet": {"name": "Амулет зимы", "short_name": "ЗИМА", "rarity": "rare", "slot": "necklace", "heavy_attack_damage": 5.0, "resistances": ["frost"], "set_id": "ice_guard"},
	"miasma_necklace": {"name": "Ожерелье миазмов", "short_name": "МИАЗМЫ", "rarity": "rare", "slot": "necklace", "max_health": 10.0, "resistances": ["poison"], "set_id": "plague_doctor"},
	"serpent_amulet": {"name": "Амулет змея", "short_name": "ЗМЕЙ", "rarity": "rare", "slot": "necklace", "quick_attack_damage": 4.0, "resistances": ["poison"], "set_id": "poison_fang"},
	"moon_necklace": {"name": "Ожерелье луны", "short_name": "ЛУНА", "rarity": "epic", "slot": "necklace", "ranged_attack_damage": 8.0, "vision_radius": 30.0, "set_id": "night_hunter"},
	# Additional consumables.
	"quick_attack_potion": {"name": "Зелье быстрой атаки", "short_name": "БЫСТРАЯ +6", "rarity": "quality", "type": "consumable", "effect": "quick_attack", "value": 6.0},
	"heavy_attack_potion": {"name": "Зелье мощной атаки", "short_name": "МОЩНАЯ +12", "rarity": "quality", "type": "consumable", "effect": "heavy_attack", "value": 12.0},
	"ranged_attack_potion": {"name": "Зелье дальнего боя", "short_name": "ДАЛЬНЯЯ +8", "rarity": "quality", "type": "consumable", "effect": "ranged_attack", "value": 8.0},
	"speed_potion": {"name": "Зелье скорости", "short_name": "СКОРОСТЬ", "rarity": "quality", "type": "consumable", "effect": "move_speed", "value": 35.0},
	"dash_potion": {"name": "Зелье рывка", "short_name": "РЫВОК", "rarity": "rare", "type": "consumable", "effect": "dash_cooldown", "value": 0.2},
	"greater_healing_potion": {"name": "Большое зелье лечения", "short_name": "ЛЕЧЕНИЕ 80", "rarity": "rare", "type": "consumable", "effect": "healing", "value": 80.0},
	"endurance_elixir": {"name": "Эликсир стойкости", "short_name": "СТОЙКОСТЬ", "rarity": "rare", "type": "consumable", "effect": "temporary_health", "value": 30.0},
	"light_elixir": {"name": "Эликсир света", "short_name": "СВЕТ", "rarity": "common", "type": "consumable", "effect": "vision_radius", "value": 35.0},
	"sharpening_stone": {"name": "Точильный камень", "short_name": "ЗАТОЧКА", "rarity": "common", "type": "consumable", "effect": "all_melee", "value": 3.0},
	"throwing_metal": {"name": "Метательный металл", "short_name": "ДВОЙНОЙ НОЖ", "rarity": "rare", "type": "consumable", "effect": "double_dagger", "value": 1.0},
	"fire_oil": {"name": "Огненное масло", "short_name": "ОГОНЬ", "rarity": "rare", "type": "consumable", "effect": "quick_fire", "value": 2.0},
	# Two simple pieces per set; jewelry above supplies the third piece.
	"shadow_cloak": {"name": "Плащ бегущего по теням", "short_name": "ПЛАЩ ТЕНИ", "rarity": "quality", "slot": "chest", "move_speed": 20.0, "set_id": "shadow_runner"},
	"shadow_boots": {"name": "Сапоги бегущего по теням", "short_name": "САПОГИ ТЕНИ", "rarity": "quality", "slot": "legs", "dash_speed": 40.0, "set_id": "shadow_runner"},
	"shadow_gloves": {"name": "Перчатки бегущего по теням", "short_name": "ПЕРЧАТКИ ТЕНИ", "rarity": "quality", "slot": "hands", "move_speed": 10.0, "set_id": "shadow_runner"},
	"duelist_sword": {"name": "Короткий меч дуэлянта", "short_name": "МЕЧ ДУЭЛЯНТА", "rarity": "rare", "slot": "main_hand", "quick_attack_damage": 5.0, "set_id": "duelist"},
	"duelist_gloves": {"name": "Перчатки дуэлянта", "short_name": "ПЕРЧАТКИ", "rarity": "rare", "slot": "hands", "quick_attack_damage": 5.0, "set_id": "duelist"},
	"titan_armor": {"name": "Нагрудник титана", "short_name": "БРОНЯ ТИТАНА", "rarity": "rare", "slot": "chest", "max_health": 15.0, "set_id": "titan"},
	"titan_hammer": {"name": "Двуручный молот титана", "short_name": "МОЛОТ ТИТАНА", "rarity": "rare", "slot": "main_hand", "two_handed": true, "heavy_attack_damage": 8.0, "set_id": "titan"},
	"ranger_cloak": {"name": "Плащ следопыта", "short_name": "ПЛАЩ", "rarity": "quality", "slot": "chest", "ranged_attack_damage": 5.0, "set_id": "ranger"},
	"ranger_boots": {"name": "Ботинки следопыта", "short_name": "БОТИНКИ", "rarity": "quality", "slot": "legs", "ranged_attack_range": 25.0, "set_id": "ranger"},
	"flame_blade": {"name": "Клинок углей", "short_name": "КЛИНОК УГЛЕЙ", "rarity": "rare", "slot": "main_hand", "quick_attack_damage": 4.0, "set_id": "castle_flame"},
	"flame_ring_mail": {"name": "Кольчуга жара", "short_name": "КОЛЬЧУГА", "rarity": "rare", "slot": "chest", "max_health": 10.0, "set_id": "castle_flame"},
	"ice_helmet": {"name": "Ледяной шлем", "short_name": "ШЛЕМ ЛЬДА", "rarity": "rare", "slot": "head", "max_health": 10.0, "set_id": "ice_guard"},
	"ice_armor": {"name": "Ледяная броня", "short_name": "БРОНЯ ЛЬДА", "rarity": "rare", "slot": "chest", "max_health": 10.0, "set_id": "ice_guard"},
	"plague_mask": {"name": "Маска лекаря", "short_name": "МАСКА", "rarity": "rare", "slot": "head", "max_health": 10.0, "set_id": "plague_doctor"},
	"alchemist_gloves": {"name": "Перчатки алхимика", "short_name": "АЛХИМИК", "rarity": "rare", "slot": "hands", "quick_attack_damage": 4.0, "set_id": "plague_doctor"},
	"fang_blade": {"name": "Кинжал клыка", "short_name": "КЛЫК", "rarity": "rare", "slot": "main_hand", "quick_attack_damage": 4.0, "set_id": "poison_fang"},
	"fang_gloves": {"name": "Перчатки клыка", "short_name": "ПЕРЧАТКИ", "rarity": "rare", "slot": "hands", "quick_attack_damage": 4.0, "set_id": "poison_fang"},
	"guard_helmet": {"name": "Шлем стража", "short_name": "ШЛЕМ СТРАЖА", "rarity": "quality", "slot": "head", "max_health": 10.0, "set_id": "gate_guard"},
	"guard_armor": {"name": "Броня стража", "short_name": "БРОНЯ СТРАЖА", "rarity": "quality", "slot": "chest", "max_health": 10.0, "set_id": "gate_guard"},
	"messenger_gloves": {"name": "Перчатки гонца", "short_name": "ПЕРЧАТКИ", "rarity": "quality", "slot": "hands", "move_speed": 20.0, "set_id": "messenger"},
	"messenger_boots": {"name": "Сапоги гонца", "short_name": "САПОГИ", "rarity": "quality", "slot": "legs", "dash_speed": 40.0, "set_id": "messenger"},
	"hunter_hood": {"name": "Капюшон ночного охотника", "short_name": "КАПЮШОН", "rarity": "epic", "slot": "head", "vision_radius": 25.0, "set_id": "night_hunter"},
	"hunter_cloak": {"name": "Плащ ночного охотника", "short_name": "ПЛАЩ", "rarity": "epic", "slot": "chest", "ranged_attack_damage": 5.0, "set_id": "night_hunter"},
}

const SET_DEFINITIONS := {
	"prisoner": {"full_count": 4, "health": 20.0, "on_kill_heal": 5.0},
	"shadow_runner": {"full_count": 3, "move_speed": 20.0, "dash_cooldown_reduction": 0.15},
	"duelist": {"full_count": 3, "quick_attack_damage": 10.0, "third_quick_bonus": 20.0},
	"titan": {"full_count": 3, "heavy_attack_damage": 12.0, "heavy_radius": 40.0},
	"ranger": {"full_count": 3, "ranged_attack_damage": 8.0, "ranged_range": 60.0},
	"castle_flame": {"full_count": 3, "resistance": "fire", "quick_fire": true},
	"ice_guard": {"full_count": 3, "resistance": "frost", "heavy_frost": true},
	"plague_doctor": {"full_count": 3, "resistance": "poison", "healing_bonus": 5.0},
	"poison_fang": {"full_count": 3, "resistance": "poison", "quick_poison": true},
	"gate_guard": {"full_count": 4, "health": 40.0},
	"messenger": {"full_count": 3, "move_speed": 40.0, "dash_speed": 100.0},
	"night_hunter": {"full_count": 4, "ranged_range": 80.0, "vision_radius": 80.0},
}

const SET_NAMES := {
	"prisoner": "Стойкость узника", "shadow_runner": "Бегущий по теням",
	"duelist": "Дуэлянт", "titan": "Титан", "ranger": "Следопыт",
	"castle_flame": "Пламя замка", "ice_guard": "Ледяная стража",
	"plague_doctor": "Чумной лекарь", "poison_fang": "Ядовитый клык",
	"gate_guard": "Страж ворот", "messenger": "Гонец",
	"night_hunter": "Ночной охотник",
}

const LEGACY_SET_MEMBERSHIP := {
	"health_helmet": "prisoner", "health_armor": "prisoner",
	"health_gloves": "prisoner", "health_boots": "prisoner",
	"shield": "gate_guard",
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
	var item_data: Dictionary = {}
	if ITEM_SCENES.has(item_id):
		var item_scene := ITEM_SCENES[item_id] as PackedScene
		var item_definition := item_scene.instantiate()
		item_data = item_definition.call("to_item_data")
		item_definition.free()
	elif CATALOG_ITEMS.has(item_id):
		item_data = (CATALOG_ITEMS[item_id] as Dictionary).duplicate(true)
	else:
		return {}
	item_data["id"] = item_id
	item_data["name"] = String(item_data.get("name", item_id))
	item_data["short_name"] = String(item_data.get("short_name", item_data["name"]))
	item_data["description"] = String(item_data.get("description", _build_description(item_data)))
	item_data["type"] = String(item_data.get("type", "equipment"))
	item_data["rarity"] = String(item_data.get("rarity", "common"))
	item_data["slot"] = String(item_data.get("slot", ""))
	if LEGACY_SET_MEMBERSHIP.has(item_id):
		item_data["set_id"] = LEGACY_SET_MEMBERSHIP[item_id]
	return item_data


static func _build_description(item: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in ["max_health", "quick_attack_damage", "heavy_attack_damage", "ranged_attack_damage", "move_speed", "dash_speed", "ranged_attack_range"]:
		var value := float(item.get(key, 0.0))
		if not is_zero_approx(value):
			parts.append("+%s %s" % [str(value), key])
	if item.has("effect"):
		parts.append("Эффект: %s" % String(item["effect"]))
	return ", ".join(parts)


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
	for item_id: String in CATALOG_ITEMS.keys():
		var item := get_item(item_id)
		var rarity_id := String(item.get("rarity", "common"))
		var pool: Array[String] = pools[rarity_id]
		pool.append(item_id)
		pools[rarity_id] = pool
	return pools


static func get_reward_text(item_id: String) -> String:
	var item := get_item(item_id)
	return "%s\n\n%s" % [String(item.get("name", item_id)).to_upper(), String(item.get("description", ""))]


static func get_sell_price(item_instance: Variant) -> int:
	var item_id := String(item_instance.get("id", "")) if item_instance is Dictionary else String(item_instance)
	var item := get_item(item_id)
	if item.is_empty():
		return 0
	var rarity_level := RARITY_IDS.find(String(item.get("rarity", "common")))
	if rarity_level < 0:
		rarity_level = 0
	var upgrade_level := int(item_instance.get("upgrade", 0)) if item_instance is Dictionary else 0
	return 10 + rarity_level * 10 + upgrade_level * 10
