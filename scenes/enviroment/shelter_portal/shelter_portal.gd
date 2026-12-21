@tool
extends Node2D

const RUNES := [
	["101","111","010","010"], ["010","101","010","100"],
	["100","111","101","001"], ["101","010","101","101"],
]


func _disc(rx: int, ry: int, offset: int, color: Color) -> void:
	for y in range(-ry, ry + 1):
		var x := roundi(rx * sqrt(1.0 - pow(float(y) / (ry + 0.4), 2)))
		draw_rect(Rect2(-x, y + offset, 2 * x + 1, 1), color)


func _draw() -> void:
	_disc(22, 15, 4, Color("171522"))
	_disc(21, 14, 4, Color("454458"))
	_disc(21, 14, 2, Color("777587"))
	_disc(21, 14, 1, Color("282838"))
	_disc(20, 14, 0, Color("9493a1"))
	_disc(19, 13, 0, Color("424456"))
	_disc(13, 9, 0, Color("d4ac60"))
	_disc(12, 8, 0, Color("132633"))
	_disc(10, 7, 0, Color("1b646b"))
	_disc(9, 6, 0, Color("143d50"))
	for i in 12:
		var pos := (Vector2.RIGHT.rotated(i * TAU / 12) * Vector2(16, 11)).round()
		var rune: Array = RUNES[i % 4]
		for y in 4:
			for x in 3:
				if rune[y][x] == "1":
					draw_rect(Rect2(pos + Vector2(x - 1, y - 2), Vector2.ONE), Color("88ffe5"))
	for y in range(-5, 6):
		var width := 5 - absi(y)
		draw_rect(Rect2(-width, y, width * 2 + 1, 1), Color("54dcca"))
		if width >= 2:
			draw_rect(Rect2(2 - width, y, width * 2 - 3, 1), Color("14757e"))
	draw_rect(Rect2(-1, -1, 3, 3), Color("fff5be"))
