extends SceneTree

const ModifierDb := preload("res://scenes/modifiers/modifier_catalog.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var game_scene := load("res://scenes/game/game.tscn") as PackedScene
	var game := game_scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	_assert_modifier_rarity_scaling(game)
	_assert_modifier_scene_catalog()

	game.set("pending_door_offer", {
		"destination_room_id": "dark-dangeon",
		"enemy_pack_id": "zombie_pack_10",
		"modifier_ids": ["fire_enemies", "poison_room"],
		"difficulty_stars": 3,
		"rarity_id": "purple",
	})
	game.call("_change_room", "dark-dangeon")
	await process_frame
	await process_frame

	var room := game.get_node("RoomContainer/DarkDangeon") as Node
	assert(room.get_node("Modifiers").get_child_count() == 2, "Two room modifiers must stack")
	var enemy := get_nodes_in_group("enemies")[0] as Node
	var attack_effects: Array = enemy.get("attack_effects")
	assert(attack_effects.size() == 1, "The fire modifier must affect every enemy")
	assert(String(attack_effects[0].get("type", "")) == "fire")

	var player := game.get_node("Player") as Node
	var health_before := float(player.get("current_health"))
	var frost_effects: Array[Dictionary] = [{
		"type": "frost",
		"bonus_damage": 3.0,
	}]
	player.call("receive_enemy_attack", 0.0, frost_effects)
	assert(float(player.get("current_health")) == health_before - 3.0, "Frost must deal cold bonus damage")

	var health_before_fire := float(player.get("current_health"))
	var typed_fire_effects: Array[Dictionary] = []
	for effect: Dictionary in attack_effects:
		typed_fire_effects.append(effect)
	player.call("receive_enemy_attack", 0.0, typed_fire_effects)
	var damage_over_time_effects: Dictionary = player.get("damage_over_time_effects")
	var fire_effect: Dictionary = damage_over_time_effects["fire"]
	fire_effect["tick_left"] = 0.0
	damage_over_time_effects["fire"] = fire_effect
	player.call("_update_damage_over_time", 0.01)
	assert(float(player.get("current_health")) == health_before_fire - 2.0, "Fire must deal periodic damage")

	var poison_modifier := _find_modifier(room.get_node("Modifiers"), "poison_room")
	assert(poison_modifier != null)
	var health_before_poison := float(player.get("current_health"))
	poison_modifier.set("tick_left", 0.0)
	poison_modifier.call("_physics_process", 0.01)
	assert(float(player.get("current_health")) == health_before_poison - 2.0, "Poison room must tick damage")
	player.call("add_inventory_item", "poison_resistance_potion")
	var poison_potion_index := _find_item(player.get("backpack"), "poison_resistance_potion")
	assert(player.call("use_consumable_from_backpack", poison_potion_index))
	var health_with_resistance := float(player.get("current_health"))
	poison_modifier.set("tick_left", 0.0)
	poison_modifier.call("_physics_process", 0.01)
	assert(float(player.get("current_health")) == health_with_resistance, "Poison resistance must neutralize room poison")
	poison_modifier.call("_on_room_cleared")
	var health_after_clear := float(player.get("current_health"))
	poison_modifier.set("tick_left", 0.0)
	poison_modifier.call("_physics_process", 0.01)
	assert(float(player.get("current_health")) == health_after_clear, "Poison must stop after room clear")
	quit(0)


func _find_modifier(container: Node, modifier_id: String) -> Node:
	for modifier: Node in container.get_children():
		if String(modifier.get("modifier_id")) == modifier_id:
			return modifier
	return null


func _assert_modifier_scene_catalog() -> void:
	var scenes := ModifierDb.get_modifier_scenes()
	assert(scenes.size() == 20, "Every spreadsheet modifier must have its own scene")
	assert(ModifierDb.get_eligible_modifier_ids("common").size() == 1)
	assert(ModifierDb.get_eligible_modifier_ids("quality").size() == 7)
	assert(ModifierDb.get_eligible_modifier_ids("rare").size() == 15)
	assert(ModifierDb.get_eligible_modifier_ids("epic").size() == 20)


func _find_item(items: Array, item_id: String) -> int:
	for index in range(items.size()):
		var item_instance: Variant = items[index]
		if item_instance is Dictionary and String(item_instance.get("id", "")) == item_id:
			return index
	return -1


func _assert_modifier_rarity_scaling(game: Node) -> void:
	var gray: Dictionary = game.call("_get_modifier_probabilities", "gray")
	var blue: Dictionary = game.call("_get_modifier_probabilities", "blue")
	var purple: Dictionary = game.call("_get_modifier_probabilities", "purple")
	var gold: Dictionary = game.call("_get_modifier_probabilities", "gold")
	assert(float(gray["first"]) < float(blue["first"]))
	assert(float(blue["first"]) < float(purple["first"]))
	assert(float(purple["first"]) < float(gold["first"]))
	assert(float(gray["second"]) < float(blue["second"]))
	assert(float(blue["second"]) < float(purple["second"]))
	assert(float(purple["second"]) < float(gold["second"]))

	var game_random := game.get("random") as RandomNumberGenerator
	game_random.seed = 97531
	var gray_modified := 0
	var gold_modified := 0
	var gold_double := 0
	const SAMPLE_COUNT := 10000
	for _index in range(SAMPLE_COUNT):
		if not (game.call("_roll_modifier_ids", "gray") as Array).is_empty():
			gray_modified += 1
		var gold_modifiers: Array = game.call("_roll_modifier_ids", "gold")
		if not gold_modifiers.is_empty():
			gold_modified += 1
		if gold_modifiers.size() == 2:
			gold_double += 1
	assert(gray_modified < 1500)
	assert(gold_modified > 8500)
	assert(gold_double > 4000)
