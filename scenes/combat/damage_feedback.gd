class_name DamageFeedback
extends Node

signal flash_changed(color: Color)

const FLASH_DURATION := 0.16
const FLOAT_DURATION := 0.75
const FLOAT_DISTANCE := 34.0

var flash_time_left := 0.0
var target: CanvasItem


func _ready() -> void:
	target = get_parent() as CanvasItem
	set_process(false)


func play(amount: float, color := Color(1.0, 0.18, 0.18)) -> void:
	if amount <= 0.0 or not is_instance_valid(target):
		return
	flash_time_left = FLASH_DURATION
	target.self_modulate = color
	flash_changed.emit(color)
	set_process(true)
	_spawn_damage_number(amount)


func _process(delta: float) -> void:
	flash_time_left = maxf(0.0, flash_time_left - delta)
	if flash_time_left > 0.0:
		return
	if is_instance_valid(target):
		target.self_modulate = Color.WHITE
	flash_changed.emit(Color.TRANSPARENT)
	set_process(false)


func _exit_tree() -> void:
	if is_instance_valid(target):
		target.self_modulate = Color.WHITE


func _spawn_damage_number(amount: float) -> void:
	var host := get_tree().current_scene
	var owner_2d := target as Node2D
	if host == null or owner_2d == null:
		return

	var label := Label.new()
	label.text = _format_damage(amount)
	label.z_index = 4096
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size = Vector2(72.0, 28.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(1.0, 0.24, 0.18))
	label.add_theme_color_override("font_outline_color", Color(0.12, 0.0, 0.0, 1.0))
	label.add_theme_constant_override("outline_size", 5)
	host.add_child(label)
	label.global_position = owner_2d.global_position + Vector2(-36.0, -52.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position", label.global_position + Vector2(0.0, -FLOAT_DISTANCE), FLOAT_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, FLOAT_DURATION).set_delay(0.18)
	tween.chain().tween_callback(label.queue_free)


func _format_damage(amount: float) -> String:
	if is_equal_approx(amount, roundf(amount)):
		return "-%d" % int(roundf(amount))
	return "-%.1f" % amount
