extends SceneTree

const H := TileSetAtlasSource.TRANSFORM_FLIP_H
const V := TileSetAtlasSource.TRANSFORM_FLIP_V
var floor_layer: TileMapLayer
var walls: TileMapLayer
var occupied := {}

func _initialize() -> void:
	var room: Node2D = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	var layout: Node2D = room.get_node("DungeonStone")
	floor_layer = layout.get_node("Floor")
	walls = layout.get_node("Walls")
	for cell in floor_layer.get_used_cells():
		occupied[cell] = true
	for x in range(-16, 2):
		for y in range(2, 12):
			if x >= -6 and (y < 5 or y > 8):
				continue
			var p := Vector2i(x, y)
			occupied[p] = true
			var px := posmod(x, 12)
			var py := posmod(y, 12)
			var sx := px if px < 6 else 11 - px
			var sy := py if py < 6 else 11 - py
			var flags := (H if px >= 6 else 0) | (V if py >= 6 else 0)
			floor_layer.set_cell(p, 0, Vector2i(sx + 2, sy + 2), flags)
	for y in range(5, 9):
		walls.erase_cell(Vector2i(-1, y))
	for cell: Vector2i in occupied:
		if cell.x >= 0:
			continue
		var sx := posmod(cell.x, 7) + 1
		var sy := posmod(cell.y, 6) + 2
		if not occupied.has(cell + Vector2i.UP):
			_wall(cell + Vector2i.UP, Vector2i(sx, 1))
			_wall(cell + Vector2i.UP * 2, Vector2i(sx, 0))
		if not occupied.has(cell + Vector2i.DOWN):
			_wall(cell + Vector2i.DOWN, Vector2i(sx, 1), V)
			_wall(cell + Vector2i.DOWN * 2, Vector2i(sx, 0), V)
		if not occupied.has(cell + Vector2i.LEFT):
			_wall(cell + Vector2i.LEFT, Vector2i(0, sy))
		if not occupied.has(cell + Vector2i.RIGHT):
			_wall(cell + Vector2i.RIGHT, Vector2i(0, sy), H)
	# Outside corner posts. Inside corners already meet the perpendicular wall.
	for corner in [Vector2i(-17, 0), Vector2i(-6, 0), Vector2i(-17, 12), Vector2i(-6, 12)]:
		var flags := (H if corner.x == -6 else 0) | (V if corner.y == 12 else 0)
		_wall(corner, Vector2i(0, 1 if corner.y == 12 else 0), flags)
		_wall(corner + Vector2i(0, 1), Vector2i(0, 0 if corner.y == 12 else 1), flags)
	for child in layout.get_children():
		child.owner = layout
	var packed := PackedScene.new()
	assert(packed.pack(layout) == OK)
	assert(ResourceSaver.save(packed, "res://scenes/rooms/types/start_room/start_room_layout.tscn") == OK)
	room.free()
	print("START_WEST_WING_SAVED_OK")
	quit()

func _wall(cell: Vector2i, source: Vector2i, flags: int = 0) -> void:
	if not occupied.has(cell):
		walls.set_cell(cell, 0, source, flags)
