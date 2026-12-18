extends Node2D

const CELL := 8
const HALF_WIDTHS := [5, 8, 10, 11, 12, 13, 13, 12, 12, 10, 9, 6]
const CYCLE := 6.0
const COLD := [Color("322a31"), Color("46383a"), Color("544142")]
const HOT := [Color("df3714"), Color("ff7016"), Color("ffb523")]

@export var cycle_offset := 0.0
var phase := 0.0
var hit_cooldown := 0.0
var active := true
@onready var glow := PointLight2D.new()
@onready var player := get_tree().get_first_node_in_group("player") as Player


func _ready() -> void:
	phase = cycle_offset
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color.WHITE, Color.TRANSPARENT])
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(1.0, 0.5)
	glow.texture = gradient
	glow.scale = Vector2(6, 4)
	glow.color = Color("ff5614")
	glow.energy = 0.0
	glow.add_to_group("room_light")
	add_child(glow)


func shutdown(_boss: Node2D) -> void:
	active = false
	glow.energy = 0.0
	phase = 0.0
	set_physics_process(false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	var previous_frame := floori(phase * 10)
	phase = fmod(phase + delta, CYCLE)
	glow.energy = 1.3 * _fill()
	if floori(phase * 10) != previous_frame:
		queue_redraw()
	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	if not is_hot() or hit_cooldown > 0 or not is_instance_valid(player):
		return
	var point := to_local(player.global_position)
	var row := floori(point.y / CELL) + 6
	if row >= 0 and row < HALF_WIDTHS.size() and absf(point.x) < HALF_WIDTHS[row] * CELL:
		player.take_damage(4.0, "fire")
		hit_cooldown = 0.5


func is_hot() -> bool:
	return active and phase >= 1.0 and phase < 3.5


func _fill() -> float:
	return clampf(minf(phase, (4.0 - phase) * 2.0), 0.0, 1.0)


func _draw() -> void:
	var fill := _fill()
	for row in HALF_WIDTHS.size():
		var width: int = HALF_WIDTHS[row]
		var y := (row - 6) * CELL
		draw_rect(Rect2(-width * CELL - 4, y - 4, width * CELL * 2 + 8, CELL + 8), Color("211d27"))
	for row in HALF_WIDTHS.size():
		var width: int = HALF_WIDTHS[row]
		var y := (row - 6) * CELL
		for x in range(-width, width):
			var seed_value := hash(Vector2i(x, row))
			var color: Color = COLD[seed_value % 3]
			if fill > 0 and (seed_value % 97) < fill * 97:
				var ripple := sin(x * 0.7 + phase * 5.0 + row * 1.5)
				color = HOT[roundi(1.0 + ripple * 0.7 + (seed_value % 5 - 2) * 0.15)]
				if not is_hot():
					color = color.darkened(0.42)
			draw_rect(Rect2(x * CELL, y, CELL, CELL), color)
			if is_hot() and seed_value % 11 == 0:
				draw_rect(Rect2(x * CELL, y, 8, 4), Color("fff387"))
