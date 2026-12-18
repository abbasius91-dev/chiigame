extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	current_scene = stage
	var names := ["north", "east", "south", "west"]
	var labels := ["ВЕРХНЯЯ СТЕНА", "ПРАВАЯ СТЕНА", "НИЖНЯЯ СТЕНА", "ЛЕВАЯ СТЕНА"]
	var centers := [Vector2(360, 180), Vector2(920, 180), Vector2(360, 530), Vector2(920, 530)]
	for i in range(4):
		var floor_layer := TileMapLayer.new()
		floor_layer.tile_set = load("res://assets/biomes/dungeon/tilesets/prison/v2_sample/stone_sample.tres")
		floor_layer.position = centers[i] - Vector2(128, 128)
		floor_layer.scale = Vector2(64.0 / 156, 64.0 / 156)
		floor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for y in range(4):
			for x in range(4):
				floor_layer.set_cell(Vector2i(x, y), 0, Vector2i(x + 2, y + 2))
		stage.add_child(floor_layer)
		var door: Node2D = load("res://scenes/enviroment/room_exit/doorways/" + names[i] + ".tscn").instantiate()
		door.position = centers[i]
		stage.add_child(door)
		var label := Label.new()
		label.position = centers[i] + Vector2(-160, -160)
		label.size = Vector2(320, 30)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text = labels[i]
		label.add_theme_font_size_override("font_size", 20)
		stage.add_child(label)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/dungeon-doorways-preview.png") == OK)
	print("DOORWAYS_CAPTURE_OK")
	quit()
