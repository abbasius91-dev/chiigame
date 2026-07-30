class_name Zombie
extends CharacterBody2D

signal died(enemy: Node2D)

@export var max_health := 45.0
@export var move_speed := 68.0
@export var roam_speed := 32.0
@export var roam_time_min := 1.2
@export var roam_time_max := 3.2
@export var detection_radius := 360.0
@export var visibility_fade_start := 340.0
@export var visibility_fade_end := 480.0
@export var attack_radius := 48.0
@export var attack_damage := 7.0
@export var attack_cooldown := 1.15

var current_health := 0.0
var attack_cooldown_left := 0.0
var player: Node2D
var is_targeted := false
var is_dead := false
var roam_direction := Vector2.ZERO
var roam_time_left := 0.0
var random := RandomNumberGenerator.new()
var target_pulse_time := 0.0

@onready var health_bar: ProgressBar = $HealthBar


func _ready() -> void:
	current_health = max_health
	health_bar.max_value = max_health
	health_bar.value = current_health
	player = get_tree().get_first_node_in_group("player") as Node2D
	random.randomize()
	_pick_roam_direction()


func _physics_process(delta: float) -> void:
	attack_cooldown_left = maxf(0.0, attack_cooldown_left - delta)
	target_pulse_time += delta
	if is_dead or not is_instance_valid(player):
		velocity = Vector2.ZERO
		return

	var distance := _isometric_distance_to_player()
	_update_visibility(distance)
	if distance <= attack_radius:
		velocity = Vector2.ZERO
		_attack_player()
	elif distance <= detection_radius:
		velocity = global_position.direction_to(player.global_position) * move_speed
		move_and_collide(velocity * delta)
	else:
		_roam(delta)

	z_index = int(global_position.y)
	if is_targeted:
		queue_redraw()


func _update_visibility(distance: float) -> void:
	if distance >= visibility_fade_end:
		visible = false
		return

	visible = true
	var visibility_alpha: float = 1.0 - smoothstep(
		visibility_fade_start,
		visibility_fade_end,
		distance
	)
	var closeness := 1.0 - clampf(distance / visibility_fade_end, 0.0, 1.0)
	var brightness := lerpf(0.32, 1.15, closeness)
	if is_targeted:
		brightness += 0.15
	modulate = Color(brightness, brightness, brightness, visibility_alpha)


func _draw() -> void:
	_draw_shadow_ellipse(Vector2(0, 12), Vector2(17, 7), Color(0, 0, 0, 0.35))
	draw_circle(Vector2.ZERO, 16.0, Color(0.92, 0.92, 0.88))
	draw_circle(Vector2(-5, -4), 2.5, Color(0.12, 0.12, 0.12))
	draw_circle(Vector2(5, -4), 2.5, Color(0.12, 0.12, 0.12))
	if is_targeted:
		var pulse := sin(target_pulse_time * 5.5) * 2.5
		var points := PackedVector2Array()
		for index in range(33):
			var angle := TAU * float(index) / 32.0
			points.append(Vector2(cos(angle) * (28.0 + pulse), sin(angle) * (14.0 + pulse * 0.5)))
		draw_polyline(points, Color(1.0, 0.76, 0.08), 5.0, true)
		draw_polyline(points, Color(1.0, 0.95, 0.52), 2.0, true)
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(0, -50 - pulse),
				Vector2(8, -42 - pulse),
				Vector2(0, -34 - pulse),
				Vector2(-8, -42 - pulse),
			]),
			Color(1.0, 0.72, 0.05)
		)


func _draw_shadow_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(24):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)


func _isometric_distance_to_player() -> float:
	var offset := player.global_position - global_position
	return Vector2(offset.x, offset.y * 2.0).length()


func _attack_player() -> void:
	if attack_cooldown_left > 0.0:
		return
	attack_cooldown_left = attack_cooldown
	if player.has_method("take_damage"):
		player.call("take_damage", attack_damage)


func _roam(delta: float) -> void:
	roam_time_left -= delta
	if roam_time_left <= 0.0:
		_pick_roam_direction()

	velocity = roam_direction * roam_speed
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


func take_damage(amount: float) -> void:
	if is_dead:
		return
	current_health = maxf(0.0, current_health - amount)
	health_bar.value = current_health
	if current_health <= 0.0:
		is_dead = true
		remove_from_group("enemies")
		died.emit(self)
		queue_free()


func set_targeted(value: bool) -> void:
	is_targeted = value
	queue_redraw()
