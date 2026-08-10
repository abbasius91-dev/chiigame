extends SceneTree

const ItemDb := preload("res://scenes/items/item_database.gd")
const EnemyDb := preload("res://scenes/enemies/enemy_catalog.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	await process_frame

	var item_scenes: Dictionary = ItemDb.get_item_scenes()
	assert(item_scenes.size() == 68, "Every item must have its own scene")
	for item_id: String in item_scenes:
		var item := ItemDb.get_item(item_id)
		assert(not item.is_empty(), "Catalog item must resolve: %s" % item_id)
		assert(not String(item.get("name", "")).is_empty())

	for prisoner_item_id: String in ["health_helmet", "health_armor", "health_gloves", "health_boots"]:
		var prisoner_item := ItemDb.get_item(prisoner_item_id)
		assert(String(prisoner_item.get("rarity", "")) == "common", "%s must be a common set item" % prisoner_item_id)

	var expected_set_sizes := {
		"prisoner": 4, "shadow_runner": 4, "duelist": 3, "titan": 3,
		"ranger": 3, "castle_flame": 3, "ice_guard": 3, "plague_doctor": 3,
		"poison_fang": 3, "gate_guard": 4, "messenger": 3, "night_hunter": 4,
	}
	var actual_set_sizes := {}
	var all_item_ids: Array[String] = []
	all_item_ids.append_array(item_scenes.keys())
	for item_id: String in all_item_ids:
		var set_id := String(ItemDb.get_item(item_id).get("set_id", ""))
		if not set_id.is_empty():
			actual_set_sizes[set_id] = int(actual_set_sizes.get(set_id, 0)) + 1
	for set_id: String in expected_set_sizes:
		assert(int(actual_set_sizes.get(set_id, 0)) == int(expected_set_sizes[set_id]), "Set membership must match the spreadsheet: %s" % set_id)

	for consumable_id: String in [
		"healing_potion", "fire_resistance_potion", "poison_resistance_potion", "frost_resistance_potion",
		"quick_attack_potion", "heavy_attack_potion", "ranged_attack_potion", "speed_potion",
		"dash_potion", "greater_healing_potion", "endurance_elixir", "light_elixir",
		"sharpening_stone", "throwing_poison", "fire_oil", "upgrade_tools",
	]:
		assert(not ItemDb.get_item(consumable_id).is_empty(), "Spreadsheet consumable must exist: %s" % consumable_id)

	var base_quick := float(player.get("quick_attack_damage"))
	var base_quick_radius := float(player.get("quick_attack_radius"))
	for item_id: String in ["duelist_sword", "onslaught_necklace", "accuracy_ring"]:
		assert(player.call("add_inventory_item", item_id))
	var backpack: Array = player.get("backpack")
	assert(player.call("equip_from_backpack_to_slot", _find_item(backpack, "duelist_sword"), "main_hand"))
	assert(player.call("equip_from_backpack_to_slot", _find_item(backpack, "onslaught_necklace"), "necklace"))
	assert(player.call("equip_from_backpack_to_slot", _find_item(backpack, "accuracy_ring"), "ring_left"))
	assert(float(player.get("quick_attack_damage")) == base_quick + 15.0, "Duelist pieces must each add 5 quick damage")
	assert(float(player.get("quick_attack_radius")) == base_quick_radius + 15.0, "Two duelist pieces must unlock the intermediate radius bonus")

	assert(player.call("add_inventory_item", "quick_attack_potion"))
	var quick_before_potion := float(player.get("quick_attack_damage"))
	assert(player.call("use_consumable_from_backpack", _find_item(player.get("backpack"), "quick_attack_potion")))
	assert(float(player.get("quick_attack_damage")) == quick_before_potion + 6.0)
	assert(player.call("add_inventory_item", "throwing_poison"))
	assert(player.call("use_consumable_from_backpack", _find_item(player.get("backpack"), "throwing_poison")))
	assert(bool(player.get("dagger_poison_active")))

	assert(EnemyDb.get_enemy_ids().size() == 21, "Every enemy from the spreadsheet must be in the catalog")
	assert(EnemyDb.get_enemy_scenes().size() == 21, "Every enemy must have its own registered scene")
	for enemy_id: String in EnemyDb.get_enemy_ids():
		var enemy := EnemyDb.create_enemy(enemy_id)
		assert(enemy != null)
		root.add_child(enemy)
		await process_frame
		var expected_name := String(enemy.get("enemy_display_name"))
		assert(not expected_name.is_empty())
		var label := enemy.get_node("NameLabel") as Label
		assert(label.text == expected_name)
		enemy.queue_free()
		await process_frame

	quit(0)


func _find_item(items: Array, item_id: String) -> int:
	for index in range(items.size()):
		var item: Variant = items[index]
		if item is Dictionary and String(item.get("id", "")) == item_id:
			return index
	return -1
