extends SceneTree

const ItemDb := preload("res://scenes/items/item_database.gd")
const ItemIcons := preload("res://scenes/ui/components/item_icons/item_icons.gd")
const EnemyDb := preload("res://scenes/enemies/enemy_catalog.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	await process_frame

	var item_scenes: Dictionary = ItemDb.get_item_scenes()
	assert(item_scenes.size() == 90, "Every item must have its own scene")
	var gold := ItemIcons.get_icon("gold_reward")
	var icon_regions := [[gold.atlas, gold.region]]
	for item_id: String in item_scenes:
		var icon := ItemIcons.get_icon(item_id)
		assert(Rect2(Vector2.ZERO, icon.atlas.get_size()).encloses(icon.region))
		assert([icon.atlas, icon.region] not in icon_regions, "Duplicate icon for %s" % item_id)
		icon_regions.append([icon.atlas, icon.region])
		var item := ItemDb.get_item(item_id)
		assert(not item.is_empty(), "Catalog item must resolve: %s" % item_id)
		assert(not String(item.get("name", "")).is_empty())
		if item.get("set_id") == "worn":
			assert(ItemDb.can_upgrade(item_id, 0) and item_id not in ItemDb.create_reward_pools()["common"])
			assert(ItemDb.get_sell_price(item_id) == 1)
			assert(ItemDb.get_sell_price({"id": item_id, "upgrade": 5}) == 1)
		elif String(item.get("type", "")) == "equipment":
			assert(not (item.get("upgrade_bonuses", {}) as Dictionary).is_empty(), "Upgradeable equipment must define upgrade balance: %s" % item_id)

	var active_item_ids := ["dull_knife", "short_sword", "ebonite_knuckles", "fang_blade", "throwing_dagger", "bow", "frost_bow", "golden_bow"]
	for item_id: String in active_item_ids:
		var item := ItemDb.get_item(item_id)
		assert(String(item.get("slot", "")) == "active_attack", "Active attack progression item must use the active slot: %s" % item_id)
	for item_id: String in ["accuracy_ring", "duelist_gloves", "duelist_sword", "alchemist_gloves", "fang_gloves", "flame_blade", "flame_amulet", "heat_ring", "onslaught_necklace", "serpent_amulet", "toxin_ring"]:
		var item := ItemDb.get_item(item_id)
		assert(float(item.get("active_attack_damage", 0.0)) == 0.0, "Migrated item must not improve active attack damage: %s" % item_id)
		assert(float(item.get("auto_attack_damage", 0.0)) > 0.0, "Migrated item must improve auto attack damage: %s" % item_id)

	for prisoner_item_id: String in ["health_helmet", "health_gloves", "health_boots"]:
		var prisoner_item := ItemDb.get_item(prisoner_item_id)
		assert(String(prisoner_item.get("rarity", "")) == "common", "%s must be a common set item" % prisoner_item_id)
		assert(float(prisoner_item.get("max_health", 0.0)) == 5.0, "%s must grant +5 set health in addition to the universal equipment bonus" % prisoner_item_id)
		assert(float((prisoner_item.get("upgrade_bonuses", {}) as Dictionary).get("max_health", 0.0)) == 5.0, "%s must gain +5 set health per upgrade" % prisoner_item_id)
	var prisoner_armor := ItemDb.get_item("health_armor")
	assert(String(prisoner_armor.get("rarity", "")) == "rare", "Prisoner chest armor must be rare")
	assert(float(prisoner_armor.get("max_health", 0.0)) == 10.0, "Prisoner chest armor must grant +10 base set health")
	assert(float((prisoner_armor.get("upgrade_bonuses", {}) as Dictionary).get("max_health", 0.0)) == 5.0, "Prisoner chest armor must gain +5 set health per upgrade")

	for ice_guard_item_id: String in ["winter_amulet", "frost_ring", "ice_hammer", "frost_bow"]:
		var ice_guard_item := ItemDb.get_item(ice_guard_item_id)
		assert(float(ice_guard_item.get("frost_resistance", 0.0)) == 0.01, "%s must grant 1%% base frost resistance" % ice_guard_item_id)
		assert(float((ice_guard_item.get("upgrade_bonuses", {}) as Dictionary).get("frost_resistance", 0.0)) == 0.01, "%s must gain 1%% frost resistance per upgrade" % ice_guard_item_id)

	for castle_flame_item_id: String in ["flame_amulet", "flame_blade", "heat_ring"]:
		var castle_flame_item := ItemDb.get_item(castle_flame_item_id)
		assert(float(castle_flame_item.get("fire_resistance", 0.0)) == 0.01, "%s must grant 1%% base fire resistance" % castle_flame_item_id)
		assert(float((castle_flame_item.get("upgrade_bonuses", {}) as Dictionary).get("fire_resistance", 0.0)) == 0.01, "%s must gain 1%% fire resistance per upgrade" % castle_flame_item_id)

	var expected_set_sizes := {
		"prisoner": 4, "shadow_runner": 4, "duelist": 3, "titan": 3,
		"ranger": 5, "castle_flame": 3, "ice_guard": 4, "plague_doctor": 3,
		"poison_fang": 3, "gate_guard": 4, "messenger": 3, "night_hunter": 5,
	}
	var actual_set_sizes := {}
	var all_item_ids: Array[String] = []
	all_item_ids.append_array(item_scenes.keys())
	for item_id: String in all_item_ids:
		var item := ItemDb.get_item(item_id)
		var set_id := String(item.get("set_id", ""))
		if set_id not in ["prisoner", "worn"]:
			assert(is_zero_approx(float(item.get("max_health", 0.0))), "Only prisoner equipment may grant max health: %s" % item_id)
			assert(is_zero_approx(float((item.get("upgrade_bonuses", {}) as Dictionary).get("max_health", 0.0))), "Only prisoner equipment upgrades may grant max health: %s" % item_id)
		if not set_id.is_empty():
			actual_set_sizes[set_id] = int(actual_set_sizes.get(set_id, 0)) + 1
	assert(actual_set_sizes.get("worn") == 6)
	for set_id: String in expected_set_sizes:
		assert(int(actual_set_sizes.get(set_id, 0)) == int(expected_set_sizes[set_id]), "Set membership must match the spreadsheet: %s" % set_id)
		var set_definition: Dictionary = ItemDb.SET_DEFINITIONS[set_id]
		var set_tiers: Dictionary = set_definition.get("tiers", {})
		var full_count := int(set_definition.get("full_count", 0))
		assert(set_tiers.size() == 1 and set_tiers.has(full_count), "A set bonus must exist only at the full-set threshold: %s" % set_id)
	assert(bool((ItemDb.SET_DEFINITIONS["shadow_runner"]["tiers"][4] as Dictionary).get("dash_damage_active", false)), "Full Shadow Runner set must enable dash damage")
	assert(not (ItemDb.SET_DEFINITIONS["ice_guard"]["tiers"][3] as Dictionary).has("resistance"), "Full Ice Guard set must not grant frost immunity")
	assert(not (ItemDb.SET_DEFINITIONS["castle_flame"]["tiers"][3] as Dictionary).has("resistance"), "Full Castle Flame set must not grant fire immunity")
	var castle_flame_bonus: Dictionary = ItemDb.SET_DEFINITIONS["castle_flame"]["tiers"][3]
	assert(float(castle_flame_bonus.get("auto_fire_damage_ratio", 0.0)) == 0.2)
	assert(float(castle_flame_bonus.get("auto_fire_duration", 0.0)) == 20.0)
	var ice_guard_bonus: Dictionary = ItemDb.SET_DEFINITIONS["ice_guard"]["tiers"][3]
	assert(float(ice_guard_bonus.get("auto_frost_slow_multiplier", 0.0)) == 0.65)
	assert(float(ice_guard_bonus.get("auto_frost_duration", 0.0)) == 2.0)
	assert(bool((ItemDb.SET_DEFINITIONS["night_hunter"]["tiers"][4] as Dictionary).get("projectile_pierce", false)), "Full Night Hunter set must make projectiles pierce enemies")
	assert(bool((ItemDb.SET_DEFINITIONS["ranger"]["tiers"][3] as Dictionary).get("secondary_projectile", false)), "Full Ranger set must launch a second projectile at a nearby target")
	var guard_armor := ItemDb.get_item("guard_armor")
	assert(float(guard_armor.get("incoming_damage_reduction", 0.0)) == 0.02, "Guard armor must reduce incoming damage by 2%")
	assert(float((guard_armor.get("upgrade_bonuses", {}) as Dictionary).get("incoming_damage_reduction", 0.0)) == 0.02, "Guard armor must gain 2% damage reduction per upgrade")
	var protection_ring := ItemDb.get_item("protection_ring")
	assert(float(protection_ring.get("incoming_damage_reduction", 0.0)) == 0.02, "Protection ring must reduce all incoming damage by 2%")
	assert(float((protection_ring.get("upgrade_bonuses", {}) as Dictionary).get("incoming_damage_reduction", 0.0)) == 0.02, "Protection ring must gain 2% damage reduction per upgrade")
	assert(is_zero_approx(float(protection_ring.get("dash_cooldown_reduction", 0.0))), "Protection ring must no longer reduce dash cooldown")
	var guard_helmet := ItemDb.get_item("guard_helmet")
	assert(String(guard_helmet.get("rarity", "")) == "rare", "Guard helmet must be rare")
	assert(float(guard_helmet.get("incoming_damage_reduction", 0.0)) == 0.02, "Guard helmet must reduce all incoming damage by 2%")
	assert(float((guard_helmet.get("upgrade_bonuses", {}) as Dictionary).get("incoming_damage_reduction", 0.0)) == 0.02, "Guard helmet must gain 2% damage reduction per upgrade")
	assert(float(guard_helmet.get("vision_radius", 0.0)) == 20.0, "Guard helmet must grant +20 vision radius")
	assert(float((guard_helmet.get("upgrade_bonuses", {}) as Dictionary).get("vision_radius", 0.0)) == 20.0, "Guard helmet must gain +20 vision radius per upgrade")
	var guard_shield := ItemDb.get_item("shield")
	assert(float(guard_shield.get("incoming_damage_reduction", 0.0)) == 0.02, "Guard shield must reduce incoming damage by 2%")
	assert(float((guard_shield.get("upgrade_bonuses", {}) as Dictionary).get("incoming_damage_reduction", 0.0)) == 0.02, "Guard shield must gain 2% damage reduction per upgrade")
	assert(float((ItemDb.SET_DEFINITIONS["gate_guard"]["tiers"][4] as Dictionary).get("damage_reflection_ratio", 0.0)) == 0.3, "Full Gate Guard set must reflect 30% of direct enemy attack damage")
	assert(float((ItemDb.SET_DEFINITIONS["plague_doctor"]["tiers"][3] as Dictionary).get("combat_health_regen", 0.0)) == 1.0, "Full Plague Doctor set must regenerate 1 HP per second during combat")
	var poison_fang_bonus: Dictionary = ItemDb.SET_DEFINITIONS["poison_fang"]["tiers"][3]
	assert(float(poison_fang_bonus.get("auto_poison_damage_ratio", 0.0)) == 0.5)
	assert(float(poison_fang_bonus.get("auto_poison_duration", 0.0)) == 10.0)

	for consumable_id: String in [
		"healing_potion", "fire_resistance_potion", "poison_resistance_potion", "frost_resistance_potion",
		"active_attack_potion", "auto_attack_potion", "active_attack_projectile_potion", "speed_potion",
		"dash_potion", "greater_healing_potion", "endurance_elixir", "light_elixir",
		"sharpening_stone", "throwing_poison", "fire_oil", "upgrade_tools",
	]:
		assert(not ItemDb.get_item(consumable_id).is_empty(), "Spreadsheet consumable must exist: %s" % consumable_id)

	var base_auto := float(player.get("base_auto_attack_damage"))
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

	assert(EnemyDb.get_enemy_ids().size() == 23, "Every enemy must be in the catalog")
	assert(EnemyDb.get_enemy_scenes().size() == 23, "Every enemy must have its own registered scene")
	var stone_chances := {"necromancer": [2.0], "elder_necromancer": [20.0]}
	for enemy_id: String in EnemyDb.get_enemy_ids():
		var enemy := EnemyDb.create_enemy(enemy_id)
		assert(enemy != null)
		var rich_drop := enemy_id in ["jailer", "elder_necromancer"]
		assert(enemy.gold_drop_chance == (100.0 if rich_drop else 1.0), enemy_id)
		assert(enemy.gold_min == (10 if rich_drop else 1), enemy_id)
		assert(enemy.gold_max == (100 if rich_drop else 10), enemy_id)
		if rich_drop:
			assert(not enemy.spawn_chest)
			var bag = enemy.create_loot_bag()
			var coins := 0
			for item in bag.items:
				if item.get("id") == ItemDb.GOLD_REWARD_ID:
					assert(item.amount >= 10 and item.amount <= 100)
					coins += 1
			assert(coins == 1)
			bag.free()
		var drops := {"soul_stone": [], "healing_potion": [], "sharpening_stone": []}
		for entry: EnemyLootEntry in enemy.loot_items:
			if entry and entry.item:
				var id: Variant = item_scenes.find_key(entry.item)
				if drops.has(id):
					drops[id].append(entry.chance)
		assert(drops.soul_stone == stone_chances.get(enemy_id, []), enemy_id)
		assert(drops.healing_potion == [1.0] and drops.sharpening_stone == [1.0], enemy_id)
		root.add_child(enemy)
		await process_frame
		var expected_name := String(enemy.get("enemy_display_name"))
		assert(not expected_name.is_empty())
		var label := enemy.get_node("NameLabel") as Label
		assert(label.text == expected_name)
		enemy.queue_free()
		await process_frame

	print("CONTENT_CATALOG_OK")
	quit(0)


func _find_item(items: Array, item_id: String) -> int:
	for index in range(items.size()):
		var item: Variant = items[index]
		if item is Dictionary and String(item.get("id", "")) == item_id:
			return index
	return -1
