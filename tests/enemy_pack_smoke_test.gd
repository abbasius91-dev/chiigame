extends SceneTree

const EnemyPackDb := preload("res://scenes/enemy_packs/enemy_pack_catalog.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var pack_scenes := EnemyPackDb.get_pack_scenes()
	var offer_ids := EnemyPackDb.get_offer_pack_ids()
	assert(pack_scenes.size() == 18, "Start pack plus 17 offer packs must be registered")
	assert(offer_ids.size() == 17)
	for pack_id: String in offer_ids:
		var info := EnemyPackDb.get_pack_info(pack_id)
		assert(int(info.get("difficulty", 0)) in range(1, 6))
		assert(not String(info.get("name", "")).is_empty())
		var pack := (pack_scenes[pack_id] as PackedScene).instantiate()
		assert(pack.get_child_count() > 0, "Enemy pack must contain enemies: %s" % pack_id)
		pack.free()

	_check_spawn_points(0)
	_check_spawn_points(1)
	_check_spawn_points(2)
	_check_spawn_points(3)
	_check_spawn_points(12)
	_check_start_room_visibility()

	var game: Node = (load("res://scenes/game/game.gd") as Script).new()
	var random: RandomNumberGenerator = game.get("random")
	random.seed = 424242
	var gray_total := 0
	var gold_total := 0
	for index in range(8000):
		var gray_id := String(game.call("_roll_enemy_pack_id", "gray"))
		var gold_id := String(game.call("_roll_enemy_pack_id", "gold"))
		gray_total += int(EnemyPackDb.get_pack_info(gray_id).get("difficulty", 1))
		gold_total += int(EnemyPackDb.get_pack_info(gold_id).get("difficulty", 1))
	assert(float(gold_total) / 8000.0 > float(gray_total) / 8000.0 + 1.5)
	game.free()
	print("ENEMY_PACK_TESTS_OK: catalog, rarity, balanced random spawn points, transforms, progression and deaths")
	quit(0)


func _check_spawn_points(point_count: int) -> void:
	var room = load("res://scenes/rooms/base_room.tscn").instantiate()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	room.position = Vector2(130, -70)
	room.rotation = 0.2
	room.room_width = 100
	root.add_child(room)
	var point_scene := load("res://scenes/rooms/components/enemy_spawn_point/enemy_spawn_point.tscn") as PackedScene
	var points: Array[Node2D] = []
	for index in range(point_count):
		var point := point_scene.instantiate() as Node2D
		if index % 2 == 0:
			point.free()
			point = (load("res://scenes/rooms/components/enemy_spawn_point/enemy_spawn_point.gd") as Script).new() as Node2D
		point.position = Vector2(index * 200, 100)
		point.set("spawn_spacing", 0.0)
		room.get_node("SpawnPoints").add_child(point)
		points.append(point)
	# A point in another room must never receive this room's enemies.
	var foreign_point := point_scene.instantiate() as Node2D
	foreign_point.position = Vector2(-9000, -9000)
	root.add_child(foreign_point)
	# The current start pack has 25 enemies; use five orcs and five archers
	# from it for the explicit 10-enemies / 2-points case.
	var source := EnemyPackDb.START_PACK_SCENE.instantiate()
	var source_enemies := source.get_children()
	for index in range(5, source_enemies.size() - 5):
		source_enemies[index].free()
	var test_pack := PackedScene.new()
	assert(test_pack.pack(source) == OK)
	source.free()
	var pack: Node = room.install_enemy_pack(test_pack, "test", 2.0, 1.5)
	var enemies: Array[Node2D] = []
	for node: Node in get_nodes_in_group("enemies"):
		if pack.is_ancestor_of(node):
			enemies.append(node as Node2D)
	assert(enemies.size() == 10 and room.remaining_enemies == 10)
	for enemy in enemies:
		assert(enemy.has_meta("room_progression_applied"))
		assert(enemy.current_health == enemy.max_health)
	if point_count > 0:
		var total := 0
		for point in points:
			var count := 0
			for enemy in enemies:
				if enemy.global_position.is_equal_approx(point.global_position):
					count += 1
			assert(count == 10 / point_count or count == ceili(10.0 / point_count))
			total += count
		assert(total == 10, "Every pack enemy must spawn at a point in its own room")
		if point_count == 2:
			var assignments: Array[Vector2] = []
			for enemy in enemies:
				assignments.append(enemy.global_position)
			var changed := false
			for attempt in range(8):
				room._spread_initial_enemies(pack)
				for index in range(enemies.size()):
					changed = changed or not enemies[index].global_position.is_equal_approx(assignments[index])
			assert(changed, "Enemies must be randomly assigned, preserving pack composition")
			for point in points:
				point.set("spawn_spacing", 40.0)
			pack.position = Vector2(60, -30)
			pack.rotation = 0.4
			room._spread_initial_enemies(pack)
			var positions: Array[Vector2] = []
			for point in points:
				for slot in range(5):
					positions.append(point.call("get_spawn_position", slot, 5))
			for enemy in enemies:
				var matched := -1
				for index in range(positions.size()):
					if enemy.global_position.is_equal_approx(positions[index]):
						matched = index
				assert(matched >= 0, "Spawn positions must respect room, point and pack transforms")
				positions.remove_at(matched)
			assert(positions.is_empty(), "Spacing must give every enemy its own position")
	else:
		for enemy in enemies:
			assert(is_equal_approx(room.to_local(enemy.global_position).distance_to(room.player_spawn_position), room.first_ring_radius))
	for enemy in enemies:
		enemy.take_damage(99999.0)
	assert(room.remaining_enemies == 0)
	room.free()
	foreign_point.free()


func _check_start_room_visibility() -> void:
	var room = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(room)
	var pack: Node = room.install_enemy_pack(EnemyPackDb.START_PACK_SCENE, EnemyPackDb.START_PACK_ID)
	var checked := 0
	for enemy: Node in get_nodes_in_group("enemies"):
		if pack.is_ancestor_of(enemy):
			enemy.call("_update_visibility", 0.0)
			assert(room._is_spawn_inside_room((enemy as Node2D).global_position), "Authored points near walls must not spawn enemies outside the room")
			assert((enemy as Node2D).is_visible_in_tree(), "Nearby enemies must be visible in the actual start room")
			checked += 1
	assert(checked > 0)
	var points: Array[Node] = room.get_node("SpawnPoints").get_children()
	if not points.is_empty():
		var assigned := 0
		for point: Node2D in points:
			assert(point.is_in_group("enemy_spawn_points"), "Authored custom nodes must register themselves")
			var count := 0
			for enemy: Node2D in get_nodes_in_group("enemies"):
				if pack.is_ancestor_of(enemy) and enemy.global_position.distance_to(point.global_position) < 150.0:
					count += 1
			assert(count == checked / points.size() or count == ceili(float(checked) / points.size()))
			assigned += count
		assert(assigned == checked, "Actual start pack must use the authored spawn points")
	room.free()
