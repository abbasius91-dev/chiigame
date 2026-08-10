extends Area2D

var direction := Vector2.RIGHT
var speed := 260.0
var damage := 0.0
var is_net := false
var target: Node2D
var life_time := 4.0


func launch(new_target: Node2D, new_damage: float, net_projectile: bool) -> void:
	target = new_target
	damage = new_damage
	is_net = net_projectile
	direction = global_position.direction_to(target.global_position)
	queue_redraw()


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	life_time -= delta
	if life_time <= 0.0:
		queue_free()
		return
	if not is_instance_valid(target):
		return
	if global_position.distance_to(target.global_position) <= 22.0:
		if float(target.get("dash_time_left")) > 0.0:
			queue_free()
			return
		if is_net:
			target.call("apply_movement_lock", 3.0)
		else:
			target.call("take_damage", damage)
		queue_free()


func _draw() -> void:
	if is_net:
		draw_circle(Vector2.ZERO, 8.0, Color(0.8, 0.78, 0.65))
		draw_line(Vector2(-8, -8), Vector2(8, 8), Color(0.25, 0.2, 0.12), 2.0)
		draw_line(Vector2(-8, 8), Vector2(8, -8), Color(0.25, 0.2, 0.12), 2.0)
	else:
		draw_circle(Vector2.ZERO, 6.0, Color(0.55, 0.18, 0.8))
