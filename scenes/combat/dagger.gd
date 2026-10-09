class_name HomingDagger
extends Area2D

@export var speed := 560.0
@export var damage := 18.0
@export var hit_distance := 18.0
@export var lifetime := 2.0
@export var projectile_texture: Texture2D

var target: Node2D
var source_position := Vector2.ZERO
var poison_on_hit := false
var frost_on_hit := false
var piercing := false
var flight_direction := Vector2.ZERO
var pierced_enemy_ids: Dictionary = {}


func launch(new_target: Node2D) -> void:
	target = new_target
	source_position = global_position
	flight_direction = global_position.direction_to(target.global_position)
	rotation = flight_direction.angle()


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0 or (not piercing and not is_instance_valid(target)):
		queue_free()
		return

	var direction := flight_direction if piercing else global_position.direction_to(target.global_position)
	var previous_position := global_position
	global_position += direction * speed * delta
	rotation = direction.angle()
	if piercing:
		_damage_enemies_crossed(previous_position, global_position)
		return

	if global_position.distance_to(target.global_position) <= hit_distance:
		_hit_enemy(target)
		queue_free()


func _damage_enemies_crossed(from_position: Vector2, to_position: Vector2) -> void:
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D or not enemy.has_method("take_damage"):
			continue
		var enemy_id := enemy.get_instance_id()
		if pierced_enemy_ids.has(enemy_id):
			continue
		var closest_point := Geometry2D.get_closest_point_to_segment((enemy as Node2D).global_position, from_position, to_position)
		if (enemy as Node2D).global_position.distance_to(closest_point) > hit_distance:
			continue
		pierced_enemy_ids[enemy_id] = true
		_hit_enemy(enemy)


func _hit_enemy(enemy: Node) -> void:
	if enemy.has_method("take_damage_from"):
		enemy.call("take_damage_from", damage, source_position)
	else:
		enemy.call("take_damage", damage)
	if poison_on_hit and enemy.has_method("apply_damage_over_time"):
		enemy.call("apply_damage_over_time", "poison", 2.0, 3.0, 1.0)
	if frost_on_hit and enemy.has_method("apply_slow"):
		enemy.call("apply_slow", 0.65, 2.5)


func _draw() -> void:
	if projectile_texture != null:
		draw_texture_rect(projectile_texture, Rect2(-32, -32, 64, 64), false)
		return
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(14, 0),
			Vector2(-6, -4),
			Vector2(-2, 0),
			Vector2(-6, 4),
		]),
		Color(0.78, 0.86, 0.92)
	)
	draw_line(Vector2(-5, 0), Vector2(-12, 0), Color(0.35, 0.22, 0.12), 4.0)
