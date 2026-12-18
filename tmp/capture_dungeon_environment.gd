extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var room: Node2D = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	var hero: Node2D = load("res://scenes/player/soldier_visual.tscn").instantiate()
	hero.position = room.player_spawn_position
	hero.z_index = 1
	room.add_child(hero)
	var camera := Camera2D.new()
	camera.position = Vector2(0, -24)
	camera.zoom = Vector2(0.7, 0.7)
	room.add_child(camera)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/dungeon-environment-preview.png") == OK)
	camera.position = Vector2(360, -230)
	camera.zoom = Vector2(2, 2)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/dungeon-tools-preview.png") == OK)
	print("DUNGEON_ENVIRONMENT_CAPTURE_OK")
	quit()
