extends SceneTree

const EXIT := preload("res://scenes/enviroment/room_exit/room_exit.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var room = load("res://scenes/rooms/base_room.tscn").instantiate()
	room.position = Vector2(640, 350)
	root.add_child(room)
	var positions := [Vector2(0, -448), Vector2(576, 0), Vector2(-576, 0), Vector2(0, 448)]
	var sides := ["north", "east", "west", "south"]
	for index in range(positions.size()):
		var door := EXIT.instantiate()
		door.position = positions[index]
		# Nested placements must be discovered, too.
		var holder := Node2D.new()
		room.add_child(holder)
		holder.add_child(door)
		assert(door.wall_side == sides[index])
		var prompt: Label = door.get_node("InteractionPrompt")
		assert(prompt.z_index > door.get_node("Doorway").z_index, "Interaction prompt must render above the doorway")
		assert(door.get_node("Trigger").position == door.inward_direction * 48.0)
		var prompt_distance := 32.0 if sides[index] == "south" else 80.0
		assert(prompt.position == door.inward_direction * prompt_distance + Vector2(-70, -12))
		assert(not prompt.visible, "Closed door must hide the prompt")
		var visitor := CharacterBody2D.new()
		visitor.collision_layer = 1
		visitor.collision_mask = 2
		visitor.add_to_group("player")
		var visitor_shape := CollisionShape2D.new()
		var visitor_circle := CircleShape2D.new()
		visitor_circle.radius = 13.0
		visitor_shape.shape = visitor_circle
		visitor.add_child(visitor_shape)
		room.add_child(visitor)
		visitor.global_position = door.global_position + door.inward_direction * 72.0
		door.set_open(true)
		for tick in range(4):
			await physics_frame
		assert(door.player_in_range and prompt.visible, "Approaching any wall must show the prompt")
		door._try_enter()
		assert(door.transition_requested and not prompt.visible)
		door.reset_transition_request()
		assert(prompt.visible)
		visitor.global_position = door.global_position + door.inward_direction * 160.0
		for tick in range(4):
			await physics_frame
		assert(not door.player_in_range and not prompt.visible, "Walking away must hide the prompt")
		visitor.free()
		assert(door.get_node("Doorway/DoorTiles").get_used_cells().size() == (8 if sides[index] in ["north", "south"] else 4))
		var description: Label = door.get_node("Description")
		var expected_position := Vector2(-140, 144) if sides[index] == "south" else Vector2(-140, -178)
		assert(description.position == expected_position, "Bottom door description must be below the door")
		var no_modifiers: Array[String] = []
		door.configure_offer("dark-dangeon", "orc_pack", no_modifiers, 1, "gold")
		assert(description.get_theme_color("font_color").is_equal_approx(door.RARITY_COLORS["gold"]))
		door._process(0.016)
		assert(description.position == expected_position, "Camera and HUD must not move the description")
	assert(room.get_room_exits().size() == 4)
	room.unlock_exits()
	for door: Node in room.get_room_exits():
		assert(door.is_open)
	room.free()

	var start = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	root.add_child(start)
	var west_door := EXIT.instantiate()
	west_door.position = Vector2(-1600, 0)
	start.get_node("Exits").add_child(west_door)
	assert(west_door.wall_side == "west", "Side must use the multi-room outline rather than the main rectangle")
	start.free()

	var game = load("res://scenes/game/game.tscn").instantiate()
	var active_room: Node = game.get_node("RoomContainer/StartRoom")
	var extra_door := EXIT.instantiate()
	extra_door.position = Vector2(-1600, 0)
	active_room.add_child(extra_door)
	root.add_child(game)
	current_scene = game
	await process_frame
	var exits: Array = active_room.get_room_exits()
	assert(exits.size() == 3)
	var destination: String = exits[0].destination_room_id
	for door: Node in exits:
		assert(door.destination_room_id == destination and not destination.is_empty())
		assert(not door.enemy_pack_id.is_empty())
		assert(door.difficulty_stars in range(1, 6))
	for enemy: Node in get_nodes_in_group("enemies"):
		enemy.take_damage(99999.0)
	await process_frame
	for door: Node in exits:
		assert(door.is_open)
	assert(game.get_node("RewardSelection/Overlay").visible)
	paused = false
	game.free()

	game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.pending_door_offer = {"enemy_pack_id": "dead_patrol"}
	var single_pack := preload("res://scenes/enemy_packs/types/dead_patrol.tscn").instantiate()
	var expected_count := single_pack.get_child_count() * 2
	single_pack.free()
	assert(game._get_room_pack_count("dark-dangeon") == 2)
	assert(game._get_room_pack_count("kennel") == 1)
	game._change_room("dark-dangeon")
	await process_frame
	assert(game.active_room.remaining_enemies == expected_count)
	var doubled_enemies := get_nodes_in_group("enemies")
	assert(doubled_enemies.size() == expected_count)
	var spawn_positions := {}
	for enemy: Node2D in doubled_enemies:
		assert(not spawn_positions.has(enemy.global_position))
		spawn_positions[enemy.global_position] = true
	exits = game.active_room.get_room_exits()
	assert(exits.size() == 3)
	for door: Node in exits:
		assert(not door.is_open and not door.enemy_pack_id.is_empty())
		assert(door.destination_room_id == exits[0].destination_room_id)
		assert(door.wall_side == ("west" if door.position.x < 0 else "east"))
	for enemy: Node in doubled_enemies.slice(0, -1):
		enemy.take_damage(99999.0)
	assert(game.active_room.remaining_enemies == 1)
	for door: Node in exits:
		assert(not door.is_open)
	doubled_enemies.back().take_damage(99999.0)
	await process_frame
	for door: Node in exits:
		assert(door.is_open)
	paused = false
	game.pending_door_offer = {"enemy_pack_id": "dead_patrol"}
	game._change_room("prison_crossroads")
	var crossroads: BaseRoom = game.active_room
	assert(crossroads.biome == "dungeon" and game._get_room_pack_count("prison_crossroads") == 2)
	assert(crossroads.remaining_enemies == expected_count + 6)
	var guards := crossroads.get_node("RoomEnemies").get_children()
	assert(guards.filter(func(e): return e.enemy_id == "skeleton_spearman").size() == 4)
	assert(guards.filter(func(e): return e.enemy_id == "skeleton_archer").size() == 2)
	for enemy in get_nodes_in_group("enemies"):
		assert(crossroads._is_spawn_inside_room(enemy.global_position))
		if enemy not in guards:
			enemy.take_damage(99999.0)
	assert(crossroads.remaining_enemies == 6)
	for guard in guards.slice(0, -1):
		guard.take_damage(99999.0)
	exits = crossroads.get_room_exits()
	assert(exits.size() == 4)
	for door in exits:
		assert(not door.is_open and door.name == door.wall_side.capitalize() + "Exit")
		assert(crossroads._is_spawn_inside_room(door.global_position + door.inward_direction * 64))
	guards.back().take_damage(99999.0)
	for door in exits:
		assert(door.is_open)
	paused = false
	game.free()
	print("ROOM_EXIT_PLACEMENT_TESTS_OK: four sides, outline, nested doors, automatic offers and unlock")
	quit()
