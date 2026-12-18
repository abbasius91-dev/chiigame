extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.player.health_changed.emit(87.0,100.0)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var shot = root.get_texture().get_image()
	shot.get_region(Rect2i(shot.get_width()-320,shot.get_height()-110,320,110)).save_png("res://tmp/hud-health-preview.png")
	quit()
