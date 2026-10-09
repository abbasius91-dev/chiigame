extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var catalog = load("res://scenes/enemies/enemy_catalog.gd").get_enemy_scenes()
	assert(catalog.has("fat_orc") and not catalog.has("fat_zombie"))
	var fat = catalog["fat_orc"].instantiate()
	root.add_child(fat)
	fat.set_physics_process(false)
	assert(fat.enemy_display_name == "Толстый орк")
	assert(fat.scale == Vector2(1.5, 1.5))
	assert(fat.max_health == 100.0 and fat.attack_damage == 3.0 and fat.move_speed == 42.0)
	var sprite = fat.get_node("OrcSprite")
	assert(sprite.sprite_frames.has_animation(&"idle") and sprite.sprite_frames.has_animation(&"walk") and sprite.sprite_frames.has_animation(&"attack"))
	var packs = load("res://scenes/enemy_packs/enemy_pack_catalog.gd").get_pack_scenes()
	for scene in packs.values():
		var pack = scene.instantiate()
		pack.free()
	fat.take_damage(1000.0)
	assert(sprite.animation == &"death" and not fat.is_queued_for_deletion())
	await create_timer(0.7).timeout
	assert(is_instance_valid(fat) and fat.modulate.a > 0.0 and fat.modulate.a < 1.0)
	await create_timer(0.6).timeout
	assert(not is_instance_valid(fat))
	print("FAT_ORC_TESTS_OK: renamed catalog/packs, enlarged Orc sprite, original stats, death and fade")
	quit()
