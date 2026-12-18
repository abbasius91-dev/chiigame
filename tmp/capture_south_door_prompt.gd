extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var room: Node2D = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	room.get_node("Darkness").visible = false
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	var door: Area2D
	for candidate in room.get_room_exits():
		if candidate.wall_side == "south":
			door = candidate
	assert(door != null)
	var player: Node2D = load("res://scenes/player/player.tscn").instantiate()
	player.position = door.position + door.inward_direction * 72.0
	room.add_child(player)
	player.set_physics_process(false)
	player.get_node("OrbitingSword").set_physics_process(false)
	player.get_node("Camera2D").enabled = false
	var camera := Camera2D.new()
	camera.position = door.position + Vector2(0, -60)
	camera.zoom = Vector2(1.5, 1.5)
	room.add_child(camera)
	door.set_open(true)
	for tick in range(4):
		await physics_frame
	assert(door.get_node("InteractionPrompt").visible)
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/south-door-prompt-preview.png") == OK)
	print("SOUTH_DOOR_PROMPT_CAPTURE_OK")
	quit()
