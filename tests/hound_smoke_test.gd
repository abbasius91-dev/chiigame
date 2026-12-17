extends SceneTree


class Target extends Node2D:
	var damage := 0.0

	func receive_enemy_attack(amount: float, _effects: Array, _source: Node) -> void:
		damage += amount


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var target := Target.new()
	target.add_to_group("player")
	root.add_child(target)
	target.position = Vector2(36, 0)
	var dog = preload("res://scenes/enemies/types/hound/hound.tscn").instantiate()
	root.add_child(dog)
	var sprite: AnimatedSprite2D = dog.get_node("OrcSprite")
	dog.set_physics_process(false)
	dog._attack_player()
	assert(sprite.animation == &"attack" and target.damage == 0.0)
	await sprite.animation_finished
	assert(target.damage == dog.attack_damage)
	dog.attack_cooldown_left = 0.0
	dog._attack_player()
	target.position = Vector2(100, 0)
	await sprite.animation_finished
	assert(target.damage == dog.attack_damage, "Moving away must dodge the bite")
	dog.take_damage(1000.0)
	assert(sprite.animation == &"death" and not dog.is_in_group("enemies"))
	assert(dog.collision_layer == 0 and not dog.is_queued_for_deletion())
	await sprite.animation_finished
	await create_timer(0.8).timeout
	assert(not is_instance_valid(dog))
	print("HOUND_SMOKE_TEST_OK")
	quit()
