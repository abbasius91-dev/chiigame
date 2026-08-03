class_name RoomTransition
extends CanvasLayer

signal continue_requested(destination_room_id: String)
signal healing_potion_requested
signal exit_to_main_menu_requested

var destination_room_id := ""

const RARITY_NAMES := {
	"gray": "СЕРАЯ",
	"blue": "СИНЯЯ",
	"purple": "ФИОЛЕТОВАЯ",
	"gold": "ЗОЛОТАЯ",
}

const MODIFIER_NAMES := {
	"fire_enemies": "огненные враги",
	"frost_enemies": "морозные враги",
	"poison_room": "отравленная комната",
}

const ENEMY_PACK_NAMES := {
	"zombie_pack_10": "10 зомби",
}

@onready var overlay: Control = $Overlay
@onready var enemies_value: Label = $Overlay/Center/Content/Layout/Stats/EnemiesValue
@onready var rooms_value: Label = $Overlay/Center/Content/Layout/Stats/RoomsValue
@onready var door_choice: Label = $Overlay/Center/Content/Layout/DoorChoice
@onready var character_stats_grid: GridContainer = $Overlay/Center/Content/Layout/CharacterStats
@onready var potion_slot: Button = $Overlay/Center/Content/Layout/InventoryGrid/PotionSlot
@onready var fifth_empty_slot: Panel = $Overlay/Center/Content/Layout/InventoryGrid/EmptySlot5


func _ready() -> void:
	overlay.hide()


func show_transition(
	door_offer: Dictionary,
	enemies_killed: int,
	rooms_cleared: int,
	potion_count: int,
	character_stats: Dictionary
) -> void:
	destination_room_id = String(door_offer.get("destination_room_id", ""))
	enemies_value.text = str(enemies_killed)
	rooms_value.text = str(rooms_cleared)
	_update_door_choice(door_offer)
	update_inventory(potion_count)
	update_character_stats(character_stats)
	overlay.show()
	get_tree().paused = true


func _update_door_choice(door_offer: Dictionary) -> void:
	var rarity_id := String(door_offer.get("rarity_id", "gray"))
	var enemy_pack_id := String(door_offer.get("enemy_pack_id", ""))
	var enemy_pack_name := String(ENEMY_PACK_NAMES.get(enemy_pack_id, enemy_pack_id))
	var stars := "★".repeat(int(door_offer.get("difficulty_stars", 1)))
	var modifier_names: Array[String] = []
	var raw_modifier_ids: Array = door_offer.get("modifier_ids", [])
	for modifier_id: String in raw_modifier_ids:
		modifier_names.append(String(MODIFIER_NAMES.get(modifier_id, modifier_id)))
	var modifier_text := "без модификаторов" if modifier_names.is_empty() else ", ".join(modifier_names)
	door_choice.text = "ВЫБРАННАЯ ДВЕРЬ: %s  %s\nВраги: %s  |  Условия: %s" % [
		String(RARITY_NAMES.get(rarity_id, rarity_id.to_upper())),
		stars,
		enemy_pack_name,
		modifier_text,
	]


func update_inventory(potion_count: int) -> void:
	potion_slot.text = "ЗЕЛЬЕ ЛЕЧЕНИЯ\n\nКоличество: %d\n\nВыпить (+40 HP)" % potion_count
	potion_slot.visible = potion_count > 0
	potion_slot.disabled = potion_count <= 0
	fifth_empty_slot.visible = potion_count <= 0


func update_character_stats(stats: Dictionary) -> void:
	for child: Node in character_stats_grid.get_children():
		character_stats_grid.remove_child(child)
		child.queue_free()

	_add_stat("Здоровье", "%d / %d" % [
		roundi(float(stats.get("current_health", 0.0))),
		roundi(float(stats.get("max_health", 0.0))),
	])
	_add_stat("Максимальное здоровье", _number(stats, "max_health"))
	_add_stat("Скорость движения", _number(stats, "move_speed"))
	_add_stat("Скорость рывка", _number(stats, "dash_speed"))
	_add_stat("Длительность рывка", _seconds(stats, "dash_duration"))
	_add_stat("Перезарядка рывка", _seconds(stats, "dash_cooldown"))
	_add_stat("Урон быстрой атаки", _number(stats, "quick_attack_damage"))
	_add_stat("Радиус быстрой атаки", _number(stats, "quick_attack_radius"))
	_add_stat("Перезарядка быстрой", _seconds(stats, "quick_attack_cooldown"))
	_add_stat("Урон мощной атаки", _number(stats, "heavy_attack_damage"))
	_add_stat("Радиус мощной атаки", _number(stats, "heavy_attack_radius"))
	_add_stat("Подготовка мощной", _seconds(stats, "heavy_attack_windup"))
	_add_stat("Перезарядка мощной", _seconds(stats, "heavy_attack_cooldown"))
	_add_stat("Урон кинжала", _number(stats, "ranged_attack_damage"))
	_add_stat("Дальность кинжала", _number(stats, "ranged_attack_range"))
	_add_stat("Перезарядка кинжала", _seconds(stats, "ranged_attack_cooldown"))


func _add_stat(title: String, value: String) -> void:
	var title_label := Label.new()
	title_label.text = title + ":"
	title_label.add_theme_color_override("font_color", Color(0.72, 0.72, 0.69))
	character_stats_grid.add_child(title_label)
	var value_label := Label.new()
	value_label.text = value
	value_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
	character_stats_grid.add_child(value_label)


func _number(stats: Dictionary, key: String) -> String:
	var value := float(stats.get(key, 0.0))
	if is_equal_approx(value, float(roundi(value))):
		return str(roundi(value))
	return "%.2f" % value


func _seconds(stats: Dictionary, key: String) -> String:
	return "%.2f сек." % float(stats.get(key, 0.0))


func _on_potion_slot_pressed() -> void:
	healing_potion_requested.emit()


func _on_continue_pressed() -> void:
	overlay.hide()
	get_tree().paused = false
	continue_requested.emit(destination_room_id)


func _on_exit_to_menu_pressed() -> void:
	overlay.hide()
	get_tree().paused = false
	exit_to_main_menu_requested.emit()
