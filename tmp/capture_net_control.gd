extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game: Node2D = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var player: Node2D = game.get_node("Player")
	player.set_physics_process(false)
	player.get_node("OrbitingSword").set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	player.apply_movement_lock(3.0)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/net-control-preview.png") == OK)
	print("NET_CONTROL_CAPTURE_OK")
	quit()
