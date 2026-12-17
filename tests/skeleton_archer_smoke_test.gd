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
	player.position = Vector2(-160, 0)
	var enemy = load("res://scenes/enemies/types/skeleton_archer/skeleton_archer.tscn").instantiate()
	world.add_child(enemy)
	enemy.set_physics_process(false)
	var visual = enemy.get_node("SkeletonVisual")
	var sprite = visual.get_node("Sprite")
	assert(sprite.sprite_frames.get_frame_count(&"idle") == 6)
	assert(sprite.sprite_frames.get_frame_count(&"walk") == 8)
	assert(sprite.sprite_frames.get_frame_count(&"bow") == 9)
	visual.set_motion(Vector2.LEFT, 45.0)
	assert(sprite.animation == &"walk" and visual.scale.x < 0.0)
	visual.set_motion(Vector2.RIGHT, 0.0)
	assert(sprite.animation == &"idle" and visual.scale.x > 0.0)
	enemy._shoot_projectile(false)
	assert(sprite.animation == &"bow" and visual.scale.x < 0.0)
	for child in world.get_children():
		assert(not child is Area2D, "Arrow must wait until string release")
	await create_timer(0.55).timeout
	var arrow: Node2D
	for child in world.get_children():
		if child is Area2D:
			arrow = child
	assert(is_instance_valid(arrow) and arrow.projectile_texture != null)
	assert(arrow.target == player and arrow.direction.x < 0.0)
	var health_before: float = player.current_health
	await create_timer(0.65).timeout
	assert(player.current_health == health_before - enemy.attack_damage)
	visual.set_motion(Vector2.RIGHT, 0.0)
	assert(sprite.animation == &"idle")
	enemy.take_damage(99999.0)
	assert(sprite.animation == &"death")
	for frame in sprite.sprite_frames.get_frame_count(&"death"):
		var texture := sprite.sprite_frames.get_frame_texture(&"death", frame) as AtlasTexture
		assert(texture.region.position != Vector2(300, 600), "Soldier frame in skeleton death")
	enemy._release_arrow()
	for child in world.get_children():
		assert(not child is Area2D, "Dead archer must not shoot")
	print("SKELETON_ARCHER_TESTS_OK: atlas, movement, mirroring, bow release timing, arrow sprite, damage, death")
	quit()
