extends SceneTree

const Recipes := preload("res://scenes/items/crafting.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for kind in EnemyCatalog.get_enemy_ids():
		var drops := Recipes.roll_loot(kind, 1.0)
		assert(drops[0].begins_with("recipe_"))
		assert(("beast_eye" in drops) == (kind in Recipes.ANIMALS))
		assert(("undead_ash" in drops) == kind.begins_with("skeleton_"))
		assert(("monster_blood" in drops) == (kind in Recipes.ANIMALS or kind in Recipes.ORCS))
		assert(("weapon_shard" in drops) == (kind in Recipes.ORCS or kind in Recipes.ARMED or kind.begins_with("skeleton_")))
	var game = preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var hero: Player = game.player
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	var menu: RoomTransition = game.room_transition
	var tab := menu.get_node("%CraftTab") as Button
	var craft = menu.get_node("%Crafting")
	var discovery: Control = game.get_node("RewardSelection/Discovery")
	var accept := discovery.get_node("Panel/Accept") as Button
	var bag := BaseEnemy.LOOT_BAG_SCENE.instantiate()
	game.active_room.add_child(bag)
	var loot = game.LOOT_MODULE.instantiate()
	for result in Recipes.RECIPES:
		bag.items.append({"id": "recipe_" + result, "upgrade": 0})
	loot.bag = bag
	var initial := hero.backpack.duplicate(true)
	hero.backpack.fill({"id": "healing_potion", "upgrade": 0})
	var packed := hero.backpack.duplicate(true)
	game.interaction.open(loot, hero)
	for i in bag.items.size():
		if i == 1:
			loot.transfer({"source_kind": "external", "source_key": i, "item_instance": bag.items[i]}, "backpack", 0)
		else:
			loot._take(i)
		assert(bag.items[i].is_empty() and hero.backpack == packed)
		assert(paused and discovery.visible and hero.learned_recipes.size() == i + 1)
		accept.pressed.emit()
		assert(paused and not discovery.visible)
	game.interaction.close()
	hero.backpack.assign(initial)
	assert(hero.add_inventory_item("recipe_light_elixir"))
	assert(hero.backpack == initial and not discovery.visible)
	assert(not hero.has_crafting_kit)
	game._change_room("prison_forge")
	game.active_room.get_node("RoomEnemies/Blacksmith").take_damage(99999)
	assert(paused and discovery.visible and hero.has_crafting_kit)
	accept.pressed.emit()
	assert(not paused)
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(99999)
	game.reward_selection.gold_card.pressed.emit()
	hero.has_portal_stone = true
	game._on_room_exit_entered(game.active_room.get_room_exits()[0].get_offer())
	assert(tab.visible)
	for result: String in Recipes.RECIPES:
		for id in Recipes.RECIPES[result]:
			assert(hero.add_inventory_item(id))
		if result == "light_elixir":
			assert(hero.add_inventory_item("beast_eye"))
		var before := hero.backpack.duplicate(true)
		tab.button_pressed = true
		await process_frame
		assert(craft.visible and not menu.get_node("%DetailsFrame").visible)
		assert(not menu.get_node("%NextRoomFrame").visible)
		assert(menu.get_node("%InventoryPanelFrame").visible)
		craft._choose()
		assert(craft.choosing)
		craft.select_recipe(result)
		_fill(craft, hero, result)
		tab.button_pressed = false
		assert(hero.backpack == before)
		tab.button_pressed = true
		craft.select_recipe(result)
		_fill(craft, hero, result)
		var count := hero.get_item_count(result)
		if result == "light_elixir":
			var free := hero.backpack.find({})
			while hero.backpack.has({}):
				assert(hero.add_inventory_item("healing_potion"))
			var full := hero.backpack.duplicate(true)
			craft.craft()
			assert(hero.backpack == full and craft.output == -1)
			hero.backpack[free] = {}
		craft.craft()
		assert(craft.animation != null)
		if result != "light_elixir":
			await create_timer(0.7).timeout
			assert(craft.output >= 0 and craft.animation == null)
			if result == "healing_potion":
				var data := {"source_kind": "external", "source_key": "output", "item_instance": hero.backpack[craft.output]}
				menu.inventory.handle_item_drop(data, "backpack", 19)
				assert(hero.backpack[19].id == result and craft.output == -1)
		tab.button_pressed = false
		assert(hero.get_item_count(result) == count + 1)
		for id in Recipes.RECIPES[result]:
			assert(hero.get_item_count(id) == (1 if id == "beast_eye" else 0))
	menu._on_cancel_pressed()
	assert(not paused)
	print("CRAFTING_OK")
	quit()


func _fill(craft: Node, hero: Player, result: String) -> void:
	var materials: Array = Recipes.RECIPES[result]
	for i in materials.size():
		var index := 0
		var shown: Array = craft.display_inventory().backpack
		while shown[index].get("id") != materials[i]:
			index += 1
		var data := {"source_kind": "backpack", "source_key": index, "item_instance": shown[index]}
		assert(craft.can_transfer(data, "external", i))
		craft.transfer(data, "external", i)
	assert(craft._complete() and craft.is_processing())
