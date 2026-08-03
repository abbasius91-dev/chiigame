extends Node2D

const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const ROOM_ORIGIN := Vector2(640, 350)
const ROOM_SCENES := {
	"dark-dangeon": preload("res://scenes/rooms/dark-dangeon.tscn"),
	"dark-dangeon-2": preload("res://scenes/rooms/dark-dangeon-2.tscn"),
}
const ROOM_IDS: Array[String] = ["dark-dangeon", "dark-dangeon-2"]
const ENEMY_PACK_SCENES := {
	"zombie_pack_10": preload("res://scenes/rooms/layouts/zombie_pack_10.tscn"),
}
const ENEMY_PACK_IDS: Array[String] = ["zombie_pack_10"]
const MODIFIER_SCENES := {
	"fire_enemies": preload("res://scenes/modifiers/fire_enemies_modifier.tscn"),
	"frost_enemies": preload("res://scenes/modifiers/frost_enemies_modifier.tscn"),
	"poison_room": preload("res://scenes/modifiers/poison_room_modifier.tscn"),
}
const RARITY_IDS: Array[String] = ["gray", "blue", "purple", "gold"]

var active_room: Node2D
var enemies_killed := 0
var rooms_cleared := 0
var current_room_number := 1
var pending_door_offer: Dictionary = {}
var random := RandomNumberGenerator.new()

@onready var player: Player = $Player
@onready var room_container: Node2D = $RoomContainer
@onready var reward_selection: CanvasLayer = $RewardSelection
@onready var room_transition: CanvasLayer = $RoomTransition
@onready var player_health_bar: ProgressBar = $HUD/PlayerHealth/Content/HealthBar
@onready var player_health_label: Label = $HUD/PlayerHealth/Content/HealthText
@onready var potion_label: Label = $HUD/PlayerHealth/Content/PotionText
@onready var room_counter_label: Label = $HUD/RoomCounter/Label


func _ready() -> void:
	random.randomize()
	active_room = room_container.get_child(0) as Node2D
	player.health_changed.connect(_on_player_health_changed)
	player.inventory_changed.connect(_on_player_inventory_changed)
	player.died.connect(_on_player_died)
	reward_selection.connect("reward_selected", _on_reward_selected)
	room_transition.connect("continue_requested", _on_transition_continue_requested)
	room_transition.connect("healing_potion_requested", _on_healing_potion_requested)
	room_transition.connect("exit_to_main_menu_requested", _on_exit_to_main_menu_requested)
	_connect_active_room()
	_install_enemy_pack(active_room, _random_enemy_pack_id())
	_configure_active_room_routes()
	_on_player_health_changed(player.current_health, player.max_health)
	_on_player_inventory_changed("healing_potion", int(player.inventory.get("healing_potion", 0)))
	_update_room_counter()


func _connect_active_room() -> void:
	active_room.connect("room_cleared", _on_room_cleared)
	active_room.connect("enemy_defeated", _on_enemy_defeated)
	active_room.connect("exit_entered", _on_room_exit_entered)


func _on_player_health_changed(current_health: float, maximum_health: float) -> void:
	player_health_bar.max_value = maximum_health
	player_health_bar.value = current_health
	player_health_label.text = "%d / %d" % [roundi(current_health), roundi(maximum_health)]


func _on_player_inventory_changed(item_id: String, amount: int) -> void:
	if item_id == "healing_potion":
		potion_label.text = "Зелья лечения: %d" % amount


func _on_player_died() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_exit_to_main_menu_requested() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_enemy_defeated() -> void:
	enemies_killed += 1


func _on_room_cleared() -> void:
	rooms_cleared += 1
	reward_selection.call("show_reward_choices")


func _on_reward_selected(reward_id: String) -> void:
	match reward_id:
		"max_health":
			player.add_max_health_bonus(20.0)
		"quick_attack_damage":
			player.add_quick_attack_damage_bonus(4.0)
		"heavy_attack_damage":
			player.add_heavy_attack_damage_bonus(10.0)
		"healing_potion":
			player.add_inventory_item("healing_potion")


func _on_room_exit_entered(door_offer: Dictionary) -> void:
	pending_door_offer = door_offer.duplicate(true)
	room_transition.call(
		"show_transition",
		pending_door_offer,
		enemies_killed,
		rooms_cleared,
		int(player.inventory.get("healing_potion", 0)),
		player.get_character_stats()
	)


func _on_healing_potion_requested() -> void:
	player.use_healing_potion()
	room_transition.call("update_inventory", int(player.inventory.get("healing_potion", 0)))
	room_transition.call("update_character_stats", player.get_character_stats())


func _on_transition_continue_requested(destination_room_id: String) -> void:
	_change_room(destination_room_id)


func _change_room(room_id: String) -> void:
	if not ROOM_SCENES.has(room_id):
		return

	room_container.remove_child(active_room)
	active_room.queue_free()
	var room_scene := ROOM_SCENES[room_id] as PackedScene
	active_room = room_scene.instantiate() as Node2D
	room_container.add_child(active_room)
	active_room.position = ROOM_ORIGIN
	_connect_active_room()
	_install_enemy_pack(active_room, _get_pending_enemy_pack_id())
	_apply_room_modifiers(active_room, _get_pending_modifier_ids())
	_configure_active_room_routes()

	var spawn_position: Vector2 = active_room.get("player_spawn_position")
	player.global_position = active_room.global_position + spawn_position
	player.velocity = Vector2.ZERO
	current_room_number += 1
	_update_room_counter()


func _update_room_counter() -> void:
	room_counter_label.text = "КОМНАТА %d" % current_room_number


func _configure_active_room_routes() -> void:
	var next_room_id := ROOM_IDS[random.randi_range(0, ROOM_IDS.size() - 1)]
	var next_enemy_pack_id := _random_enemy_pack_id()
	var modifier_option_indices: Array[int] = [0, 1, 2, 3, 4, 5]
	modifier_option_indices.shuffle()
	var exits := active_room.get_node("Exits").get_children()
	for exit_index in range(exits.size()):
		var room_exit := exits[exit_index] as Node
		var option_index := modifier_option_indices[exit_index % modifier_option_indices.size()]
		var modifier_ids := _modifier_option_from_index(option_index)
		var stars := random.randi_range(1, 5)
		var rarity_id := RARITY_IDS[random.randi_range(0, RARITY_IDS.size() - 1)]
		room_exit.call(
			"configure_offer",
			next_room_id,
			next_enemy_pack_id,
			modifier_ids,
			stars,
			rarity_id
		)


func _modifier_option_from_index(option_index: int) -> Array[String]:
	match option_index:
		1:
			return ["fire_enemies"]
		2:
			return ["frost_enemies"]
		3:
			return ["poison_room"]
		4:
			return ["fire_enemies", "poison_room"]
		5:
			return ["frost_enemies", "poison_room"]
		_:
			return []


func _get_pending_modifier_ids() -> Array[String]:
	var result: Array[String] = []
	var raw_modifier_ids: Array = pending_door_offer.get("modifier_ids", [])
	for modifier_id: String in raw_modifier_ids:
		result.append(modifier_id)
	return result


func _random_enemy_pack_id() -> String:
	return ENEMY_PACK_IDS[random.randi_range(0, ENEMY_PACK_IDS.size() - 1)]


func _get_pending_enemy_pack_id() -> String:
	var pack_id := String(pending_door_offer.get("enemy_pack_id", ""))
	return _random_enemy_pack_id() if pack_id.is_empty() else pack_id


func _install_enemy_pack(room: Node2D, pack_id: String) -> void:
	if not ENEMY_PACK_SCENES.has(pack_id):
		return
	var pack_scene := ENEMY_PACK_SCENES[pack_id] as PackedScene
	room.call("install_enemy_pack", pack_scene, pack_id)


func _apply_room_modifiers(room: Node2D, modifier_ids: Array[String]) -> void:
	var modifiers_container := room.get_node("Modifiers") as Node
	for modifier_id: String in modifier_ids:
		if not MODIFIER_SCENES.has(modifier_id):
			continue
		var modifier_scene := MODIFIER_SCENES[modifier_id] as PackedScene
		modifiers_container.add_child(modifier_scene.instantiate())
