class_name BaseItemDefinition
extends Node

@export var item_id := ""
@export var display_name := "Предмет"
@export_multiline var short_name := "ПРЕДМЕТ"
@export_multiline var description := ""
@export_enum("equipment", "consumable", "upgrade_material", "crafting_material", "quest", "recipe") var item_type := "equipment"
@export_enum("common", "quality", "rare", "epic") var rarity_id := "common"
@export_group("Equipment")
@export var equipment_slot := ""
## Enables orbiting attacks only while equipped in the main weapon slot.
@export var can_auto_attack := false
@export_enum("melee", "projectile") var attack_mode := "melee"
@export_enum("none", "frost") var projectile_effect_id := "none"
@export var two_handed := false
@export_group("Bonuses")
@export var max_health_bonus := 0.0
@export var active_attack_damage_bonus := 0.0
@export var active_attack_projectile_damage_bonus := 0.0
@export var auto_attack_damage_bonus := 0.0
@export var move_speed_bonus := 0.0
@export var dash_speed_bonus := 0.0
@export var active_attack_projectile_range_bonus := 0.0
@export var vision_radius_bonus := 0.0
@export var dash_cooldown_reduction := 0.0
@export var on_kill_heal := 0.0
@export var active_attack_radius_bonus := 0.0
@export var auto_attack_radius_bonus := 0.0
@export_range(0.0, 10.0, 0.01) var auto_attack_radius_percent := 0.0
@export var auto_attack_windup_reduction := 0.0
@export var dash_duration_bonus := 0.0
@export var active_attack_projectile_cooldown_reduction := 0.0
@export var active_attack_cooldown_reduction := 0.0
@export var healing_bonus := 0.0
## Probability from 0.0 to 1.0 to completely avoid regular incoming damage.
@export_range(0.0, 1.0, 0.01) var dodge_chance := 0.0
@export_range(0.0, 1.0, 0.01) var frost_resistance := 0.0
@export_range(0.0, 1.0, 0.01) var fire_resistance := 0.0
@export_range(0.0, 1.0, 0.01) var incoming_damage_reduction := 0.0
@export var set_id := ""
@export var resistances: Array[String] = []
@export_group("Upgrade balance")
## Flat bonuses granted by each upgrade level. Keys use the same names as item data.
## This is stored on every item scene so its upgrade curve can be balanced independently.
@export var upgrade_bonuses: Dictionary = {}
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
		"can_auto_attack": can_auto_attack,
		"attack_mode": attack_mode,
		"projectile_effect": projectile_effect_id,
		"two_handed": two_handed,
		"max_health": max_health_bonus,
		"active_attack_damage": active_attack_damage_bonus,
		"active_attack_projectile_damage": active_attack_projectile_damage_bonus,
		"auto_attack_damage": auto_attack_damage_bonus,
		"move_speed": move_speed_bonus,
		"dash_speed": dash_speed_bonus,
		"active_attack_projectile_range": active_attack_projectile_range_bonus,
		"vision_radius": vision_radius_bonus,
		"dash_cooldown_reduction": dash_cooldown_reduction,
		"set_id": set_id,
		"resistances": resistances.duplicate(),
		"on_kill_heal": on_kill_heal,
		"active_attack_radius": active_attack_radius_bonus,
		"auto_attack_radius": auto_attack_radius_bonus,
		"auto_attack_radius_percent": auto_attack_radius_percent,
		"auto_attack_windup_reduction": auto_attack_windup_reduction,
		"dash_duration": dash_duration_bonus,
		"active_attack_projectile_cooldown_reduction": active_attack_projectile_cooldown_reduction,
		"active_attack_cooldown_reduction": active_attack_cooldown_reduction,
		"healing_bonus": healing_bonus,
		"dodge_chance": dodge_chance,
		"frost_resistance": frost_resistance,
		"fire_resistance": fire_resistance,
		"incoming_damage_reduction": incoming_damage_reduction,
		"upgrade_bonuses": upgrade_bonuses.duplicate(true),
		"effect": consumable_effect_id,
		"value": consumable_value,
	}
