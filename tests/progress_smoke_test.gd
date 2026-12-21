extends SceneTree

const Progress := preload("res://scenes/game/progress.gd")


func _initialize() -> void:
	_run.call_deferred()


func _clear_room(game: Node, discovery: bool) -> void:
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(999999)
	assert(game.active_room.remaining_enemies == 0)
	var panel := game.get_node("RewardSelection/Discovery")
	assert(panel.visible == discovery)
	if discovery:
		panel.get_node("Panel/Accept").pressed.emit()
	game.reward_selection.gold_card.pressed.emit()
	await process_frame


func _run() -> void:
	Progress.path = "user://progress_test_%d.json" % Time.get_ticks_usec()
	var game = preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var hero: Player = game.player
	hero.set_physics_process(false)
	var equipment := hero.equipment.duplicate(true)
	var backpack := hero.backpack.duplicate(true)
	hero.learn_recipe("recipe_light_elixir")
	game.get_node("RewardSelection/Discovery/Panel/Accept").pressed.emit()
	game._change_room("prison_forge")
	await _clear_room(game, true)
	game._change_room("crypt")
	await _clear_room(game, true)
	game._change_room("prison_portal")
	assert(hero.add_inventory_item("warden_skull"))
	game.portal.interact(game.interaction, hero)
	var index := hero._find_backpack_item("warden_skull")
	var panel = game.interaction.module
	panel.transfer({"source_kind": "backpack", "source_key": index,
		"item_instance": hero.backpack[index]}, "external", 0)
	panel.get_node("%Activate").pressed.emit()
	assert(game.portal.active)
	assert(hero.add_inventory_item("health_ring"))
	assert(hero.equip_from_backpack(hero._find_backpack_item("health_ring")))
	assert(hero.add_inventory_item("monster_blood"))
	var kills: int = game.enemies_killed
	hero.current_health = 1
	hero.apply_damage_over_time("poison", 10.0, 2.0, 0.1)
	hero._physics_process(0.1)
	assert(hero.is_dead)
	assert(FileAccess.file_exists(Progress.path))
	Progress.portal_open = false
	Progress.crafting_kit = false
	Progress.portal_stone = false
	Progress.recipes.clear()
	Progress.kills = 0
	game._on_retry_pressed()
	await scene_changed
	game = current_scene
	hero = game.player
	hero.set_physics_process(false)
	assert(hero.equipment == equipment and hero.backpack == backpack and hero.gold == 0)
	assert(hero.has_portal_stone and hero.has_crafting_kit)
	assert(hero.learned_recipes == ["light_elixir"])
	assert(Progress.deaths == 1 and Progress.runs == 2 and Progress.kills == kills)
	assert(Progress.rooms == 2 and Progress.best_rooms == 2 and game.rooms_cleared == 0)
	for id in ["jailer", "blacksmith", "elder_necromancer", "warden"]:
		var enemy: BaseEnemy = EnemyCatalog.create_enemy(id)
		game.add_child(enemy)
		var bag := enemy.create_loot_bag()
		if id == "warden":
			assert(bag and bag.items.has({"id": "warden_axe", "upgrade": 0}))
		if bag:
			for item in bag.items:
				assert(item.get("id", "") not in Progress.PORTAL_ITEMS)
			bag.free()
		enemy.free()
	for room in ["crypt", "prison_forge", "warden_corridor"]:
		game._change_room(room)
		await _clear_room(game, false)
	assert(game.active_room.get_node("Exits/WardenDoor").is_open)
	game._change_room("prison_portal")
	assert(game.portal.active)
	game._on_exit_to_main_menu_requested()
	await scene_changed
	current_scene.get_node("CenterContainer/Menu/StatsButton").pressed.emit()
	var stats := current_scene.get_node("CenterContainer/Stats")
	await process_frame
	assert(stats.visible and stats.size.y <= 720)
	assert(stats.get_node("Rows").get_child(1).text == "3")
	assert(Progress.rooms == 5)
	stats.get_node("Back").pressed.emit()
	assert(not stats.visible)
	DirAccess.remove_absolute(Progress.path)
	print("PROGRESS_OK")
	quit()
