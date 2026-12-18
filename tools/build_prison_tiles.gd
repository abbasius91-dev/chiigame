extends SceneTree
## Offline pixel atlas builder. Run after importing prison_floor.svg.
const DIR := "res://assets/biomes/dungeon/tilesets/prison/"
const CELL := 16
const INK := Color("161725")
const CAP := Color("303346")
const EDGE := Color("4a5266")
const SHADE := Color("242638")
const ROCK := Color("596275")
const LIGHT := Color("828b99")
const BRASS := Color("d49042")

func _initialize() -> void:
	var floor_texture := load(DIR + "prison_floor.svg") as Texture2D
	var slab := floor_texture.get_image().get_region(Rect2i(0, 0, CELL, CELL))
	slab.convert(Image.FORMAT_RGBA8)
	var course := _course(slab)
	var side := _side()
	var walls := _canvas(3, 4)
	_put(walls, _turn(course, side, false), 0, 0)
	_put(walls, course, 1, 0)
	course.flip_x()
	_put(walls, course, 2, 0)
	course.flip_x()
	_put(walls, side, 0, 2)
	_put(walls, side, 0, 3)
	_save(walls, "prison_walls.png")

	var corners := _canvas(4, 2)
	var inner := _turn(course, side, true)
	for i in 4:
		var piece := inner.duplicate() as Image
		if i % 2:
			piece.flip_x()
		if i >= 2:
			piece.flip_y()
		_put(corners, piece, i, 0)
	_save(corners, "prison_corners.png")
	_save(_doors(slab), "prison_doors.png")
	print("PRISON_ATLASES_OK")
	quit()


func _course(slab: Image) -> Image:
	var wall := _canvas(1, 2)
	wall.fill(INK)
	_block(wall, 0, 0, 16, 10, CAP, EDGE)
	_box(wall, 3, 2, 4, 1, EDGE)
	_box(wall, 12, 5, 2, 1, SHADE)
	# Offset the middle brick course across the tile boundary.
	for x in [0, 8]:
		_block(wall, x, 10, 8, 5, ROCK, LIGHT)
		_block(wall, x, 20, 8, 4, EDGE, ROCK)
	for x in [-4, 4, 12]:
		_block(wall, x, 15, 8, 5, EDGE, ROCK)
	_box(wall, 6, 11, 1, 1, EDGE)
	_box(wall, 9, 16, 2, 1, CAP)
	for y in range(24, 32):
		for x in CELL:
			var shadow := 0.36 if y < 26 else (0.17 if y < 28 else 0.0)
			wall.set_pixel(x, y, slab.get_pixel(x, y - CELL).darkened(shadow))
	return wall


func _side() -> Image:
	var side := _canvas(1, 1)
	side.fill(INK)
	_block(side, 0, 0, 9, 16, CAP, EDGE)
	_box(side, 2, 3, 1, 3, EDGE)
	_box(side, 6, 11, 1, 2, SHADE)
	for y in [0, 8]:
		_block(side, 9, y, 7, 8, EDGE, ROCK)
		_box(side, 10, y + 1, 1, 5, LIGHT)
		_box(side, 14, y + 1, 1, 6, CAP)
	return side


func _turn(course: Image, side: Image, inner: bool) -> Image:
	# Join the cap and each brick course on a diagonal, keeping both seams intact.
	var piece := course.duplicate() as Image
	for y in 32:
		for x in 16:
			var distance := 15 - x if inner else x
			var joint := distance if distance < 9 else 10 + (distance - 9) * 2
			if (inner and y < joint) or (not inner and y > joint):
				piece.set_pixel(x, y, side.get_pixel(distance, y % 16))
			if y == joint and distance >= 9:
				piece.set_pixel(x, y, INK)
	var left := 7 if inner else 0
	_box(piece, left, 0, 9, 10, INK)
	_block(piece, left, 0, 9, 10, CAP, EDGE)
	_box(piece, left + 2, 2, 4, 1, ROCK)
	_box(piece, left + 2, 3, 1, 2, EDGE)
	_box(piece, left + 6, 6, 1, 1, SHADE)
	return piece


func _doors(slab: Image) -> Image:
	# Coordinates match the four shared DoorTiles templates.
	var atlas := _canvas(8, 8)
	var north := _canvas(2, 2)
	for y in 32:
		var shade: float = [0.66, 0.48, 0.30, 0.12, 0.0][mini(4, y / 6)]
		for x in 32:
			north.set_pixel(x, y, slab.get_pixel(x % 16, y % 16).darkened(shade))
	_box(north, 0, 0, 32, 4, INK)
	_block(north, 5, 0, 22, 4, EDGE, LIGHT)
	for x in [0, 26]:
		_box(north, x, 0, 6, 24, INK)
		for y in [0, 6, 12, 18]:
			_block(north, x, y, 6, 6, ROCK, LIGHT)
		_band(north, x, 3)
		_band(north, x, 17)
	_put(atlas, north, 1, 0)
	north.flip_y()
	_put(atlas, north, 1, 6)
	var west := _canvas(1, 2)
	_put(west, slab, 0, 0)
	_put(west, slab, 0, 1)
	for y in [0, 26]:
		_box(west, 0, y, 16, 6, INK)
		_block(west, 0, y, 8, 6, ROCK, LIGHT)
		_block(west, 8, y, 8, 6, ROCK, LIGHT)
		_band(west, 5, y + 1)
	_put(atlas, west, 4, 5)
	west.flip_x()
	_put(atlas, west, 7, 1)
	return atlas


func _band(image: Image, x: int, y: int) -> void:
	_box(image, x, y, 6, 4, INK)
	_box(image, x + 1, y + 1, 4, 2, CAP)
	_box(image, x + 2, y + 1, 2, 1, BRASS)


func _block(image: Image, x: int, y: int, w: int, h: int, fill: Color, light: Color) -> void:
	_box(image, x + 1, y, w - 2, h - 1, SHADE)
	_box(image, x, y + 1, w - 1, h - 3, fill)
	_box(image, x + 1, y, w - 3, 1, light)
	_box(image, x, y + 1, 1, 1, light)


func _box(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	image.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(Vector2i.ZERO, image.get_size())), color)


func _canvas(columns: int, rows: int) -> Image:
	return Image.create(columns * CELL, rows * CELL, false, Image.FORMAT_RGBA8)


func _put(atlas: Image, piece: Image, x: int, y: int) -> void:
	atlas.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(x, y) * CELL)


func _save(image: Image, file: String) -> void:
	var result := image.save_png(DIR + file)
	assert(result == OK)
