extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var player: Player = game.player
	_check_material_stacks(game, player)
	await process_frame
	var enemy := get_first_node_in_group("enemies") as BaseEnemy
	enemy.gold_drop_chance = 0.0
	enemy.additional_loot_items = []
	enemy.crafting_drop_chance = 0
	enemy.loot_items = []
	assert(enemy.create_loot_bag() == null)
	enemy.spawn_chest = false
	var potion := preload("res://scenes/items/common/healing_potion.tscn")
	var gloves := preload("res://scenes/items/common/health_gloves.tscn")
	enemy.loot_items = [_entry(gloves, 0.0), _entry(potion, 0.0)]
	assert(enemy.create_loot_bag() == null)
	# Three independent intermediate probabilities, in the same order as the list.
	seed(42)
	var chances := [25.0, 60.0, 85.0]
	var expected: Array[String] = []
	for i in chances.size():
		if randf() * 100.0 < chances[i]:
			expected.append("health_gloves" if i == 1 else "healing_potion")
	enemy.loot_items = [_entry(potion, chances[0]), _entry(gloves, chances[1]), _entry(potion, chances[2])]
	seed(42)
	var rolled := enemy.create_loot_bag()
	var actual: Array[String] = []
	if rolled:
		for item in rolled.items:
			if not item.is_empty():
				actual.append(item.id)
		rolled.free()
	assert(actual == expected)
	enemy.loot_items = [
		_entry(gloves, 0.0), _entry(potion, 100.0), _entry(potion, 0.0),
	]
	enemy.additional_loot_items = [_entry(potion, 0.0), _entry(gloves, 100.0), _entry(potion, 100.0)]
	enemy.global_position = player.global_position + Vector2(70, 0)
	var death_position := enemy.global_position
	enemy.take_damage(9999.0)
	enemy.take_damage(9999.0)
	assert(get_nodes_in_group("loot_bags").size() == 1)
	await process_frame
	await process_frame
	var bag := get_first_node_in_group("loot_bags")
	assert(bag != null and bag.get_node("Prompt").visible)
	assert(bag.global_position.is_equal_approx(death_position))
	assert(bag.items[0].id == "healing_potion" and bag.items[1].id == "health_gloves")
	assert(bag.items[2].id == "healing_potion" and bag.items[3].is_empty())
	assert(not is_same(bag.items[0], bag.items[2]))
	assert("health_gloves" not in game.item_reward_pools.common)
	var interact := InputEventAction.new()
	interact.action = "interact"
	interact.pressed = true
	root.push_input(interact)
	await process_frame
	var screen := game.get_node("Interaction")
	assert(paused and screen.visible)
	var grid: GridContainer = screen.module.get_node("%Grid")
	var backpack: GridContainer = screen.inventory.get_node("%BackpackGrid")
	assert(grid.global_position.x < backpack.global_position.x)
	assert(not screen.inventory.get_node("%SellTarget").is_visible_in_tree())
	var item: Dictionary = bag.items[0].duplicate(true)
	assert(not item.is_empty())
	await process_frame
	_drag(grid.get_child(0), backpack.get_child(5))
	assert(player.backpack[5] == item and bag.items[0].is_empty())
	_drop(backpack.get_child(5), grid.get_child(3))
	assert(player.backpack[5].is_empty() and bag.items[3] == item)
	screen.close()
	assert(not paused)
	await process_frame
	root.push_input(interact)
	assert(paused and bag.items[3] == item and bag.items[0].is_empty())
	grid = screen.module.get_node("%Grid")
	var upgraded := {"id": "short_sword", "upgrade": 3}
	player.backpack[1] = upgraded
	screen.refresh()
	_drop(grid.get_child(3), backpack.get_child(1))
	assert(player.backpack[1] == item and bag.items[3] == upgraded)
	grid.get_child(3).pressed.emit()
	assert(player.backpack[0] == upgraded and bag.items[3].is_empty())
	grid.get_child(1).pressed.emit()
	grid.get_child(2).pressed.emit()
	assert(player.get_item_count("healing_potion") == 2)
	assert(player.get_item_count("health_gloves") == 1)
	root.push_input(interact)
	await process_frame
	assert(not paused and not is_instance_valid(bag))
	await _check_gold(game, death_position, potion)
	await _check_crowded_drops(game.active_room, potion)
	print("LOOT_TRANSFER_OK")
	quit()


func _check_material_stacks(game: Node, player: Player) -> void:
	var original := player.backpack.duplicate(true)
	var gold := player.gold
	player.backpack.fill({})
	for id in ["monster_blood", "undead_ash", "weapon_shard", "beast_eye"]:
		assert(ItemDatabase.get_sell_price(id) == 2)
	assert(ItemDatabase.get_sell_price("soul_stone") == 30)
	assert(player.add_inventory_item("beast_eye", 6))
	assert(player.backpack[0].count == 5 and player.get_item_count("beast_eye") == 6)
	assert(not player.move_backpack_item(1, 0))
	assert(player.move_backpack_item(0, 1))
	assert(player.backpack[0].count == 4 and player.backpack[1].count == 2)
	assert(player.move_backpack_item(0, 2))
	assert(player.backpack[0].count == 3 and player.backpack[2].get("count", 1) == 1)
	assert(player.sell_backpack_item(0).price == 2)
	assert(player.gold == gold + 2 and player.backpack[0].count == 2)
	var bag := BaseEnemy.LOOT_BAG_SCENE.instantiate()
	game.active_room.add_child(bag)
	bag.items.resize(2)
	var loot = game.LOOT_MODULE.instantiate()
	loot.bag = bag
	game.interaction.open(loot, player)
	loot.transfer({"source_kind": "backpack", "source_key": 0, "item_instance": player.backpack[0]}, "external", 0)
	assert(bag.items[0].id == "beast_eye" and player.get_item_count("beast_eye") == 4)
	while player.backpack.has({}):
		assert(player.add_inventory_item("healing_potion"))
	loot._take(0)
	assert(bag.items[0].is_empty() and player.get_item_count("beast_eye") == 5)
	game.interaction.close()
	player.backpack.assign(original)
	player.gold = gold


func _check_gold(game: Node, position: Vector2, potion: PackedScene) -> void:
	var player: Player = game.player
	var enemy := preload("res://scenes/enemies/types/orc/orc.tscn").instantiate() as BaseEnemy
	var room: BaseRoom = game.active_room
	room.add_child(enemy)
	room.register_enemy(enemy)
	enemy.global_position = position
	enemy.gold_drop_chance = 100.0
	enemy.crafting_drop_chance = 0
	enemy.loot_items = []
	var only_gold := enemy.create_loot_bag()
	assert(only_gold.items[0].id == ItemDatabase.GOLD_REWARD_ID)
	assert(only_gold.items[0].amount >= 1 and only_gold.items[0].amount <= 10)
	only_gold.free()
	enemy.loot_items = [_entry(potion, 100.0)]
	enemy.take_damage(9999.0)
	await process_frame
	await process_frame
	var bag := get_first_node_in_group("loot_bags")
	assert(bag.items[0].id == "healing_potion" and bag.items[1].id == ItemDatabase.GOLD_REWARD_ID)
	var amount: int = bag.items[1].amount
	for index in player.backpack.size():
		if player.backpack[index].is_empty():
			player.backpack[index] = {"id": "healing_potion", "upgrade": 0}
	var before := player.backpack.duplicate(true)
	var initial_gold := player.gold
	var interact := InputEventAction.new()
	interact.action = "interact"
	interact.pressed = true
	root.push_input(interact)
	await process_frame
	await process_frame
	var screen := game.get_node("Interaction")
	var grid: GridContainer = screen.module.get_node("%Grid")
	var backpack: GridContainer = screen.inventory.get_node("%BackpackGrid")
	var coins := grid.get_child(1)
	assert(coins.has_node("Glyph"))
	var data := {"source_kind": "external", "source_key": 1, "item_instance": bag.items[1]}
	assert(not grid.get_child(1)._can_drop_data(Vector2.ZERO, {
		"source_kind": "backpack", "source_key": 0, "item_instance": before[0]
	}))
	_drag(coins, backpack.get_child(0))
	assert(not grid.get_child(1).has_node("Glyph") and bag.items[1].is_empty())
	assert(player.gold == initial_gold + amount and player.backpack == before)
	assert(screen.inventory.gold_value.text.ends_with(str(player.gold)))
	assert(not backpack.get_child(0)._can_drop_data(Vector2.ZERO, data))
	bag.items[1] = {"id": ItemDatabase.GOLD_REWARD_ID, "amount": 100}
	screen.refresh()
	grid.get_child(1).pressed.emit()
	assert(player.gold == initial_gold + amount + 100 and player.backpack == before)
	assert(not grid.get_child(1).has_node("Glyph"))
	screen.close()
	bag.queue_free()
	await process_frame


func _check_crowded_drops(room: BaseRoom, potion: PackedScene) -> void:
	var origin := room.to_global(Vector2(568, 0))
	var existing := get_nodes_in_group("chests")
	for index in 3:
		var enemy := preload("res://scenes/enemies/types/orc/orc.tscn").instantiate() as BaseEnemy
		room.add_child(enemy)
		room.register_enemy(enemy)
		enemy.global_position = origin
		enemy.spawn_chest = index > 0
		enemy.loot_items = [_entry(potion, 100.0)]
		enemy.take_damage(9999.0)
	await process_frame
	var drops := get_nodes_in_group("loot_bags")
	assert(drops.size() == 3)
	for chest in get_nodes_in_group("chests"):
		if chest not in existing:
			drops.append(chest)
	assert(drops.size() == 5)
	var footprints: Array[Rect2] = []
	for drop in drops:
		assert(room._is_spawn_inside_room(drop.global_position))
		var size := BaseRoom.BAG_SIZE if drop.is_in_group("loot_bags") else BaseRoom.CHEST_SIZE
		var rect := Rect2(drop.global_position - size / 2, size)
		for previous in footprints:
			assert(not previous.intersects(rect))
		footprints.append(rect)


func _entry(item: PackedScene, chance: float) -> EnemyLootEntry:
	var entry := EnemyLootEntry.new()
	entry.item = item
	entry.chance = chance
	return entry


func _drop(source: Button, target: Button) -> void:
	var data := {"source_kind": source.slot_kind, "source_key": source.slot_key, "item_instance": source.item_instance}
	assert(target._can_drop_data(Vector2.ZERO, data))
	target._drop_data(Vector2.ZERO, data)


func _drag(source: Button, target: Button) -> void:
	var start := source.get_global_rect().get_center()
	var end := target.get_global_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = start
	press.pressed = true
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.relative = Vector2(15, 0)
	motion.position = start + motion.relative
	root.push_input(motion, true)
	assert(root.gui_is_dragging())
	motion.relative = end - motion.position
	motion.position = end
	root.push_input(motion, true)
	press.position = end
	press.button_mask = 0
	press.pressed = false
	root.push_input(press, true)
