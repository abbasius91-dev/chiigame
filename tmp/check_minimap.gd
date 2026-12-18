extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var map = game.get_node("HUD/Minimap")
	for id in ["start","dark-dangeon","expanded","kennel"]:
		if id in game.ROOM_IDS:
			game._change_room(id)
		var key = InputEventKey.new()
		key.keycode = KEY_TAB
		key.pressed = id == "expanded"
		Input.parse_input_event(key)
		if key.pressed:
			game.active_room.unlock_exits()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		print(id, map.bounds, map.obstacles.size(), map.projection, game.get_node("HUD/ControlHint").get_rect())
		assert(map.room == game.active_room)
		assert(map.bounds.has_point(game.active_room.to_local(game.player.global_position)))
		var shot = root.get_texture().get_image()
		if id != "expanded":
			shot = shot.get_region(Rect2i(975,0,305,445))
		else:
			shot = shot.get_region(Rect2i(260,60,760,600))
		shot.save_png("res://tmp/minimap-"+id+".png")
	print("MINIMAP_OK")
	quit()
