extends Control

const READY_COLOR := Color(0.94, 0.79, 0.38, 1.0)
const COOLDOWN_COLOR := Color(0.38, 0.40, 0.43, 1.0)
const TRACK_COLOR := Color(0.07, 0.075, 0.085, 0.94)
const BORDER_COLOR := Color(0.62, 0.54, 0.38, 0.95)
const ICON_COLOR := Color(0.96, 0.94, 0.84, 1.0)
const ICON_DISABLED_COLOR := Color(0.48, 0.49, 0.51, 1.0)
const ATTACK_CENTER := Vector2(38, 38)
const DASH_CENTER := Vector2(110, 38)
const RADIUS := 29.0

var attack_cooldown_left := 0.0
var attack_cooldown_total := 1.0
var dash_cooldown_left := 0.0
var dash_cooldown_total := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_text = "J — активная атака    L — рывок"
	queue_redraw()


func set_cooldowns(attack_left: float, attack_total: float, dash_left: float, dash_total: float) -> void:
	attack_cooldown_left = maxf(0.0, attack_left)
	attack_cooldown_total = maxf(0.001, attack_total)
	dash_cooldown_left = maxf(0.0, dash_left)
	dash_cooldown_total = maxf(0.001, dash_total)
	queue_redraw()


func _draw() -> void:
	_draw_slot(ATTACK_CENTER, attack_cooldown_left, attack_cooldown_total)
	_draw_slot(DASH_CENTER, dash_cooldown_left, dash_cooldown_total)
	_draw_sword(ATTACK_CENTER, attack_cooldown_left <= 0.0)
	_draw_dash_arrow(DASH_CENTER, dash_cooldown_left <= 0.0)


func _draw_slot(center: Vector2, cooldown_left: float, cooldown_total: float) -> void:
	draw_circle(center, RADIUS + 4.0, Color(0.01, 0.012, 0.016, 0.65))
	draw_circle(center, RADIUS + 2.0, BORDER_COLOR)
	draw_circle(center, RADIUS, TRACK_COLOR)
	var ready_ratio := clampf(1.0 - cooldown_left / cooldown_total, 0.0, 1.0)
	if ready_ratio > 0.0:
		_draw_radial_fill(center, RADIUS - 3.0, ready_ratio, READY_COLOR if cooldown_left <= 0.0 else COOLDOWN_COLOR)
	draw_arc(center, RADIUS, 0.0, TAU, 48, Color(0.9, 0.83, 0.64, 0.42), 1.5, true)


func _draw_radial_fill(center: Vector2, radius: float, ratio: float, color: Color) -> void:
	var point_count := maxi(2, ceili(48.0 * ratio))
	var points := PackedVector2Array([center])
	for index in range(point_count + 1):
		var angle := -PI * 0.5 + TAU * ratio * float(index) / float(point_count)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(points, color)


func _draw_sword(center: Vector2, ready: bool) -> void:
	var color := ICON_COLOR if ready else ICON_DISABLED_COLOR
	# Blade, guard and pommel are deliberately simple so the icon stays readable at 58 px.
	draw_polygon(PackedVector2Array([
		center + Vector2(-4, 10), center + Vector2(3, 7),
		center + Vector2(13, -14), center + Vector2(9, -18),
		center + Vector2(-8, 5),
	]), PackedColorArray([color]))
	draw_line(center + Vector2(-10, 5), center + Vector2(3, 17), color, 4.0, true)
	draw_line(center + Vector2(-7, 14), center + Vector2(-1, 20), color, 5.0, true)


func _draw_dash_arrow(center: Vector2, ready: bool) -> void:
	var color := ICON_COLOR if ready else ICON_DISABLED_COLOR
	draw_line(center + Vector2(-15, 9), center + Vector2(10, -8), color, 5.0, true)
	draw_polygon(PackedVector2Array([
		center + Vector2(5, -14), center + Vector2(17, -13),
		center + Vector2(14, -1), center + Vector2(10, -8),
	]), PackedColorArray([color]))
	draw_line(center + Vector2(-17, 0), center + Vector2(-8, 0), color, 3.0, true)
	draw_line(center + Vector2(-14, -8), center + Vector2(-5, -8), color, 3.0, true)
