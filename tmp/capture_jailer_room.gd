extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var room: Node2D = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	room.get_node("Darkness").visible = false
	var camera := Camera2D.new()
	camera.position = Vector2(-1280, 0)
	camera.zoom = Vector2(0.75, 0.75)
	room.add_child(camera)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/jailer-room-preview.png") == OK)
	print("JAILER_ROOM_CAPTURE_OK")
	quit()
