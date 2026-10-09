extends Node2D
## Mirror the front-facing Soldier horizontally when moving left.

signal bow_released

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	sprite.frame_changed.connect(_on_frame_changed)


func play_attack(ranged: bool, direction: Vector2) -> void:
	if absf(direction.x) > 0.01:
		scale.x = -1.0 if direction.x < 0.0 else 1.0
	sprite.speed_scale = 1.0
	sprite.stop()
	sprite.play(&"bow" if ranged else &"sword")


func _on_frame_changed() -> void:
	if sprite.animation == &"bow" and sprite.frame == 6:
		bow_released.emit()


func set_motion(direction: Vector2, speed: float, dashing: bool, dead: bool) -> void:
	if not dead and sprite.animation in [&"sword", &"bow"] and sprite.is_playing():
		return
	if speed > 1.0 and not dead:
		if direction.x < -0.01:
			scale.x = -1.0
		elif direction.x > 0.01:
			scale.x = 1.0
	var action: StringName = &"death" if dead else (&"walk" if speed > 1.0 else &"idle")
	if sprite.animation != action or not sprite.is_playing() and action != &"death":
		sprite.play(action)
	sprite.speed_scale = clampf(speed / 220.0, 0.65, 1.8) if action == &"walk" else 1.0
	if dashing and not dead:
		sprite.speed_scale = 1.8
