extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var hint = game.get_node("Cheats/Overlay/Center/Panel/Layout/ControlHint")
	assert(not game.has_node("HUD/ControlHint") and not hint.is_visible_in_tree())
	assert(game.get_node("HUD/Minimap").is_visible_in_tree())
	for opened in [true,false]:
		var key = InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = true
		Input.parse_input_event(key)
		await process_frame
		await process_frame
		assert(paused == opened and hint.is_visible_in_tree() == opened)
		if opened:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().get_region(Rect2i(365,0,550,720)).save_png("res://tmp/controls-pause.png")
	print("PAUSE_CONTROLS_OK")
	quit()
