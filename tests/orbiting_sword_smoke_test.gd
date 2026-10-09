extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var player = load("res://scenes/player/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var sword = player.get_node("OrbitingSword")
	sword.set_physics_process(false)
	var enemy = load("res://scenes/enemies/base_enemy.tscn").instantiate()
	enemy.max_health = 1000.0
	root.add_child(enemy)
	enemy.set_physics_process(false)
	# Being inside the old attack circle alone must never deal damage.
	enemy.position = Vector2.ZERO
	player._perform_attack(player.auto_attack_radius, 100.0, Color.WHITE, 0.1, "auto")
	sword._physics_process(0.01)
	assert(enemy.current_health == 1000.0)
	# The blade hits a target on the orbit, and respects per-target cooldown.
	enemy.position = sword.position - Vector2(0, 4)
	player.active_set_effects = {"auto_frost": true, "auto_frost_slow_multiplier": 0.65, "auto_frost_duration": 2.0}
	sword._physics_process(0.001)
	assert(enemy.current_health == 1000.0 - player.auto_attack_damage)
	assert(enemy.received_slow_multiplier == 0.65)
	var after_hit: float = enemy.current_health
	sword._physics_process(0.001)
	assert(enemy.current_health == after_hit)
	# A fast sweep must catch enemies between its start/end positions.
	sword.hit_ready_at.clear()
	sword.orbit_angle = 0.0
	sword.spin_angle = 0.0
	sword.previous_center = Vector2.ZERO
	enemy.position = Vector2(0, player.auto_attack_radius - 4.0)
	sword._physics_process(player.auto_attack_cooldown * 0.5)
	assert(enemy.current_health == after_hit - player.auto_attack_damage)
	# Radius upgrades change orbit immediately, and dead heroes stop damaging.
	player.auto_attack_radius = 180.0
	enemy.position = Vector2(1000, 1000)
	sword._physics_process(0.016)
	assert(is_equal_approx(sword.position.length(), 180.0))
	assert(not is_zero_approx(sword.spin_angle))
	player.is_dead = true
	enemy.position = sword.position
	var before_death: float = enemy.current_health
	sword._physics_process(2.0)
	assert(enemy.current_health == before_death and not sword.visible)
	player.free()
	enemy.free()
	print("ORBITING_SWORD_TESTS_OK: contact only, sweep, cooldown, effects, radius upgrades, death")
	quit()
