class_name ItemDatabase
extends RefCounted

const GOLD_REWARD_ID := "gold_reward"
const BACKPACK_CAPACITY := 20
const MATERIAL_STACK_LIMIT := 5
const BACKPACK_EXPANSION_SLOTS := 20
const BACKPACK_EXPANSION_BASE_PRICE := 100
const MAX_UPGRADE_LEVEL := 5
const RARITY_IDS: Array[String] = ["common", "quality", "rare", "epic"]
const UPGRADE_TOOLS_PRICE := 100
const EQUIPPED_ITEM_HEALTH_BONUS := 5.0

static var _item_scenes: Dictionary = {}
static var _quest_ids: Array[String] = []
static var _material_ids: Array[String] = []


static func get_item_scenes() -> Dictionary:
	if not _item_scenes.is_empty():
		return _item_scenes
	for rarity_id: String in RARITY_IDS:
		var directory := "res://scenes/items/%s" % rarity_id
		for file_name: String in ResourceLoader.list_directory(directory):
			if not file_name.ends_with(".tscn"):
				continue
			var scene := load("%s/%s" % [directory, file_name]) as PackedScene
			if scene == null:
				continue
			var definition := scene.instantiate()
			var item_id := String(definition.get("item_id"))
			if definition.item_type == "quest":
				_quest_ids.append(item_id)
			elif definition.item_type == "crafting_material" and definition.rarity_id == "common":
				_material_ids.append(item_id)
			definition.free()
			if item_id.is_empty():
				continue
			assert(not _item_scenes.has(item_id), "Duplicate item scene id: %s" % item_id)
			_item_scenes[item_id] = scene
	return _item_scenes

const SET_DEFINITIONS := {
	"worn": {
		"full_count": 6,
		"min_upgrade": MAX_UPGRADE_LEVEL,
		"hidden_description": "Неизвестный бонус за полностью улучшенный комплект",
		"tiers": {6: {"health": 100.0, "auto_attack_damage": 50.0, "active_attack_damage": 50.0}},
	},
	"prisoner": {"full_count": 4, "tiers": {4: {"health": 10.0, "on_kill_heal": 5.0}}},
	"shadow_runner": {"full_count": 4, "tiers": {4: {"dash_speed": 50.0, "dash_cooldown_reduction": 0.25, "dash_damage_active": true}}},
	"duelist": {"full_count": 3, "tiers": {3: {"auto_radius": 15.0, "third_auto_bonus": 20.0}}},
	"titan": {"full_count": 3, "tiers": {3: {"auto_windup_reduction": 0.1, "auto_radius": 40.0}}},
	"ranger": {"full_count": 3, "tiers": {3: {"active_projectile_cooldown_reduction": 0.15, "active_projectile_range": 60.0, "target_range": 40.0, "secondary_projectile": true}}},
	"castle_flame": {"full_count": 3, "tiers": {3: {"auto_fire": true, "auto_fire_damage_ratio": 0.2, "auto_fire_duration": 20.0, "auto_fire_tick_interval": 1.0}}},
	"ice_guard": {"full_count": 3, "tiers": {3: {"auto_frost": true, "auto_frost_slow_multiplier": 0.65, "auto_frost_duration": 2.0}}},
	"plague_doctor": {"full_count": 3, "tiers": {3: {"healing_bonus": 20.0, "heal_after_potion": 5.0, "combat_health_regen": 1.0}}},
	"poison_fang": {"full_count": 3, "tiers": {3: {"auto_radius": 10.0, "auto_poison": true, "auto_poison_damage_ratio": 0.5, "auto_poison_duration": 10.0, "auto_poison_tick_interval": 1.0}}},
	"gate_guard": {"full_count": 4, "tiers": {4: {"damage_reflection_ratio": 0.3}}},
	"messenger": {"full_count": 3, "tiers": {3: {"dash_duration": 0.03, "move_speed": 40.0, "dash_speed": 100.0}}},
	"night_hunter": {"full_count": 4, "tiers": {4: {"vision_radius": 40.0, "active_projectile_cooldown_reduction": 0.2, "target_range": 80.0, "projectile_pierce": true}}},
}

const SET_NAMES := {
	"worn": "Поношенные доспехи",
	"prisoner": "Стойкость узника", "shadow_runner": "Бегущий по теням",
	"duelist": "Дуэлянт", "titan": "Титан", "ranger": "Следопыт",
	"castle_flame": "Пламя замка", "ice_guard": "Ледяная стража",
	"plague_doctor": "Чумной лекарь", "poison_fang": "Ядовитый клык",
	"gate_guard": "Страж ворот", "messenger": "Гонец",
	"night_hunter": "Ночной охотник",
}

const SOUL_NAMES := {
	"worn": "Камень поношенных доспехов",
	"prisoner": "Камень здоровья", "shadow_runner": "Камень бегущего по теням",
	"duelist": "Камень дуэлянта", "titan": "Камень титана", "ranger": "Камень следопыта",
	"castle_flame": "Камень пламени замка", "ice_guard": "Камень ледяной стражи",
	"plague_doctor": "Камень чумного лекаря", "poison_fang": "Камень ядовитого клыка",
	"gate_guard": "Камень стража ворот", "messenger": "Камень гонца",
	"night_hunter": "Камень ночного охотника",
}

const LEGACY_SET_MEMBERSHIP := {
	"health_helmet": "prisoner", "health_armor": "prisoner",
	"health_gloves": "prisoner", "health_boots": "prisoner",
	"shield": "gate_guard",
}

const SLOT_NAMES := {
	"auto_attack": "АВТОАТАКА",
	"active_attack": "АКТИВНАЯ АТАКА",
	"head": "ГОЛОВА",
	"chest": "ТЕЛО",
	"hands": "РУКИ",
	"legs": "НОГИ",
	"ring_left": "КОЛЬЦО 1",
	"ring_right": "КОЛЬЦО 2",
	"necklace": "ОЖЕРЕЛЬЕ",
}

const EFFECT_DESCRIPTIONS := {
	"healing": "Восстанавливает %s здоровья",
	"active_attack": "+%s к урону активной атаки до конца следующей комнаты",
	"auto_attack": "+%s к урону автоатаки до конца следующей комнаты",
	"active_attack_projectile": "+%s к урону снаряда до конца следующей комнаты",
	"move_speed": "+%s к скорости движения до конца следующей комнаты",
	"dash_cooldown": "-%s с к перезарядке рывка до конца следующей комнаты",
	"temporary_health": "+%s к максимальному и текущему здоровью до конца следующей комнаты",
	"vision_radius": "+%s к радиусу обзора до конца следующей комнаты",
	"all_attack_damage_percent": "+%s%% к урону всех атак до зачистки комнаты",
	"double_dagger": "Следующий снаряд активной атаки выпускается дважды",
	"dagger_poison": "Снаряды активной атаки отравляют врагов до конца следующей комнаты",
	"auto_fire": "Автоатаки поджигают врагов до конца следующей комнаты",
}


static func get_item(item_id: String) -> Dictionary:
	var item_data: Dictionary = {}
	var item_scenes := get_item_scenes()
	if item_scenes.has(item_id):
		var item_scene := item_scenes[item_id] as PackedScene
		var item_definition := item_scene.instantiate()
		item_data = item_definition.call("to_item_data")
		item_definition.free()
	else:
		return {}
	item_data["id"] = item_id
	item_data["name"] = String(item_data.get("name", item_id))
	item_data["short_name"] = String(item_data.get("short_name", item_data["name"]))
	if String(item_data.get("description", "")).is_empty():
		item_data["description"] = _build_description(item_data)
	item_data["type"] = String(item_data.get("type", "equipment"))
	item_data["rarity"] = String(item_data.get("rarity", "common"))
	item_data["slot"] = String(item_data.get("slot", ""))
	if LEGACY_SET_MEMBERSHIP.has(item_id):
		item_data["set_id"] = LEGACY_SET_MEMBERSHIP[item_id]
	return item_data


static func _build_description(item: Dictionary) -> String:
	var parts: Array[String] = []
	var labels := {
		"max_health": "к максимальному здоровью", "active_attack_damage": "к урону активной атаки",
		"auto_attack_damage": "к урону автоатаки", "active_attack_projectile_damage": "к урону снаряда активной атаки",
		"move_speed": "к скорости движения", "dash_speed": "к скорости рывка",
		"active_attack_projectile_range": "к дальности режима снаряда активной атаки", "vision_radius": "к радиусу обзора",
		"active_attack_radius": "к радиусу контактного режима активной атаки", "auto_attack_radius": "к радиусу автоатаки",
		"auto_attack_radius_percent": "к радиусу автоатаки",
		"auto_attack_windup_reduction": "к сокращению подготовки автоатаки", "dash_duration": "к длительности рывка",
		"active_attack_projectile_cooldown_reduction": "к сокращению перезарядки режима снаряда",
		"active_attack_cooldown_reduction": "к сокращению перезарядки активной атаки",
		"healing_bonus": "к эффективности лечения", "on_kill_heal": "здоровья за убийство",
		"dodge_chance": "к шансу полностью избежать урона",
		"frost_resistance": "к сопротивлению морозному урону",
		"fire_resistance": "к сопротивлению огненному урону",
		"incoming_damage_reduction": "к снижению всего входящего урона",
	}
	for key: String in labels:
		var value := float(item.get(key, 0.0))
		if not is_zero_approx(value):
			var display_value := "%s%%" % str(value * 100.0) if key in ["dodge_chance", "frost_resistance", "fire_resistance", "incoming_damage_reduction", "auto_attack_radius_percent"] else str(value)
			parts.append("+%s %s" % [display_value, String(labels[key])])
	if String(item.get("attack_mode", "melee")) == "projectile":
		parts.append("Переключает активную атаку в режим снаряда")
	if String(item.get("projectile_effect", "")) == "frost":
		parts.append("Снаряд замедляет цель")
	var effect_id := String(item.get("effect", ""))
	if not effect_id.is_empty():
		var effect_template := String(EFFECT_DESCRIPTIONS.get(effect_id, ""))
		if not effect_template.is_empty():
			parts.append(effect_template % _format_number(float(item.get("value", 0.0))) if "%s" in effect_template else effect_template)
	return ", ".join(parts)


static func get_characteristic_lines(item: Dictionary) -> Array[String]:
	var description := _build_description(item)
	if item.get("set_id") == "worn" and not description.is_empty():
		description += ". +1 к урону за уровень."
	var effect_id := String(item.get("effect", ""))
	if not effect_id.is_empty():
		var effect_template := String(EFFECT_DESCRIPTIONS.get(effect_id, "Неизвестный эффект"))
		description = effect_template % _format_number(float(item.get("value", 0.0))) if "%s" in effect_template else effect_template
	elif String(item.get("type", "")) != "equipment" and not String(item.get("description", "")).is_empty():
		description = String(item.get("description", ""))
	elif description.is_empty() and not String(item.get("description", "")).is_empty():
		description = String(item.get("description", ""))
	var result: Array[String] = []
	if not description.is_empty():
		result.append(description)
	return result


static func get_set_item_ids(set_id: String) -> Array[String]:
	var result: Array[String] = []
	for item_id: String in get_item_scenes().keys():
		if String(get_item(item_id).get("set_id", "")) == set_id:
			result.append(item_id)
	result.sort()
	return result


static func get_set_bonus_text(set_id: String) -> String:
	var definition: Dictionary = SET_DEFINITIONS.get(set_id, {})
	if definition.has("hidden_description"):
		return String(definition["hidden_description"])
	var full_count := int(definition.get("full_count", 0))
	var tier: Dictionary = (definition.get("tiers", {}) as Dictionary).get(full_count, {})
	var labels := {
		"health": "+%s к максимальному здоровью", "on_kill_heal": "+%s здоровья за убийство",
		"dash_speed": "+%s к скорости рывка", "dash_cooldown_reduction": "-%s с к перезарядке рывка",
		"dash_damage_active": "рывок наносит урон", "auto_radius": "+%s к радиусу автоатаки",
		"third_auto_bonus": "каждая третья автоатака наносит +%s урона",
		"auto_windup_reduction": "-%s с к подготовке автоатаки",
		"active_projectile_cooldown_reduction": "-%s с к перезарядке снаряда",
		"active_projectile_range": "+%s к дальности снаряда", "target_range": "+%s к дальности выбора цели",
		"secondary_projectile": "активная атака выпускает дополнительный снаряд",
		"auto_fire": "автоатаки поджигают врагов", "auto_frost": "автоатаки замедляют врагов",
		"healing_bonus": "+%s к эффективности лечения", "heal_after_potion": "+%s здоровья за следующее убийство после зелья",
		"combat_health_regen": "+%s здоровья в секунду в бою", "auto_poison": "автоатаки отравляют врагов",
		"damage_reflection_ratio": "отражает %s%% полученного урона", "dash_duration": "+%s с к длительности рывка",
		"move_speed": "+%s к скорости движения", "vision_radius": "+%s к радиусу обзора",
		"projectile_pierce": "снаряды пробивают врагов",
	}
	var percent_keys := ["damage_reflection_ratio"]
	var parts: Array[String] = []
	for key: String in labels:
		if not tier.has(key) or (tier[key] is bool and not bool(tier[key])):
			continue
		var template := String(labels[key])
		if "%s" in template:
			var value := float(tier[key]) * (100.0 if key in percent_keys else 1.0)
			parts.append(template % _format_number(value))
		else:
			parts.append(template)
	return "; ".join(parts)


static func _format_number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, float(roundi(value))) else ("%.2f" % value).rstrip("0").rstrip(".")


static func can_enchant(target: Variant) -> bool:
	return target is Dictionary and not target.has("souls") and get_item(target.get("id", "")).get("type") == "equipment"


static func can_upgrade(item_id: String, level: int) -> bool:
	var item := get_item(item_id)
	return item.get("type") == "equipment" and level < MAX_UPGRADE_LEVEL and not item["upgrade_bonuses"].is_empty()


static func is_quest_item(item_id: String) -> bool:
	get_item_scenes()
	return item_id in _quest_ids


static func is_stackable(item_id: String) -> bool:
	get_item_scenes()
	return item_id in _material_ids


static func find_space(slots: Array[Dictionary], id: String) -> int:
	if is_stackable(id):
		for i in slots.size():
			if slots[i].get("id") == id and slots[i].get("count", 1) < MATERIAL_STACK_LIMIT:
				return i
	return slots.find({})


static func take_one(slots: Array[Dictionary], index: int) -> Dictionary:
	var unit := slots[index].duplicate()
	var left := int(unit.get("count", 1)) - 1
	unit.erase("count")
	slots[index] = unit.duplicate() if left > 0 else {}
	if left > 1:
		slots[index]["count"] = left
	return unit


static func can_move_one(source: Dictionary, target: Dictionary) -> bool:
	if source.is_empty():
		return false
	if target.is_empty():
		return true
	if source.id == target.id and is_stackable(source.id):
		return target.get("count", 1) < MATERIAL_STACK_LIMIT
	# Swapping unlike items requires both to fit in the vacated slots.
	return source.get("count", 1) == 1 and target.get("count", 1) == 1


static func move_one(source: Array[Dictionary], index: int, target: Array[Dictionary], dest: int) -> bool:
	if not can_move_one(source[index], target[dest]):
		return false
	var unit := take_one(source, index)
	if target[dest].is_empty():
		target[dest] = unit
	elif unit.id == target[dest].id and is_stackable(unit.id):
		target[dest]["count"] = int(target[dest].get("count", 1)) + 1
	else:
		source[index] = target[dest]
		target[dest] = unit
	return true


static func create_reward_pools() -> Dictionary:
	var pools := {}
	for rarity_id: String in RARITY_IDS:
		pools[rarity_id] = [] as Array[String]
	for item_id: String in get_item_scenes().keys():
		var item := get_item(item_id)
		if item_id == "warden_axe" or item.get("set_id") == "worn" or item.type in ["quest", "recipe"] or (item.type == "crafting_material" and item_id != "soul_stone"):
			continue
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
	if item.is_empty() or item.type == "quest":
		return 0
	if is_stackable(item_id):
		return 2
	if item.get("set_id") == "worn":
		return 1
	var rarity_level := RARITY_IDS.find(String(item.get("rarity", "common")))
	if rarity_level < 0:
		rarity_level = 0
	var upgrade_level := int(item_instance.get("upgrade", 0)) if item_instance is Dictionary else 0
	return 10 + rarity_level * 10 + upgrade_level * 10
