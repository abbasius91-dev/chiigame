extends SceneTree


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	await process_frame

	player.call("add_inventory_item", "fire_resistance_potion", 2)
	var first_fire_index := _find_item(player.get("backpack"), "fire_resistance_potion")
	assert(player.call("use_consumable_from_backpack", first_fire_index))
	assert(player.call("has_resistance", "fire"))
	assert(int(player.call("get_item_count", "fire_resistance_potion")) == 1)
	var second_fire_index := _find_item(player.get("backpack"), "fire_resistance_potion")
	assert(not player.call("use_consumable_from_backpack", second_fire_index), "The same potion type may be used only once per room")

	var fire_effects: Array[Dictionary] = [{
		"type": "fire",
		"damage_per_tick": 2.0,
		"duration": 4.0,
		"tick_interval": 1.0,
	}]
	player.call("receive_enemy_attack", 0.0, fire_effects)
	assert((player.get("damage_over_time_effects") as Dictionary).is_empty(), "Fire resistance must neutralize fire effects")

	player.call("add_inventory_item", "frost_resistance_potion")
	assert(player.call("use_consumable_from_backpack", _find_item(player.get("backpack"), "frost_resistance_potion")))
	var health_before_frost := float(player.get("current_health"))
	var frost_effects: Array[Dictionary] = [{"type": "frost", "bonus_damage": 3.0}]
	player.call("receive_enemy_attack", 0.0, frost_effects)
	assert(float(player.get("current_health")) == health_before_frost, "Frost resistance must neutralize frost bonus damage")

	player.call("add_inventory_item", "poison_resistance_potion")
	assert(player.call("use_consumable_from_backpack", _find_item(player.get("backpack"), "poison_resistance_potion")))
	assert(player.call("has_resistance", "poison"))

	player.call("take_damage", 50.0)
	player.call("add_inventory_item", "healing_potion", 2)
	var first_healing_index := _find_item(player.get("backpack"), "healing_potion")
	assert(player.call("use_consumable_from_backpack", first_healing_index))
	assert(float(player.get("current_health")) == 90.0)
	var second_healing_index := _find_item(player.get("backpack"), "healing_potion")
	assert(not player.call("use_consumable_from_backpack", second_healing_index), "Healing potion may be used only once before room victory")
	assert((player.call("get_active_consumable_effects") as Dictionary).size() == 4)

	player.call("clear_room_consumable_effects")
	assert((player.call("get_active_consumable_effects") as Dictionary).is_empty(), "All potion effects must reset after room victory")
	assert(not player.call("has_resistance", "fire"))
	_check_sharpening_stone(player)
	print("CONSUMABLE_EFFECTS_OK")
	quit(0)


func _check_sharpening_stone(player: Player) -> void:
	var stone := ItemDatabase.get_item("sharpening_stone")
	assert(ItemDatabase.get_characteristic_lines(stone)[0].contains("+5%"))
	var melee := player.active_attack_damage
	var ranged := player.active_attack_projectile_damage
	var auto_damage := player.auto_attack_damage
	assert(player.add_inventory_item("sharpening_stone", 2))
	assert(player.use_backpack_item(_find_item(player.backpack, "sharpening_stone")))
	assert(not player.use_backpack_item(_find_item(player.backpack, "sharpening_stone")))
	assert(is_equal_approx(player.active_attack_damage, melee * 1.05))
	assert(is_equal_approx(player.active_attack_projectile_damage, ranged * 1.05))
	assert(is_equal_approx(player.auto_attack_damage, auto_damage * 1.05))
	assert(player.add_inventory_item("active_attack_potion"))
	assert(player.use_backpack_item(_find_item(player.backpack, "active_attack_potion")))
	assert(is_equal_approx(player.active_attack_damage, (melee + 6.0) * 1.05))
	assert(player.add_inventory_item("bow"))
	assert(player.equip_from_backpack(_find_item(player.backpack, "bow")))
	var sharpened_bow := player.active_attack_projectile_damage
	player.clear_room_consumable_effects()
	assert(is_equal_approx(sharpened_bow, player.active_attack_projectile_damage * 1.05))
	assert(is_equal_approx(player.auto_attack_damage, auto_damage))
	assert(player.add_inventory_item("auto_attack_potion"))
	assert(player.use_backpack_item(_find_item(player.backpack, "auto_attack_potion")))
	assert(player.use_backpack_item(_find_item(player.backpack, "sharpening_stone")))
	assert(is_equal_approx(player.auto_attack_damage, (auto_damage + 12.0) * 1.05))
	player.clear_room_consumable_effects()
	assert(is_equal_approx(player.auto_attack_damage, auto_damage))


func _find_item(items: Array, item_id: String) -> int:
	for index in range(items.size()):
		var item_instance: Variant = items[index]
		if item_instance is Dictionary and String(item_instance.get("id", "")) == item_id:
			return index
	return -1
