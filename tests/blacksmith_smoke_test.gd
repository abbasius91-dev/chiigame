extends SceneTree

const Blast := preload("res://scenes/enemies/types/blacksmith/forge_blast.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hero := preload("res://scenes/player/player.tscn").instantiate() as Player
	root.add_child(hero)
	var smith := EnemyCatalog.create_enemy("blacksmith")
	smith.position = Vector2(150, 0)
	root.add_child(smith)
	var health := hero.current_health
	smith.apply_knockback(Vector2.RIGHT, 500, 1)
	smith._physics_process(0.81)
	assert(smith.position == Vector2(150, 0))
	var first := root.get_child(-1) as Blast
	assert(first != null and first.global_position == hero.global_position)
	first._physics_process(1.1)
	assert(hero.current_health == health)
	hero.position.x += smith.blast_radius + 1
	first._physics_process(0.11)
	assert(hero.current_health == health)

	smith._physics_process(smith.attack_cooldown)
	var second := root.get_child(-1) as Blast
	assert(second != first and second.global_position == hero.global_position)
	second._physics_process(smith.warning_duration)
	assert(hero.current_health == health - smith.attack_damage)
	second._physics_process(0.1)
	assert(hero.current_health == health - smith.attack_damage)

	smith._physics_process(smith.attack_cooldown)
	var third := root.get_child(-1) as Blast
	smith.take_damage(smith.max_health)
	third._physics_process(third.delay)
	assert(hero.current_health == health - smith.attack_damage)
	await process_frame
	assert(not is_instance_valid(third))
	print("BLACKSMITH_OK")
	quit()
