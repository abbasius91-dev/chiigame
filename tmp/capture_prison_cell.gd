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
	camera.position = Vector2(-16, -32)
	camera.zoom = Vector2(1.5, 1.5)
	room.add_child(camera)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/prison-cell-preview.png") == OK)
	print("PRISON_CELL_CAPTURE_OK")
	quit()
