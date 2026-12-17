extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var room: Node2D = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	var enemy: Node2D
	for candidate in get_nodes_in_group("enemies"):
		if room.is_ancestor_of(candidate) and candidate.enemy_id == "jailer":
			enemy = candidate
	assert(is_instance_valid(enemy))
	var authored_position := enemy.position
	enemy.set_physics_process(false)
	assert(room.remaining_enemies == 1)
	assert(room.get_node("Enemies").get_child_count() == 0)
	var player: Node2D = load("res://scenes/player/player.tscn").instantiate()
	room.add_child(player)
	player.set_physics_process(false)
	player.get_node("OrbitingSword").set_physics_process(false)
	player.position = enemy.position + Vector2(150, 0)
	enemy.player = player
	var sprite: AnimatedSprite2D = enemy.get_node("JailerVisual/Sprite")
	enemy._shoot_projectile(true)
	assert(sprite.animation == &"net_throw")
	assert(_net_count(room) == 0, "Net must wait for the release frame")
	sprite.pause()
	sprite.frame = 5
	assert(_net_count(room) == 0)
	sprite.frame = 6
	assert(_net_count(room) == 1)
	for child in room.get_children():
		if child is Area2D and child.get("is_net") == true:
			assert(child.global_position.is_equal_approx(sprite.to_global(Vector2(11, -7))))
			assert(child.target == player and child.damage == 0.0)
			child.queue_free()
	var pack_scene: PackedScene = load("res://scenes/enemy_packs/types/bone_watch.tscn")
	var pack: Node = room.install_enemy_pack(pack_scene, "bone_watch")
	assert(not pack.is_ancestor_of(enemy), "Jailer must remain independent of the pack")
	assert(enemy.position == authored_position, "Pack spawning must not move the room jailer")
	assert(room.remaining_enemies > 1)
	for member in get_nodes_in_group("enemies"):
		if pack.is_ancestor_of(member):
			member.take_damage(99999.0)
	assert(room.remaining_enemies == 1, "Clearing the pack must leave the jailer alive")
	enemy.take_damage(99999.0)
	assert(room.remaining_enemies == 0)
	assert(sprite.animation == &"death" and enemy.collision_layer == 0)
	await create_timer(1.4).timeout
	assert(not is_instance_valid(enemy), "Jailer must disappear after the death animation")
	print("JAILER_SMOKE_TEST_OK: independent room enemy, timed net throw, pack separation, room clear and death")
	quit()

func _net_count(room: Node) -> int:
	var count := 0
	for child in room.get_children():
		if child is Area2D and child.get("is_net") == true:
			count += 1
	return count
