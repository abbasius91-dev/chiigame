extends Node2D

var life_time := 5.0
var tick_left := 0.0


func _physics_process(delta: float) -> void:
	life_time -= delta
	tick_left -= delta
	if life_time <= 0.0:
		queue_free()
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player) and global_position.distance_to(player.global_position) <= 58.0 and tick_left <= 0.0:
		tick_left = 1.0
		if not bool(player.call("has_resistance", "poison")):
			player.call("take_damage", 2.0, "poison")
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 58.0, Color(0.35, 0.75, 0.18, 0.24))
	draw_circle(Vector2.ZERO, 38.0, Color(0.5, 0.9, 0.25, 0.18))
