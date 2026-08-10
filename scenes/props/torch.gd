class_name WallTorch
extends Node2D

static var shared_light_texture: ImageTexture

@export var base_energy := 0.9
@export var flicker_amount := 0.12

var elapsed_time := 0.0
var flicker_phase := 0.0

@onready var torch_light: PointLight2D = $PointLight2D


func _ready() -> void:
	if shared_light_texture == null:
		shared_light_texture = _create_light_texture()
	torch_light.texture = shared_light_texture
	torch_light.add_to_group("room_light")
	flicker_phase = float(get_instance_id() % 100) * 0.37


func _process(delta: float) -> void:
	elapsed_time += delta
	var flicker := sin(elapsed_time * 8.0 + flicker_phase) * 0.65
	flicker += sin(elapsed_time * 13.0 + flicker_phase * 1.7) * 0.35
	torch_light.energy = base_energy + flicker * flicker_amount
	queue_redraw()


func _draw() -> void:
	var flicker := sin(elapsed_time * 9.0 + flicker_phase) * 2.0
	draw_line(Vector2(0, 13), Vector2(0, 34), Color(0.28, 0.18, 0.1), 6.0)
	draw_line(Vector2(-7, 34), Vector2(7, 34), Color(0.12, 0.1, 0.08), 4.0)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-8, 9),
			Vector2(-5, -3),
			Vector2(flicker, -18),
			Vector2(7, -2),
			Vector2(8, 9),
		]),
		Color(1.0, 0.42, 0.08)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-4, 7),
			Vector2(-2, 0),
			Vector2(flicker * 0.4, -10),
			Vector2(4, 1),
			Vector2(4, 7),
		]),
		Color(1.0, 0.86, 0.3)
	)


func _create_light_texture() -> ImageTexture:
	const TEXTURE_SIZE := 128
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var center := Vector2(TEXTURE_SIZE * 0.5, TEXTURE_SIZE * 0.5)
	var radius := TEXTURE_SIZE * 0.5

	for y in range(TEXTURE_SIZE):
		for x in range(TEXTURE_SIZE):
			var distance_ratio := (Vector2(x, y) - center).length() / radius
			var intensity := 1.0 - smoothstep(0.05, 1.0, distance_ratio)
			image.set_pixel(x, y, Color(intensity, intensity, intensity, intensity))

	return ImageTexture.create_from_image(image)
