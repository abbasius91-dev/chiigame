extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.pending_door_offer = {"enemy_pack_id": "dungeon_spears"}
	game._change_room("crypt")
	var cam = game.get_node("Player/Camera2D")
	cam.position_smoothing_enabled = false
	cam.zoom = Vector2.ONE * 0.58
	cam.global_position = game.active_room.global_position
	for i in range(2):
		if i:
			cam.zoom = Vector2.ONE
			cam.global_position = game.active_room.to_global(Vector2(0,160))
		assert(game.active_room.get_node("Environment/Graves").get_child_count()==24)
		cam.force_update_scroll()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tmp/graves_view%d.png"%i)
	print("VIEW_OK")
	quit()
