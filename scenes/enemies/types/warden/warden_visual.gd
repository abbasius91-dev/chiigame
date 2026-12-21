@tool
extends Node2D

const INK := Color("1a1421")
const GOLD := Color("efad49")
const BONE := Color("ffe5af")
const STEEL := Color("77788a")
const IRON := Color("393749")
const FLAME := Color("ff651c")
const PALETTE := {
	"#": INK, "s": Color("324330"), "g": Color("5b8239"), "G": Color("99b64b"),
	"b": BONE, "d": Color("bf8960"), "t": Color("784239"), "o": GOLD,
	"a": IRON, "h": STEEL, "f": FLAME, "y": Color("fff06a"), "r": Color("9d2526"),
}
const ORC := [
	".....########.....",
	"....#GGGGgggg#....",
	"...#GGgggggtsg#...",
	"#..#ggggggtggs#..#",
	"g##sGGgggtggGgs##g",
	"sggss###gg###ssggs",
	".#sg#ry#GG#yr#gss.",
	"..#ggssggggssgg#..",
	"...#gsG#gg#Gsg#...",
	"...#bggssssggb#...",
	"...#bb######bb#...",
	"...#gdbb##bbdg#...",
	"....#ggGGgggs#....",
	".....#ssggss#.....",
	"......######......",
]
const SKULL := [
	".....########.....",
	"....#bbbbdbbb#....",
	"...#bbbbdbbbbd#...",
	"...#bbbd#bbbbd#...",
	"...#dbbbbbbbbd#...",
	"...#d####b####d...",
	"...#b#ff#d#ff#b...",
	"...#d#yy#b#yy#d...",
	"....#ddb##bdd#....",
	"...#b#bb##bb#b#...",
	"...#bb#dddd#bb#...",
	"...#dbbbbbbbbd#...",
	"....#d#b#b#bd#....",
	".....#dbbbbd#.....",
	"......######......",
]
const SHOULDER := [
	"....#.....#..",
	"...#b#...#b#.",
	"...#d#..#bd#.",
	"..##a####d##.",
	".#hhhhhhhhaa#",
	"#haaaaaaaaah#",
	"#aaa#oo#aaaa#",
	"#oa#obbo#aao#",
	".#oo#oo#ooo#.",
	"..#########..",
]
const BOOT := [
	"...#######.",
	"..#hhhaaah#",
	"..#haa#aa#.",
	"..#aooooa#.",
	"...#aaah#..",
	"..#hhaaa#..",
	".#hhhaaa#..",
	"#haaaaaa#..",
	"#aoooooa#..",
	".#######...",
]
const AXE := [
	"...##.......##...",
	"..#bh##...##hb#..",
	".#bhhaa###aahhb#.",
	".#bhaaoooooaahb#.",
	"#bhaaao#y#oaaahb#",
	"#bhaaro#f#oraahb#",
	"#bhaaroooooraahb#",
	"#bhaaa#####aaahb#",
	".#baa#.....#aab#.",
	".#ba#.......#ab#.",
	"..##.........##..",
]
var clock := 0.0
var walk := 0.0
var stride_phase := 0.0
var foot_offset := 0
@onready var previous_position := global_position
var lift := 0.0
var crouch := 0
var spin := 0.0
var burning := false
var flare := 0.0
var dazed := false
var swinging := false


func animate(boss: BaseEnemy, delta: float) -> void:
	clock += delta
	var progress: float = 1.0 - boss.timer / boss.duration
	var changing: bool = boss.state == boss.State.TRANSFORM
	burning = boss.burning or (changing and progress >= 0.58)
	flare = sin(progress * PI) if changing else 0.0
	dazed = boss.stunned
	crouch = roundi(9 * flare) if changing else (4 if dazed else 0)
	var distance := boss.global_position.distance_to(previous_position)
	previous_position = boss.global_position
	if boss.velocity.length_squared() > 1.0 and distance > 0.001 and boss.state != boss.State.CHARGE:
		# Each planted boot travels six local pixels from front to back.
		stride_phase = fposmod(stride_phase + distance / (12.0 * global_transform.x.length()), 1.0)
		foot_offset = roundi(3.0 - absf(stride_phase - 0.5) * 12.0)
		walk = roundf(sin(stride_phase * TAU) * 2.0)
	else:
		walk = 0.0
		foot_offset = 0
	spin = progress * TAU * 5 if boss.state == boss.State.SPIN else 0.0
	swinging = boss.state == boss.State.STRIKE or boss.state == boss.State.CHARGE
	lift = progress if boss.state == boss.State.WINDUP else 0.0
	if absf(boss.aim.x) > 0.05:
		scale.x = absf(scale.x) * signf(boss.aim.x)
	queue_redraw()


func _sprite(rows: Array, x: int, y: int, mirror := false) -> void:
	for row in rows.size():
		var pixels: String = rows[row]
		for col in pixels.length():
			var pixel := pixels[col]
			if pixel != ".":
				var color: Color = PALETTE[pixel]
				if rows == AXE and burning and pixel in ["b", "h"]:
					color = Color("fff481") if pixel == "b" else FLAME
				_box(x + (pixels.length() - col - 1 if mirror else col), y + row, 1, 1, color)


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _fire(x: int, y: int, size: int) -> void:
	var t := int(clock * 12) + x * 5
	var height := size + absi(t % 6)
	for i in height:
		var shift := roundi(sin(t + i * 0.6))
		var width := 1 + (height - i) / 5
		_box(x + shift - width, y - i, width * 2, 1, FLAME if i < height - 2 else Color("d82f18"))
		if i < height * 0.66:
			_box(x + shift - 1, y - i, 2, 1, Color("fff072"))
	_box(x + 1, y - height - absi(t % 5), 1, 1, GOLD)


func _draw() -> void:
	var y := -30 + crouch + roundi(sin(clock * 3)) + int(absf(walk) * 0.5)
	var skin := BONE if burning else Color("73923d")
	_box(-14, 1, 28, 4, Color("160e1b91"))
	if burning or flare > 0.18:
		for x in range(-15, 16, 3):
			_fire(x, y + 4, 14 + int(flare * 12) - absi(x) / 3)
	for side in [-1, 1]:
		var foot := int(minf(0, walk * side))
		var leg: int = side * (7 - foot_offset) - 4
		_box(leg, -12 + foot, 8, 9, INK)
		_box(leg + 1, -11 + foot, 6, 6, Color("543332"))
		_sprite(BOOT, leg - (2 if side < 0 else 0), -7 + foot, side > 0)
	# Plate cuirass, or exposed ribs over a burning sternum.
	_box(-11, y, 22, 18, INK)
	_box(-9, y + 1, 18, 13, IRON)
	if burning:
		_fire(0, y + 14, 8)
		for i in 3:
			for side in [-1, 1]:
				_box(side * 5 - 3, y + 6 + i * 3, 6, 2, BONE)
				_box(side * 8 - 1, y + 7 + i * 3, 2, 2, Color("b97950"))
	else:
		for side in [-1, 1]:
			for i in 4:
				_box(side * (8 - i * 2) - 1, y + 5 + i, 2, 1, STEEL)
				_box(side * (8 - i * 2) - 1, y + 10 + i, 2, 1, INK)
			_box(side * 7 - 1, y + 7, 2, 2, GOLD)
		for i in 8:
			_box(-9 + 2 * i, y + 13 - i, 3, 2, Color("854127"))
			_box(-9 + 2 * i, y + 13 - i, 2, 1, Color("bf7140"))
	_box(-11, y + 14, 22, 4, INK)
	_box(-10, y + 15, 20, 2, Color("854127"))
	_box(-3, y + 14, 6, 4, GOLD)
	_box(-2, y + 15, 4, 2, INK)
	_box(-4, y + 18, 8, 5, Color("a52927"))
	_box(-2, y + 18, 4, 7, Color("721f29"))
	for i in 3:
		_box(-10 + 2 * i, y + 17, 1, 4 + i, GOLD)
		_box(-10 + 2 * i, y + 20 + i, 2, 1, GOLD)
	var grip := Vector2(4, y + 13 - roundi(lift * 6))
	var dir := Vector2.from_angle(-0.56 - lift * 1.0)
	if swinging:
		dir = Vector2.from_angle(0.42)
	if spin > 0:
		dir = Vector2(cos(spin), sin(spin) * 0.55)
	for side in [-1, 1]:
		var elbow := Vector2(side * 15, y + 12 - roundi(lift * 4))
		var hand := (grip + dir * (-12 if side < 0 else 7)).round()
		_arm(Vector2(side * 13, y + 2), elbow, hand, skin)
	_sprite(SHOULDER, -19, y - 4)
	_sprite(SHOULDER, 6, y - 4, true)
	_sprite(SKULL if burning else ORC, -8, y - 9)
	if dazed:
		for i in 3:
			_box(roundi(cos(clock * 5 + i * 2) * 9), y - 13 + i, 2, 2, GOLD)
	# Swing the haft through both fists and keep the blade on whole pixels.
	for i in range(-21, 19):
		var p: Vector2 = (grip + dir * i).round()
		_box(p.x - 1, p.y - 1, 3, 3, INK)
	for i in range(-20, 19):
		var p: Vector2 = (grip + dir * i).round()
		_box(p.x, p.y, 2, 2, GOLD if i % 6 == 0 else Color("a3562a"))
	for i in [-12, 7]:
		var p: Vector2 = (grip + dir * i).round()
		_box(p.x - 3, p.y - 3, 7, 7, INK)
		_box(p.x - 2, p.y - 2, 5, 5, skin)
		_box(p.x - 2, p.y + 1, 5, 1, Color("73482d"))
		for knuckle in [-2, 0, 2]:
			_box(p.x + knuckle, p.y - 2, 1, 2, BONE if burning else Color("aac44f"))
	var blade := (grip + dir * 19).round()
	if burning:
		for i in [-6, -3, 3, 6]:
			_fire(blade.x + i, blade.y, 6)
	_sprite(AXE, blade.x - 8, blade.y - 5)
	if flare > 0.25:
		for x in range(-15, 17, 4):
			_fire(x, y + 16, int(flare * 22))


func _arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, skin: Color) -> void:
	# Build a stepped contour around the two moving arm segments.
	for outline in [true, false]:
		for i in 13:
			var t := i / 12.0
			var upper := shoulder.lerp(elbow, t).round()
			var radius := (2 if burning else 4) + (1 if outline else 0)
			_box(upper.x - radius, upper.y - radius, radius * 2, radius * 2, INK if outline else skin)
			if not outline and not burning:
				_box(upper.x - radius, upper.y - 1, 2, 2, Color("48602b"))
				_box(upper.x - 1, upper.y - 1, 2, 1, Color("97af43"))
		for i in 13:
			var lower := elbow.lerp(hand, i / 12.0).round()
			var band := i in [2, 3, 8, 9]
			var color := GOLD if band else IRON
			var r := (4 if band else 3) + (1 if outline else 0)
			_box(lower.x - r, lower.y - r, r * 2, r * 2, INK if outline else color)
			if not outline and not band:
				_box(lower.x - 1, lower.y - 3, 2, 1, STEEL)
