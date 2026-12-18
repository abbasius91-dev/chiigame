extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var game=load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	await process_frame
	var p=game.player
	game.process_mode=Node.PROCESS_MODE_DISABLED
	var cam=p.get_node("Camera2D")
	cam.position_smoothing_enabled=false
	cam.force_update_scroll()
	for kind in ["poison","fire","normal"]:
		p.take_damage(5,kind)
		await process_frame
		await RenderingServer.frame_post_draw
		var screen=root.get_texture().get_image()
		var point=Vector2i(p.get_global_transform_with_canvas().origin)
		screen.get_region(Rect2i(point-Vector2i(90,100),Vector2i(180,160))).save_png("res://tmp/damage-%s.png"%kind)
		screen.get_region(Rect2i(1010,650,270,70)).save_png("res://tmp/health-flash.png")
	quit()
