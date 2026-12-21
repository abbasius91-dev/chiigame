extends Node2D

const INK := Color("201621")
const WOOD := Color("8c482d")
const EDGE := Color("d88a42")
const BRASS := Color("ffd379")

@export var kind := "workbench"
@export var repaired := false


func _plank(x: int, y: int, width: int, height: int) -> void:
	draw_rect(Rect2(x, y, width, height), INK)
	draw_rect(Rect2(x + 1, y + 1, width - 2, height - 2), WOOD)
	draw_rect(Rect2(x + 1, y + 1, width - 2, 1), EDGE)


func _draw() -> void:
	var arsenal := kind == "arsenal"
	if kind == "merchant":
		_draw_trader()
	draw_rect(Rect2(-19, 3, 38, 6), Color("17111e"))
	for x in [-17, 12]:
		var top := -19 if arsenal else -7
		if not repaired and x > 0:
			top = 1
		_plank(x, top, 6, 9 - top)
		draw_rect(Rect2(x + 1, 5, 4, 2), BRASS if repaired else Color("826955"))
	for y in [-7, -3, 1]:
		_plank(-20, y, 40 if repaired else 23 - y, 5)
	if arsenal:
		_plank(-19, -16, 38 if repaired else 17, 6)
		for x in [-11, 0, 11]:
			if not repaired and x >= 0:
				continue
			draw_rect(Rect2(x - 2, -21, 5, 24), INK)
			draw_rect(Rect2(x - 1, -13, 3, 15), Color("8c99ac"))
			draw_rect(Rect2(x - 1, -13, 1, 14), Color("f5f9e7"))
			draw_rect(Rect2(x, -19, 1, 5), WOOD)
			draw_rect(Rect2(x - 1, -21, 3, 2), BRASS)
			draw_rect(Rect2(x - 4, -15, 9, 2), BRASS)
		if repaired:
			draw_rect(Rect2(-6, -9, 13, 13), BRASS)
			draw_rect(Rect2(-5, -8, 11, 11), Color("942f3a"))
			draw_rect(Rect2(-2, -5, 5, 5), BRASS)
	elif kind == "merchant":
		for x in [-8, 5]:
			draw_rect(Rect2(x, -8, 5, 4), INK)
			for i in 2:
				draw_rect(Rect2(x + 1 + i * 2, -7, 1, 3), Color("f7e3bb"))
		for i in (3 if repaired else 1):
			var x := -17 + i * 4
			draw_rect(Rect2(x, -4, 5, 2), Color("a35323"))
			draw_rect(Rect2(x, -5, 5, 1), BRASS)
		if repaired:
			draw_rect(Rect2(12, -12, 4, 6), INK)
			draw_rect(Rect2(10, -9, 8, 6), INK)
			draw_rect(Rect2(11, -8, 6, 4), Color("cd3444"))
			draw_rect(Rect2(12, -8, 2, 2), Color("ffd9a0"))
			draw_rect(Rect2(12, -12, 4, 2), BRASS)
	else:
		for x in [-15, -8]:
			draw_rect(Rect2(x + 2, -15, 3, 6), INK)
			draw_rect(Rect2(x, -11, 7, 7), INK)
			draw_rect(Rect2(x + 1, -9, 5, 4), Color("35cdb7") if x < -10 else Color("b559cd"))
			draw_rect(Rect2(x + 1, -15, 5, 2), BRASS)
			draw_rect(Rect2(x + 2, -10, 1, 3), Color.WHITE)
		if repaired:
			for x in [1, 9]:
				draw_rect(Rect2(x, -10, 8, 11), INK)
				draw_rect(Rect2(x, -10, 7, 9), Color("edcb8a"))
				for y in [-8, -6, -4]:
					draw_rect(Rect2(x + 1, y, 4, 1), WOOD)
	if not repaired:
		for i in 5:
			_plank(3 + i * 3, -10 + i * 3, 6, 6)
		for i in 6:
			var x := (i * 7) % 21
			var y := 4 + i % 3 * 2
			draw_rect(Rect2(x, y, 6, 4), INK)
			draw_rect(Rect2(x + 1, y, 4, 3), Color("756675"))
			draw_rect(Rect2(x + 1, y, 3, 1), Color("b09a8f"))


func _draw_trader() -> void:
	var palette := {
		"#": INK, "v": Color("552753"), "p": Color("a54765"), "g": BRASS,
		"b": Color("efdeb6"), "s": Color("b89477"), "e": Color("61efcb"),
	}
	var rows := [
		"......#########......",
		"....##ppppppppv##....",
		"...#ppvvvvvvvvvvv#...",
		"..#pvvgvvvvvvvgvvv#..",
		"..#vgggggggggggggv#..",
		".#vg#############gv#.",
		".#v#sbbbbbbbbbbbs#v#.",
		".#v#sbbbbbbbbbbbs#v#.",
		".#v#sb####b####bs#v#.",
		".#v#sb##e#b#e##bs#v#.",
		".#v#sb####b####bs#v#.",
		".#vv#sbbb###bbbs#vv#.",
		"..#vv##bbbbbbb##vv#..",
		".#ppvvsb#b#b#bsvvpp#.",
		"#pvvgv#sssssss#vgvvp#",
		"#vvvvgv#######vgvvvv#",
		"#vv#vvgvvvvvvvgvv#vv#",
		"#pp#vvvgggggggvvv#pp#",
		"#vv#vvvvvgegvvvvv#vv#",
	]
	for y in rows.size():
		for x in rows[y].length():
			var pixel: String = rows[y][x]
			if pixel != ".":
				draw_rect(Rect2(x - 10, y - 26, 1, 1), palette[pixel])
