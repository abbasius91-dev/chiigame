extends SceneTree

const PlayerScene := preload("res://scenes/player/player.tscn")
const RoomScene := preload("res://scenes/rooms/base_room.tscn")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error(message)


func _run() -> void:
	var player := PlayerScene.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	player.get_node("Camera2D").enabled = false
	var visual := player.get_node("CharacterSprite")
	var sprite: AnimatedSprite2D = visual.get_node("Sprite")
	check(sprite.animation == &"idle", "Soldier must start idle")
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		visual.call("set_motion", direction, 220.0, false, false)
		check(sprite.animation == &"walk", "Soldier must walk in every direction")
		check(not sprite.flip_h and not sprite.flip_v and is_zero_approx(sprite.rotation), "Soldier must keep facing forward")
		if not is_zero_approx(direction.x):
			check(is_equal_approx(visual.scale.x, signf(direction.x)), "Soldier must mirror horizontally when moving left")
	visual.call("set_motion", Vector2.LEFT, 220.0, false, false)
	visual.call("set_motion", Vector2.UP, 0.0, false, false)
	check(sprite.animation == &"idle", "Soldier must idle when stopped")
	check(is_equal_approx(visual.scale.x, -1.0), "Stopped Soldier must preserve the last horizontal direction")
	visual.call("set_motion", Vector2.UP, 0.0, false, true)
	check(sprite.animation == &"death" and not sprite.sprite_frames.get_animation_loop(&"death"), "Soldier death must play once")
	player.global_position = Vector2(10, 20)
	check(is_equal_approx(player.call("_distance_to", Vector2(13, 24)), 5.0), "Top-down distance must be Euclidean")

	var enemy := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	root.add_child(enemy)
	enemy.global_position = player.global_position + Vector2(40, 40)
	check(player.call("_attack_overlaps_enemy", enemy, 45.0), "Attack radius must be circular in both axes")
	enemy.global_position = player.global_position + Vector2(50, 50)
	check(not player.call("_attack_overlaps_enemy", enemy, 45.0), "Circular attack must reject points outside its radius")
	enemy.free()
	player.free()

	var room := RoomScene.instantiate()
	root.add_child(room)
	player = PlayerScene.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	player.global_position = room.global_position + Vector2(0, -room.room_height * room.tile_height * 0.5 + 14.0)
	player.call("_update_visual_state")
	check(player.z_index > room.z_index, "Player must remain above the floor at the top edge")
	player.free()
	var origin: Vector2 = room.call("grid_to_screen", Vector2(0, 0))
	var right: Vector2 = room.call("grid_to_screen", Vector2(1, 0))
	var down: Vector2 = room.call("grid_to_screen", Vector2(0, 1))
	check(right.is_equal_approx(origin + Vector2(room.tile_width, 0)), "Grid X must map directly to screen X")
	check(down.is_equal_approx(origin + Vector2(0, room.tile_height)), "Grid Y must map directly to screen Y")

	var formation: Array[Vector2] = room.call("_build_ring_formation", 25)
	check(formation.size() == 25, "Formation must create one slot per enemy")
	for index in range(22):
		check(is_equal_approx(formation[index].distance_to(room.player_spawn_position), room.first_ring_radius), "First formation ring must be circular")
	for index in range(22, formation.size()):
		check(is_equal_approx(formation[index].distance_to(room.player_spawn_position), room.first_ring_radius + room.ring_spacing), "Overflow must use the next concentric ring")
	room.free()

	if failures == 0:
		print("TOP_DOWN_TESTS_OK: movement space, front-facing Soldier, circular combat, rectangular room and ring formation.")
	else:
		push_error("TOP_DOWN_TESTS_FAILED: %d" % failures)
	quit(1 if failures else 0)
