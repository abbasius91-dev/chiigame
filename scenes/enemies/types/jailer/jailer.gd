extends "res://scenes/enemies/catalog_enemy.gd"

@export var guard_post := false

@onready var jailer_visual: Node2D = $JailerVisual
@onready var jailer_sprite: AnimatedSprite2D = $JailerVisual/Sprite


func _ready() -> void:
	super._ready()
	jailer_sprite.frame_changed.connect(_on_net_frame_changed)


func _physics_process(delta: float) -> void:
	var before := global_position
	super._physics_process(delta)
	if is_dead or jailer_sprite.animation == &"net_throw" and jailer_sprite.is_playing():
		return
	var motion := global_position - before
	if absf(velocity.x) > 1.0:
		jailer_visual.scale.x = -1.0 if velocity.x < 0.0 else 1.0
	var action: StringName = &"walk" if motion.length_squared() > 0.0001 else &"idle"
	if jailer_sprite.animation != action or not jailer_sprite.is_playing():
		jailer_sprite.play(action)


func _process_special_ranged(delta: float) -> void:
	if jailer_sprite.animation == &"net_throw" and jailer_sprite.is_playing():
		velocity = Vector2.ZERO
		return
	super._process_special_ranged(delta)


func _roam(delta: float) -> void:
	if guard_post:
		velocity = Vector2.ZERO
		return
	super._roam(delta)


func _shoot_projectile(_is_net: bool) -> void:
	if is_dead or not is_instance_valid(player):
		return
	if absf(player.global_position.x - global_position.x) > 1.0:
		jailer_visual.scale.x = -1.0 if player.global_position.x < global_position.x else 1.0
	jailer_sprite.stop()
	jailer_sprite.play(&"net_throw")


func _on_net_frame_changed() -> void:
	if jailer_sprite.animation == &"net_throw" and jailer_sprite.frame == 6 and not is_dead and is_instance_valid(player):
		super._shoot_projectile(true)


func _projectile_origin() -> Vector2:
	# Hand position relative to the sprite centre on the release frame.
	return jailer_sprite.to_global(Vector2(11, -7))


func _draw() -> void:
	draw_target_highlight()


func _finish_death() -> void:
	velocity = Vector2.ZERO
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	is_targeted = false
	health_bar.hide()
	name_label.hide()
	queue_redraw()
	jailer_sprite.speed_scale = 1.0
	jailer_sprite.play(&"death")
	await jailer_sprite.animation_finished
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.65)
	fade.tween_callback(queue_free)
