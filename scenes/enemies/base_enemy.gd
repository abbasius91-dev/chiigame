class_name BaseEnemy
extends CharacterBody2D

signal died(enemy: Node2D)

@export_category("Enemy Health")
@export var max_health := 45.0
@export_category("Enemy Visibility")
@export var visibility_fade_start := 340.0
@export var visibility_fade_end := 480.0

var current_health := 0.0
var player: Node2D
var is_targeted := false
var is_dead := false
var target_pulse_time := 0.0
var attack_effects: Array[Dictionary] = []
var element_tint := Color.WHITE

@onready var health_bar: ProgressBar = $HealthBar


func _ready() -> void:
	current_health = max_health
	health_bar.max_value = max_health
	health_bar.value = current_health
	player = get_tree().get_first_node_in_group("player") as Node2D


func _physics_process(delta: float) -> void:
	target_pulse_time += delta
	if is_dead or not is_instance_valid(player):
		velocity = Vector2.ZERO
		return

	_update_visibility(isometric_distance_to_player())
	z_index = int(global_position.y)
	if is_targeted:
		queue_redraw()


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


func isometric_distance_to_player() -> float:
	if not is_instance_valid(player):
		return INF
	var offset := player.global_position - global_position
	return Vector2(offset.x, offset.y * 2.0).length()


func draw_target_highlight() -> void:
	if not is_targeted:
		return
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
	modulate = Color(
		brightness * element_tint.r,
		brightness * element_tint.g,
		brightness * element_tint.b,
		visibility_alpha
	)


func add_attack_effect(effect_data: Dictionary) -> void:
	attack_effects.append(effect_data.duplicate(true))


func set_element_tint(color: Color) -> void:
	element_tint = color


func deal_damage_to_player(base_damage: float) -> void:
	if not is_instance_valid(player):
		return
	if player.has_method("receive_enemy_attack"):
		player.call("receive_enemy_attack", base_damage, attack_effects)
