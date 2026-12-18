extends SceneTree
## One-time authoring tool. The game uses the saved TileMapLayer cells.

const TILESET_PATH := "res://assets/biomes/dungeon/tilesets/prison/v2_sample/stone_sample.tres"
const LAYOUT_PATH := "res://scenes/rooms/layouts/dungeon_stone.tscn"
const FLIP_H := TileSetAtlasSource.TRANSFORM_FLIP_H
const FLIP_V := TileSetAtlasSource.TRANSFORM_FLIP_V

func _initialize() -> void:
	var tiles := load(TILESET_PATH) as TileSet
	var layout := Node2D.new()
	layout.name = "DungeonStone"
	layout.position = Vector2(-576, -448)
	layout.show_behind_parent = true
	layout.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var floor_layer := _layer(layout, tiles, "Floor")
	var walls := _layer(layout, tiles, "Walls")
	for y in range(14):
		for x in range(18):
			# Exclude the first floor column: it contains the west wall's shadow.
			var source_x := _source_index(x, 6)
			var source_y := _source_index(y, 6)
			var flags := (FLIP_H if _mirrored(x, 6) else 0) | (FLIP_V if _mirrored(y, 6) else 0)
			floor_layer.set_cell(Vector2i(x, y), 0, Vector2i(source_x + 2, source_y + 2), flags)
	for x in range(18):
		var source_x := _source_index(x, 7) + 1
		var flags := FLIP_H if _mirrored(x, 7) else 0
		walls.set_cell(Vector2i(x, -2), 0, Vector2i(source_x, 0), flags)
		walls.set_cell(Vector2i(x, -1), 0, Vector2i(source_x, 1), flags)
		walls.set_cell(Vector2i(x, 14), 0, Vector2i(source_x, 1), flags | FLIP_V)
		walls.set_cell(Vector2i(x, 15), 0, Vector2i(source_x, 0), flags | FLIP_V)
	for y in range(14):
		var source_y := _source_index(y, 6) + 2
		var flags := FLIP_V if _mirrored(y, 6) else 0
		walls.set_cell(Vector2i(-1, y), 0, Vector2i(0, source_y), flags)
		walls.set_cell(Vector2i(18, y), 0, Vector2i(0, source_y), flags | FLIP_H)
	for x in [-1, 18]:
		var flags := FLIP_H if x == 18 else 0
		walls.set_cell(Vector2i(x, -2), 0, Vector2i(0, 0), flags)
		walls.set_cell(Vector2i(x, -1), 0, Vector2i(0, 1), flags)
		walls.set_cell(Vector2i(x, 14), 0, Vector2i(0, 1), flags | FLIP_V)
		walls.set_cell(Vector2i(x, 15), 0, Vector2i(0, 0), flags | FLIP_V)
	var packed := PackedScene.new()
	assert(packed.pack(layout) == OK)
	assert(ResourceSaver.save(packed, LAYOUT_PATH) == OK)
	layout.free()
	print("START_ROOM_STONE_LAYOUT_SAVED_OK")
	quit()

func _layer(layout: Node2D, tiles: TileSet, layer_name: String) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tiles
	layer.scale = Vector2(64.0 / tiles.tile_size.x, 64.0 / tiles.tile_size.y)
	layout.add_child(layer)
	layer.owner = layout
	return layer

func _mirrored(index: int, span: int) -> bool:
	return (index / span) % 2 == 1

func _source_index(index: int, span: int) -> int:
	var offset := index % span
	return span - 1 - offset if _mirrored(index, span) else offset
