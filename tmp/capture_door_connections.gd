extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var room: Node2D = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	room.get_node("Darkness").visible = false
	var hero: Node2D = load("res://scenes/player/soldier_visual.tscn").instantiate()
	room.add_child(hero)
	var camera := Camera2D.new()
	camera.zoom = Vector2(1.8, 1.8)
	room.add_child(camera)
	for orientation in ["north", "east"]:
		camera.position = Vector2(0, -448) if orientation == "north" else Vector2(576, 0)
		hero.position = Vector2(40, -350) if orientation == "north" else Vector2(470, 40)
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://tmp/door-connection-" + orientation + ".png") == OK)
	print("DOOR_CONNECTIONS_CAPTURE_OK")
	quit()
