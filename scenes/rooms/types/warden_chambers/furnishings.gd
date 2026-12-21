@tool
extends Node2D


func _draw() -> void:
	# Runner and matching banners along the north wall.
	draw_rect(Rect2(-32, -111, 64, 221), Color("541e2c"))
	draw_rect(Rect2(-27, -110, 54, 218), Color("712432"))
	for side in [-1, 1]:
		draw_rect(Rect2(side * 30, -110, 1, 219), Color("bd763f"))
		for y in range(-108, 108, 8):
			draw_rect(Rect2(side * 28 - 1, y, 2, 3), Color("da9a4f"))
		var x: int = side * 36
		draw_rect(Rect2(x - 12, -140, 24, 2), Color("f5b958"))
		draw_rect(Rect2(x - 9, -138, 18, 22), Color("8d2632"))
		for i in 9:
			draw_rect(Rect2(x - 9 + i, -116 + i, 18 - i * 2, 1), Color("8d2632"))
		_key(Vector2(x, -130))
	for i in 18:
		var span := 18 - i
		for side in [-1, 1]:
			draw_rect(Rect2(-span, i * side, 2, 2), Color("9e5232"))
			draw_rect(Rect2(span, i * side, 2, 2), Color("9e5232"))
	_key(Vector2(0, -4))


func _key(at: Vector2) -> void:
	var brass := Color("e2a347")
	draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), brass, false, 2)
	draw_rect(Rect2(at + Vector2(-1, 4), Vector2(2, 9)), brass)
	for y in [8, 11]:
		draw_rect(Rect2(at + Vector2(1, y), Vector2(3, 2)), brass)
