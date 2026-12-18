extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var player: Player = game.player
	var enemy := get_first_node_in_group("enemies") as BaseEnemy
	enemy.spawn_chest = false
	enemy.global_position = player.global_position + Vector2(70, 0)
	enemy.take_damage(9999.0)
	await process_frame
	await process_frame
	var bag := get_first_node_in_group("loot_bags")
	assert(bag != null and bag.get_node("Prompt").visible)
	await RenderingServer.frame_post_draw
	var shot = root.get_texture().get_image()
	shot.get_region(Rect2i(shot.get_size()/2-Vector2i(185,150),Vector2i(370,300))).save_png("res://tmp/loot-world.png")
	var interact := InputEventAction.new()
	interact.action = "interact"
	interact.pressed = true
	root.push_input(interact)
	await process_frame
	var screen := game.get_node("Interaction")
	assert(paused and screen.visible)
	var grid: GridContainer = screen.module.get_node("Content/Grid")
	var backpack: GridContainer = screen.inventory.get_node("%BackpackGrid")
	assert(grid.global_position.x < backpack.global_position.x)
	assert(not screen.inventory.get_node("%SellTarget").is_visible_in_tree())
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tmp/loot-screen.png")
	var item: Dictionary = bag.items[0].duplicate(true)
	assert(not item.is_empty())
	_drop(grid.get_child(0), backpack.get_child(5))
	assert(player.backpack[5] == item and bag.items[0].is_empty())
	_drop(backpack.get_child(5), grid.get_child(3))
	assert(player.backpack[5].is_empty() and bag.items[3] == item)
	screen.close()
	assert(not paused)
	await process_frame
	root.push_input(interact)
	assert(paused and bag.items[3] == item and bag.items[0].is_empty())
	grid = screen.module.get_node("Content/Grid")
	var upgraded := {"id": "short_sword", "upgrade": 3}
	player.backpack[1] = upgraded
	screen.refresh()
	_drop(grid.get_child(3), backpack.get_child(1))
	assert(player.backpack[1] == item and bag.items[3] == upgraded)
	grid.get_child(3).pressed.emit()
	assert(player.backpack[0] == upgraded and bag.items[3].is_empty())
	root.push_input(interact)
	await process_frame
	assert(not paused and not is_instance_valid(bag))
	print("LOOT_TRANSFER_OK")
	quit()


func _drop(source: Button, target: Button) -> void:
	var data := {"source_kind": source.slot_kind, "source_key": source.slot_key, "item_instance": source.item_instance}
	assert(target._can_drop_data(Vector2.ZERO, data))
	target._drop_data(Vector2.ZERO, data)
