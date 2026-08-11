class_name HomingDagger
extends Area2D

@export var speed := 560.0
@export var damage := 18.0
@export var hit_distance := 18.0
@export var lifetime := 2.0

var target: Node2D
var source_position := Vector2.ZERO
var poison_on_hit := false
var frost_on_hit := false


func launch(new_target: Node2D) -> void:
	target = new_target
	source_position = global_position


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0 or not is_instance_valid(target):
		queue_free()
		return

	var direction := global_position.direction_to(target.global_position)
	global_position += direction * speed * delta
	rotation = direction.angle()

	if global_position.distance_to(target.global_position) <= hit_distance:
		if target.has_method("take_damage_from"):
			target.call("take_damage_from", damage, source_position)
		elif target.has_method("take_damage"):
			target.call("take_damage", damage)
		if poison_on_hit and target.has_method("apply_damage_over_time"):
			target.call("apply_damage_over_time", "poison", 2.0, 3.0, 1.0)
		if frost_on_hit and target.has_method("apply_slow"):
			target.call("apply_slow", 0.65, 2.5)
		queue_free()


func _draw() -> void:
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
