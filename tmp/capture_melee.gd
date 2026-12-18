extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	var player = game.get_node("Player")
	var camera = player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.reset_smoothing()
	player.facing = Vector2.RIGHT
	player._use_active_attack()
	player.get_node("MeleeSword")._physics_process(0.25)
	player.get_node("CharacterSprite/Sprite").frame = 3
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tmp/melee-in-game.png")
	print("ORBIT_CAPTURE_OK")
	quit()
