extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for equipped in [true, false]:
		var game = preload("res://scenes/game/game.tscn").instantiate()
		root.add_child(game)
		current_scene = game
		game._change_room("crypt")
		var hero: Player = game.player
		hero.set_physics_process(false)
		if equipped:
			for id in ["bow", "health_ring"]:
				assert(hero.add_inventory_item(id))
				assert(hero.equip_from_backpack(hero._find_backpack_item(id)))
			assert(hero.equipment.active_attack.id == "bow")
			await process_frame
		var target := get_first_node_in_group("enemies") as Node2D
		hero._set_selected_target(target)
		hero.call_deferred("_update_selected_target")
		hero.movement_lock_time = 0.5
		hero.current_health = 1.0
		hero.apply_damage_over_time("poison", 10.0, 2.0, 0.1)
		hero._physics_process(0.1)
		assert(hero.is_dead and hero.selected_target == null)
		assert(hero.movement_lock_time == 0.5, "A lethal tick must stop the rest of the physics update")
		var sprite: AnimatedSprite2D = hero.get_node("CharacterSprite/Sprite")
		var shade: ColorRect = game.get_node("DeathScreen/Shade")
		var retry: Button = game.get_node("DeathScreen/Center/Retry")
		assert(paused and sprite.animation == &"death" and sprite.is_playing())
		assert(not shade.is_visible_in_tree() and not retry.is_visible_in_tree())
		await sprite.animation_finished
		assert(shade.is_visible_in_tree() and is_zero_approx(shade.color.a))
		await create_timer(0.35).timeout
		assert(shade.color.a > 0.0 and shade.color.a < 0.9 and not retry.visible)
		await retry.visibility_changed
		assert(is_equal_approx(shade.color.a, 0.9))
		await process_frame
		assert(retry.has_focus())
		for pressed in [true, false]:
			if equipped:
				var key := InputEventKey.new()
				key.keycode = KEY_ENTER
				key.pressed = pressed
				root.push_input(key)
			else:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.position = retry.get_global_rect().get_center()
				click.pressed = pressed
				root.push_input(click, true)
		await scene_changed
		assert(not paused and current_scene.active_room_id == "start_room")
		assert(current_scene.player.current_health == current_scene.player.max_health)
		current_scene.free()
	print("PLAYER_DEATH_OK")
	quit()
