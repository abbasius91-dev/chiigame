extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func spawn_enemy(position: Vector2) -> BaseEnemy:
	var enemy = load("res://scenes/enemies/types/orc/orc.tscn").instantiate()
	root.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.position = position
	return enemy


func _run() -> void:
	var player = load("res://scenes/player/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	player.get_node("OrbitingSword").set_physics_process(false)
	var sword = player.get_node("MeleeSword")
	sword.set_physics_process(false)
	var front := spawn_enemy(Vector2(45, 0))
	var behind := spawn_enemy(Vector2(-45, 0))
	var far := spawn_enemy(Vector2(100, 0))
	player.facing = Vector2.RIGHT
	player._use_active_attack()
	sword._physics_process(0.1)
	assert(front.current_health == front.max_health, "No damage during windup")
	sword._physics_process(0.2)
	assert(front.current_health == front.max_health - player.active_attack_damage)
	assert(behind.current_health == behind.max_health and far.current_health == far.max_health, "Only the visible blade sweep may hit")
	assert(front.knockback_velocity.x > 0.0 and front.knockback_time > 0.0)
	var health_after_hit := front.current_health
	sword._physics_process(0.05)
	assert(front.current_health == health_after_hit, "One hit per enemy per swing")
	var start_position := front.position
	front._physics_process(0.05)
	assert(front.position.x > start_position.x, "Knockback must move enemies away")
	assert(front.velocity.x > 0.0, "Enemy AI must not override knockback")
	front._physics_process(0.2)
	front._physics_process(0.016)
	assert(not front.knockback_active, "AI must resume after knockback")
	# Facing is fixed for the swing, including vertical attacks.
	sword.start(Vector2.LEFT, player.active_attack_radius, player.active_attack_damage)
	sword._physics_process(0.36)
	assert(behind.current_health == behind.max_health - player.active_attack_damage)
	var above := spawn_enemy(Vector2(0, -45))
	sword.start(Vector2.UP, player.active_attack_radius, player.active_attack_damage)
	sword._physics_process(0.36)
	assert(above.current_health == above.max_health - player.active_attack_damage)
	# Physics collision prevents knockback from crossing walls.
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	var wall_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(10, 200)
	wall_shape.shape = rectangle
	wall.add_child(wall_shape)
	wall.position = Vector2(75, 0)
	root.add_child(wall)
	await physics_frame
	front.position = Vector2(45, 0)
	front.apply_knockback(Vector2.RIGHT, 300.0, 0.18)
	front._physics_process(0.18)
	assert(front.position.x < 60.0, "Knockback must respect walls")
	player.is_dead = true
	sword._physics_process(0.016)
	assert(not sword.visible and not sword.attacking)
	print("MELEE_SWORD_TESTS_OK: windup, directional blade contact, one hit, knockback, AI recovery, walls, death")
	quit()
