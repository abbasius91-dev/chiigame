extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var hero: Player = game.player
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	game.pending_door_offer = {"enemy_pack_id": "dungeon_spears"}
	game._change_room("prison_forge")
	var room: BaseRoom = game.active_room
	assert("prison_forge" in game.ROOM_IDS and room.biome == "dungeon")
	assert(room.get_node("DungeonStone/Floor").get_used_cells().size() == 240)
	assert(room.get_node("RoomEnemies").get_child_count() == 1)
	assert(room.enemy_pack_id == "dungeon_spears" and room.remaining_enemies > 1)
	assert(room.get_room_exits().size() == 2)
	var boss = room.get_node("RoomEnemies/Blacksmith")
	var pool = room.get_node("Hazards/NorthCenterPool")
	var trap = room.get_node("Hazards/EastUpper")
	hero.global_position = pool.global_position
	var hp := hero.current_health
	pool._physics_process(0.8)
	assert(hero.current_health == hp)
	pool._physics_process(0.3)
	assert(pool.is_hot() and hero.current_health == hp - 4)
	pool._physics_process(3.2)
	assert(not pool.is_hot() and hero.current_health == hp - 4)
	pool._physics_process(2.9)
	assert(pool.is_hot() and hero.current_health == hp - 8)
	hero.global_position = trap.global_position + Vector2.LEFT * 150
	trap._physics_process(2.09)
	assert(not trap.flying)
	trap._physics_process(0.02)
	assert(trap.flying)
	trap._physics_process(0.4)
	assert(not trap.flying and hero.current_health == hp - 14)
	trap._physics_process(3.2)
	assert(trap.flying)
	var chests := get_nodes_in_group("chests").size()
	boss.take_damage(99999)
	assert(not trap.flying and not pool.is_hot())
	for hazard in room.get_node("Hazards").get_children():
		assert(not hazard.active and not hazard.is_physics_processing())
	for door in room.get_room_exits():
		assert(not door.is_open)
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(99999)
	for door in room.get_room_exits():
		assert(door.is_open)
	await process_frame
	assert(get_nodes_in_group("chests").size() == chests + 1)
	game._change_room("crypt")
	assert(game.active_room.name == "Crypt")
	print("PRISON_FORGE_OK")
	quit()
