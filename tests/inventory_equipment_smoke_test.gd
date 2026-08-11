extends SceneTree

const ItemDb := preload("res://scenes/items/item_database.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var player_scene := load("res://scenes/player/player.tscn") as PackedScene
	var player := player_scene.instantiate()
	root.add_child(player)
	await process_frame

	var base_health := float(player.get("max_health"))
	var base_active_damage := float(player.get("active_attack_damage"))
	var base_projectile_damage := float(player.get("active_attack_projectile_damage"))
	var base_active_radius := float(player.get("active_attack_radius"))

	player.call("add_inventory_item", "health_helmet")
	player.call("add_inventory_item", "shield")
	player.call("add_inventory_item", "short_sword")
	player.call("add_inventory_item", "golden_bow")

	assert(player.call("equip_from_backpack", _find_item(player.get("backpack"), "health_helmet")))
	assert(float(player.get("max_health")) == base_health + 10.0)
	player.call("add_inventory_item", "guard_helmet")
	player.set("current_health", 20.0)
	assert(player.call("unequip_to_backpack", "head"))
	for _swap_index in range(6):
		var guard_helmet_index := _find_item(player.get("backpack"), "guard_helmet")
		assert(player.call("equip_from_backpack_to_slot", guard_helmet_index, "head"))
		assert(float(player.get("current_health")) == 20.0, "Equipping a max-health helmet must not heal the player")
		assert(player.call("unequip_to_backpack", "head"))
	assert(player.call("equip_from_backpack", _find_item(player.get("backpack"), "health_helmet")))
	player.call("add_inventory_item", "upgrade_tools")
	var helmet_tools_index := _find_item(player.get("backpack"), "upgrade_tools")
	assert(player.call("upgrade_equipped_item", "head", helmet_tools_index))
	player.call("add_inventory_item", "health_helmet")
	var replacement_helmet_index := _find_item(player.get("backpack"), "health_helmet")
	assert(player.call("equip_from_backpack_to_slot", replacement_helmet_index, "head"))
	var returned_helmet: Dictionary = (player.get("backpack") as Array)[replacement_helmet_index]
	assert(String(returned_helmet.get("id")) == "health_helmet")
	assert(int(returned_helmet.get("upgrade")) == 1, "Replaced equipment must return to the dragged item's original slot")
	assert(player.call("equip_from_backpack", _find_item(player.get("backpack"), "shield")))
	assert(float(player.get("max_health")) == base_health + 15.0)
	assert(float(player.get("active_attack_radius")) == base_active_radius)
	assert(player.call("equip_from_backpack", _find_item(player.get("backpack"), "short_sword")))
	assert(float(player.get("active_attack_damage")) == base_active_damage + 5.0)
	assert(float(player.get("active_attack_radius")) == base_active_radius + 5.0)

	var golden_bow_index := _find_item(player.get("backpack"), "golden_bow")
	assert(player.call("equip_from_backpack", golden_bow_index))
	assert(_item_id((player.get("equipment") as Dictionary).get("active_attack")) == "golden_bow")
	assert(String((player.get("equipment") as Dictionary).get("off_hand")) == "")
	assert(float(player.get("max_health")) == base_health + 15.0)
	assert(float(player.get("active_attack_damage")) == base_active_damage)
	assert(float(player.get("active_attack_projectile_damage")) == base_projectile_damage + 12.0)
	assert(_find_item(player.get("backpack"), "shield") >= 0)
	assert(_find_item(player.get("backpack"), "short_sword") >= 0)

	player.call("add_inventory_item", "upgrade_tools", 6)
	for expected_level in range(1, 6):
		var tools_index := _find_item(player.get("backpack"), "upgrade_tools")
		assert(player.call("upgrade_equipped_item", "active_attack", tools_index))
		assert(int(((player.get("equipment") as Dictionary)["active_attack"] as Dictionary).get("upgrade")) == expected_level)
	assert(float(player.get("active_attack_projectile_damage")) == base_projectile_damage + 72.0)
	var last_tools_index := _find_item(player.get("backpack"), "upgrade_tools")
	assert(not player.call("upgrade_equipped_item", "active_attack", last_tools_index), "Equipment cannot be upgraded beyond +5")
	assert(int(player.call("get_item_count", "upgrade_tools")) == 1, "A failed upgrade must not consume tools")
	assert(player.call("unequip_to_backpack", "active_attack"))
	assert(float(player.get("active_attack_projectile_damage")) == base_projectile_damage)
	assert((player.get("equipment") as Dictionary).has("ring_left"))
	assert((player.get("equipment") as Dictionary).has("ring_right"))
	assert((player.get("equipment") as Dictionary).has("necklace"))

	var transition := (load("res://scenes/ui/room_transition.tscn") as PackedScene).instantiate()
	root.add_child(transition)
	await process_frame
	transition.call("update_inventory", player.call("get_inventory_state"))
	transition.call("update_character_stats", player.call("get_character_stats"))
	var short_sword_index := _find_item(player.get("backpack"), "short_sword")
	var short_sword_instance: Variant = (player.get("backpack") as Array)[short_sword_index]
	var drag_data := {
		"source_kind": "backpack",
		"source_key": short_sword_index,
		"item_instance": short_sword_instance,
	}
	assert(transition.call("can_accept_item_drop", drag_data, "equipment", "active_attack"))
	assert(not transition.call("can_accept_item_drop", drag_data, "equipment", "chest"))
	assert(transition.call("can_accept_item_drop", drag_data, "sell", "shop"))

	var common_item := {"id": "health_helmet", "upgrade": 0}
	var rare_upgraded_item := {"id": "ebonite_knuckles", "upgrade": 3}
	assert(int(ItemDb.get_sell_price(common_item)) == 10)
	assert(int(ItemDb.get_sell_price(rare_upgraded_item)) == 120)
	var sold_index := _find_item(player.get("backpack"), "short_sword")
	var sale: Dictionary = player.call("sell_backpack_item", sold_index)
	assert(int(sale.get("price", 0)) == 20)
	assert(int(player.get("gold")) == 20)
	assert(not player.call("buy_upgrade_tools"), "Tools cost 100 gold")
	player.set("gold", 100)
	assert(player.call("buy_upgrade_tools"))
	assert(int(player.get("gold")) == 0)
	quit(0)


func _find_item(items: Array, item_id: String) -> int:
	for index in range(items.size()):
		if _item_id(items[index]) == item_id:
			return index
	return -1


func _item_id(item_instance: Variant) -> String:
	return String(item_instance.get("id", "")) if item_instance is Dictionary else String(item_instance)
