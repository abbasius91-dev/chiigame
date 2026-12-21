@tool
extends Node2D


func _draw() -> void:
	var ink := Color("211721")
	var wood := Color("96512c")
	var gold := Color("f0ad52")
	for x in [-17, 13]:
		draw_rect(Rect2(x, -19, 5, 27), ink)
		draw_rect(Rect2(x + 1, -18, 3, 25), wood)
		draw_rect(Rect2(x, -17, 5, 2), gold)
	for y in [-14, -8, -2, 4]:
		draw_rect(Rect2(-19, y, 38, 5), ink)
		draw_rect(Rect2(-18, y + 1, 36, 3), wood)
		draw_rect(Rect2(-18, y + 1, 36, 1), Color("c5763b"))
		for x in [-16, 15]:
			draw_rect(Rect2(x, y + 2, 2, 1), gold)
	for x in [-10, 0, 10]:
		draw_rect(Rect2(x - 2, -21, 5, 23), ink)
		draw_rect(Rect2(x - 1, -13, 3, 14), Color("8893aa"))
		draw_rect(Rect2(x - 1, -13, 1, 13), Color("efe5ca"))
		draw_rect(Rect2(x, -19, 1, 5), Color("cc693e"))
		draw_rect(Rect2(x - 1, -21, 3, 2), gold)
		draw_rect(Rect2(x - 4, -15, 9, 2), gold)
	draw_rect(Rect2(-6, -10, 13, 13), ink)
	draw_rect(Rect2(-5, -9, 11, 11), Color("bd8844"))
	draw_rect(Rect2(-4, -8, 9, 9), Color("812733"))
	draw_rect(Rect2(-2, -6, 5, 5), gold)
