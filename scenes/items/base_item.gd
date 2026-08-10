class_name BaseItemDefinition
extends Node

@export var item_id := ""
@export var display_name := "Предмет"
@export_multiline var short_name := "ПРЕДМЕТ"
@export_multiline var description := ""
@export_enum("equipment", "consumable", "upgrade_material") var item_type := "equipment"
@export_enum("common", "quality", "rare", "epic") var rarity_id := "common"
@export_group("Equipment")
@export var equipment_slot := ""
@export var two_handed := false
@export_group("Bonuses")
@export var max_health_bonus := 0.0
@export var quick_attack_damage_bonus := 0.0
@export var ranged_attack_damage_bonus := 0.0
@export var heavy_attack_damage_bonus := 0.0
@export var move_speed_bonus := 0.0
@export var dash_speed_bonus := 0.0
@export var ranged_attack_range_bonus := 0.0
@export var vision_radius_bonus := 0.0
@export var dash_cooldown_reduction := 0.0
@export var on_kill_heal := 0.0
@export var set_id := ""
@export var resistances: Array[String] = []
@export_group("Consumable")
@export var consumable_effect_id := ""
@export var consumable_value := 0.0


func to_item_data() -> Dictionary:
	return {
		"id": item_id,
		"name": display_name,
		"short_name": short_name,
		"description": description,
		"type": item_type,
		"rarity": rarity_id,
		"slot": equipment_slot,
		"two_handed": two_handed,
		"max_health": max_health_bonus,
		"quick_attack_damage": quick_attack_damage_bonus,
		"ranged_attack_damage": ranged_attack_damage_bonus,
		"heavy_attack_damage": heavy_attack_damage_bonus,
		"move_speed": move_speed_bonus,
		"dash_speed": dash_speed_bonus,
		"ranged_attack_range": ranged_attack_range_bonus,
		"vision_radius": vision_radius_bonus,
		"dash_cooldown_reduction": dash_cooldown_reduction,
		"set_id": set_id,
		"resistances": resistances.duplicate(),
		"on_kill_heal": on_kill_heal,
		"effect": consumable_effect_id,
		"value": consumable_value,
	}
