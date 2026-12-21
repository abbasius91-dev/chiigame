class_name Orc
extends "res://scenes/enemies/base_enemy.gd"

const WalkCycle := preload("res://scenes/components/walk_cycle/walk_cycle.gd")

@export var enemy_id := "orc"

@export_category("Orc Movement")
@export var move_speed := 68.0
@export var roam_speed := 32.0
@export var roam_time_min := 1.2
@export var roam_time_max := 3.2
@export var detection_radius := 360.0
@export_category("Orc Attack")
@export var attack_radius := 48.0
@export var attack_damage := 2.0
@export var attack_cooldown := 1.15

var attack_cooldown_left := 0.0
var roam_direction := Vector2.ZERO
var roam_time_left := 0.0
var random := RandomNumberGenerator.new()


func _update_walk(motion: Vector2) -> void:
	var sprite := get_node_or_null("OrcSprite") as AnimatedSprite2D
	if sprite == null or is_dead:
		return
	if sprite.animation == &"attack" and sprite.is_playing():
		return
	if absf(motion.x) > 1.0:
		sprite.scale.x = signf(motion.x) * absf(sprite.scale.x)
	match enemy_id:
		"orc", "fat_orc":
			WalkCycle.play(sprite, motion.length(), 12.0, true)
		"hound":
			WalkCycle.play(sprite, motion.length(), 16.0)
		"prison_rat", "rat_swarm":
			WalkCycle.play(sprite, motion.length(), 18.0)
		_:
			WalkCycle.play(sprite, motion.length(), 12.0)


func _ready() -> void:
	super._ready()
	random.randomize()
	_pick_roam_direction()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	attack_cooldown_left = maxf(0.0, attack_cooldown_left - delta)
	if knockback_active:
		return
	if is_dead or not is_instance_valid(player):
		velocity = Vector2.ZERO
		return
	if not uses_default_movement():
		velocity = Vector2.ZERO
		return

	var before := global_position
	var distance := distance_to_player()
	if distance <= attack_radius:
		velocity = Vector2.ZERO
		_attack_player()
	elif distance <= detection_radius:
		var formation_target := get_formation_target(attack_radius * 0.72)
		velocity = global_position.direction_to(formation_target) * move_speed * received_slow_multiplier
		move_and_slide()
	else:
		_roam(delta)
	_update_walk((global_position - before) / maxf(delta, 0.000001))


func uses_default_movement() -> bool:
	return true


func _finish_death() -> void:
	var sprite := get_node_or_null("OrcSprite") as AnimatedSprite2D
	if sprite == null:
		super._finish_death()
		return
	velocity = Vector2.ZERO
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	is_targeted = false
	health_bar.hide()
	name_label.hide()
	queue_redraw()
	sprite.speed_scale = 1.0
	sprite.play(&"death")
	await sprite.animation_finished
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.65)
	fade.tween_callback(queue_free)

func _draw() -> void:
	if has_node("OrcSprite") or has_node("SkeletonVisual"):
		draw_target_highlight()
		return
	_draw_shadow_ellipse(Vector2(0, 12), Vector2(17, 7), Color(0, 0, 0, 0.35))
	draw_circle(Vector2.ZERO, 16.0, Color(0.92, 0.92, 0.88))
	draw_circle(Vector2(-5, -4), 2.5, Color(0.12, 0.12, 0.12))
	draw_circle(Vector2(5, -4), 2.5, Color(0.12, 0.12, 0.12))
	draw_target_highlight()


func _draw_shadow_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(24):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)


func _attack_player() -> void:
	if attack_cooldown_left > 0.0:
		return
	attack_cooldown_left = attack_cooldown
	_play_attack()
	deal_damage_to_player(attack_damage)


func _play_attack() -> void:
	var sprite := get_node_or_null("OrcSprite") as AnimatedSprite2D
	if sprite != null:
		if is_instance_valid(player) and absf(player.global_position.x - global_position.x) > 1.0:
			sprite.scale.x = -absf(sprite.scale.x) if player.global_position.x < global_position.x else absf(sprite.scale.x)
		sprite.play(&"attack")


func _roam(delta: float) -> void:
	roam_time_left -= delta
	if roam_time_left <= 0.0:
		_pick_roam_direction()

	velocity = roam_direction * roam_speed * received_slow_multiplier
	var collision: KinematicCollision2D = move_and_collide(velocity * delta)
	if collision != null:
		_pick_roam_direction()


func _pick_roam_direction() -> void:
	roam_direction = Vector2.from_angle(random.randf_range(0.0, TAU))
	roam_time_left = random.randf_range(roam_time_min, roam_time_max)
