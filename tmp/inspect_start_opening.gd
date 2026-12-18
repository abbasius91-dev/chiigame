extends SceneTree
func _initialize() -> void:
	var room: Node = load("res://scenes/rooms/types/start_room/start_room.tscn").instantiate()
	var walls: TileMapLayer = room.get_node("DungeonStone/Walls")
	for y in range(-2, 16):
		print("WEST ", y, " source=", walls.get_cell_source_id(Vector2i(-1,y)))
	room.free()
	quit()
