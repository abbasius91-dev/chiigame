extends SceneTree

const ItemDb := preload("res://scenes/items/item_database.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var player_scene := load("res://scenes/player/player.tscn") as PackedScene
	var player := player_scene.instantiate()
	root.add_child(player)
	player.get_node("OrbitingSword").set_physics_process(false)
	await process_frame

	var base_health := float(player.get("max_health"))
	assert(base_health == 100.0)
	var gear: Dictionary = player.get("equipment")
	assert(gear.size() == 9 and not gear.has("off_hand"))
	for slot in ["head", "chest", "hands", "legs", "auto_attack", "active_attack"]:
		var starter := ItemDb.get_item(_item_id(gear[slot]))
		assert(starter["set_id"] == "worn" and starter["slot"] == slot and starter["rarity"] == "common")
		assert(gear[slot]["upgrade"] == 0)
	assert(player.call("unequip_to_backpack", "head"))
	assert(player.call("equip_from_backpack", _find_item(player.get("backpack"), "worn_helmet")))
	assert(player.get("max_health") == base_health and player.get("active_set_ids").is_empty())
	var base_active_damage := float(player.get("base_active_attack_damage"))
	assert(player.get("active_attack_damage") == base_active_damage + 1.0)
	assert(player.get("auto_attack_damage") == player.get("base_auto_attack_damage") + 1.0)
	var base_projectile_damage := float(player.get("active_attack_projectile_damage"))
	var base_active_radius := float(player.get("active_attack_radius"))

	assert(float(ItemDb.get_item("shadow_hood").get("dodge_chance")) == 0.07)
	assert(String(ItemDb.get_item("shadow_hood").get("rarity")) == "epic")
	player.set("dodge_chance", 1.0)
	player.set("current_health", base_health)
	player.call("take_damage", 10.0)
	assert(float(player.get("current_health")) == base_health, "100% dodge must completely avoid regular damage")
	player.call("take_environment_damage", 10.0)
	assert(float(player.get("current_health")) == base_health - 10.0, "Environment damage must ignore dodge")
	player.set("dodge_chance", 0.0)
	player.set("current_health", base_health)

	var dash_target := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	root.add_child(dash_target)
	dash_target.global_position = Vector2(50.0, 0.0)
	await process_frame
	player.set("active_set_effects", {"dash_damage_active": true})
	player.set("active_attack_damage", 8.0)
	player.call("_damage_enemies_crossed_by_dash", Vector2.ZERO, Vector2(100.0, 0.0))
	assert(float(dash_target.get("current_health")) == 37.0, "Set dash must deal active-attack damage when crossing an enemy")
	player.call("_damage_enemies_crossed_by_dash", Vector2.ZERO, Vector2(100.0, 0.0))
	assert(float(dash_target.get("current_health")) == 37.0, "The same enemy must be damaged only once per dash")
	dash_target.queue_free()
	player.set("active_set_effects", {})
	await process_frame
	var reflection_target := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	root.add_child(reflection_target)
	await process_frame
	player.set("active_set_effects", {"damage_reflection_ratio": 0.3})
	player.set("max_health", 200.0)
	player.set("current_health", 200.0)
	player.call("receive_enemy_attack", 100.0, [], reflection_target)
	assert(float(reflection_target.get("current_health")) == 15.0, "An enemy dealing 100 direct damage must receive 30 reflected damage")
	reflection_target.queue_free()
	player.set("active_set_effects", {})
	player.set("max_health", base_health)
	player.set("current_health", base_health)
	var regeneration_target := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	root.add_child(regeneration_target)
	await process_frame
	player.set("active_set_effects", {"combat_health_regen": 1.0})
	player.set("current_health", base_health - 10.0)
	player.call("_update_combat_health_regeneration", 2.0)
	assert(float(player.get("current_health")) == base_health - 8.0, "Combat regeneration must restore 1 HP per second while an enemy is alive")
	regeneration_target.remove_from_group("enemies")
	player.call("_update_combat_health_regeneration", 2.0)
	assert(float(player.get("current_health")) == base_health - 8.0, "Combat regeneration must stop when no enemies remain")
	regeneration_target.queue_free()
	player.set("active_set_effects", {})
	player.set("current_health", base_health)
	var poison_target := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	root.add_child(poison_target)
	poison_target.global_position = player.global_position
	await process_frame
	player.set("active_set_effects", {"auto_poison": true, "auto_poison_damage_ratio": 0.5, "auto_poison_duration": 10.0, "auto_poison_tick_interval": 1.0})
	player.call("_damage_attack_target", poison_target, 100.0, "auto")
	var poison_effects: Dictionary = poison_target.get("damage_over_time_effects")
	var poison_effect: Dictionary = poison_effects["poison"]
	assert(float(poison_effect.get("damage_per_tick", 0.0)) == 5.0, "50% bonus damage over 10 one-second ticks must deal 5% attack damage per tick")
	assert(float(poison_effect.get("time_left", 0.0)) == 10.0, "Poison Fang poison must last 10 seconds")
	poison_target.queue_free()
	player.set("active_set_effects", {})
	player.set("incoming_damage_reduction", 0.1)
	player.set("current_health", base_health)
	player.call("take_damage", 20.0)
	assert(float(player.get("current_health")) == base_health - 18.0, "10% protection must reduce regular damage")
	player.set("current_health", base_health)
	player.call("take_environment_damage", 20.0)
	assert(float(player.get("current_health")) == base_health - 18.0, "10% protection must reduce environment damage")
	player.set("incoming_damage_reduction", 0.0)
	player.set("current_health", base_health)
	player.set("frost_resistance", 0.25)
	player.set("current_health", base_health)
	player.call("receive_enemy_attack", 0.0, [{"type": "frost", "bonus_damage": 20.0}])
	assert(float(player.get("current_health")) == base_health - 15.0, "25% frost resistance must reduce frost damage by 25%")
	player.set("frost_resistance", 0.0)
	player.set("current_health", base_health)
	await process_frame
	var frost_target := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	root.add_child(frost_target)
	frost_target.global_position = player.global_position
	await process_frame
	player.set("active_set_effects", {"auto_frost": true, "auto_frost_slow_multiplier": 0.65, "auto_frost_duration": 2.0})
	player.call("_damage_attack_target", frost_target, 8.0, "auto")
	assert(float(frost_target.get("received_slow_multiplier")) == 0.65, "Ice Guard auto attack must slow instead of stunning")
	assert(float(frost_target.get("received_slow_time")) == 2.0, "Ice Guard frost slow must last exactly 2 seconds")
	frost_target.queue_free()
	player.set("active_set_effects", {})
	await process_frame
	var pierce_target_a := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	var pierce_target_b := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	root.add_child(pierce_target_a)
	root.add_child(pierce_target_b)
	pierce_target_a.global_position = Vector2(30.0, 0.0)
	pierce_target_b.global_position = Vector2(70.0, 0.0)
	var piercing_projectile := (load("res://scenes/combat/dagger.tscn") as PackedScene).instantiate()
	root.add_child(piercing_projectile)
	piercing_projectile.set_physics_process(false)
	piercing_projectile.set("damage", 10.0)
	await process_frame
	piercing_projectile.call("_damage_enemies_crossed", Vector2.ZERO, Vector2(100.0, 0.0))
	assert(float(pierce_target_a.get("current_health")) == 35.0 and float(pierce_target_b.get("current_health")) == 35.0, "Piercing projectile must damage every crossed enemy")
	piercing_projectile.call("_damage_enemies_crossed", Vector2.ZERO, Vector2(100.0, 0.0))
	assert(float(pierce_target_a.get("current_health")) == 35.0 and float(pierce_target_b.get("current_health")) == 35.0, "Each projectile must hit each enemy only once")
	piercing_projectile.queue_free()
	pierce_target_a.queue_free()
	pierce_target_b.queue_free()
	player.set("fire_resistance", 0.25)
	player.set("current_health", base_health)
	player.call("receive_enemy_attack", 0.0, [{"type": "fire", "damage_per_tick": 20.0, "duration": 2.0, "tick_interval": 1.0}])
	var fire_effects: Dictionary = player.get("damage_over_time_effects")
	assert(float((fire_effects["fire"] as Dictionary).get("damage_per_tick", 0.0)) == 15.0, "25% fire resistance must reduce every fire tick by 25%")
	player.set("fire_resistance", 0.0)
	await process_frame
	var burning_target := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	root.add_child(burning_target)
	burning_target.global_position = player.global_position
	await process_frame
	player.set("active_set_effects", {"auto_fire": true, "auto_fire_damage_ratio": 0.2, "auto_fire_duration": 20.0, "auto_fire_tick_interval": 1.0})
	player.call("_damage_attack_target", burning_target, 100.0, "auto")
	var burning_effects: Dictionary = burning_target.get("damage_over_time_effects")
	var burning_effect: Dictionary = burning_effects["fire"]
	assert(float(burning_effect.get("damage_per_tick", 0.0)) == 1.0, "20% bonus damage over 20 one-second ticks must deal 1% attack damage per tick")
	assert(float(burning_effect.get("time_left", 0.0)) == 20.0, "Castle Flame burning must last 20 seconds")
	burning_target.queue_free()
	player.set("active_set_effects", {})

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
	assert(_item_id(gear["active_attack"]) == "shield" and not player.call("_active_attack_uses_projectile"))
	assert(is_equal_approx(player.get("incoming_damage_reduction"), 0.02))
	assert(float(player.get("max_health")) == base_health + 15.0)
	assert(float(player.get("active_attack_radius")) == base_active_radius)
	assert(player.call("equip_from_backpack", _find_item(player.get("backpack"), "short_sword")))
	assert(float(player.get("active_attack_damage")) == base_active_damage + 5.0)
	assert(float(player.get("active_attack_radius")) == base_active_radius + 5.0)

	var golden_bow_index := _find_item(player.get("backpack"), "golden_bow")
	assert(player.call("equip_from_backpack", golden_bow_index))
	assert(_item_id((player.get("equipment") as Dictionary).get("active_attack")) == "golden_bow")
	assert(_item_id((player.get("backpack") as Array)[golden_bow_index]) == "short_sword")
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

	var inventory_panel := (load("res://scenes/ui/components/inventory/inventory.tscn") as PackedScene).instantiate()
	root.add_child(inventory_panel)
	await process_frame
	inventory_panel.call("update_inventory", player.call("get_inventory_state"))
	inventory_panel.call("update_character_stats", player.call("get_character_stats"))
	var short_sword_index := _find_item(player.get("backpack"), "short_sword")
	var short_sword_instance: Variant = (player.get("backpack") as Array)[short_sword_index]
	var drag_data := {
		"source_kind": "backpack",
		"source_key": short_sword_index,
		"item_instance": short_sword_instance,
	}
	assert(inventory_panel.call("can_accept_item_drop", drag_data, "equipment", "active_attack"))
	assert(not inventory_panel.call("can_accept_item_drop", drag_data, "equipment", "chest"))
	assert(not inventory_panel.call("can_accept_item_drop", drag_data, "sell", "shop"))

	var common_item := {"id": "health_helmet", "upgrade": 0}
	var rare_upgraded_item := {"id": "ebonite_knuckles", "upgrade": 3}
	assert(int(ItemDb.get_sell_price(common_item)) == 10)
	# Base price 10, rare bonus 20 and three upgrade levels at 10 each.
	var price := ItemDb.get_sell_price(rare_upgraded_item)
	assert(price == 60)
	var tooltip: Control = inventory_panel.call("create_item_tooltip", "ebonite_knuckles", rare_upgraded_item)
	assert(tooltip.get_child(0).text.contains("Цена продажи  %d золота" % price))
	tooltip.free()
	var sold_index := _find_item(player.get("backpack"), "short_sword")
	var sale: Dictionary = player.call("sell_backpack_item", sold_index)
	assert(int(sale.get("price", 0)) == 20)
	assert(int(player.get("gold")) == 20)
	assert(not player.call("buy_upgrade_tools"), "Tools cost 100 gold")
	player.set("gold", 100)
	assert(player.call("buy_upgrade_tools"))
	assert(int(player.get("gold")) == 0)
	var starter_player := load("res://scenes/player/player.tscn").instantiate() as Player
	root.add_child(starter_player)
	for slot in ["head", "chest", "hands", "legs", "auto_attack", "active_attack"]:
		for level in range(1, 6):
			assert("worn" not in starter_player.active_set_ids)
			assert(starter_player.add_inventory_item("upgrade_tools"))
			assert(starter_player.upgrade_equipped_item(slot, 0))
	assert("worn" in starter_player.active_set_ids)
	assert(starter_player.max_health == base_health + 120.0)
	assert(starter_player.auto_attack_damage == starter_player.base_auto_attack_damage + 56.0)
	assert(starter_player.active_attack_damage == base_active_damage + 56.0)
	assert(starter_player.current_health == base_health)
	inventory_panel.call("update_inventory", starter_player.get_inventory_state())
	inventory_panel.call("update_character_stats", starter_player.get_character_stats())
	var hidden: String = inventory_panel.call("_build_item_tooltip_text", ItemDb.get_item("rusty_dagger"))
	assert(hidden.contains("Неизвестный бонус за полностью улучшенный комплект"))
	assert(not hidden.contains("+100") and not hidden.contains("+50"))
	assert(starter_player.sell_equipped_item("auto_attack")["price"] == 1)
	assert(starter_player.gold == 1 and starter_player.active_set_ids.is_empty())
	assert(starter_player.max_health == base_health + 20.0)
	assert(starter_player.active_attack_damage == base_active_damage + 6.0)
	assert(starter_player.auto_attack_damage == 0.0)
	starter_player.free()
	print("INVENTORY_EQUIPMENT_OK")
	quit(0)


func _find_item(items: Array, item_id: String) -> int:
	for index in range(items.size()):
		if _item_id(items[index]) == item_id:
			return index
	return -1


func _item_id(item_instance: Variant) -> String:
	return String(item_instance.get("id", "")) if item_instance is Dictionary else String(item_instance)
