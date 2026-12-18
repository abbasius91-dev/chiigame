extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.pending_door_offer = {"enemy_pack_id":"dead_patrol"}
	game._change_room("prison_crossroads")
	var cam = game.get_node("Player/Camera2D")
	cam.position_smoothing_enabled = false
	var positions = [Vector2.ZERO,Vector2(0,1096),Vector2(0,-1096),Vector2(1224,0),Vector2(-1224,0),Vector2(560,-160)]
	for i in positions.size():
		if i:
			game.player.global_position = game.active_room.to_global(positions[i])
		cam.zoom = Vector2.ONE * (0.25 if i==0 else 1.0)
		cam.global_position = game.active_room.to_global(positions[i])
		cam.force_update_scroll()
		await process_frame
		await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		if i:
			img = img.get_region(Rect2i(img.get_size()/2-Vector2i(220,220),Vector2i(440,440)))
		img.save_png("res://tmp/crossroads%d.png"%i)
	print("VIEW_OK")
	quit()
