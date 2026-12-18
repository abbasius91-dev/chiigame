extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(900, 600)
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.get_node("Player").global_position = game.get_node("RoomContainer/StartRoom").global_position + Vector2(-1020, 240)
	game.get_node("Player/Camera2D").position_smoothing_enabled = false
	game.get_node("Player/Camera2D").drag_horizontal_enabled = false
	game.get_node("Player/Camera2D").drag_vertical_enabled = false
	game.get_node("Player/Camera2D").reset_smoothing()
	game.get_node("Player/Camera2D").force_update_scroll()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	for frame in range(8):
		await process_frame
	game.get_node("RoomContainer/StartRoom/Exits/NorthExit")._keep_description_clear_of_hud()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tmp/small-room-corner-fixed.png")
	print("DOOR_DESCRIPTION_CAPTURE_OK")
	quit()
