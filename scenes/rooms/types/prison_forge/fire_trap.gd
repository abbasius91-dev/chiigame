extends Node2D

const PERIOD := 3.6
const SPEED := 380.0
const WARNING := 0.8

@export var start_delay := 1.2
var active := true
var time_left: float
var flying := false
var travel := 0.0
@onready var player := get_tree().get_first_node_in_group("player") as Player
@onready var span := absf(position.x) * 2.0


func _ready() -> void:
	time_left = start_delay
	# Both wall sprites and their shots face into the room.
	scale.x = -signf(position.x)


func shutdown(_boss: Node2D) -> void:
	active = false
	flying = false
	set_physics_process(false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	var flight_delta := delta
	time_left -= delta
	if time_left <= 0:
		flight_delta = -time_left
		time_left += PERIOD
		flying = true
		travel = 0.0
	if flying:
		var previous := Vector2(travel, 0)
		travel = minf(span, travel + SPEED * flight_delta)
		if is_instance_valid(player):
			var target := to_local(player.global_position)
			var nearest := Geometry2D.get_closest_point_to_segment(target, previous, Vector2(travel, 0))
			if target.distance_to(nearest) <= 23.0:
				player.take_damage(6.0, "fire")
				flying = false
		if travel >= span:
			flying = false
	queue_redraw()


func _draw() -> void:
	var warning := active and time_left <= WARNING
	draw_rect(Rect2(-40, -28, 52, 56), Color("211b25"))
	draw_rect(Rect2(-36, -24, 44, 48), Color("655660"))
	for y in [-24, 16]:
		draw_rect(Rect2(-32, y, 44, 8), Color("ad8560"))
	draw_rect(Rect2(-24, -16, 40, 32), Color("322836"))
	draw_rect(Rect2(-16, -12, 32, 24), Color("18131e"))
	if warning:
		var heat := 1.0 - time_left / WARNING
		draw_rect(Rect2(-12, -8, 28, 16), Color("ff4712").lerp(Color("fff491"), heat))
		for x in range(24, int(span), 32):
			draw_rect(Rect2(x, -2, 12, 4), Color(1, 0.35, 0.08, 0.35 + heat * 0.5))
	if flying:
		var x := snappedf(travel, 4.0)
		draw_rect(Rect2(x - 36, -4, 44, 8), Color("ec3414"))
		draw_rect(Rect2(x - 20, -8, 32, 16), Color("ff7015"))
		draw_rect(Rect2(x - 12, -12, 20, 24), Color("ffac1b"))
		draw_rect(Rect2(x - 8, -8, 12, 16), Color("fff5a4"))
