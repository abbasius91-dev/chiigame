extends SceneTree


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var game_scene := load("res://scenes/game/game.tscn") as PackedScene
	var game := game_scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame

	var player := game.get_node("Player") as Node
	player.call("take_damage", 50.0)
	for enemy: Node in get_nodes_in_group("enemies"):
		enemy.call("take_damage", 9999.0)
	await process_frame

	assert(int(game.get("enemies_killed")) == 10, "Ten enemy kills must be tracked")
	assert(int(game.get("rooms_cleared")) == 1, "The start room must be counted as cleared")
	var reward_card := game.get_node("RewardSelection/Overlay/Center/Content/Cards/FirstCard") as Button
	reward_card.pressed.emit()
	await process_frame

	player.call("add_inventory_item", "healing_potion")
	var north_exit := game.get_node("RoomContainer/StartRoom/Exits/NorthExit") as Node
	var east_exit := game.get_node("RoomContainer/StartRoom/Exits/EastExit") as Node
	var north_offer: Dictionary = north_exit.call("get_offer")
	var east_offer: Dictionary = east_exit.call("get_offer")
	assert(
		north_offer.get("destination_room_id") == east_offer.get("destination_room_id"),
		"Both doors in a room must lead to the same next room"
	)
	assert(not String(north_offer.get("enemy_pack_id", "")).is_empty())
	assert(not String(east_offer.get("enemy_pack_id", "")).is_empty())
	assert(
		north_offer.get("modifier_ids") != east_offer.get("modifier_ids"),
		"The two doors must offer different modifiers"
	)
	north_exit.call("_on_body_entered", player)
	assert(not paused, "Touching a door must not trigger a transition")
	north_exit.call("_try_enter")
	await process_frame

	var transition_overlay := game.get_node("RoomTransition/Overlay") as Control
	assert(transition_overlay.visible, "The transition screen must appear at an open exit")
	assert(paused, "The game must pause on the transition screen")
	var transition_scroll := game.get_node("RoomTransition/Overlay/Center") as ScrollContainer
	assert(transition_scroll.get_v_scroll_bar().max_value > transition_scroll.size.y, "A short viewport must allow the transition screen to scroll")
	assert(game.get_node("RoomTransition/Overlay/Center/Content/Layout/TopInfo/Stats/EnemiesValue").text == "10")
	assert(game.get_node("RoomTransition/Overlay/Center/Content/Layout/TopInfo/Stats/RoomsValue").text == "1")
	assert(game.get_node("RoomTransition/Overlay/Center/Content/Layout/MainColumns/InventoryPanel/EquipmentGrid").get_child_count() == 9)
	var cancel_button := game.get_node("RoomTransition/Overlay/Center/Content/Layout/Buttons/Cancel") as Button
	transition_scroll.scroll_vertical = roundi(transition_scroll.get_v_scroll_bar().max_value)
	await process_frame
	assert(cancel_button.get_global_rect().end.y <= transition_overlay.size.y, "Transition actions must be reachable by scrolling")
	cancel_button.pressed.emit()
	await process_frame
	assert(not transition_overlay.visible, "Cancel must close the transition screen")
	assert(not paused, "Cancel must resume the current room")
	assert(game.get_node_or_null("RoomContainer/StartRoom") != null, "Cancel must not change the room")
	assert(not bool(north_exit.get("transition_requested")), "Cancel must reset the same door")
	north_exit.call("_try_enter")
	await process_frame
	assert(transition_overlay.visible, "The same door must open again after cancellation")
	cancel_button.pressed.emit()
	await process_frame

	east_exit.call("_on_body_entered", player)
	east_exit.call("_try_enter")
	await process_frame
	assert(transition_overlay.visible, "The player must be able to inspect the other door")
	assert(paused, "Opening the other door must pause the game again")

	var backpack: Array = player.get("backpack")
	var potion_index := -1
	for index in range(backpack.size()):
		if String((backpack[index] as Dictionary).get("id", "")) == "healing_potion":
			potion_index = index
			break
	assert(potion_index >= 0, "The healing potion must be present in the backpack")
	var potions_before_use := int(player.call("get_item_count", "healing_potion"))
	game.call("_on_item_drop_requested", "backpack", potion_index, "stats", "character")
	assert(float(player.get("current_health")) >= 90.0, "A potion must restore 40 health")
	assert(int(player.call("get_item_count", "healing_potion")) == potions_before_use - 1, "Using a potion must consume one item")

	var continue_button := game.get_node("RoomTransition/Overlay/Center/Content/Layout/Buttons/Continue") as Button
	continue_button.pressed.emit()
	await process_frame
	await process_frame

	assert(not paused, "The game must resume in the next room")
	var active_effects := game.get_node("HUD/ActiveEffects/Effects")
	assert(active_effects.get_child_count() == 1, "Used potion must appear in the upper-left HUD")
	assert((active_effects.get_child(0) as Label).text == "♥")
	var loaded_room := game.get_node("RoomContainer").get_child(0) as Node
	assert(loaded_room.name in ["DarkDangeon", "DarkDangeon2"])
	assert(get_nodes_in_group("enemies").size() > 0, "The selected enemy pack must populate the next room")
	assert(game.get_node("Player") == player, "The same player instance must persist between rooms")
	assert(game.get_node("HUD/RoomCounter/Label").text == "КОМНАТА 2")
	assert(loaded_room.get_node("Exits").get_child_count() == 2, "Every non-start room needs two exits")
	assert(String(loaded_room.get("enemy_pack_id")) == String(east_offer.get("enemy_pack_id")))
	var expected_loot_rarity: String = {
		"gray": "common",
		"blue": "quality",
		"purple": "rare",
		"gold": "epic",
	}[String(east_offer.get("rarity_id"))]
	assert(String(game.get("current_room_loot_rarity_id")) == expected_loot_rarity)
	var next_north_offer: Dictionary = loaded_room.get_node("Exits/NorthExit").call("get_offer")
	var next_east_offer: Dictionary = loaded_room.get_node("Exits/EastExit").call("get_offer")
	assert(next_north_offer.get("destination_room_id") == next_east_offer.get("destination_room_id"))
	assert(not String(next_north_offer.get("enemy_pack_id", "")).is_empty())
	assert(not String(next_east_offer.get("enemy_pack_id", "")).is_empty())
	quit(0)
