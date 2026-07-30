extends Node2D

const TILE_WIDTH := 96.0
const TILE_HEIGHT := 48.0
const ROOM_WIDTH := 18
const ROOM_HEIGHT := 14
const WALL_HEIGHT := 72.0


func _ready() -> void:
	_create_room_boundaries()


func _draw() -> void:
	_draw_floor()
	_draw_walls()
	_draw_closed_exit(Vector2i(9, 0), true)
	_draw_closed_exit(Vector2i(17, 6), false)


func grid_to_screen(cell: Vector2) -> Vector2:
	return Vector2(
		(cell.x - cell.y) * TILE_WIDTH * 0.5,
		(cell.x + cell.y) * TILE_HEIGHT * 0.5
	)


func _draw_floor() -> void:
	for row in range(ROOM_HEIGHT):
		for column in range(ROOM_WIDTH):
			var center := grid_to_screen(Vector2(column, row))
			var corners := PackedVector2Array([
				center + Vector2(0, -TILE_HEIGHT * 0.5),
				center + Vector2(TILE_WIDTH * 0.5, 0),
				center + Vector2(0, TILE_HEIGHT * 0.5),
				center + Vector2(-TILE_WIDTH * 0.5, 0),
			])
			var tile_color := Color(0.19, 0.20, 0.22) if (column + row) % 2 == 0 else Color(0.15, 0.16, 0.18)
			draw_colored_polygon(corners, tile_color)
			var outline := corners.duplicate()
			outline.append(corners[0])
			draw_polyline(outline, Color(0.31, 0.32, 0.33, 0.55), 1.0)


func _draw_walls() -> void:
	var top := grid_to_screen(Vector2(0, 0)) + Vector2(0, -TILE_HEIGHT * 0.5)
	var right := grid_to_screen(Vector2(ROOM_WIDTH - 1, 0)) + Vector2(TILE_WIDTH * 0.5, 0)
	var bottom := grid_to_screen(Vector2(ROOM_WIDTH - 1, ROOM_HEIGHT - 1)) + Vector2(0, TILE_HEIGHT * 0.5)
	var left := grid_to_screen(Vector2(0, ROOM_HEIGHT - 1)) + Vector2(-TILE_WIDTH * 0.5, 0)
	var raised := Vector2(0, -WALL_HEIGHT)

	draw_colored_polygon(PackedVector2Array([left, top, top + raised, left + raised]), Color(0.12, 0.13, 0.15))
	draw_colored_polygon(PackedVector2Array([top, right, right + raised, top + raised]), Color(0.16, 0.17, 0.19))
	draw_polyline(PackedVector2Array([left + raised, top + raised, right + raised]), Color(0.38, 0.35, 0.3), 3.0)
	draw_polyline(PackedVector2Array([left, bottom, right]), Color(0.34, 0.30, 0.24), 5.0)


func _draw_closed_exit(cell: Vector2i, is_top_wall: bool) -> void:
	var base := grid_to_screen(Vector2(cell))
	var direction := Vector2(1, 0.5) if is_top_wall else Vector2(-1, 0.5)
	if is_top_wall:
		base += Vector2(0, -TILE_HEIGHT * 0.5)
	else:
		base += Vector2(TILE_WIDTH * 0.5, 0)

	var half_direction := direction.normalized() * 37.0
	var a := base - half_direction
	var b := base + half_direction
	draw_colored_polygon(
		PackedVector2Array([a, b, b - Vector2(0, 55), a - Vector2(0, 55)]),
		Color(0.28, 0.19, 0.12)
	)
	for plank in range(3):
		var y_offset := Vector2(0, -12.0 - plank * 15.0)
		draw_line(a + y_offset, b + y_offset, Color(0.52, 0.37, 0.2), 7.0)


func _create_room_boundaries() -> void:
	var top := grid_to_screen(Vector2(0, 0)) + Vector2(0, -TILE_HEIGHT * 0.5)
	var right := grid_to_screen(Vector2(ROOM_WIDTH - 1, 0)) + Vector2(TILE_WIDTH * 0.5, 0)
	var bottom := grid_to_screen(Vector2(ROOM_WIDTH - 1, ROOM_HEIGHT - 1)) + Vector2(0, TILE_HEIGHT * 0.5)
	var left := grid_to_screen(Vector2(0, ROOM_HEIGHT - 1)) + Vector2(-TILE_WIDTH * 0.5, 0)

	_create_boundary(left, top)
	_create_boundary(top, right)
	_create_boundary(right, bottom)
	_create_boundary(bottom, left)


func _create_boundary(start: Vector2, end: Vector2) -> void:
	var collision_shape := CollisionShape2D.new()
	var segment := SegmentShape2D.new()
	segment.a = start
	segment.b = end
	collision_shape.shape = segment
	$Boundaries.add_child(collision_shape)
