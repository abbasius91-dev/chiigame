extends SceneTree

const Progress := preload("res://scenes/game/progress.gd")


func _initialize() -> void:
	_run.call_deferred()


func _interact(game: Node, key: String) -> void:
	game.player.global_position = game.active_room.get_node(key).global_position
	game._update_nearest_bag()
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	game._unhandled_input(event)


func _clear(game: Node) -> void:
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(999999)
	assert(game.active_room.remaining_enemies == 0)
	if game.active_room_id != game.SHELTER:
		game.reward_selection.gold_card.pressed.emit()


func _run() -> void:
	Progress.path = "res://tmp/test_shelter_%s.json" % OS.get_process_id()
	var game = preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var hero: Player = game.player
	hero.set_physics_process(false)
	assert(game.SHELTER not in game.ROOM_IDS)
	game._change_room(game.SHELTER)
	assert(game.active_room_id == "start_room")
	_clear(game)
	game.pending_door_offer = {"enemy_pack_id": "bone_watch"}
	game._change_room("prison_crossroads")
	_interact(game, "ShelterPortal")
	assert(game.active_room_id == "prison_crossroads")
	_clear(game)
	var count: int = game.rooms_cleared
	_interact(game, "ShelterPortal")
	assert(Progress.shelter_found and game.active_room_id == game.SHELTER)
	assert(game.active_room.biome == "dungeon" and game.active_room.get_room_exits().is_empty())
	assert(game.active_room.remaining_enemies == 2 and game.active_room.enemy_pack_id.is_empty())
	_interact(game, "ShelterPortal")
	assert(not paused)
	_clear(game)
	assert(not paused and game.rooms_cleared == count)
	hero.gold = 99
	_interact(game, "Arsenal")
	var restore := game.interaction.module.get_node("Content/Restore") as Button
	assert(restore.disabled)
	restore.pressed.emit()
	assert(hero.gold == 99 and not Progress.arsenal_restored)
	game.interaction.close()
	hero.gold = 300
	for key in ["Workbench", "Arsenal", "Merchant"]:
		_interact(game, key)
		game.interaction.module.get_node("Content/Restore").pressed.emit()
		assert(not paused)
	assert(hero.gold == 0 and Progress.arsenal_restored and Progress.workbench_restored)
	assert(Progress.merchant_restored)
	_test_trade(game, hero)
	_interact(game, "Arsenal")
	assert(hero.add_inventory_item("health_ring"))
	var i := hero._find_backpack_item("health_ring")
	var data := {"source_kind": "backpack", "source_key": i, "item_instance": hero.backpack[i]}
	game.interaction.inventory.handle_item_drop(data, "external", 0)
	assert(hero.get_item_count("health_ring") == 0)
	game.interaction.close()
	assert(not hero.has_portal_stone)
	_interact(game, "ShelterPortal")
	var buttons = game.room_transition.get_node("%PortalRooms")
	assert(buttons.get_child_count() == 2)
	buttons.get_child(1).pressed.emit()
	assert(game.active_room_id == "prison_crossroads")
	_interact(game, "ShelterPortal")
	assert(game.active_room.remaining_enemies == 0)
	_interact(game, "Arsenal")
	assert(game.interaction.module.bag.items[0].id == "health_ring")
	game.interaction.close()
	Progress.portal_stone = true
	hero.current_health = 1
	hero.apply_damage_over_time("poison", 10.0, 2.0, 0.1)
	hero._physics_process(0.1)
	assert(hero.is_dead)
	Progress.shelter_found = false
	Progress.arsenal_restored = false
	Progress.workbench_restored = false
	Progress.merchant_restored = false
	game._on_retry_pressed()
	await scene_changed
	game = current_scene
	assert(Progress.arsenal_restored and Progress.workbench_restored and Progress.shelter_found)
	assert(Progress.merchant_restored)
	_clear(game)
	var door: RoomExit = game.active_room.get_room_exits()[0]
	var offer := door.get_offer()
	offer.exit = door
	game._on_room_exit_entered(offer)
	buttons = game.room_transition.get_node("%PortalRooms")
	assert(buttons.get_child(0).text == "Скрытое убежище")
	buttons.get_child(0).pressed.emit()
	assert(door.visited_destination.is_empty())
	assert(game.active_room_id == game.SHELTER and game.active_room.remaining_enemies == 0)
	_interact(game, "Arsenal")
	assert(game.interaction.module.bag.items.all(func(item: Dictionary) -> bool: return item.is_empty()))
	game.interaction.close()
	game._change_room("start_room")
	game.pending_door_offer = {"enemy_pack_id": "jailer_convoy"}
	game._change_room("prison_crossroads")
	assert(not game.active_room.has_node("ShelterPortal"))
	DirAccess.remove_absolute(Progress.path)
	print("HIDDEN_SHELTER_OK")
	quit()


func _test_trade(game: Node, hero: Player) -> void:
	_interact(game, "Merchant")
	var shop = game.interaction.module
	var stock: Node = shop.get_node("Content/Stock")
	assert(stock.get_child_count() == 9)
	stock.get_node("healing_potion").pressed.emit()
	assert(hero.gold == 0 and hero.get_item_count("healing_potion") == 0)
	hero.gold = 590
	for id in ["healing_potion", "soul_stone", "monster_blood", "beast_eye", "weapon_shard",
			"fire_essence", "undead_ash", "unmelting_ice", "poison_sample", "monster_blood"]:
		var before := hero.gold
		var count := hero.get_item_count(id)
		stock.get_node(id).pressed.emit()
		var price := 300 if id == "soul_stone" else (50 if id == "healing_potion" else 30)
		assert(hero.gold == before - price and hero.get_item_count(id) == count + 1)
	var index := hero._find_backpack_item("monster_blood")
	var data := {"source_kind": "backpack", "source_key": index, "item_instance": hero.backpack[index]}
	var target: InventoryDragSlot = shop.sell_target
	assert(target._can_drop_data(Vector2.ZERO, data))
	target._drop_data(Vector2.ZERO, data)
	assert(hero.gold == 2 and hero.get_item_count("monster_blood") == 1)
	data.item_instance = {"id": "jailer_key"}
	assert(not target._can_drop_data(Vector2.ZERO, data))
	var equipped := {"source_kind": "equipment", "source_key": "head", "item_instance": hero.equipment.head}
	assert(target._can_drop_data(Vector2.ZERO, equipped))
	target._drop_data(Vector2.ZERO, equipped)
	assert(hero.gold == 3 and hero.equipment.head == "")
	var saved := hero.backpack.duplicate(true)
	hero.backpack.fill({"id": "healing_potion", "upgrade": 0})
	hero.gold = 300
	stock.get_node("soul_stone").pressed.emit()
	assert(hero.gold == 300 and hero.get_item_count("soul_stone") == 0)
	hero.backpack.assign(saved)
	game.interaction.close()
