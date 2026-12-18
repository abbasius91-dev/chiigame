extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var enemies = load("res://scenes/enemies/enemy_catalog.gd").get_enemy_scenes()
	assert(enemies.has("orc") and not enemies.has("zombie"))
	for scene in enemies.values():
		var enemy = scene.instantiate()
		root.add_child(enemy)
		enemy.free()
	var packs = load("res://scenes/enemy_packs/enemy_pack_catalog.gd").get_pack_scenes()
	for scene in packs.values():
		var pack = scene.instantiate()
		root.add_child(pack)
		pack.free()
	var orc = enemies["orc"].instantiate()
	root.add_child(orc)
	assert(orc.enemy_display_name == "Орк")
	var sprite = orc.get_node("OrcSprite")
	orc.velocity = Vector2.LEFT * 68.0
	orc._process(0.016)
	assert(sprite.animation == &"walk" and sprite.scale.x < 0.0)
	orc.velocity = Vector2.ZERO
	orc._process(0.016)
	assert(sprite.animation == &"idle")
	orc._attack_player()
	assert(sprite.animation == &"attack")
	orc.free()
	print("ORC_TESTS_OK: enemy catalog, all packs, idle, walk, mirror, attack")
	quit()
