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
	assert(item_scenes.size() == 74, "Every item must have its own scene")
	for item_id: String in item_scenes:
		var item := ItemDb.get_item(item_id)
		assert(not item.is_empty(), "Catalog item must resolve: %s" % item_id)
		assert(not String(item.get("name", "")).is_empty())
		if String(item.get("type", "")) == "equipment":
			assert(not (item.get("upgrade_bonuses", {}) as Dictionary).is_empty(), "Upgradeable equipment must define upgrade balance: %s" % item_id)

	var active_item_ids := ["dull_knife", "short_sword", "ebonite_knuckles", "fang_blade", "throwing_dagger", "bow", "frost_bow", "golden_bow"]
	for item_id: String in active_item_ids:
		var item := ItemDb.get_item(item_id)
		assert(String(item.get("slot", "")) == "active_attack", "Active attack progression item must use the active slot: %s" % item_id)
	for item_id: String in ["accuracy_ring", "duelist_gloves", "duelist_sword", "alchemist_gloves", "fang_gloves", "flame_blade", "flame_amulet", "heat_ring", "onslaught_necklace", "serpent_amulet", "toxin_ring"]:
		var item := ItemDb.get_item(item_id)
		assert(float(item.get("active_attack_damage", 0.0)) == 0.0, "Migrated item must not improve active attack damage: %s" % item_id)
		assert(float(item.get("auto_attack_damage", 0.0)) > 0.0, "Migrated item must improve auto attack damage: %s" % item_id)

	for prisoner_item_id: String in ["health_helmet", "health_armor", "health_gloves", "health_boots"]:
		var prisoner_item := ItemDb.get_item(prisoner_item_id)
		assert(String(prisoner_item.get("rarity", "")) == "common", "%s must be a common set item" % prisoner_item_id)
		assert(float(prisoner_item.get("max_health", 0.0)) == 5.0, "%s must grant +5 set health in addition to the universal equipment bonus" % prisoner_item_id)
		assert(float((prisoner_item.get("upgrade_bonuses", {}) as Dictionary).get("max_health", 0.0)) == 5.0, "%s must gain +5 set health per upgrade" % prisoner_item_id)

	var expected_set_sizes := {
		"prisoner": 4, "shadow_runner": 4, "duelist": 3, "titan": 3,
		"ranger": 4, "castle_flame": 3, "ice_guard": 4, "plague_doctor": 3,
		"poison_fang": 3, "gate_guard": 4, "messenger": 3, "night_hunter": 5,
	}
	var actual_set_sizes := {}
	var all_item_ids: Array[String] = []
	all_item_ids.append_array(item_scenes.keys())
	for item_id: String in all_item_ids:
		var item := ItemDb.get_item(item_id)
		var set_id := String(item.get("set_id", ""))
		if set_id != "prisoner":
			assert(is_zero_approx(float(item.get("max_health", 0.0))), "Only prisoner equipment may grant max health: %s" % item_id)
			assert(is_zero_approx(float((item.get("upgrade_bonuses", {}) as Dictionary).get("max_health", 0.0))), "Only prisoner equipment upgrades may grant max health: %s" % item_id)
		if not set_id.is_empty():
			actual_set_sizes[set_id] = int(actual_set_sizes.get(set_id, 0)) + 1
	for set_id: String in expected_set_sizes:
		assert(int(actual_set_sizes.get(set_id, 0)) == int(expected_set_sizes[set_id]), "Set membership must match the spreadsheet: %s" % set_id)
		var set_definition: Dictionary = ItemDb.SET_DEFINITIONS[set_id]
		var set_tiers: Dictionary = set_definition.get("tiers", {})
		var full_count := int(set_definition.get("full_count", 0))
		assert(set_tiers.size() == 1 and set_tiers.has(full_count), "A set bonus must exist only at the full-set threshold: %s" % set_id)

	for consumable_id: String in [
		"healing_potion", "fire_resistance_potion", "poison_resistance_potion", "frost_resistance_potion",
		"active_attack_potion", "auto_attack_potion", "active_attack_projectile_potion", "speed_potion",
		"dash_potion", "greater_healing_potion", "endurance_elixir", "light_elixir",
		"sharpening_stone", "throwing_poison", "fire_oil", "upgrade_tools",
	]:
		assert(not ItemDb.get_item(consumable_id).is_empty(), "Spreadsheet consumable must exist: %s" % consumable_id)

	var base_auto := float(player.get("auto_attack_damage"))
	var base_auto_radius := float(player.get("auto_attack_radius"))
	for item_id: String in ["duelist_sword", "onslaught_necklace", "accuracy_ring"]:
		assert(player.call("add_inventory_item", item_id))
	var backpack: Array = player.get("backpack")
	assert(player.call("equip_from_backpack_to_slot", _find_item(backpack, "duelist_sword"), "auto_attack"))
	assert(player.call("equip_from_backpack_to_slot", _find_item(backpack, "onslaught_necklace"), "necklace"))
	assert(float(player.get("auto_attack_radius")) == base_auto_radius, "An incomplete set must not grant any set bonus")
	assert(player.call("equip_from_backpack_to_slot", _find_item(backpack, "accuracy_ring"), "ring_left"))
	assert(float(player.get("auto_attack_damage")) == base_auto + 15.0, "Duelist pieces must each add 5 auto attack damage")
	assert(float(player.get("auto_attack_radius")) == base_auto_radius + 15.0, "The set bonus must activate only after the full set is equipped")

	assert(player.call("add_inventory_item", "active_attack_potion"))
	var active_before_potion := float(player.get("active_attack_damage"))
	assert(player.call("use_consumable_from_backpack", _find_item(player.get("backpack"), "active_attack_potion")))
	assert(float(player.get("active_attack_damage")) == active_before_potion + 6.0)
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
