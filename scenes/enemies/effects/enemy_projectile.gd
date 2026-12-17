extends Area2D

const NET_TEXTURE := preload("res://assets/effects/prison_net.svg")

@export var projectile_texture: Texture2D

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
	if is_net:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		scale = Vector2.ONE * 0.35
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.18)
	elif projectile_texture != null:
		rotation = direction.angle()
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func _physics_process(delta: float) -> void:
	var previous_position := global_position
	position += direction * speed * delta
	life_time -= delta
	if life_time <= 0.0:
		queue_free()
		return
	if not is_instance_valid(target):
		return
	var closest := Geometry2D.get_closest_point_to_segment(target.global_position, previous_position, global_position)
	if closest.distance_to(target.global_position) <= 22.0:
		if float(target.get("dash_time_left")) > 0.0:
			queue_free()
			return
		if is_net:
			target.call("apply_movement_lock", 3.0)
		else:
			target.call("take_damage", damage)
		queue_free()


func _draw() -> void:
	if projectile_texture != null:
		draw_texture_rect(projectile_texture, Rect2(-32, -32, 64, 64), false)
		return
	if is_net:
		draw_texture_rect(NET_TEXTURE, Rect2(-36, -36, 72, 72), false)
	else:
		draw_circle(Vector2.ZERO, 6.0, Color(0.55, 0.18, 0.8))
