extends Node2D

signal arrow_released

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	sprite.frame_changed.connect(_on_frame_changed)


func shoot(direction: Vector2) -> void:
	_face(direction)
	sprite.stop()
	sprite.play(&"bow")


func set_motion(direction: Vector2, speed: float) -> void:
	if sprite.animation == &"bow" and sprite.is_playing():
		return
	_face(direction)
	var action: StringName = &"walk" if speed > 1.0 else &"idle"
	if sprite.animation != action or not sprite.is_playing():
		sprite.play(action)


func _face(direction: Vector2) -> void:
	if absf(direction.x) > 0.01:
		scale.x = -1.0 if direction.x < 0.0 else 1.0


func _on_frame_changed() -> void:
	if sprite.animation == &"bow" and sprite.frame == 6:
		arrow_released.emit()
