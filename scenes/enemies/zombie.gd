class_name Zombie
extends "res://scenes/enemies/base_enemy.gd"

@export_category("Zombie Movement")
@export var move_speed := 68.0
@export var roam_speed := 32.0
@export var roam_time_min := 1.2
@export var roam_time_max := 3.2
@export var detection_radius := 360.0
@export_category("Zombie Attack")
@export var attack_radius := 48.0
@export var attack_damage := 2.0
@export var attack_cooldown := 1.15

var attack_cooldown_left := 0.0
var roam_direction := Vector2.ZERO
var roam_time_left := 0.0
var random := RandomNumberGenerator.new()
func _ready() -> void:
	super._ready()
	random.randomize()
	_pick_roam_direction()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	attack_cooldown_left = maxf(0.0, attack_cooldown_left - delta)
	if is_dead or not is_instance_valid(player):
		velocity = Vector2.ZERO
		return
	if not uses_default_movement():
		velocity = Vector2.ZERO
		return

	var distance := isometric_distance_to_player()
	if distance <= attack_radius:
		velocity = Vector2.ZERO
		_attack_player()
	elif distance <= detection_radius:
		velocity = global_position.direction_to(player.global_position) * move_speed * received_slow_multiplier
		move_and_collide(velocity * delta)
	else:
		_roam(delta)


func uses_default_movement() -> bool:
	return true

func _draw() -> void:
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
	deal_damage_to_player(attack_damage)


func _roam(delta: float) -> void:
	roam_time_left -= delta
	if roam_time_left <= 0.0:
		_pick_roam_direction()

	velocity = roam_direction * roam_speed * received_slow_multiplier
	var collision: KinematicCollision2D = move_and_collide(velocity * delta)
	if collision != null:
		_pick_roam_direction()


func _pick_roam_direction() -> void:
	var directions: Array[Vector2] = [
		Vector2(1.0, 0.5).normalized(),
		Vector2(-1.0, -0.5).normalized(),
		Vector2(-1.0, 0.5).normalized(),
		Vector2(1.0, -0.5).normalized(),
	]
	roam_direction = directions[random.randi_range(0, directions.size() - 1)]
	roam_time_left = random.randf_range(roam_time_min, roam_time_max)
