extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var room: BaseRoom = game.active_room
	var player: Player = game.player
	var points := room.get_node("ChestSpawnPoints")
	assert(points.get_child_count() == 1)
	for chest in get_nodes_in_group("unopened_chests"):
		chest.free()
	for point in points.get_children():
		point.free()
	# Reproduce the rolls for two successes and at least one miss.
	seed(42)
	var rolls: Array[bool] = []
	while rolls.count(true) < 2 or not rolls.has(false):
		rolls.append(randf() < 0.2)
		var point := Marker2D.new()
		point.position = Vector2(100 * rolls.size(), 300)
		points.add_child(point)
	seed(42)
	room._spawn_chests()
	var chests := get_nodes_in_group("unopened_chests")
	var positions := chests.map(func(chest): return chest.global_position)
	for i in rolls.size():
		assert(positions.has(points.get_child(i).global_position) == rolls[i])
	assert(chests.size() == 2)
	var first := chests[0] as Area2D
	var second := chests[1] as Area2D
	for limit in ItemDatabase.RARITY_IDS.size():
		var seen := {}
		for attempt in 100:
			first.roll_rarity(ItemDatabase.RARITY_IDS[limit])
			var tier := ItemDatabase.RARITY_IDS.find(first.rarity_id)
			assert(tier >= 0 and tier <= limit)
			assert(first.get_node("Sprite").frame_coords == Vector2i(0, tier))
			seen[tier] = true
		assert(seen.size() == limit + 1)
	first.roll_rarity("common")
	first.global_position = player.global_position + Vector2(0, 240)
	second.global_position = player.global_position + Vector2(-300, 0)
	await physics_frame
	await physics_frame
	assert(player.chest_compass.visible and player.chest_compass.position.y > 0)
	var interact := InputEventAction.new()
	interact.action = "interact"
	interact.pressed = true
	root.push_input(interact)
	assert(not paused)
	first.global_position = player.global_position + Vector2(70, 0)
	await physics_frame
	await physics_frame
	assert(first.get_node("InteractionPrompt").visible)
	assert(not player.chest_compass.visible)
	root.push_input(interact)
	assert(paused and game.pending_reward_ids.size() == 2)
	assert(game.rooms_cleared == 0 and room.remaining_enemies > 0)
	assert(first.get_node("Sprite").frame == 1)
	assert(not first.get_node("InteractionPrompt").visible)
	var selection: RewardSelection = game.reward_selection
	var title := selection.get_node("Overlay/Center/Content/Title") as Label
	assert(title.text == "СУНДУК ОТКРЫТ")
	selection.first_card.pressed.emit()
	assert(not paused and game.pending_reward_ids.is_empty())
	root.push_input(interact)
	assert(not paused)
	await physics_frame
	await physics_frame
	assert(player.chest_compass.visible and player.chest_compass.position.x < 0)
	second.global_position = player.global_position + Vector2(-70, 0)
	await physics_frame
	await physics_frame
	root.push_input(interact)
	assert(paused and not has_group("unopened_chests"))
	assert(selection.gold_card.is_visible_in_tree() and selection.gold_card.text == "20 ЗОЛОТЫХ")
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(selection.gold_card.get_global_rect()))
	assert(selection.gold_card.global_position.y == selection.second_card.global_position.y)
	assert(selection.gold_card.global_position.x >= selection.second_card.get_global_rect().end.x)
	for card in [selection.first_card, selection.second_card, selection.gold_card]:
		assert(card.get_node("Art").texture != null)
	assert(not selection.gold_card.get_global_rect().intersects(selection.first_card.get_global_rect()))
	var inventory := player.get_inventory_state().duplicate(true)
	var pools: Dictionary = game.item_reward_pools.duplicate(true)
	selection.gold_card.pressed.emit()
	selection.gold_card.pressed.emit()
	assert(not paused and game.pending_reward_ids.is_empty())
	inventory["gold"] += 20
	assert(player.get_inventory_state() == inventory and game.item_reward_pools == pools)
	await physics_frame
	await physics_frame
	assert(not player.chest_compass.visible)
	for pack_id in ["jailer_convoy", "last_guard"]:
		var pack := (load("res://scenes/enemy_packs/types/%s.tscn" % pack_id) as PackedScene).instantiate()
		assert(not pack.get_node("Jailer01").spawn_chest)
		pack.free()
	var jailer := room.get_node("RoomEnemies/RoomEnemies#Jailer") as BaseEnemy
	assert(jailer.spawn_chest)
	var death_position := jailer.global_position
	jailer.take_damage(9999.0)
	await process_frame
	var drops := get_nodes_in_group("unopened_chests")
	assert(drops.size() == 1 and drops[0].rarity_id == "common")
	assert(drops[0].global_position.is_equal_approx(death_position))
	assert(not paused and room.remaining_enemies > 0)
	for enemy in get_nodes_in_group("enemies"):
		enemy.call("take_damage", 9999.0)
	await process_frame
	assert(paused and game.rooms_cleared == 1 and title.text == "КОМНАТА ОЧИЩЕНА")
	assert(get_nodes_in_group("unopened_chests").size() == 1)
	assert(selection.gold_card.is_visible_in_tree())
	var before := player.gold
	selection.gold_card.pressed.emit()
	assert(not paused and player.gold == before + 20 and game.pending_reward_ids.is_empty())
	game.pending_door_offer = {"rarity_id": "gold"}
	game._change_room("kennel")
	assert(game.active_room.loot_rarity_id == "epic")
	var gold_room: BaseRoom = game.active_room
	gold_room._spawn_chest(player.global_position + Vector2(70, 0))
	var gray := gold_room.get_child(-1)
	gray.roll_rarity("common")
	var common_pool: Array[String] = ["healing_potion"]
	game.item_reward_pools["common"] = common_pool
	# Moving both player and chest on room change can delay the overlap signal.
	for frame in range(5):
		await physics_frame
		if gray.player_in_range:
			break
	assert(gray.player_in_range)
	root.push_input(interact)
	assert(paused and game.pending_reward_ids == ["healing_potion", "healing_potion"])
	assert(game.current_room_loot_rarity_id == "epic")
	_check_gold(selection, player, 20)
	var amounts := {"common": 20, "quality": 50, "rare": 100, "epic": 200}
	for rarity: String in amounts:
		gold_room.chest_opened.emit(rarity)
		_check_gold(selection, player, amounts[rarity])
	for rarity: String in amounts:
		game.current_room_loot_rarity_id = rarity
		gold_room.room_cleared.emit()
		_check_gold(selection, player, amounts[rarity])
	print("CHEST_SMOKE_TEST_OK")
	quit()


func _check_gold(selection: RewardSelection, player: Player, amount: int) -> void:
	assert(paused and selection.gold_card.text == "%d ЗОЛОТЫХ" % amount)
	var before := player.gold
	selection.gold_card.pressed.emit()
	assert(not paused and player.gold == before + amount)
