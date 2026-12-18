extends SceneTree
func _initialize() -> void:
	const path := "res://scenes/rooms/types/start_room/start_room_layout.tscn"
	var layout := (load(path) as PackedScene).instantiate()
	var walls: TileMapLayer = layout.get_node("Walls")
	for x in [-17, -6]:
		var flags := TileSetAtlasSource.TRANSFORM_FLIP_V
		if x == -6:
			flags |= TileSetAtlasSource.TRANSFORM_FLIP_H
		walls.set_cell(Vector2i(x, 12), 0, Vector2i(0, 1), flags)
		walls.set_cell(Vector2i(x, 13), 0, Vector2i(0, 0), flags)
	var packed := PackedScene.new()
	assert(packed.pack(layout) == OK)
	assert(ResourceSaver.save(packed, path) == OK)
	layout.free()
	print("BOTTOM_CORNERS_FIXED_OK")
	quit()
