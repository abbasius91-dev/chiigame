extends SceneTree


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var game_scene := load("res://scenes/game/game.tscn") as PackedScene
	var game := game_scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame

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

	var poison_modifier := room.get_node("Modifiers/PoisonRoomModifier") as Node
	var health_before_poison := float(player.get("current_health"))
	poison_modifier.set("tick_left", 0.0)
	poison_modifier.call("_physics_process", 0.01)
	assert(float(player.get("current_health")) == health_before_poison - 2.0, "Poison room must tick damage")
	poison_modifier.call("_on_room_cleared")
	var health_after_clear := float(player.get("current_health"))
	poison_modifier.set("tick_left", 0.0)
	poison_modifier.call("_physics_process", 0.01)
	assert(float(player.get("current_health")) == health_after_clear, "Poison must stop after room clear")
	quit(0)
