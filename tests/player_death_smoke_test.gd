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
		await scene_changed
		assert(current_scene.scene_file_path == "res://scenes/main_menu/main_menu.tscn")
		current_scene.free()
	print("PLAYER_DEATH_OK")
	quit()
