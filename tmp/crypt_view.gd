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
			game.player.global_position = game.active_room.to_global(Vector2(0,-124))
			cam.zoom = Vector2.ONE * 1.6
			cam.global_position = game.active_room.to_global(Vector2(0,-185))
			var boss=game.active_room.get_node("RoomEnemies/ElderNecromancer")
			boss.sprite.animation = &"attack"
			boss.sprite.frame = 5
			var spear=game.active_room.find_child("SkeletonSpearman01",true,false)
			for enemy in game.active_room.get_node("Enemies").get_children():
				for unit in enemy.get_children():
					if unit != spear and unit is BaseEnemy:
						unit.hide()
			spear.position=Vector2(-110,-82)
			spear.get_node("OrcSprite").animation=&"attack"
			spear.get_node("OrcSprite").frame=1
		cam.force_update_scroll()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tmp/crypt_final%d.png"%i)
	print("VIEW_OK")
	quit()
