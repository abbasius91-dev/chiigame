extends SceneTree
## Authoring only: normalize the generated atlas, import it, then install source 2.

const DIR := "res://assets/biomes/dungeon/tilesets/prison/v2_sample/"
const COMPONENT_DIR := "res://scenes/enviroment/room_exit/doorways/"

func _initialize() -> void:
	if "--extract" in OS.get_cmdline_user_args():
		var image := Image.load_from_file(DIR + "doorways_integrated_source.png")
		assert(image != null)
		image.resize(1248, 1248, Image.INTERPOLATE_NEAREST)
		# Keep only generated jamb/threshold regions; connecting wall courses
		# come from the actual existing atlas, so their heights match exactly.
		var stone := Image.load_from_file(DIR + "stone_patch.png")
		stone.convert(image.get_format())
		var north_strip := Image.create(624, 312, false, image.get_format())
		var south_strip := Image.create(624, 312, false, image.get_format())
		for x in range(4):
			var column := stone.get_region(Rect2i((x + 1) * 156, 0, 156, 312))
			north_strip.blit_rect(column, Rect2i(0, 0, 156, 312), Vector2i(x * 156, 0))
			column.flip_y()
			south_strip.blit_rect(column, Rect2i(0, 0, 156, 312), Vector2i(x * 156, 0))
		north_strip.blit_rect(image, Rect2i(252, 0, 224, 312), Vector2i(252, 0))
		south_strip.blit_rect(image, Rect2i(196, 936, 240, 312), Vector2i(196, 0))
		image.blit_rect(north_strip, Rect2i(0, 0, 624, 312), Vector2i.ZERO)
		image.blit_rect(south_strip, Rect2i(0, 0, 624, 312), Vector2i(0, 936))
		# Extract the generated floor channel across the side-wall cap too.
		# Keep both jambs and all outside connecting stone courses intact.
		var east_threshold := image.get_region(Rect2i(936, 262, 156, 114))
		image.blit_rect(east_threshold, Rect2i(0, 0, 156, 114), Vector2i(1092, 262))
		var west_threshold := image.get_region(Rect2i(780, 885, 156, 100))
		image.blit_rect(west_threshold, Rect2i(0, 0, 156, 100), Vector2i(624, 885))
		assert(image.save_png(DIR + "doorways_integrated.png") == OK)
		print("DOORWAYS_EXTRACTED_OK")
	else:
		_install()
	quit()

func _install() -> void:
	var tiles := load(DIR + "stone_sample.tres") as TileSet
	var atlas := TileSetAtlasSource.new()
	atlas.resource_name = "Integrated door wall segments: north, east, south, west"
	atlas.texture = load(DIR + "doorways_integrated.png")
	atlas.texture_region_size = Vector2i(156, 156)
	for y in range(8):
		for x in range(8):
			atlas.create_tile(Vector2i(x, y))
	if tiles.has_source(2):
		tiles.remove_source(2)
	tiles.add_source(atlas, 2)
	assert(ResourceSaver.save(tiles, DIR + "stone_sample.tres") == OK)
	var names := ["north", "east", "south", "west"]
	var origins := [Vector2i(0, 0), Vector2i(7, 0), Vector2i(0, 6), Vector2i(4, 4)]
	var sizes := [Vector2i(4, 2), Vector2i(1, 4), Vector2i(4, 2), Vector2i(1, 4)]
	var offsets := [Vector2(-128, -128), Vector2(0, -128), Vector2(-128, 0), Vector2(-64, -128)]
	for direction in range(4):
		var doorway := Node2D.new()
		doorway.name = names[direction].capitalize() + "Doorway"
		var layer := TileMapLayer.new()
		layer.name = "DoorTiles"
		layer.tile_set = tiles
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.position = offsets[direction]
		layer.scale = Vector2(64.0 / 156, 64.0 / 156)
		doorway.add_child(layer)
		layer.owner = doorway
		for y in range(sizes[direction].y):
			for x in range(sizes[direction].x):
				var cell := Vector2i(x, y)
				# Use the original straight-wall art at connecting edges.
				if direction in [0, 2] and x in [0, 3]:
					var row := y if direction == 0 else 1 - y
					var flags := TileSetAtlasSource.TRANSFORM_FLIP_V if direction == 2 else 0
					layer.set_cell(cell, 0, Vector2i(1 if x == 0 else 2, row), flags)
				elif direction in [1, 3] and y in [0, 3]:
					var flags := TileSetAtlasSource.TRANSFORM_FLIP_H if direction == 1 else 0
					layer.set_cell(cell, 0, Vector2i(0, 2 if y == 0 else 3), flags)
				else:
					layer.set_cell(cell, 2, origins[direction] + cell)
		var packed := PackedScene.new()
		assert(packed.pack(doorway) == OK)
		assert(ResourceSaver.save(packed, COMPONENT_DIR + names[direction] + ".tscn") == OK)
		doorway.free()
	print("DOORWAYS_INSTALLED_OK: 4 integrated wall segments with original connecting edges")
