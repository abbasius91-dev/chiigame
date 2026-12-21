extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hero: Player = preload("res://scenes/player/player.tscn").instantiate()
	root.add_child(hero)
	hero.set_physics_process(false)
	hero.get_node("OrbitingSword").set_physics_process(false)
	hero.position = Vector2(180, 0)
	var boss = EnemyCatalog.create_enemy("warden")
	root.add_child(boss)
	boss.set_physics_process(false)
	assert(boss.player == hero and boss.current_health == 1200.0)
	var hp := hero.current_health
	boss._warn(boss.Attack.EXECUTE)
	hero.position.y = 90
	boss._physics_process(1.0)
	assert(hero.current_health == hp)
	hero.position.y = 0
	boss._warn(boss.Attack.CHAINS)
	boss._physics_process(1.0)
	assert(boss.state == boss.State.PULL and hero.current_health < hp)
	boss._physics_process(0.1)
	assert(hero.position.x < 180)
	boss.take_damage(9000)
	assert(boss.current_health == 600 and boss.state == boss.State.TRANSFORM)
	boss.take_damage(10000, false)
	assert(not boss.is_dead and boss.current_health == 600)
	for i in 241:
		boss._physics_process(1.0 / 60)
	assert(boss.burning and boss.hazards.rings.size() == 1)
	boss._warn(boss.Attack.EXECUTE)
	assert(boss.lanes().size() == 3)
	hero.dash_time_left = 1.0
	for i in 170:
		boss._physics_process(1.0 / 60)
	assert(boss.combo == 3)
	boss._warn(boss.Attack.SWEEP)
	boss._strike()
	assert(boss.state == boss.State.SPIN and boss.timer == 3.0)
	boss.combo = 0
	boss._warn(boss.Attack.RAM)
	boss._strike()
	boss.timer = 0
	boss._charge(0.001)
	assert(boss.combo == 1 and boss.state == boss.State.WINDUP)
	boss._strike()
	assert(boss.state == boss.State.CHARGE)
	boss.hazards.clear()
	boss.combo = 0
	boss._warn(boss.Attack.ERUPTION)
	for i in 175:
		boss._physics_process(1.0 / 60)
	assert(boss.combo == 5 and boss.hazards.pools.size() > 0)
	boss.hazards.clear()
	hero.dash_time_left = 0
	hp = hero.current_health
	boss.hazards.mark(hero.global_position)
	boss.hazards.tick(0.95)
	assert(hero.current_health == hp)
	boss.hazards.tick(0.1)
	assert(hero.current_health == hp - boss.attack_damage)
	boss.take_damage(430)
	boss._choose()
	assert(boss.attack == boss.Attack.VERDICT and boss.verdict_used)
	boss._choose()
	assert(boss.attack != boss.Attack.VERDICT)
	var bag = boss.create_loot_bag()
	var loot := []
	for item in bag.items:
		loot.append(item.get("id"))
	assert(loot.count("warden_skull") == 1 and loot.count("warden_axe") == 1)
	bag.free()
	boss.take_damage(9999)
	assert(boss.is_dead)
	await process_frame
	assert("warden_axe" not in ItemDatabase.create_reward_pools().epic)
	assert(hero.auto_attack_damage == 33)
	assert(hero.add_inventory_item("warden_axe"))
	assert(hero.equip_from_backpack(hero.backpack.find({"id": "warden_axe", "upgrade": 0})))
	var enemy = preload("res://scenes/enemies/base_enemy.tscn").instantiate()
	enemy.max_health = 1000
	root.add_child(enemy)
	enemy.set_physics_process(false)
	for level in 6:
		assert(hero.auto_attack_damage == 40 + level * 8)
		hero._hit_with_orbiting_sword(enemy)
		assert(enemy.damage_over_time_effects.has("fire") and enemy.has_node("AxeFlames"))
		if level < 5:
			assert(get_nodes_in_group("warden_fire").is_empty())
			hero.backpack[1] = {"id": "upgrade_tools", "upgrade": 0}
			assert(hero.upgrade_equipped_item("auto_attack", 1))
	var field = get_first_node_in_group("warden_fire")
	assert(field != null)
	field.set_physics_process(false)
	var before: float = enemy.current_health
	hero.position = enemy.position
	hp = hero.current_health
	field._physics_process(0.5)
	assert(enemy.current_health == before - 5 and hero.current_health == hp)
	enemy.position.x += 100
	field._physics_process(2.5)
	assert(enemy.current_health == before - 5 and field.is_queued_for_deletion())
	enemy._update_damage_over_time(1.0)
	assert(enemy.current_health == before - 8)
	print("WARDEN_OK")
	quit()
