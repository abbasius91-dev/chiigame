extends SceneTree

const ASSET_DIR := "res://assets/biomes/dungeon/tilesets/prison/v2_sample/"
const SCENE_PATH := "res://scenes/rooms/layouts/dungeon_stone_v2_sample.tscn"

func _initialize() -> void:
	var texture := load(ASSET_DIR + "stone_patch.png") as Texture2D
	assert(texture != null)
	var cell := Vector2i(texture.get_width() / 8, texture.get_height() / 8)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = texture
	atlas.texture_region_size = cell
	for y in range(8):
		for x in range(8):
			atlas.create_tile(Vector2i(x, y))
	var tiles := TileSet.new()
	tiles.tile_size = cell
	tiles.add_source(atlas, 0)
	assert(ResourceSaver.save(tiles, ASSET_DIR + "stone_sample.tres", ResourceSaver.FLAG_CHANGE_PATH) == OK)
	var layout := Node2D.new()
	layout.name = "DungeonStoneSample"
	layout.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var floor_layer := TileMapLayer.new()
	floor_layer.name = "Floor"
	floor_layer.tile_set = tiles
	floor_layer.scale = Vector2(64.0 / cell.x, 64.0 / cell.y)
	layout.add_child(floor_layer)
	floor_layer.owner = layout
	var walls := TileMapLayer.new()
	walls.name = "Walls"
	walls.tile_set = tiles
	walls.scale = floor_layer.scale
	layout.add_child(walls)
	walls.owner = layout
	# Preserve the continuous artwork's actual adjacency; no random mixing.
	for y in range(8):
		for x in range(8):
			var layer := walls if x == 0 or y < 2 else floor_layer
			layer.set_cell(Vector2i(x, y), 0, Vector2i(x, y))
	assert(floor_layer.get_used_cells().size() == 42)
	assert(walls.get_used_cells().size() == 22)
	var packed := PackedScene.new()
	assert(packed.pack(layout) == OK)
	assert(ResourceSaver.save(packed, SCENE_PATH) == OK)
	layout.free()
	# Confirm cells are serialized and present before any _ready call.
	var saved := (load(SCENE_PATH) as PackedScene).instantiate()
	assert(saved.get_node("Floor").get_used_cells().size() == 42)
	assert(saved.get_node("Walls").get_used_cells().size() == 22)
	assert(saved.get_script() == null)
	saved.free()
	print("DUNGEON_V2_SAMPLE_BUILD_OK: 64 saved tiles, original edge adjacency preserved")
	quit()
