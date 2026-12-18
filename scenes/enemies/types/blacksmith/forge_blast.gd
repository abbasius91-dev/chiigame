extends Node2D

const FLASH_TIME := 0.24
const PIXEL := 4

var smith: BaseEnemy
var radius: int
var delay: float
var damage: float
var elapsed := 0.0


func arm(source: BaseEnemy, center: Vector2, size: int, duration: float, amount: float) -> void:
	smith = source
	global_position = center
	radius = size
	delay = duration
	damage = amount
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow
	z_index = 1


func _physics_process(delta: float) -> void:
	if not is_instance_valid(smith) or smith.is_dead:
		queue_free()
		return
	var warning := elapsed < delay
	elapsed += delta
	if warning and elapsed >= delay:
		if is_instance_valid(smith.player) and global_position.distance_to(smith.player.global_position) <= radius:
			smith.deal_damage_to_player(damage)
	if elapsed >= delay + FLASH_TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if elapsed < delay:
		var progress := elapsed / delay
		_disk(radius, Color(0.98, 0.12, 0.02, 0.22))
		_disk(radius * progress, Color(1, 0.35, 0.02, 0.35))
		_ring(radius, Color("ff5026").lerp(Color("ffef82"), progress))
	else:
		var fade := (elapsed - delay) / FLASH_TIME
		_disk(radius, Color(1, 0.36, 0.04, 0.85 * (1.0 - fade)))
		_disk(radius * (1.0 - fade), Color(1, 0.94, 0.54, 1.0 - fade))
		_ring(radius * (0.6 + fade * 0.4), Color(1, 0.79, 0.22, 1.0 - fade))


func _disk(r: float, color: Color) -> void:
	for row in range(-roundi(r / PIXEL), roundi(r / PIXEL)):
		var y := row * PIXEL
		var dy := y + PIXEL * 0.5
		var width := snappedf(sqrt(maxf(0.0, r * r - dy * dy)), PIXEL)
		draw_rect(Rect2(-width, y, width * 2, PIXEL), color)


func _ring(r: float, color: Color) -> void:
	var steps := ceili(TAU * r / PIXEL)
	for i in steps:
		var point := Vector2.from_angle(TAU * i / steps) * r
		draw_rect(Rect2(point.snapped(Vector2.ONE * PIXEL) - Vector2.ONE * 2, Vector2.ONE * PIXEL), color)
