extends Node2D
## Original procedural appearance, used only by rooms without a stone tile layout.

@export var wall_height := 26.0
@export var floor_color_a := Color(0.19, 0.20, 0.22)
@export var floor_color_b := Color(0.15, 0.16, 0.18)
@export var grid_color := Color(0.31, 0.32, 0.33, 0.55)

@onready var room := get_parent() as BaseRoom


func _draw() -> void:
	_draw_floor()
	_draw_walls()


func _draw_floor() -> void:
	for row in range(room.room_height):
		for column in range(room.room_width):
			var center := room.grid_to_screen(Vector2(column, row))
			var half_tile := Vector2(room.tile_width, room.tile_height) * 0.5
			var corners := PackedVector2Array([
				center - half_tile,
				center + Vector2(half_tile.x, -half_tile.y),
				center + half_tile,
				center + Vector2(-half_tile.x, half_tile.y),
			])
			var tile_color := floor_color_a if (column + row) % 2 == 0 else floor_color_b
			draw_colored_polygon(corners, tile_color)
			var outline := corners.duplicate()
			outline.append(corners[0])
			draw_polyline(outline, grid_color, 1.0)


func _draw_walls() -> void:
	var corners := room.get_room_corners()
	var closed := PackedVector2Array([corners[0], corners[1], corners[2], corners[3], corners[0]])
	draw_polyline(closed, Color(0.12, 0.13, 0.15), wall_height, true)
	draw_polyline(closed, Color(0.42, 0.38, 0.3), 3.0, true)


