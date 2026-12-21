@tool
extends Node2D


func _draw() -> void:
	# Two iron-bound oak leaves, drawn on the prison tiles' pixel grid.
	draw_rect(Rect2(-24, -16, 48, 32), Color("15131c"))
	for i in 8:
		var x := -23 + i * 6
		draw_rect(Rect2(x, -15, 5, 30), Color("573334" if i % 2 else "704239"))
		draw_rect(Rect2(x, -15, 1, 29), Color("935538"))
	for x in [-24, -2, 20]:
		draw_rect(Rect2(x, -16, 4, 32), Color("282533"))
		draw_rect(Rect2(x, -16, 1, 32), Color("80717a"))
	for y in [-16, -9, 5, 12]:
		draw_rect(Rect2(-24, y, 48, 4), Color("242331"))
		draw_rect(Rect2(-24, y, 48, 2), Color("565365"))
		for x in [-23, -17, -6, 4, 15, 21]:
			draw_rect(Rect2(x, y + 1, 2, 2), Color("bb8751"))
	for x in [-13, 0, 13]:
		draw_rect(Rect2(x - 5, -5, 10, 10), Color("211922"))
		draw_rect(Rect2(x - 4, -4, 8, 8), Color("a65b2c"))
		draw_rect(Rect2(x - 3, -4, 6, 7), Color("efaf48"))
		draw_rect(Rect2(x - 2, -3, 4, 3), Color("211922"))
		draw_rect(Rect2(x - 1, 0, 2, 2), Color("211922"))
