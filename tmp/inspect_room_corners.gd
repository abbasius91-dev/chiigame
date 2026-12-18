extends SceneTree
func _initialize() -> void:
	for path in ["res://scenes/rooms/types/start_room/start_room.tscn", "res://scenes/rooms/types/start_room/start_room_layout.tscn"]:
		var scene = load(path).instantiate()
		var walls: TileMapLayer = scene.get_node("DungeonStone/Walls" if path.ends_with("start_room.tscn") else "Walls")
		print(path)
		for cell in [Vector2i(-6, 11), Vector2i(-6, 12), Vector2i(-6, 13), Vector2i(-7, 12), Vector2i(-7, 13), Vector2i(18, 13), Vector2i(18, 14), Vector2i(18, 15), Vector2i(17, 14), Vector2i(17, 15)]:
			print(cell, " atlas=", walls.get_cell_atlas_coords(cell), " flags=", walls.get_cell_alternative_tile(cell))
		scene.free()
	quit()
