extends SceneTree
func _initialize() -> void:
	var path := "res://scenes/rooms/types/start_room/start_room.tscn"
	var room = load(path).instantiate()
	var walls: TileMapLayer = room.get_node("DungeonStone/Walls")
	for x in [-17, -6]:
		var flags := TileSetAtlasSource.TRANSFORM_FLIP_V
		if x == -6:
			flags |= TileSetAtlasSource.TRANSFORM_FLIP_H
		walls.set_cell(Vector2i(x, 12), 0, Vector2i(0, 1), flags)
		walls.set_cell(Vector2i(x, 13), 0, Vector2i(0, 0), flags)
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var in_walls := false
	for index in range(lines.size()):
		if lines[index].begins_with("[node "):
			in_walls = lines[index].contains('name="Walls"')
		if in_walls and lines[index].begins_with("tile_map_data ="):
			lines[index] = "tile_map_data = PackedByteArray(\"" + Marshalls.raw_to_base64(walls.tile_map_data) + "\")"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(lines))
	file.close()
	room.free()
	print("INSTANCE_BOTTOM_CORNERS_FIXED_OK")
	quit()
