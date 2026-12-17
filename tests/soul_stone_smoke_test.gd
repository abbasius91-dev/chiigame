extends SceneTree

const ItemDb := preload("res://scenes/items/item_database.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var player: Player = game.player
	var ui = game.room_transition
	assert("soul_stone" in game.item_reward_pools.rare)
	assert(player.add_inventory_item("soul_stone", 2))
	for id: String in ["bow", "ranger_cloak", "ranger_boots"]:
		game._remove_equipment_reward(id)
		var slot: String = ItemDb.get_item(id).slot
		player.equipment[slot] = {"id": id, "upgrade": 5}
	player.equipment.legs.upgrade = 4
	assert(player.absorb_set(0, "ranger").is_empty())
	assert(not player.apply_soul_stone(0, "equipment", "head"))
	player.equipment.legs.upgrade = 5
	player._refresh_equipment_bonuses()
	var damage := player.active_attack_projectile_damage
	var distance := player.active_attack_projectile_range
	var health := player.max_health
	ui.update_inventory(player.get_inventory_state())
	ui.show()
	paused = true
	ui.backpack_grid.get_child(0).pressed.emit()
	var dialog := ui.get_child(-1) as ConfirmationDialog
	assert(dialog != null and dialog.visible)
	dialog.get_cancel_button().pressed.emit()
	await process_frame
	assert(player.equipment.legs.id == "ranger_boots")
	ui.backpack_grid.get_child(0).pressed.emit()
	dialog = ui.get_child(-1) as ConfirmationDialog
	dialog.get_ok_button().pressed.emit()
	await process_frame
	assert(player.equipment.legs == "" and player.equipment.chest == "" and player.equipment.active_attack == "")
	assert(not player.active_set_effects.has("secondary_projectile"))
	assert(ui.backpack_grid.get_child(0).tooltip_text == "Камень следопыта")
	for id: String in ["bow", "ranger_cloak", "ranger_boots"]:
		assert(id in game.item_reward_pools.quality)
	assert(not player.apply_soul_stone(0, "equipment", "legs"))
	ui.item_drop_requested.emit("backpack", 0, "equipment", "head")
	assert(player.backpack[0].is_empty())
	assert(player.active_set_effects.secondary_projectile)
	assert(player.active_attack_projectile_damage == damage)
	assert(player.active_attack_projectile_range == distance)
	assert(player.max_health == health)
	assert(player.unequip_to_backpack_slot("head", 0))
	assert(not player.active_set_effects.has("secondary_projectile"))
	for id: String in ItemDb.get_set_item_ids("prisoner"):
		player.equipment[ItemDb.get_item(id).slot] = {"id": id, "upgrade": 5}
	assert(player.absorb_set(1, "prisoner").size() == 4)
	assert(not player.apply_soul_stone(1, "backpack", 0))
	assert(player.add_inventory_item("rusty_sword"))
	ui.item_drop_requested.emit("backpack", 1, "backpack", 2)
	assert(player.backpack[1].is_empty() and player.backpack[2].souls[0].set_id == "prisoner")
	assert(player.equip_from_backpack(2))
	assert(player.active_set_effects.on_kill_heal >= 5.0)
	assert(player.equip_from_backpack(0))
	assert(player.active_set_effects.secondary_projectile)
	for set_id: String in ItemDb.SET_DEFINITIONS:
		_check_set(player, set_id)
	print("SOUL_STONE_OK")
	quit()


func _check_set(player: Player, set_id: String) -> void:
	assert(ItemDb.SOUL_NAMES.has(set_id))
	for slot: String in player.equipment:
		player.equipment[slot] = ""
	player.equipment.auto_attack = {"id": "rusty_sword", "upgrade": 0}
	for id: String in ItemDb.get_set_item_ids(set_id):
		var slot: String = ItemDb.get_item(id).slot
		if slot == "ring":
			slot = "ring_left"
		player.equipment[slot] = {"id": id, "upgrade": 5}
	var host := "accuracy_ring" if set_id != "duelist" else "range_ring"
	player.equipment.ring_right = {"id": host, "upgrade": 2}
	player.backpack[0] = {"id": "soul_stone", "upgrade": 0}
	player._refresh_equipment_bonuses()
	var before := player.get_character_stats()
	var effects := player.active_set_effects.duplicate()
	var resistances := player.equipment_resistances.duplicate()
	assert(player.absorb_set(0, set_id).size() == ItemDb.get_set_item_ids(set_id).size(), set_id)
	assert(player.apply_soul_stone(0, "equipment", "ring_right"))
	# Auto attacks require a weapon. Account for the replacement sword's own damage.
	if player.equipment.auto_attack.is_empty():
		assert(player.auto_attack_damage == 0.0)
		player.equipment.auto_attack = {"id": "rusty_sword", "upgrade": 0}
		player._refresh_equipment_bonuses()
		before.auto_attack_damage += ItemDb.get_item("rusty_sword").auto_attack_damage
	var after := player.get_character_stats()
	# The weapon determines the attack mode, even when its bonuses are transferred.
	before.erase("active_attack_mode")
	after.erase("active_attack_mode")
	assert(before == after, set_id)
	assert(player.active_set_effects == effects, set_id)
	assert(player.equipment_resistances == resistances, set_id)
