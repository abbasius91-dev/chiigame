extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	player.set_physics_process(false)
	player.get_node("OrbitingSword").set_physics_process(false)
	player.get_node("MeleeSword").set_physics_process(false)
	var enemy = load("res://scenes/enemies/types/orc/orc.tscn").instantiate()
	world.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.position = Vector2(35, 0)
	var visual = player.get_node("CharacterSprite")
	var sprite = visual.get_node("Sprite")
	player._use_active_attack()
	assert(sprite.animation == &"sword")
	assert(enemy.current_health == enemy.max_health, "Melee windup must not deal instant circular damage")
	player.get_node("MeleeSword")._physics_process(0.3)
	assert(enemy.current_health < enemy.max_health)
	visual.set_motion(Vector2.LEFT, 220.0, false, false)
	assert(sprite.animation == &"sword", "Movement must preserve attack animation")
	player.equipment["active_attack"] = "bow"
	player.selected_target = enemy
	enemy.position = Vector2(-120, 0)
	var health_before: float = enemy.current_health
	player._use_active_attack()
	assert(sprite.animation == &"bow" and visual.scale.x == -1.0)
	assert(player.pending_arrow_targets.size() == 1)
	for child in world.get_children():
		assert(not child is Area2D, "Arrow must wait for bow release")
	player._use_active_attack()
	assert(player.pending_arrow_targets.size() == 1, "Cooldown must prevent repeated shots")
	await create_timer(0.55).timeout
	assert(player.pending_arrow_targets.is_empty())
	var found_arrow := false
	for child in world.get_children():
		if child is Area2D:
			found_arrow = true
			assert(child.projectile_texture != null)
			assert(child.target == enemy)
	assert(found_arrow, "Bow must release textured arrow")
	await create_timer(0.4).timeout
	assert(enemy.current_health < health_before, "Arrow must damage selected enemy")
	visual.set_motion(Vector2.ZERO, 0.0, false, false)
	assert(sprite.animation == &"idle")
	print("PLAYER_ATTACK_TESTS_OK: melee damage, bow mode, release timing, arrow texture, hit, cooldown, idle")
	quit()
