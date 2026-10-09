extends SceneTree
var deaths := 0
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var player = load("res://scenes/player/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	player.get_node("OrbitingSword").set_physics_process(false)
	var melee = player.get_node("MeleeSword")
	assert(melee.get_child_count() == 0, "J must not add a generated sword sprite")
	var orc = load("res://scenes/enemies/types/skeleton_archer/skeleton_archer.tscn").instantiate()
	root.add_child(orc)
	orc.died.connect(func(_enemy): deaths += 1)
	orc.take_damage(1000.0)
	assert(orc.is_dead and not orc.is_queued_for_deletion())
	assert(orc.get_node("SkeletonVisual/Sprite").animation == &"death")
	assert(not orc.is_in_group("enemies") and orc.collision_layer == 0)
	assert(not orc.get_node("HealthBar").visible)
	orc.take_damage(1000.0)
	assert(deaths == 1)
	await create_timer(0.7).timeout
	assert(is_instance_valid(orc) and orc.modulate.a > 0.0 and orc.modulate.a < 1.0)
	await create_timer(0.6).timeout
	assert(not is_instance_valid(orc))
	print("SKELETON_DEATH_TESTS_OK: death animation, fade, collision removal, single kill, no extra J sprite")
	quit()
