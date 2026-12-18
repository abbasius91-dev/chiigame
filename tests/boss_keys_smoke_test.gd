extends SceneTree

const KEYS := {
	"jailer": "jailer_key",
	"blacksmith": "blacksmith_key",
	"elder_necromancer": "necromancer_key",
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = preload("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var player: Player = game.player
	var pools := ItemDatabase.create_reward_pools()
	for boss_id: String in KEYS:
		var id: String = KEYS[boss_id]
		assert(ItemDatabase.is_quest_item(id))
		for pool in pools.values():
			assert(id not in pool)
		var boss: BaseEnemy = EnemyCatalog.create_enemy(boss_id)
		game.add_child(boss)
		var bag := boss.create_loot_bag()
		assert(bag != null)
		game.active_room.add_child(bag)
		var key := {"id": id, "upgrade": 0}
		assert(bag.items.count(key) == 1)
		var loot = game.LOOT_MODULE.instantiate()
		loot.bag = bag
		game.interaction.open(loot, player)
		var index := bag.items.find(key)
		loot._take(index)
		assert(bag.items[index].is_empty() and player.get_item_count(id) == 1)
		var slot := player.backpack.find(key)
		assert(not player.use_backpack_item(slot))
		assert(not player.add_inventory_item(id))
		assert(player.sell_backpack_item(slot).is_empty())
		var drag := {"source_kind": "backpack", "source_key": slot, "item_instance": key}
		assert(not game.room_transition.inventory.can_accept_item_drop(drag, "sell", "shop"))
		loot.transfer(drag, "external", index)
		assert(bag.items[index].is_empty())
		var potion := {"id": "healing_potion", "upgrade": 0}
		bag.items[index] = potion
		loot.transfer({"source_kind": "external", "source_key": index, "item_instance": potion}, "backpack", slot)
		assert(player.backpack[slot] == key and bag.items[index] == potion)
		game.interaction.close()
		var again := boss.create_loot_bag()
		if again:
			assert(key not in again.items)
			again.free()
		boss.queue_free()
	print("BOSS_KEYS_OK")
	quit()
