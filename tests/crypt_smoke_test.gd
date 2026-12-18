extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.player.process_mode = Node.PROCESS_MODE_DISABLED
	game.pending_door_offer = {"enemy_pack_id": "dungeon_spears"}
	game._change_room("crypt")
	var room: BaseRoom = game.active_room
	assert(room.biome == "dungeon" and room.enemy_pack_count == 1)
	assert(room.get_node("DungeonStone/Floor").get_used_cells().size() == 14 * 14)
	assert(room.get_node("RoomEnemies").get_child_count() == 3)
	var boss = room.get_node("RoomEnemies/ElderNecromancer")
	var mage = room.get_node("RoomEnemies/Necromancer1")
	var other = room.get_node("RoomEnemies/Necromancer2")
	assert(boss.spawn_chest and not mage.spawn_chest and not other.spawn_chest)
	assert(boss.max_health == 2 * mage.max_health)
	assert(boss.attack_damage == 2 * mage.attack_damage)
	assert(boss.sprite.scale == 2 * mage.sprite.scale)
	var initial := room.remaining_enemies
	assert(room.enemy_pack_id == "dungeon_spears")
	var spear = room.get_node("Enemies").find_child("SkeletonSpearman01", true, false)
	var orc = load("res://scenes/enemies/types/orc/orc.tscn").instantiate()
	assert(spear.max_health == orc.max_health and spear.move_speed == orc.move_speed)
	assert(spear.attack_radius > orc.attack_radius and spear.attack_damage > orc.attack_damage)
	orc.free()
	for action in [&"idle", &"walk", &"attack", &"death"]:
		assert(spear.get_node("OrcSprite").sprite_frames.has_animation(action))
		assert(mage.sprite.sprite_frames.has_animation(action))
	game.player.global_position = room.to_global(Vector2(0, -120))
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	for caster in [boss, mage, other]:
		caster.random.seed = 42
		caster._process_special_ranged(0.1)
		assert(caster.sprite.animation == &"attack")
		assert(caster.summons.is_empty())
	var special := EnemyLootEntry.new()
	special.item = preload("res://scenes/items/quality/upgrade_tools.tscn")
	special.chance = 100.0
	other.additional_loot_items.append(special)
	assert(not mage.additional_loot_items.has(special))
	assert(not other.loot_items.has(special))
	var bags_before := get_nodes_in_group("loot_bags").size()
	other.take_damage(9999)
	var bags := get_nodes_in_group("loot_bags")
	assert(bags.size() == bags_before + 1)
	assert(bags.back().items.has({"id": "upgrade_tools", "upgrade": 0}))
	assert(other.sprite.animation == &"death")
	await create_timer(0.95).timeout
	assert(not is_instance_valid(other))
	assert(boss.summons.size() == 2 and mage.summons.size() == 1)
	assert(room.remaining_enemies == initial + 2)
	for wave in range(3):
		for caster in [boss, mage]:
			caster._process_special_ranged(5.0)
			caster.sprite.frame = 5
			caster.sprite.stop()
	assert(boss.summons.size() == 8 and mage.summons.size() == 4)
	for caster in [boss, mage]:
		var expected := RandomNumberGenerator.new()
		expected.seed = 42
		for unit in caster.summons:
			var expected_id := "skeleton_archer" if expected.randi_range(0, 1) == 0 else "skeleton_spearman"
			assert(unit.enemy_id == expected_id)
		caster._process_special_ranged(5.0)
		assert(caster.sprite.animation != &"attack")
	var initial_chests := get_nodes_in_group("chests").size()
	var last = boss.summons[0]
	for enemy in get_nodes_in_group("enemies"):
		if enemy != last:
			enemy.take_damage(99999)
	assert(room.remaining_enemies == 1)
	assert(room.get_room_exits().size() == 2)
	for door in room.get_room_exits():
		assert(not door.is_open)
	last.take_damage(99999)
	for door in room.get_room_exits():
		assert(door.is_open)
	await process_frame
	assert(get_nodes_in_group("chests").size() == initial_chests + 1)
	print("CRYPT_OK")
	quit()
