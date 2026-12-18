extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	root.size = Vector2i(1280, 900)
	var camera = game.get_node("Player/Camera2D")
	camera.position_smoothing_enabled = false
	camera.zoom = Vector2(0.62, 0.62)
	camera.reset_smoothing()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tmp/dungeon-in-game.png")
	game.get_node("RoomContainer/StartRoom/Darkness").color = Color(0.7, 0.7, 0.7)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tmp/dungeon-layout-preview.png")
	print("DUNGEON_CAPTURE_OK")
	quit()
