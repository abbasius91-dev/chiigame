extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _press_k() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_K
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _run() -> void:
	var game = preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var hero: Player = game.player
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	game.pending_door_offer = {"enemy_pack_id": "dungeon_spears"}
	game._change_room("warden_corridor")
	var room: BaseRoom = game.active_room
	var gate = room.get_node("Exits/WardenDoor")
	var east = room.get_node("Exits/EastExit")
	assert(room.biome == "dungeon" and room.enemy_pack_count == 1 and room.remaining_enemies > 0)
	assert(room.get_node("RoomEnemies").get_child_count() == 0)
	assert(east.destination_room_id in game.ROOM_IDS and gate.DESTINATION not in game.ROOM_IDS)
	gate.player_in_range = true
	gate._try_enter()
	assert(not paused and not gate.is_open)
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(999999)
	game.reward_selection.gold_card.pressed.emit()
	await process_frame
	assert(east.is_open and not gate.is_open)
	hero.global_position = gate.global_position + Vector2(0, 68)
	await physics_frame
	await physics_frame
	await process_frame
	var keys := ["jailer_key", "blacksmith_key", "necromancer_key"]
	var items := []
	for id in keys:
		assert(hero.add_inventory_item(id))
		var index := hero.backpack.find({"id": id, "upgrade": 0})
		items.append({"source_kind": "backpack", "source_key": index, "item_instance": hero.backpack[index]})
	_press_k()
	assert(paused and game.interaction.visible)
	var panel = game.interaction.module
	assert(not panel.can_transfer(items[1], "external", 0))
	panel.transfer(items[0], "external", 0)
	assert(panel.display_inventory().backpack[items[0].source_key].is_empty())
	_press_k()
	assert(not paused and hero.get_item_count(keys[0]) == 1)
	_press_k()
	panel = game.interaction.module
	for i in 3:
		assert(not panel.is_processing() and not panel.get_node("%Activate").visible)
		assert(panel.slots[i]._can_drop_data(Vector2.ZERO, items[i]))
		panel.slots[i]._drop_data(Vector2.ZERO, items[i])
	assert(panel.is_processing() and panel.get_node("%Activate").visible)
	panel.slots[1].pressed.emit()
	assert(not panel.is_processing() and not panel.get_node("%Activate").visible)
	panel.transfer(items[1], "external", 1)
	panel.get_node("%Activate").pressed.emit()
	assert(not paused and gate.is_open)
	for id in keys:
		assert(hero.get_item_count(id) == 0)
	_press_k()
	var menu = game.room_transition
	assert(paused and menu.overlay.visible and menu.destination_room_id == gate.DESTINATION)
	assert(not menu.get_node("%Continue").disabled and not menu.get_node("%Settings").visible)
	assert(menu.get_node("%VisitedName").text == "Покои надзирателя")
	menu._on_cancel_pressed()
	east.player_in_range = true
	east._try_enter()
	assert(paused and not menu.get_node("%Continue").disabled)
	menu._on_cancel_pressed()
	gate.player_in_range = true
	gate._try_enter()
	menu.get_node("%Continue").pressed.emit()
	await process_frame
	assert(game.active_room_id == "warden_chambers")
	var arena: BaseRoom = game.active_room
	assert(arena.biome == "dungeon" and arena.remaining_enemies == 1)
	assert(arena.get_node("Enemies").get_child_count() == 0)
	var boss = arena.get_node("RoomEnemies/Warden")
	var south = arena.get_node("Exits/SouthExit")
	assert(not south.is_open)
	boss.set_physics_process(false)
	for item in arena.get_node("Furniture").get_children():
		boss.global_position = item.global_position + Vector2(0, -120)
		hero.global_position = item.global_position + Vector2(0, 100)
		await physics_frame
		assert(not boss.can_see_player())
		var hp := hero.current_health
		boss._warn(boss.Attack.CHAINS)
		boss._strike()
		assert(boss.state != boss.State.PULL and hero.current_health == hp)
		boss._warn(boss.Attack.EXECUTE)
		boss._strike()
		assert(hero.current_health == hp)
		boss.hazards.wave()
		boss.hazards.tick(0.65)
		assert(hero.current_health == hp)
		boss.hazards.clear()
		boss._warn(boss.Attack.RAM)
		boss._strike()
		boss._charge(0.25)
		assert(boss.stunned and boss.timer == 2.0)
	boss.take_damage(9999)
	assert(not south.is_open)
	boss._physics_process(4.1)
	boss.take_damage(9999)
	assert(south.is_open and arena.remaining_enemies == 0)
	game.reward_selection.gold_card.pressed.emit()
	await process_frame
	var loot = get_first_node_in_group("loot_bags")
	assert(loot.items.has({"id":"warden_axe", "upgrade":0}))
	assert(loot.items.has({"id":"warden_skull", "upgrade":0}))
	south.player_in_range = true
	south._try_enter()
	menu.get_node("%Continue").pressed.emit()
	assert(game.active_room == room and not hero.has_portal_stone)
	hero.has_portal_stone = true
	game._change_room("start_room")
	game._change_room("warden_corridor")
	assert(gate.is_open and gate.destination_room_id == gate.DESTINATION)
	game._change_room("warden_chambers")
	assert(game.active_room == room)
	east.player_in_range = true
	east._try_enter()
	assert(not menu.current_door_offer.portal_rooms.has("warden_chambers"))
	menu._on_cancel_pressed()
	gate.player_in_range = true
	gate._try_enter()
	menu.get_node("%Continue").pressed.emit()
	assert(game.active_room == arena and arena.remaining_enemies == 0 and loot.is_inside_tree())
	south.player_in_range = true
	south._try_enter()
	menu.get_node("%Continue").pressed.emit()
	assert(game.active_room == room)
	# Exhaust ordinary routes and verify the special door still works.
	for id in game.ROOM_IDS:
		if not game.visited_rooms.has(id):
			game.visited_rooms[id] = null
	game._configure_active_room_routes()
	room.unlock_exits()
	assert(east.portal_only and not east.is_open)
	assert(gate.is_open and not gate.exhausted and gate.destination_room_id == gate.DESTINATION)
	print("WARDEN_CORRIDOR_OK")
	quit()
