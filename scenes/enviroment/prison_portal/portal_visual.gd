extends Node2D

const INK := Color("171323")
const EDGE := Color("a19894")
const STONE := Color("635d70")
const SHADE := Color("383247")
const GOLD := Color("e6ad59")
const BRONZE := Color("885235")
const VORTEX := [Color("27184e"), Color("442684"), Color("653cc0"), Color("9670fe"), Color("8af6ff")]

var active := false
var elapsed := 0.0


func _ready() -> void:
	set_process(false)


func activate() -> void:
	active = true
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.1:
		elapsed -= 0.1
		queue_redraw()


func _block(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _brick(x: int, y: int, w: int, h: int) -> void:
	_block(x, y, w, h, INK)
	_block(x + 1, y + 1, w - 2, h - 2, SHADE)
	_block(x + 1, y + 1, w - 3, h - 3, STONE)
	_block(x + 1, y + 1, w - 3, 1, EDGE)
	_block(x + 1, y + 2, 1, 1, EDGE)


func _draw() -> void:
	# The arch is 48 pixels wide. Mirror its masonry around the keystone.
	var rune := Color("91fbff") if active else GOLD
	var phase := Time.get_ticks_msec() * 0.004
	for y in range(-17, 18):
		var span := mini(13, 19 - maxi(0, -y - 5))
		_block(-span, y, span * 2, 1, INK)
		if active:
			for x in range(-span, span):
				var p := Vector2(x + 0.5, y * 0.78)
				var wave := sin(p.length() * 0.83 + p.angle() * 3 - phase)
				var band := clampi(roundi(1.6 + wave * 1.6 + p.length() * 0.04), 0, 4)
				_block(x, y, 1, 1, VORTEX[band])
	for side in [-1, 1]:
		draw_set_transform(Vector2.ZERO, 0, Vector2(side, 1))
		_brick(3, -21, 9, 7)
		_brick(9, -18, 8, 8)
		_brick(12, -13, 8, 8)
		for i in 3:
			_brick(12, -5 + i * 7, 8, 8)
		_brick(10, -8, 12, 5)
		_brick(10, 12, 12, 6)
		_block(13, -6, 6, 1, BRONZE)
		_block(14, -6, 4, 1, GOLD)
		_block(15, -1, 1, 3, rune)
		_block(16, 0, 1, 1, rune)
		_block(15, 7, 2, 1, rune)
		_block(16, 6, 1, 3, rune)
		_block(12, -14, 2, 2, rune)
		_block(11, 14, 9, 1, GOLD)
	draw_set_transform(Vector2.ZERO)
	_brick(-5, -23, 10, 10)
	for row in range(-3, 4):
		var width := 3 - absi(row)
		_block(-width - 1, -18 + row, width * 2 + 2, 1, BRONZE)
		_block(-width, -18 + row, width * 2, 1, rune)
	_block(-1, -19, 2, 3, Color("fff6cd"))
	_brick(-22, 16, 44, 5)
	_brick(-24, 20, 48, 4)
	for x in range(-16, 17, 8):
		_block(x - 1, 18, 2, 1, rune)
