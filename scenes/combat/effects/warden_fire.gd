class_name WardenFireField
extends Node2D

const RADIUS := 72.0
const INTERVAL := 0.5
const TICKS := 6

var elapsed := 0.0
var ticks := 0


static func ignite(enemy: Node2D, fully_upgraded: bool) -> void:
	# A killing blow still creates the field at the point of impact.
	if fully_upgraded and enemy.is_inside_tree():
		var field := WardenFireField.new()
		enemy.get_parent().add_child(field)
		field.global_position = enemy.global_position
	if enemy is BaseEnemy and not enemy.is_dead:
		enemy.apply_damage_over_time("fire", 3.0, 3.05, 1.0)
		if not enemy.has_node("AxeFlames"):
			var flames := Flames.new()
			flames.name = "AxeFlames"
			enemy.add_child(flames)


func _ready() -> void:
	add_to_group("warden_fire")
	z_index = 0


func _physics_process(delta: float) -> void:
	elapsed += delta
	queue_redraw()
	while ticks < TICKS and elapsed >= (ticks + 1) * INTERVAL:
		ticks += 1
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if enemy is BaseEnemy and global_position.distance_squared_to(enemy.global_position) <= RADIUS * RADIUS:
				enemy.take_damage(5.0, false)
	if ticks == TICKS:
		queue_free()


func _draw() -> void:
	var alpha := clampf((TICKS * INTERVAL - elapsed) * 2, 0, 1)
	draw_circle(Vector2.ZERO, RADIUS, Color(1, 0.29, 0.04, 0.3 * alpha))
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 32, Color(1, 0.6, 0.12, alpha), 4)
	for i in 24:
		var pos := (Vector2.from_angle(i * 2.4) * (RADIUS - (i * 19 % 59))).snapped(Vector2(4, 4))
		var height := 4 * (2 + (i * 7 + int(elapsed * 12)) % 5)
		draw_rect(Rect2(pos, Vector2(8, -height)), Color(1, 0.32, 0.04, alpha))
		draw_rect(Rect2(pos, Vector2(4, -height * 0.5)), Color(1, 0.9, 0.28, alpha))


class Flames extends Node2D:
	var clock := 0.0

	func _process(delta: float) -> void:
		var target := get_parent() as BaseEnemy
		if target.is_dead or not target.damage_over_time_effects.has("fire"):
			queue_free()
			return
		clock += delta
		queue_redraw()

	func _draw() -> void:
		for i in [-3, -2, 2, 3]:
			var x: int = i * 6
			var height: int = 8 + 4 * absi((int(clock * 10) + i * 3) % 5)
			draw_rect(Rect2(x, 0, 6, -height), Color("fa4c14"))
			draw_rect(Rect2(x + 2, 0, 3, -height / 2), Color("ffe866"))
			draw_rect(Rect2(x + 1, -height - 5, 3, 3), Color("ffa41d"))
