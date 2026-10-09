extends SceneTree


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var game_scene := load("res://scenes/game/game.tscn") as PackedScene
	var game := game_scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var initial_pools: Dictionary = game.get("item_reward_pools")
	assert((initial_pools.get("common", []) as Array).size() >= 3)
	assert((initial_pools.get("quality", []) as Array).size() >= 6)
	assert((initial_pools.get("rare", []) as Array).size() >= 2)
	assert((initial_pools.get("epic", []) as Array).size() >= 1)
	game.call("_remove_equipment_reward", "healing_potion")
	game.call("_remove_equipment_reward", "upgrade_tools")
	game.call("_remove_equipment_reward", "fire_resistance_potion")
	game.call("_remove_equipment_reward", "poison_resistance_potion")
	game.call("_remove_equipment_reward", "frost_resistance_potion")
	assert("healing_potion" in initial_pools["common"], "Consumables must never be removed from reward pools")
	assert("upgrade_tools" in initial_pools["quality"], "Upgrade materials must never be removed from reward pools")
	assert("fire_resistance_potion" in initial_pools["quality"])
	assert("poison_resistance_potion" in initial_pools["quality"])
	assert("frost_resistance_potion" in initial_pools["quality"])
	_assert_door_loot_limits(game, initial_pools)
	_assert_door_rarity_probabilities(game)

	for enemy: Node in get_nodes_in_group("enemies"):
		enemy.call("take_damage", 9999.0)
	await process_frame

	var overlay := game.get_node("RewardSelection/Overlay") as Control
	assert(overlay.visible, "Reward overlay must appear after the room is cleared")
	assert(paused, "The game must pause while choosing a reward")

	var first_card := game.get_node("RewardSelection/Overlay/Center/Content/Cards/FirstCard") as Button
	var first_description := first_card.get_node("Description") as RichTextLabel
	assert(not first_description.get_parsed_text().contains("Эффект:"), "Reward cards must not expose internal effect ids")
	var reward_id := String(first_card.get_meta("reward_id"))
	var second_card := game.get_node("RewardSelection/Overlay/Center/Content/Cards/SecondCard") as Button
	assert(second_card.get_node("Description") is RichTextLabel, "Every reward card must use formatted colored text")
	var second_reward_id := String(second_card.get_meta("reward_id"))
	assert(first_card.autowrap_mode != TextServer.AUTOWRAP_OFF)
	assert(second_card.autowrap_mode != TextServer.AUTOWRAP_OFF)
	var viewport_width := root.get_viewport().get_visible_rect().size.x
	assert(first_card.global_position.x >= 0.0 and first_card.global_position.x + first_card.size.x <= viewport_width, "The first reward card must fit inside the viewport")
	assert(second_card.global_position.x >= 0.0 and second_card.global_position.x + second_card.size.x <= viewport_width, "The second reward card must fit inside the viewport")
	assert(reward_id != second_reward_id, "The two reward cards must be different")
	assert(reward_id in initial_pools["common"], "The start room must reward common items")
	assert(second_reward_id in initial_pools["common"], "Both start-room cards must come from the common pool")
	var first_card_style := first_card.get_theme_stylebox("normal") as StyleBoxFlat
	assert(first_card_style.border_color.is_equal_approx(Color(0.58, 0.61, 0.64)), "Common reward cards must be gray")
	first_card.pressed.emit()
	await process_frame

	assert(not overlay.visible, "Reward overlay must close after a choice")
	assert(not paused, "The game must resume after a reward is selected")
	assert(int(game.get_node("Player").call("get_item_count", reward_id)) == 1, "Chosen reward must be added to the backpack")
	var remaining_rewards := _flatten_reward_pools(game.get("item_reward_pools"))
	var reward_type := String(load("res://scenes/items/item_database.gd").get_item(reward_id).get("type", ""))
	if reward_type != "equipment":
		assert(reward_id in remaining_rewards, "Repeatable consumables must remain in their pool")
	else:
		assert(not reward_id in remaining_rewards, "Chosen equipment must be removed from its pool")
	var room: Node = game.get("active_room")
	assert(int(room.get("remaining_enemies")) == 0)
	for exit_node: Node in room.get_node("Exits").get_children():
		assert(bool(exit_node.get("is_open")), "All exits must open after the entire pack dies")
	var room_exit := room.get_node("Exits/NorthExit")
	room_exit.call("_on_body_entered", game.get_node("Player"))
	room_exit.call("_try_enter")
	await process_frame
	assert(game.get_node("RoomTransition/Overlay").visible)
	game.get_node("RoomTransition/Overlay/Center/Content/Layout/Buttons/Continue").pressed.emit()
	await process_frame
	await process_frame
	assert(int(game.get("current_room_number")) == 2, "Reward selection must allow entering the next room")
	assert(not paused)
	assert(get_nodes_in_group("enemies").size() > 0)
	print("REWARD_FLOW_TESTS_OK: entire pack cleared, reward received, exits open, next room entered")
	quit(0)


func _flatten_reward_pools(pools: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for pool: Array[String] in pools.values():
		result.append_array(pool)
	return result


func _assert_door_rarity_probabilities(game: Node) -> void:
	var start_probabilities: Dictionary = game.call("_get_door_rarity_probabilities", 0)
	var late_probabilities: Dictionary = game.call("_get_door_rarity_probabilities", 40)
	assert(is_equal_approx(float(start_probabilities["gold"]), 0.002))
	assert(is_equal_approx(float(late_probabilities["gold"]), 0.10))
	assert(float(late_probabilities["blue"]) > float(start_probabilities["blue"]))
	assert(float(late_probabilities["purple"]) > float(start_probabilities["purple"]))
	assert(float(late_probabilities["gold"]) > float(start_probabilities["gold"]))
	assert(float(late_probabilities["gray"]) < float(start_probabilities["gray"]))
	assert(is_equal_approx(_probability_sum(start_probabilities), 1.0))
	assert(is_equal_approx(_probability_sum(late_probabilities), 1.0))

	var game_random := game.get("random") as RandomNumberGenerator
	game_random.seed = 24681357
	var start_counts := _sample_rarities(game, 0, 30000)
	var late_counts := _sample_rarities(game, 40, 30000)
	assert(float(start_counts["gold"]) / 30000.0 < 0.004, "Gold doors must be nearly impossible at the start")
	assert(int(late_counts["gold"]) > int(start_counts["gold"]))
	assert(int(late_counts["purple"]) > int(start_counts["purple"]))
	assert(int(late_counts["blue"]) > int(start_counts["blue"]))


func _assert_door_loot_limits(game: Node, pools: Dictionary) -> void:
	var allowed_rarities := {
		"common": ["common"],
		"quality": ["common", "quality"],
		"rare": ["common", "quality", "rare"],
		"epic": ["common", "quality", "rare", "epic"],
	}
	for maximum_rarity_id: String in allowed_rarities:
		for _attempt in range(20):
			var reward_ids: Array[String] = game.call("_draw_reward_item_ids", maximum_rarity_id, 2)
			for item_id: String in reward_ids:
				var item_rarity := _find_item_rarity(pools, item_id)
				assert(item_rarity in allowed_rarities[maximum_rarity_id])


func _find_item_rarity(pools: Dictionary, item_id: String) -> String:
	for rarity_id: String in pools:
		if item_id in (pools[rarity_id] as Array):
			return rarity_id
	return ""


func _sample_rarities(game: Node, completed_rooms: int, sample_count: int) -> Dictionary:
	var counts := {"gray": 0, "blue": 0, "purple": 0, "gold": 0}
	for _index in range(sample_count):
		var rarity_id := String(game.call("_roll_door_rarity_id", completed_rooms))
		counts[rarity_id] = int(counts[rarity_id]) + 1
	return counts


func _probability_sum(probabilities: Dictionary) -> float:
	return (
		float(probabilities["gray"])
		+ float(probabilities["blue"])
		+ float(probabilities["purple"])
		+ float(probabilities["gold"])
	)
