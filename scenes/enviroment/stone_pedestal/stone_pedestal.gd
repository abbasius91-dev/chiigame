@tool
extends Node2D


func _draw() -> void:
	var ink := Color("211b29")
	var edge := Color("a49a8e")
	draw_rect(Rect2(-12, -17, 24, 27), ink)
	draw_rect(Rect2(-10, -9, 20, 14), Color("625866"))
	for x in [-9, -7, 6, 8]:
		draw_rect(Rect2(x, -8, 1, 12), edge)
	for y in [-12, 5]:
		draw_rect(Rect2(-11, y, 22, 4), Color("483e4a"))
		draw_rect(Rect2(-11, y, 22, 1), edge)
		draw_rect(Rect2(-10, y + 2, 20, 1), Color("796c72"))
	draw_rect(Rect2(-11, -16, 22, 4), edge)
	draw_rect(Rect2(-9, -15, 18, 2), Color("776e74"))
	draw_rect(Rect2(-4, -7, 8, 10), ink)
	draw_rect(Rect2(-3, -6, 6, 8), Color("b58243"))
	draw_rect(Rect2(-2, -5, 4, 3), ink)
	draw_rect(Rect2(-1, -2, 2, 3), ink)
