extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var room: Node2D = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	var hero: Node2D = load("res://scenes/player/soldier_visual.tscn").instantiate()
	hero.position = Vector2(-800, 0)
	room.add_child(hero)
	var camera := Camera2D.new()
	camera.position = Vector2(-512, 0)
	camera.zoom = Vector2(0.5, 0.5)
	room.add_child(camera)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/start-location-corridor.png") == OK)
	camera.position = Vector2(-768, 0)
	camera.zoom = Vector2(1.1, 1.1)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/start-location-corners-detail.png") == OK)
	camera.position = Vector2(-1280, 320)
	camera.zoom = Vector2(1.25, 1.25)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/start-small-room-bottom.png") == OK)
	print("START_LOCATION_CAPTURE_OK")
	quit()
