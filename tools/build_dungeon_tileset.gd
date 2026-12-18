extends SceneTree
## Normalize the generated 4x4 source atlas and save a reusable Godot TileSet.

func _initialize() -> void:
	var image := Image.load_from_file("res://assets/biomes/dungeon/tilesets/prison/dungeon_source.png")
	assert(image != null and not image.is_empty(), "Dungeon source image must load")
	image.resize(128, 128, Image.INTERPOLATE_NEAREST)
	assert(image.save_png("res://assets/biomes/dungeon/tilesets/prison/dungeon.png") == OK)
	var texture: Texture2D
	if ResourceLoader.exists("res://assets/biomes/dungeon/tilesets/prison/dungeon.png"):
		texture = load("res://assets/biomes/dungeon/tilesets/prison/dungeon.png")
	else:
		texture = ImageTexture.create_from_image(image)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = texture
	atlas.texture_region_size = Vector2i(32, 32)
	for y in range(4):
		for x in range(4):
			var cell := Vector2i(x, y)
			atlas.create_tile(cell)
			if y == 1:
				atlas.create_alternative_tile(cell, 1)
				atlas.get_tile_data(cell, 1).transpose = true
				atlas.get_tile_data(cell, 1).flip_v = true
				atlas.create_alternative_tile(cell, 2)
				atlas.get_tile_data(cell, 2).transpose = true
				atlas.get_tile_data(cell, 2).flip_h = true
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(32, 32)
	tiles.add_source(atlas, 0)
	assert(ResourceSaver.save(tiles, "res://assets/biomes/dungeon/tilesets/prison/dungeon.tres") == OK)
	print("DUNGEON_TILESET_BUILD_OK")
	quit()
