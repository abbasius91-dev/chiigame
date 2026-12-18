extends SceneTree

func _initialize() -> void:
	for path in ["res://scenes/rooms/types/start_room/start_room.tscn", "res://scenes/rooms/types/start_room/start_room_layout.tscn", "res://scenes/rooms/layouts/dungeon_stone.tscn"]:
		var scene := load(path) as PackedScene
		var instance := scene.instantiate()
		var walls: TileMapLayer = instance.get_node("DungeonStone/Walls" if path.ends_with("start_room.tscn") else "Walls")
		for x in [8, 9]:
			var atlas_x: int = 7 - (x % 7)
			for y in [-2, -1]:
				walls.set_cell(Vector2i(x, y), 0, Vector2i(atlas_x, y + 2), TileSetAtlasSource.TRANSFORM_FLIP_H)
		for y in [6, 7]:
			walls.set_cell(Vector2i(18, y), 0, Vector2i(0, 7 - (y % 6)), TileSetAtlasSource.TRANSFORM_FLIP_H | TileSetAtlasSource.TRANSFORM_FLIP_V)
		var text := FileAccess.get_file_as_string(path)
		var lines := text.split("\n")
		var in_walls := false
		var updated := false
		for index in range(lines.size()):
			if lines[index].begins_with("[node "):
				in_walls = lines[index].contains('name="Walls"')
			if in_walls and lines[index].begins_with("tile_map_data ="):
				lines[index] = "tile_map_data = PackedByteArray(\"" + Marshalls.raw_to_base64(walls.tile_map_data) + "\")"
				updated = true
		assert(updated)
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string("\n".join(lines))
		file.close()
		instance.free()
	print("EXIT_WALL_CELLS_FILLED_OK")
	quit()
