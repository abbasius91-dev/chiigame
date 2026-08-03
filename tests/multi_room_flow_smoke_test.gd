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
	assert(
		north_offer.get("enemy_pack_id") == east_offer.get("enemy_pack_id"),
		"Both doors must preview the same runtime-selected enemy pack"
	)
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
	assert(game.get_node("RoomTransition/Overlay/Center/Content/Layout/Stats/EnemiesValue").text == "10")
	assert(game.get_node("RoomTransition/Overlay/Center/Content/Layout/Stats/RoomsValue").text == "1")

	var potion_slot := game.get_node("RoomTransition/Overlay/Center/Content/Layout/InventoryGrid/PotionSlot") as Button
	var inventory_before_use: Dictionary = player.get("inventory")
	var potions_before_use := int(inventory_before_use.get("healing_potion", 0))
	potion_slot.pressed.emit()
	assert(float(player.get("current_health")) >= 90.0, "A potion must restore 40 health")
	var inventory_after_use: Dictionary = player.get("inventory")
	assert(
		int(inventory_after_use.get("healing_potion", 0)) == potions_before_use - 1,
		"Using a potion must consume exactly one item"
	)

	var continue_button := game.get_node("RoomTransition/Overlay/Center/Content/Layout/Continue") as Button
	continue_button.pressed.emit()
	await process_frame
	await process_frame

	assert(not paused, "The game must resume in the next room")
	var loaded_room := game.get_node("RoomContainer").get_child(0) as Node
	assert(loaded_room.name in ["DarkDangeon", "DarkDangeon2"])
	assert(get_nodes_in_group("enemies").size() == 10, "The next room must contain ten enemies")
	assert(game.get_node("Player") == player, "The same player instance must persist between rooms")
	assert(game.get_node("HUD/RoomCounter/Label").text == "КОМНАТА 2")
	assert(loaded_room.get_node("Exits").get_child_count() == 2, "Every non-start room needs two exits")
	assert(String(loaded_room.get("enemy_pack_id")) == String(north_offer.get("enemy_pack_id")))
	var next_north_offer: Dictionary = loaded_room.get_node("Exits/NorthExit").call("get_offer")
	var next_east_offer: Dictionary = loaded_room.get_node("Exits/EastExit").call("get_offer")
	assert(next_north_offer.get("destination_room_id") == next_east_offer.get("destination_room_id"))
	assert(next_north_offer.get("enemy_pack_id") == next_east_offer.get("enemy_pack_id"))
	quit(0)
