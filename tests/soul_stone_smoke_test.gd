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
	var ui = game.room_transition.inventory
	assert("soul_stone" in game.item_reward_pools.rare)
	assert(player.add_inventory_item("soul_stone", 2))
	var ranger_items := ["bow", "ranger_cloak", "ranger_boots"]
	for id: String in ranger_items:
		game._remove_equipment_reward(id)
		var slot: String = ItemDb.get_item(id).slot
		player.equipment[slot] = {"id": id, "upgrade": 5}
	assert(ItemDb.get_item("soul_stone").type == "crafting_material")
	assert(not player.apply_soul_stone(0, "equipment", "head"))
	player._refresh_equipment_bonuses()
	var damage := player.active_attack_projectile_damage
	var distance := player.active_attack_projectile_range
	var health := player.max_health
	ui.update_inventory(player.get_inventory_state())
	var before := player.get_inventory_state()
	var drag := {"source_kind": "backpack", "source_key": 0, "item_instance": player.backpack[0]}
	assert(not ui.can_accept_item_drop(drag, "equipment", "head"))
	assert(not ui.can_accept_item_drop(drag, "stats", "character"))
	assert(ui.can_accept_item_drop(drag, "backpack", 2))
	assert(not player.use_backpack_item(0))
	assert(not player.equip_from_backpack(0))
	assert(not player.use_consumable_from_backpack(0))
	ui.backpack_grid.get_child(0).pressed.emit()
	await process_frame
	assert(ui.find_children("*", "ConfirmationDialog", false, false).is_empty())
	assert(player.get_inventory_state() == before)
	assert(player.active_set_effects.secondary_projectile)
	# Existing charged stones retain their bonuses independently of crafting.
	for slot in ["legs", "chest", "active_attack"]:
		player.equipment[slot] = ""
	player.backpack[0] = _charged_stone("ranger", ranger_items)
	player._refresh_equipment_bonuses()
	ui.update_inventory(player.get_inventory_state())
	assert(ui.backpack_grid.get_child(0).tooltip_text == "Камень следопыта")
	assert(not player.apply_soul_stone(0, "equipment", "legs"))
	ui.item_drop_requested.emit("backpack", 0, "equipment", "head")
	assert(player.backpack[0].is_empty())
	assert(player.active_set_effects.secondary_projectile)
	assert(player.active_attack_projectile_damage == damage)
	assert(player.active_attack_projectile_range == distance)
	assert(player.max_health == health)
	assert(player.unequip_to_backpack_slot("head", 0))
	assert(not player.active_set_effects.has("secondary_projectile"))
	player.backpack[1] = _charged_stone("prisoner")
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


func _charged_stone(set_id: String, ids: Array = []) -> Dictionary:
	if ids.is_empty():
		ids = ItemDb.get_set_item_ids(set_id)
	return {"id": "soul_stone", "upgrade": 0, "souls": [{"set_id": set_id, "ids": ids}]}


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
	player.backpack[0] = _charged_stone(set_id)
	player._refresh_equipment_bonuses()
	var before := player.get_character_stats()
	var effects := player.active_set_effects.duplicate()
	var resistances := player.equipment_resistances.duplicate()
	for slot: String in player.equipment:
		var piece: Variant = player.equipment[slot]
		if piece is Dictionary and ItemDb.get_item(piece.id).get("set_id") == set_id:
			player.equipment[slot] = ""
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
