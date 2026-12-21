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
		var chances := Recipes.material_chances(kind, 0.01, [])
		var skeleton := kind.begins_with("skeleton_")
		var living := not skeleton and kind not in ["ghost", "exploding_corpse", "stone_golem"]
		assert(chances.get("monster_blood", 0.0) == (0.03 if living else 0.0))
		assert(chances.get("unmelting_ice", 0.0) == (0.01 if skeleton else 0.0))
		assert(chances.get("poison_sample", 0.0) == (0.5 if kind == "plague_bearer" else 0.0))
		assert(drops.count("fire_essence") == (5 if kind == "blacksmith" else 0))
		assert(("weapon_shard" in drops) == (kind in Recipes.ORCS or kind in Recipes.ARMED or kind.begins_with("skeleton_")))
	assert(Recipes.roll_loot("blacksmith", 0.01, [{"type": "fire"}]).count("fire_essence") == 5)
	var elemental := Recipes.material_chances("skeleton_guard", 0.01, [
		{"type": "poison"}, {"type": "fire"}, {"type": "frost"},
	])
	assert(elemental.poison_sample == 0.5 and elemental.fire_essence == 0.5)
	assert(elemental.unmelting_ice == 0.3)
	var game = preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var hero: Player = game.player
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	var menu: RoomTransition = game.room_transition
	assert(not menu.has_node("%CraftTab"))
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
	menu._on_cancel_pressed()
	game._change_room(game.SHELTER, true)
	var table = game.active_room.get_node("Workbench")
	table.restore()
	for result: String in Recipes.RECIPES:
		for id in Recipes.RECIPES[result]:
			assert(hero.add_inventory_item(id))
		if result == "light_elixir":
			assert(hero.add_inventory_item("beast_eye"))
		var before := hero.backpack.duplicate(true)
		table.interact(game.interaction, hero)
		var craft = game.interaction.module
		await process_frame
		assert(paused and craft.visible and game.interaction.inventory.visible)
		craft._choose()
		assert(craft.choosing)
		craft.select_recipe(result)
		_fill(craft, hero, result)
		game.interaction.close()
		assert(hero.backpack == before)
		table.interact(game.interaction, hero)
		craft = game.interaction.module
		craft.select_recipe(result)
		_fill(craft, hero, result)
		var count := hero.get_item_count(result)
		if result == "light_elixir":
			var before_fill := hero.backpack.duplicate(true)
			while hero.backpack.has({}):
				assert(hero.add_inventory_item("healing_potion"))
			var full := hero.backpack.duplicate(true)
			craft.craft()
			assert(hero.backpack == full and craft.output == -1)
			hero.backpack.assign(before_fill)
		craft.craft()
		assert(craft.animation != null)
		if result != "light_elixir":
			await create_timer(0.7).timeout
			assert(craft.output >= 0 and craft.animation == null)
			if result == "healing_potion":
				var data := {"source_kind": "external", "source_key": "output", "item_instance": hero.backpack[craft.output]}
				game.interaction.inventory.handle_item_drop(data, "backpack", 19)
				assert(hero.backpack[19].id == result and craft.output == -1)
		game.interaction.close()
		assert(hero.get_item_count(result) == count + 1)
		for id in Recipes.RECIPES[result]:
			assert(hero.get_item_count(id) == (1 if id == "beast_eye" else 0))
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
