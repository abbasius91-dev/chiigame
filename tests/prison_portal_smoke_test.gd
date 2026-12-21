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
	game._change_room("prison_portal")
	var room: BaseRoom = game.active_room
	var portal: PrisonPortal = room.get_node("Portal")
	assert(room.biome == "dungeon" and room.room_width == room.room_height)
	assert(room.enemy_pack_count == 1 and room.remaining_enemies > 0)
	assert(room.get_node("RoomEnemies").get_child_count() == 0)
	assert(room.get_room_exits().size() == 2)
	for door in room.get_room_exits():
		assert(not door.is_open)
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(999999)
	assert(room.remaining_enemies == 0)
	game.reward_selection.gold_card.pressed.emit()
	await process_frame
	for door in room.get_room_exits():
		assert(door.is_open)
	for pool in ItemDatabase.create_reward_pools().values():
		assert("warden_skull" not in pool and "portal_stone" not in pool)
	assert(hero.add_inventory_item("warden_skull"))
	assert(hero.add_inventory_item("portal_stone"))
	_press_k()
	assert(not game.interaction.visible)
	hero.global_position = portal.global_position + Vector2(0, 106)
	await process_frame
	_press_k()
	assert(paused and game.interaction.visible)
	var panel = game.interaction.module
	assert(panel.get_node("%Hint").visible and not panel.get_node("%Activate").visible)
	var index := hero.backpack.find({"id": "warden_skull", "upgrade": 0})
	var stone := hero.backpack.find({"id": "portal_stone", "upgrade": 0})
	var data := {"source_kind": "backpack", "source_key": index, "item_instance": hero.backpack[index]}
	assert(not panel.can_transfer({"source_kind": "backpack", "source_key": stone, "item_instance": hero.backpack[stone]}, "external", 0))
	assert(panel.slot._can_drop_data(Vector2.ZERO, data))
	panel.slot._drop_data(Vector2.ZERO, data)
	assert(panel.display_inventory().backpack[index].is_empty())
	assert(panel.is_processing() and panel.get_node("%Activate").visible)
	panel.slot.pressed.emit()
	assert(panel.get_node("%Hint").visible and not panel.get_node("%Activate").visible)
	panel.transfer(data, "external", 0)
	_press_k()
	assert(not paused and not portal.active and hero.get_item_count("warden_skull") == 1)
	_press_k()
	panel = game.interaction.module
	panel.transfer(data, "external", 0)
	panel.get_node("%Activate").pressed.emit()
	assert(not paused and not game.interaction.visible and portal.active)
	assert(hero.get_item_count("warden_skull") == 0 and hero.get_item_count("portal_stone") == 1)
	_press_k()
	assert("в разработке" in portal.get_node("Prompt").text and not paused)
	hero.has_portal_stone = true
	game._change_room("start_room")
	game._change_room("prison_portal")
	assert(game.portal == portal and portal.active)
	print("PRISON_PORTAL_OK")
	quit()
