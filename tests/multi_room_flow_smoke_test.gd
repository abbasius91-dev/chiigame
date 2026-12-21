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
	var enemy_count := get_nodes_in_group("enemies").size()
	assert(enemy_count > 0)
	var jailer := game.get_node("RoomContainer/StartRoom/RoomEnemies/RoomEnemies#Jailer") as BaseEnemy
	var cheats := game.get_node("Cheats") as Cheats
	cheats._set_cheat_pause(true)
	assert(paused and cheats.overlay.visible)
	assert(not cheats.get_node("Overlay/Center/Panel/Layout/Execute").is_visible_in_tree())
	assert(not cheats._clear_active_room() and not jailer.is_dead)
	cheats._on_continue_pressed()
	assert(not paused)
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(999999)
	assert(jailer.is_dead)
	await process_frame

	assert(int(game.get("enemies_killed")) == enemy_count, "Every defeated enemy must be counted")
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
	await process_frame
	var transition := game.get_node("RoomTransition")
	assert(not transition.get_node("%Settings").visible and not transition.get_node("%CheatPanel").visible)
	var doubled: bool = north_offer.destination_room_id in ["dark-dangeon", "prison_crossroads"]
	assert(north_offer.enemy_pack_count == (2 if doubled else 1))
	assert(north_exit.get_node("Description").text.contains("×2") == doubled)
	assert(transition.get_node("%PackName").text.ends_with("×2") == doubled)
	assert(transition.get_node("%EnemiesValue").text == str(enemy_count))
	assert(transition.get_node("%RoomsValue").text == "1")
	assert(transition.get_node("%InventoryPanelFrame/%EquipmentGrid").get_child_count() == 9)
	assert(transition.get_node("%InventoryPanelFrame/%BackpackGrid").get_child_count() == 20)
	assert(transition.get_node("%PackName").global_position.x < transition.get_node("%CharacterStats").global_position.x)
	assert(transition.get_node("%CharacterStats").global_position.x < transition.get_node("%InventoryPanelFrame/%EquipmentGrid").global_position.x)
	if transition_overlay.size.x >= 1280 and transition_overlay.size.y >= 720:
		assert(not transition_scroll.get_v_scroll_bar().visible)
		assert(not transition_scroll.get_h_scroll_bar().visible)
	var details := transition.get_node("%DoorChoice") as RichTextLabel
	var mod_scroll := details.get_parent() as ScrollContainer
	var offer: Dictionary = transition.get("current_door_offer").duplicate(true)
	var all_mods := ModifierCatalog.get_modifier_scenes().keys()
	transition.call("_update_door_choice", {"modifier_ids": all_mods})
	await process_frame
	await process_frame
	for id: String in all_mods:
		var info := ModifierCatalog.get_modifier_info(id)
		assert(not info.description.is_empty() and details.text.contains(info.description))
	assert(mod_scroll.get_v_scroll_bar().visible)
	mod_scroll.scroll_vertical = 80
	assert(mod_scroll.scroll_vertical > 0)
	transition.call("_update_door_choice", {"modifier_ids": []})
	assert(mod_scroll.scroll_vertical == 0 and details.text == "Без модификаторов")
	transition.call("_update_door_choice", offer)
	var gear := transition.get_node("%InventoryPanelFrame/%EquipmentGrid")
	var ranged := gear.get_node("active_attack") as Button
	assert(ranged.get("slot_key") == "active_attack" and ranged.position.x > gear.size.x * 0.5)
	player.call("add_inventory_item", "bow")
	transition.call("update_inventory", player.call("get_inventory_state"))
	var bag := transition.get_node("%InventoryPanelFrame/%BackpackGrid")
	for button in bag.get_children():
		if button.get("item_instance").get("id", "") == "bow":
			button.pressed.emit()
			break
	assert(player.call("get_character_stats").get("active_attack_mode") == "projectile")
	gear.get_node("active_attack").pressed.emit()
	assert(player.call("get_character_stats").get("active_attack_mode") == "melee")
	player.set("gold", 100)
	transition.get_node("%InventoryPanelFrame/%BuyTools").pressed.emit()
	assert(player.get("gold") == 0)
	var tools_found := false
	for button in bag.get_children():
		var instance: Dictionary = button.get("item_instance")
		if instance.get("id", "") == "upgrade_tools":
			tools_found = true
			var data := {"source_kind": "backpack", "source_key": button.get("slot_key"), "item_instance": instance}
			assert(not transition.has_node("%InventoryPanelFrame/%SellTarget"))
			assert(not transition.inventory.can_accept_item_drop(data, "sell", "shop"))
			transition.inventory.handle_item_drop(data, "sell", "shop")
			assert(player.get("gold") == 0)
			break
	assert(tools_found)
	var expand := transition.get_node("%InventoryPanelFrame/%ExpandBackpack") as Button
	expand.pressed.emit()
	assert(player.get("gold") == 0 and bag.get_child_count() == 20)
	var original_items: Array = player.get("backpack").duplicate(true)
	player.set("gold", 1500)
	for price in [100, 200, 400, 800]:
		var previous_gold := int(player.get("gold"))
		var previous_size := bag.get_child_count()
		assert(expand.text.contains(str(price)))
		expand.pressed.emit()
		assert(player.get("gold") == previous_gold - price)
		assert(bag.get_child_count() == previous_size + 20)
	assert(player.get("backpack").slice(0, 20) == original_items)
	assert(expand.text.contains("1600"))
	await process_frame
	await process_frame
	var bag_scroll := bag.get_parent() as ScrollContainer
	assert(bag_scroll.get_v_scroll_bar().visible)
	bag_scroll.scroll_vertical = int(bag_scroll.get_v_scroll_bar().max_value)
	await process_frame
	assert(bag_scroll.get_global_rect().encloses(bag.get_child(99).get_global_rect()))
	assert(not transition_scroll.get_v_scroll_bar().visible or transition_overlay.size.y < 720)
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
	assert(bag.get_child_count() == 100 and expand.text.contains("1600"))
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
	assert(loaded_room.name in ["DarkDangeon", "Kennel", "FetidSewers", "Crypt", "PrisonForge", "PrisonCrossroads", "PrisonPortalRoom", "WardenCorridor"])
	assert(get_nodes_in_group("enemies").size() > 0, "The selected enemy pack must populate the next room")
	assert(game.get_node("Player") == player, "The same player instance must persist between rooms")
	assert(game.get_node("HUD/RoomCounter/Label").text == "КОМНАТА 2")
	var expected_exits: int = {"DarkDangeon": 3, "PrisonCrossroads": 4}.get(String(loaded_room.name), 2)
	var next_exits: Array = loaded_room.get_room_exits()
	assert(next_exits.size() == expected_exits)
	assert(String(loaded_room.get("enemy_pack_id")) == String(east_offer.get("enemy_pack_id")))
	var expected_loot_rarity: String = {
		"gray": "common",
		"blue": "quality",
		"purple": "rare",
		"gold": "epic",
	}[String(east_offer.get("rarity_id"))]
	assert(String(game.get("current_room_loot_rarity_id")) == expected_loot_rarity)
	for door: Node in next_exits:
		if door == loaded_room.get_node_or_null("Exits/WardenDoor"):
			assert(not door.is_open and door.destination_room_id.is_empty())
			continue
		var next_offer: Dictionary = door.get_offer()
		assert(next_offer.destination_room_id == next_exits[0].destination_room_id)
		assert(not String(next_offer.enemy_pack_id).is_empty())
	print("MULTI_ROOM_FLOW_OK")
	quit(0)
