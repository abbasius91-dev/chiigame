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
	}
