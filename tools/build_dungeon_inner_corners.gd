extends SceneTree
## Extract the approved corner artwork into a four-column, two-row atlas.
## Run with --extract, import the PNG in Godot, then run without --extract.

const DIR := "res://assets/biomes/dungeon/tilesets/prison/v2_sample/"
const LAYOUT := "res://scenes/rooms/types/start_room/start_room_layout.tscn"

func _initialize() -> void:
	if "--extract" in OS.get_cmdline_user_args():
		_extract()
	else:
		_install()
	quit()

func _extract() -> void:
	var source := Image.load_from_file(DIR + "inner_corners_source.png")
	assert(source != null)
	var atlas := Image.create(624, 312, false, Image.FORMAT_RGBA8)
	# Match the existing atlas's cap / face / floor proportions separately.
	var regions := [
		[Rect2i(112, 148, 128, 92), Rect2i(112, 240, 128, 200)],
		[Rect2i(840, 148, 128, 92), Rect2i(840, 240, 128, 200)],
		[Rect2i(112, 888, 128, 200), Rect2i(112, 1088, 128, 92)],
		[Rect2i(840, 888, 128, 200), Rect2i(840, 1088, 128, 92)]
	]
	for index in range(4):
		for row in range(2):
			var corner := source.get_region(regions[index][row])
			corner.convert(Image.FORMAT_RGBA8)
			corner.resize(156, 156, Image.INTERPOLATE_NEAREST)
			atlas.blit_rect(corner, Rect2i(0, 0, 156, 156), Vector2i(index * 156, row * 156))
	assert(atlas.save_png(DIR + "inner_corners.png") == OK)
	print("INNER_CORNERS_EXTRACTED_OK")

func _install() -> void:
	var tiles := load(DIR + "stone_sample.tres") as TileSet
	var atlas := TileSetAtlasSource.new()
	atlas.resource_name = "Inner corners: upper left, upper right, lower left, lower right"
	atlas.texture = load(DIR + "inner_corners.png")
	atlas.texture_region_size = Vector2i(156, 156)
	for x in range(4):
		for y in range(2):
			atlas.create_tile(Vector2i(x, y))
	if tiles.has_source(1):
		tiles.remove_source(1)
	tiles.add_source(atlas, 1)
	assert(ResourceSaver.save(tiles, DIR + "stone_sample.tres") == OK)
	var layout := (load(LAYOUT) as PackedScene).instantiate()
	var walls: TileMapLayer = layout.get_node("Walls")
	var origins := [Vector2i(-6, 3), Vector2i(-1, 3), Vector2i(-6, 9), Vector2i(-1, 9)]
	for index in range(4):
		for y in range(2):
			walls.set_cell(origins[index] + Vector2i(0, y), 1, Vector2i(index, y))
	var packed := PackedScene.new()
	assert(packed.pack(layout) == OK)
	assert(ResourceSaver.save(packed, LAYOUT) == OK)
	layout.free()
	print("INNER_CORNERS_INSTALLED_OK: 4 corners, 8 saved cells")
