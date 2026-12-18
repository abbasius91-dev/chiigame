extends Node2D

const INK := Color("211927")
const PALETTE := {
	"#": INK, "s": Color("424056"), "m": Color("778098"), "h": Color("c1d2d5"),
	"b": Color("643333"), "r": Color("ab4829"), "o": Color("e68137"),
	"t": Color("d88754"), "p": Color("ffc37a"), "y": Color("ffe688"),
}
const SMITH := [
	".....#####.....",
	"....#ppppt#....",
	"...#tpptttb#...",
	"...#bbbbbbb#...",
	"...#by#tt#y#...",
	"..#trrroorrt#..",
	"..##robbbor##..",
	".#pt#rooorr#pp#",
	"#pttb#rorb#tpt#",
	"#ttbb#brb#bttb#",
	".#bb#rybryr#bb#",
	"..##brrrbbb#ss#",
	"...#sssssss#mm#",
	"..#bbbyyybbb##.",
	"..#sbbrrrbbbs#.",
	"..#ssbbbbbbs#..",
	"..#ssm#..#ms#..",
	".#bbbb#..#bbb#.",
	".######..#####.",
]
const ANVIL := [
	"...#yyyyyo#....",
	"####ooooor#####",
	"#hhhhhhhhhhhhm#",
	".#mmmmmmmmmmm#.",
	"..###ssmss###..",
	".....#sms#.....",
	"....#smmsm#....",
	"...#mmmmsss#...",
	"...#########...",
]
const HAMMER := ["#######", "#hhmhh#", "#msssm#", "#msssm#", "#######"]

var pose := 0


func set_pose(value: int) -> void:
	if pose != value:
		pose = value
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-8, 2, 17, 3), Color(0, 0, 0, 0.45))
	_stamp(SMITH, -6, -15 + int(pose == 3))
	_stamp(ANVIL, -7, -3)
	var head: Vector2 = [Vector2(-8, -10), Vector2(-8, -16), Vector2(-5, -12), Vector2(-2, -6)][pose]
	var grip := Vector2(-5, -6 if pose != 1 else -9)
	for i in 9:
		var point := grip.lerp(head, i / 8.0).round()
		draw_rect(Rect2(point - Vector2.ONE, Vector2(3, 3)), INK)
	for i in 9:
		draw_rect(Rect2(grip.lerp(head, i / 8.0).round(), Vector2.ONE), PALETTE.o)
	_stamp(["####", "#mm#", "#ss#", ".##."], int(grip.x) - 2, int(grip.y) - 1)
	_stamp(HAMMER, int(head.x) - 3, int(head.y) - 2)
	if pose == 3:
		for spark in [Vector2(-6, -4), Vector2(-8, -7), Vector2(4, -6), Vector2(6, -9), Vector2(7, -5)]:
			draw_rect(Rect2(spark, Vector2.ONE), PALETTE.y)


func _stamp(rows: Array, x: int, y: int) -> void:
	for row: String in rows:
		for column in row.length():
			var key := row[column]
			if key != ".":
				draw_rect(Rect2(x + column, y, 1, 1), PALETTE[key])
		y += 1
