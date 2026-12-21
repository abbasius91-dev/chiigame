extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _clear_room(game: Node) -> void:
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(999999)
	assert(game.active_room.remaining_enemies == 0)
	if game.reward_selection.get_node("Discovery").visible:
		game.reward_selection.get_node("Discovery/Panel/Accept").pressed.emit()
	game.reward_selection.gold_card.pressed.emit()
	await process_frame


func _open_door(game: Node) -> void:
	var door = game.active_room.get_room_exits()[0]
	assert(door.is_open)
	door.player_in_range = true
	door._try_enter()
	assert(paused and game.room_transition.overlay.visible)


func _run() -> void:
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var hero: Player = game.player
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	var menu: RoomTransition = game.room_transition
	var portal := menu.get_node("%PortalStone") as Button
	var rooms := menu.get_node("%PortalRooms") as VBoxContainer
	var portal_scroll := menu.get_node("%PortalScroll") as ScrollContainer
	var enter := menu.get_node("%Continue") as Button
	await _clear_room(game)
	_open_door(game)
	assert(not portal.visible and enter.visible)
	menu._on_cancel_pressed()
	game._change_room("crypt")
	var boss = game.active_room.get_node("RoomEnemies/ElderNecromancer")
	hero.backpack.fill({"id": "healing_potion", "upgrade": 0})
	var before := hero.backpack.duplicate(true)
	var discovery: Control = game.get_node("RewardSelection/Discovery")
	var stone := discovery.get_node("Panel/Stone") as Node2D
	boss.take_damage(999999)
	assert(not hero.has_portal_stone and not discovery.visible)
	var bag = get_first_node_in_group("loot_bags")
	assert(bag != null and not bag.items.has({"id": "portal_stone"}))
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(999999)
	assert(hero.has_portal_stone and hero.backpack == before)
	assert(paused and discovery.visible and not game.reward_selection.overlay.visible)
	assert(stone.scale.length() < 0.0001, str(stone.scale))
	await create_timer(0.65).timeout
	assert(stone.scale.is_equal_approx(Vector2.ONE))
	assert(discovery.get_node("Panel/Glow").modulate.a > 0.0)
	discovery.get_node("Panel/Accept").pressed.emit()
	assert(paused and not discovery.visible and game.reward_selection.overlay.visible)
	game.reward_selection.gold_card.pressed.emit()
	await process_frame
	assert(not paused)
	var chest := get_first_node_in_group("unopened_chests")
	assert(chest != null)
	var remaining: Array = bag.items.duplicate(true)
	assert(remaining.any(func(item): return item.get("id") == ItemDatabase.GOLD_REWARD_ID))
	_open_door(game)
	assert(portal.visible and enter.visible)
	var offer: Dictionary = game.active_room.get_room_exits()[0].get_offer()
	portal.button_pressed = true
	assert(rooms.is_visible_in_tree() and rooms.get_child_count() == 1 and not enter.visible)
	var crypt_door: RoomExit = game.active_room.get_room_exits()[0]
	assert(rooms.get_child(0).text == "Темница проклятого")
	rooms.get_child(0).pressed.emit()
	await process_frame
	assert(game.active_room_id == "start_room" and not bag.is_inside_tree())
	assert(crypt_door.visited_destination.is_empty())
	assert(get_nodes_in_group("enemies").is_empty() and not paused)
	_open_door(game)
	portal.button_pressed = true
	rooms.get_child(0).pressed.emit()
	await process_frame
	assert(game.active_room_id == "crypt" and game.rooms_cleared == 2)
	assert(get_nodes_in_group("enemies").is_empty() and not paused)
	assert(chest.is_inside_tree() and chest.is_in_group("unopened_chests"))
	assert(bag.is_inside_tree() and bag.items == remaining)
	assert(game.active_room.get_room_exits()[0].get_offer() == offer)
	chest.player_in_range = true
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	chest._unhandled_input(event)
	game.reward_selection.gold_card.pressed.emit()
	assert(not chest.is_in_group("unopened_chests"))
	for index in game.ROOM_IDS.size() - 1:
		_open_door(game)
		assert(enter.visible and menu.destination_room_id not in game.visited_rooms)
		enter.pressed.emit()
		if index == game.ROOM_IDS.size() - 2:
			for locked in game.active_room.get_room_exits():
				assert(not locked.is_open and not locked.portal_only)
				locked.player_in_range = true
				locked._unhandled_input(event)
				assert(not paused)
		await _clear_room(game)
		if index == 0:
			var first_destination: BaseRoom = game.active_room
			_open_door(game)
			portal.button_pressed = true
			rooms.get_child(1).pressed.emit()
			assert(game.active_room_id == "crypt")
			assert(crypt_door.destination_room_id == offer.destination_room_id)
			for door in game.active_room.get_room_exits():
				if door != crypt_door:
					assert(door.is_open and door.destination_room_id not in game.visited_rooms)
			_open_door(game)
			assert(menu.get_node("%VisitedRoom").visible and not menu.get_node("%Settings").visible)
			enter.pressed.emit()
			assert(game.active_room == first_destination and game.rooms_cleared == 3)
			assert(get_nodes_in_group("enemies").is_empty())
	for door in game.active_room.get_room_exits():
		assert(not door.is_open and door.destination_room_id.is_empty())
	var last_door: RoomExit = game.active_room.get_room_exits()[0]
	last_door.player_in_range = true
	last_door._try_enter()
	assert(not paused)
	last_door._unhandled_input(event)
	assert(paused and menu.overlay.visible)
	assert(menu.get_node("%CollapseNotice").visible)
	assert(menu.destination_room_id.is_empty() and not enter.visible)
	assert(rooms.is_visible_in_tree() and rooms.get_child_count() == game.ROOM_IDS.size())
	await process_frame
	await process_frame
	var screen := menu.get_node("Overlay/Center") as ScrollContainer
	if menu.overlay.size.x >= 1280 and menu.overlay.size.y >= 720:
		assert(not screen.get_v_scroll_bar().visible and not screen.get_h_scroll_bar().visible)
	if rooms.size.y > portal_scroll.size.y:
		assert(portal_scroll.get_v_scroll_bar().visible)
		portal_scroll.scroll_vertical = int(portal_scroll.get_v_scroll_bar().max_value)
		await process_frame
		assert(portal_scroll.get_global_rect().encloses(rooms.get_child(-1).get_global_rect()))
		assert(screen.scroll_vertical == 0)
	rooms.get_child(1).pressed.emit()
	await process_frame
	assert(game.active_room_id == "crypt" and bag.items == remaining)
	assert(chest.is_inside_tree() and not chest.is_in_group("unopened_chests"))
	assert(get_nodes_in_group("enemies").is_empty())
	for door in game.active_room.get_room_exits():
		assert(door.is_open == (door == crypt_door))
		if door != crypt_door:
			assert(door.portal_only and door.destination_room_id.is_empty())
			door.player_in_range = true
			door._unhandled_input(event)
			assert(menu.get_node("%CollapseNotice").visible and rooms.is_visible_in_tree() and not enter.visible)
			assert(portal_scroll.scroll_vertical == 0)
			menu._on_cancel_pressed()
	_open_door(game)
	assert(not menu.get_node("%CollapseNotice").visible)
	assert(enter.visible and menu.destination_room_id == offer.destination_room_id)
	enter.pressed.emit()
	assert(game.active_room_id == offer.destination_room_id and get_nodes_in_group("enemies").is_empty())
	print("PORTAL_STONE_OK")
	quit()
