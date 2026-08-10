class_name EnemyCatalog
extends RefCounted

const ENEMY_SCENE := preload("res://scenes/enemies/catalog_enemy.tscn")

const DEFINITIONS := {
	"zombie": {"name": "Зомби", "hp": 45.0, "damage": 8.0, "speed": 68.0},
	"infected_wolf": {"name": "Заражённый волк", "hp": 32.0, "damage": 6.0, "speed": 100.0, "radius": 42.0},
	"fat_zombie": {"name": "Толстый зомби", "hp": 100.0, "damage": 12.0, "speed": 42.0, "scale": 1.25},
	"skeleton_guard": {"name": "Скелет-страж", "hp": 55.0, "damage": 10.0, "speed": 58.0, "detection": 250.0},
	"skeleton_spearman": {"name": "Скелет-копейщик", "hp": 50.0, "damage": 12.0, "speed": 58.0, "radius": 78.0},
	"skeleton_archer": {"name": "Скелет-лучник", "hp": 42.0, "damage": 9.0, "speed": 45.0, "radius": 220.0, "behavior": "ranged"},
	"prison_rat": {"name": "Тюремная крыса", "hp": 20.0, "damage": 4.0, "speed": 115.0, "cooldown": 0.65, "scale": 0.7},
	"rat_swarm": {"name": "Крыса из стаи", "hp": 18.0, "damage": 3.0, "speed": 110.0, "cooldown": 0.7, "scale": 0.65},
	"armored_guard": {"name": "Бронированный страж", "hp": 120.0, "damage": 14.0, "speed": 52.0, "damage_taken": 0.8},
	"torchbearer": {"name": "Факельщик", "hp": 65.0, "damage": 9.0, "speed": 60.0, "behavior": "fire"},
	"plague_bearer": {"name": "Чумной носитель", "hp": 70.0, "damage": 8.0, "speed": 55.0, "behavior": "plague"},
	"ice_overseer": {"name": "Ледяной надзиратель", "hp": 85.0, "damage": 13.0, "speed": 58.0, "behavior": "frost"},
	"dark_mage": {"name": "Тёмный маг", "hp": 75.0, "damage": 14.0, "speed": 44.0, "radius": 230.0, "cooldown": 3.0, "behavior": "ranged"},
	"necromancer": {"name": "Некромант", "hp": 90.0, "damage": 8.0, "speed": 38.0, "radius": 210.0, "behavior": "necromancer"},
	"stone_golem": {"name": "Каменный голем", "hp": 220.0, "damage": 20.0, "speed": 30.0, "cooldown": 2.0, "scale": 1.4},
	"exploding_corpse": {"name": "Взрывной труп", "hp": 35.0, "damage": 0.0, "speed": 50.0, "behavior": "exploder"},
	"ghost": {"name": "Призрак", "hp": 60.0, "damage": 11.0, "speed": 72.0, "behavior": "ghost"},
	"jailer": {"name": "Тюремщик", "hp": 160.0, "damage": 18.0, "speed": 48.0, "behavior": "jailer", "scale": 1.25},
	"hound": {"name": "Гончая", "hp": 55.0, "damage": 10.0, "speed": 82.0, "behavior": "hound"},
	"shield_bearer": {"name": "Щитоносец", "hp": 110.0, "damage": 10.0, "speed": 50.0, "behavior": "shield"},
	"royal_executioner": {"name": "Королевский палач", "hp": 180.0, "damage": 28.0, "speed": 42.0, "radius": 72.0, "cooldown": 2.2, "scale": 1.35},
}


static func create_enemy(enemy_id: String) -> Node2D:
	if not DEFINITIONS.has(enemy_id):
		return null
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	enemy.set("enemy_id", enemy_id)
	return enemy


static func get_enemy_ids() -> Array[String]:
	var result: Array[String] = []
	for enemy_id: String in DEFINITIONS:
		result.append(enemy_id)
	return result
