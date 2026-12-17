extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var room = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	assert(room.has_node("DungeonStone/Floor"), "Floor must exist before runtime for editor painting")
	assert(room.has_node("DungeonStone/Walls"), "Walls must exist before runtime for editor painting")
	assert(room.get_node("DungeonStone").get_script() == null, "Layout must use saved cells, not runtime generation")
	root.add_child(room)
	await process_frame
	var cell: Node2D = room.get_node("PrisonCell")
	assert(cell.position == room.player_spawn_position, "Hero must spawn inside the prison cell")
	assert(cell.get_node("Walls").collision_layer == 2, "Cell walls must block the player")
	assert(not room.has_method("_draw_floor"), "Start room must not inherit procedural floor drawing")
	assert(not room.has_method("_draw_walls"), "Start room must not inherit procedural wall drawing")
	assert(not room.has_node("PlainRoom"))
	assert(room.get_node("Torches").get_child_count() == 0)
	var floor_layer: TileMapLayer = room.get_node("DungeonStone/Floor")
	var walls: TileMapLayer = room.get_node("DungeonStone/Walls")
	assert(floor_layer.get_used_cells().size() == 18 * 14 + 10 * 10 + 6 * 4, "Floor must cover both rooms and the corridor")
	assert((Vector2(floor_layer.tile_set.tile_size) * floor_layer.scale).is_equal_approx(Vector2(64, 64)), "Floor tiles must occupy 64 world units")
	assert(floor_layer.tile_set.get_source_count() == 1)
	var slabs := floor_layer.tile_set.get_source(0) as TileSetAtlasSource
	assert(slabs.get_tiles_count() == 4)
	var atlas := slabs.texture.get_image()
	var size := slabs.texture_region_size.x
	assert(size == 16)
	for x in range(size):
		for column in range(1, 4):
			for edge in [0, size - 1]:
				assert(atlas.get_pixel(x, edge) == atlas.get_pixel(column * size + x, edge))
				assert(atlas.get_pixel(edge, x) == atlas.get_pixel(column * size + edge, x))
	for coords in floor_layer.get_used_cells():
		assert(slabs.has_tile(floor_layer.get_cell_atlas_coords(coords)))
	assert(walls.tile_set.has_source(1), "Inner corner atlas must be available in the editor")
	assert(walls.tile_set.has_source(2), "Four doorway orientations must be available in the editor")
	assert(walls.tile_set.get_source(2).get_tiles_count() == 12)
	for direction in ["north", "east", "south", "west"]:
		var doorway: Node = load("res://scenes/enviroment/room_exit/doorways/" + direction + ".tscn").instantiate()
		assert(doorway.get_node("DoorTiles").get_used_cells().size() == (8 if direction in ["north", "south"] else 4))
		var tiles: TileMapLayer = doorway.get_node("DoorTiles")
		for door_cell in tiles.get_used_cells():
			var source := walls.tile_set.get_source(tiles.get_cell_source_id(door_cell)) as TileSetAtlasSource
			assert(source.has_tile(tiles.get_cell_atlas_coords(door_cell)), "Missing prison doorway tile for " + direction)
		doorway.free()
	for exit_name in ["NorthExit", "EastExit"]:
		var exit_node = room.get_node("Exits/" + exit_name)
		assert(not exit_node.draw_placeholder, "Old plank placeholder must be disabled")
		var door_tiles: TileMapLayer = exit_node.get_node("Doorway/DoorTiles")
		assert(door_tiles.tile_set == walls.tile_set)
		assert(door_tiles.scale == walls.scale)
		var origin := floor_layer.to_local(door_tiles.global_position)
		assert(origin.is_equal_approx(origin.snapped(Vector2(floor_layer.tile_set.tile_size))))
	var corner_atlas := walls.tile_set.get_source(1) as TileSetAtlasSource
	assert(corner_atlas.get_tiles_count() == 8, "Four inner corners must each have two tile cells")
	for corner in [Vector2i(-6, 3), Vector2i(-1, 3), Vector2i(-6, 9), Vector2i(-1, 9)]:
		assert(walls.get_cell_source_id(corner) == 1, "Corridor junction must use its inner corner")
		assert(walls.get_cell_source_id(corner + Vector2i.DOWN) == 1)
	for x in [8, 9]:
		for y in [-2, -1]:
			assert(walls.get_cell_source_id(Vector2i(x, y)) == 0, "Wall must continue behind the north door")
	for y in [6, 7]:
		assert(walls.get_cell_source_id(Vector2i(18, y)) == 0, "Wall must continue behind the east door")
	assert(walls.get_cell_source_id(Vector2i(7, -1)) == 0, "Wall must remain beside the doorway")
	assert(walls.get_cell_source_id(Vector2i(18, 5)) == 0)
	assert(walls.get_cell_source_id(Vector2i(-1, -1)) == 0, "Corner must be filled")
	assert(walls.get_cell_source_id(Vector2i(-1, 6)) == -1, "West corridor must have no wall across it")
	# Check the shared authored defaults independently of manual instance overrides.
	var authored_layout: Node = load("res://scenes/rooms/types/start_room/start_room_layout.tscn").instantiate()
	var authored_walls: TileMapLayer = authored_layout.get_node("Walls")
	for corner_x in [-17, -6]:
		assert(walls.get_cell_atlas_coords(Vector2i(corner_x, 12)) == Vector2i(0, 1), "Instance corner face must meet the bottom wall")
		assert(walls.get_cell_atlas_coords(Vector2i(corner_x, 13)) == Vector2i(0, 0), "Instance corner cap must terminate the wall")
		assert(authored_walls.get_cell_atlas_coords(Vector2i(corner_x, 12)) == Vector2i(0, 1), "Bottom corner face must meet the bottom wall face")
		assert(authored_walls.get_cell_atlas_coords(Vector2i(corner_x, 13)) == Vector2i(0, 0), "Bottom corner cap must terminate the wall")
	authored_layout.free()
	assert(floor_layer.get_cell_source_id(Vector2i(-4, 6)) == 0, "Corridor must have a floor")
	assert(floor_layer.get_cell_source_id(Vector2i(-12, 6)) == 0, "Second room must have a floor")
	assert(room.get_node("Boundaries").get_child_count() == 1, "Location must use its authored outline")
	var outline: CollisionPolygon2D = room.get_node("Boundaries/LocationOutline")
	assert(outline.build_mode == CollisionPolygon2D.BUILD_SEGMENTS)
	assert(outline.polygon.size() == 12)
	var walker := CharacterBody2D.new()
	walker.collision_layer = 1
	walker.collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	shape.shape = circle
	walker.add_child(shape)
	root.add_child(walker)
	walker.position = Vector2(-520, 100)
	await physics_frame
	await process_frame
	assert(walker.move_and_collide(Vector2(-700, 0)) == null, "Player-sized body must walk through the corridor")
	assert(walker.move_and_collide(Vector2(-1000, 0)) != null, "Second room's outer wall must block escape")
	walker.position = Vector2(-800, 0)
	assert(walker.move_and_collide(Vector2(0, -400)) != null, "Corridor wall must block escape")
	walker.free()
	var prisoner := CharacterBody2D.new()
	prisoner.collision_layer = 1
	prisoner.collision_mask = 2
	var prisoner_shape := CollisionShape2D.new()
	var prisoner_circle := CircleShape2D.new()
	prisoner_circle.radius = 13.0
	prisoner_shape.shape = prisoner_circle
	prisoner.add_child(prisoner_shape)
	root.add_child(prisoner)
	prisoner.position = room.player_spawn_position
	await physics_frame
	assert(prisoner.move_and_collide(Vector2(0, 190)) == null, "Open cell doorway must allow escape")
	prisoner.position = room.player_spawn_position
	assert(prisoner.move_and_collide(Vector2(210, 0)) != null, "Cell side wall must block movement")
	prisoner.position = room.player_spawn_position
	assert(prisoner.move_and_collide(Vector2(0, -210)) != null, "Cell back wall must block movement")
	prisoner.position = room.player_spawn_position + Vector2(-100, 0)
	assert(prisoner.move_and_collide(Vector2(0, 190)) != null, "Cell bars must block movement")
	prisoner.free()
	var environment: Node2D = room.get_node("Environment")
	var prop_walker := CharacterBody2D.new()
	prop_walker.collision_layer = 1
	prop_walker.collision_mask = 2
	var prop_shape := CollisionShape2D.new()
	var prop_circle := CircleShape2D.new()
	prop_circle.radius = 13.0
	prop_shape.shape = prop_circle
	prop_walker.add_child(prop_shape)
	root.add_child(prop_walker)
	await physics_frame
	assert(environment.get_node("JailerDesk").position == Vector2(-1280, 0), "Jailer desk must occupy the small room center")
	assert(room.get_node("SpawnPoints/EnemySpawnPoint").position.distance_to(Vector2(-1280, 0)) > 100, "Enemy spawn must remain clear of the desk")
	for prop_name in ["TortureRack", "ToolsTable", "Brazier", "Pillory", "Crate", "Crate2", "Barrel", "Barrel2", "JailerDesk"]:
		var prop: Node2D = environment.get_node(prop_name)
		var approach := Vector2(150, 0) if prop_name == "JailerDesk" else (Vector2(100, 0) if prop_name.begins_with("Barrel") else Vector2(-100, 0))
		prop_walker.position = prop.global_position + approach
		var hit := prop_walker.move_and_collide(-approach)
		assert(hit != null and hit.get_collider() == prop.get_node("Body"), "Furniture must block walking: " + prop_name)
	prop_walker.free()
	room.free()
	var corridor = load("res://scenes/rooms/types/dark-dangeon/dark-dangeon.tscn").instantiate()
	root.add_child(corridor)
	var path_floor: TileMapLayer = corridor.get_node("DungeonStone/Floor")
	var path_walls: TileMapLayer = corridor.get_node("DungeonStone/Walls")
	var path_outline: CollisionPolygon2D = corridor.get_node("Boundaries/LocationOutline")
	for coords in path_floor.get_used_cells():
		assert(Geometry2D.is_point_in_polygon(path_floor.to_global(path_floor.map_to_local(coords)), path_outline.polygon))
		assert(path_walls.get_cell_source_id(coords) == -1)
	for door: Node2D in corridor.get_room_exits():
		assert(absf(door.position.x) > 192, "Exits must be in side halls only")
	var explorer := CharacterBody2D.new()
	explorer.collision_mask = 2
	var body_shape := CollisionShape2D.new()
	body_shape.shape = circle
	explorer.add_child(body_shape)
	root.add_child(explorer)
	explorer.position = corridor.player_spawn_position
	await physics_frame
	for center in [Vector2(-768, 1024), Vector2(960, 384), Vector2(-960, -384), Vector2(960, -1024)]:
		assert(explorer.move_and_collide(Vector2(0, center.y - explorer.position.y)) == null)
		assert(explorer.move_and_collide(Vector2(center.x, 0)) == null, "Branch must reach its hall")
		assert(explorer.move_and_collide(Vector2(-center.x, 0)) == null)
	assert(explorer.move_and_collide(Vector2(0, -520)) == null)
	assert(explorer.move_and_collide(Vector2(0, -100)) != null, "North wall must block escape")
	corridor.free()
	var kennel = load("res://scenes/rooms/types/kennel/kennel.tscn").instantiate()
	root.add_child(kennel)
	await process_frame
	assert(kennel.get_node("DungeonStone/Floor").get_used_cells().size() == 14 * 10)
	assert(kennel.get_node("Exits/WestExit").wall_side == "west")
	assert(kennel.get_node("Exits/EastExit").wall_side == "east")
	assert(kennel.enemy_pack_count == 1 and kennel.remaining_enemies == 3)
	for dog in kennel.get_node("RoomEnemies").get_children():
		assert(dog.enemy_id == "hound")
	kennel.free()
	var sewers = preload("res://scenes/rooms/types/fetid_sewers/fetid_sewers.tscn").instantiate()
	root.add_child(sewers)
	assert(sewers.enemy_pack_count == 1 and sewers.remaining_enemies == 14)
	await physics_frame
	var acid := sewers.get_node("DungeonStone/Acid") as StaticBody2D
	for y in [-438, -150, 160, 448]:
		for side in [-1, 1]:
			explorer.position = Vector2(side * 192, y)
			var collision := explorer.move_and_collide(Vector2(-side * 384, 0))
			assert(collision != null and collision.get_collider() == acid)
	for y in [-300, 0, 320]:
		explorer.position = Vector2(-192, y)
		assert(explorer.move_and_collide(Vector2(384, 0)) == null)
		assert(explorer.move_and_collide(Vector2(-384, 0)) == null)
		for side in [-1, 1]:
			explorer.position = Vector2(0, y)
			assert(explorer.move_and_collide(Vector2(0, side * 100)) != null)
	explorer.free()
	var rats := {"prison_rat": 0, "rat_swarm": 0}
	for rat in sewers.get_node("RoomEnemies").get_children():
		rats[rat.enemy_id] += 1
		assert(sewers._is_spawn_inside_room(rat.global_position))
		assert(not rat.test_move(rat.global_transform, Vector2.ZERO, null, 0.08, true))
		var sprite: AnimatedSprite2D = rat.get_node("OrcSprite")
		assert(sprite.global_scale.is_equal_approx(Vector2(2, 2)))
		for action in [&"idle", &"walk", &"attack", &"death"]:
			assert(sprite.sprite_frames.get_frame_count(action) > 1)
	assert(rats.prison_rat == 6 and rats.rat_swarm == 8)
	var patrol = sewers.install_enemy_pack(preload("res://scenes/enemy_packs/types/dead_patrol.tscn"), "dead_patrol")
	assert(sewers.remaining_enemies == 14 + patrol.get_child_count())
	for enemy in patrol.get_children():
		enemy.take_damage(9999.0)
	assert(sewers.remaining_enemies == 14)
	var doors: Array = sewers.get_room_exits()
	assert(doors.size() == 2 and not doors[0].is_open and not doors[1].is_open)
	for rat in sewers.get_node("RoomEnemies").get_children():
		rat.take_damage(9999.0)
		assert(rat.get_node("OrcSprite").animation == &"death")
	assert(sewers.remaining_enemies == 0 and doors[0].is_open and doors[1].is_open)
	sewers.free()
	print("DUNGEON_TILESET_SMOKE_TEST_OK")
	quit(0)
