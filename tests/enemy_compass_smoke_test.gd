extends SceneTree

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var player := preload("res://scenes/player/player.tscn").instantiate() as Player
	root.add_child(player)
	var orc := preload("res://scenes/enemies/types/orc/orc.tscn").instantiate() as BaseEnemy
	var archer := preload("res://scenes/enemies/types/skeleton_archer/skeleton_archer.tscn").instantiate() as BaseEnemy
	root.add_child(orc)
	root.add_child(archer)
	orc.position = Vector2(900, 0)
	archer.position = Vector2(0, -700)
	var arrow := player.enemy_compass
	# Let the actual player physics clock run with both targets in one direction.
	orc.set_physics_process(false)
	archer.set_physics_process(false)
	var chest := preload("res://scenes/enviroment/chest/chest.tscn").instantiate() as Area2D
	chest.position = Vector2(0, -360)
	root.add_child(chest)
	await physics_frame
	await physics_frame
	assert(player.chest_compass.is_visible_in_tree() and not arrow.visible)
	for tick in range(Engine.physics_ticks_per_second * 20 - 2):
		await physics_frame
	assert(not arrow.visible)
	await physics_frame
	assert(arrow.is_visible_in_tree() and player.chest_compass.is_visible_in_tree())
	assert(player.chest_compass.position.y < arrow.position.y - 24.0)
	player.take_damage(1.0)
	assert(not arrow.visible and player.chest_compass.visible)
	chest.queue_free()
	await physics_frame
	await physics_frame
	assert(not player.chest_compass.visible)
	player.reset_enemy_compass()
	player._update_enemy_compass(19.9)
	assert(not arrow.visible)
	player._update_enemy_compass(0.1)
	assert(arrow.visible and arrow.position.normalized() == Vector2.UP)
	assert(is_equal_approx(arrow.rotation, -PI / 2))
	orc.position = Vector2(-500, 0)
	player._update_enemy_compass(0.1)
	assert(arrow.position.normalized() == Vector2.LEFT)
	orc.apply_damage_over_time("fire", 1.0, 2.0, 1.0)
	orc._update_damage_over_time(1.0)
	assert(arrow.visible)
	player.take_damage(0.0)
	assert(arrow.visible)
	player.take_damage(1.0)
	assert(not arrow.visible and player.time_without_damage == 0.0)
	player._update_enemy_compass(20.0)
	var arrow_shot := preload("res://scenes/combat/arrow.tscn").instantiate() as HomingDagger
	root.add_child(arrow_shot)
	arrow_shot.damage = 1.0
	arrow_shot.launch(archer)
	arrow_shot._hit_enemy(archer)
	assert(not arrow.visible and player.time_without_damage == 0.0)
	player._update_enemy_compass(20.0)
	player.active_set_effects["dash_damage_active"] = true
	player._damage_enemies_crossed_by_dash(player.position, orc.position)
	assert(not arrow.visible and player.time_without_damage == 0.0)
	player._update_enemy_compass(20.0)
	player._hit_with_orbiting_sword(archer)
	assert(not arrow.visible and player.time_without_damage == 0.0)
	player._update_enemy_compass(20.0)
	orc.take_damage(orc.max_health)
	assert(not arrow.visible)
	player._update_enemy_compass(20.0)
	assert(arrow.visible and arrow.position.normalized() == Vector2.UP)
	archer.take_damage(10000.0)
	player._update_enemy_compass(25.0)
	assert(not arrow.visible)
	print("ENEMY_COMPASS_SMOKE_TEST_OK")
	quit()
