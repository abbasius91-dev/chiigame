extends SceneTree

const ItemDb := preload("res://scenes/items/item_database.gd")
const EnemyDb := preload("res://scenes/enemies/enemy_catalog.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	await process_frame

	for item_id: String in ItemDb.CATALOG_ITEMS:
		var item := ItemDb.get_item(item_id)
		assert(not item.is_empty(), "Catalog item must resolve: %s" % item_id)
		assert(not String(item.get("name", "")).is_empty())
		assert(not ItemDb.ITEM_SCENES.has(item_id), "An item id must not be duplicated between scene and catalog: %s" % item_id)

	for prisoner_item_id: String in ["health_helmet", "health_armor", "health_gloves", "health_boots"]:
		var prisoner_item := ItemDb.get_item(prisoner_item_id)
		assert(String(prisoner_item.get("rarity", "")) == "common", "%s must be a common set item" % prisoner_item_id)

	var base_quick := float(player.get("quick_attack_damage"))
	for item_id: String in ["duelist_sword", "duelist_gloves", "accuracy_ring"]:
		assert(player.call("add_inventory_item", item_id))
	var backpack: Array = player.get("backpack")
	assert(player.call("equip_from_backpack_to_slot", _find_item(backpack, "duelist_sword"), "main_hand"))
	assert(player.call("equip_from_backpack_to_slot", _find_item(backpack, "duelist_gloves"), "hands"))
	assert(player.call("equip_from_backpack_to_slot", _find_item(backpack, "accuracy_ring"), "ring_left"))
	assert(float(player.get("quick_attack_damage")) >= base_quick + 20.0, "Full duelist set must apply its numeric bonus")

	assert(player.call("add_inventory_item", "quick_attack_potion"))
	var quick_before_potion := float(player.get("quick_attack_damage"))
	assert(player.call("use_consumable_from_backpack", _find_item(player.get("backpack"), "quick_attack_potion")))
	assert(float(player.get("quick_attack_damage")) == quick_before_potion + 6.0)

	for enemy_id: String in EnemyDb.get_enemy_ids():
		var enemy := EnemyDb.create_enemy(enemy_id)
		assert(enemy != null)
		root.add_child(enemy)
		await process_frame
		assert(String(enemy.get("enemy_display_name")) == String(EnemyDb.DEFINITIONS[enemy_id]["name"]))
		var label := enemy.get_node("NameLabel") as Label
		assert(label.text == String(EnemyDb.DEFINITIONS[enemy_id]["name"]))
		enemy.queue_free()
		await process_frame

	quit(0)


func _find_item(items: Array, item_id: String) -> int:
	for index in range(items.size()):
		var item: Variant = items[index]
		if item is Dictionary and String(item.get("id", "")) == item_id:
			return index
	return -1
