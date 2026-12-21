extends RefCounted


## Stride is the ground covered in one full loop, measured in source pixels.
## Some sheets were authored with the grounded foot travelling to the right.
static func play(sprite: AnimatedSprite2D, speed: float, stride: float, reverse := false) -> void:
	if speed <= 1.0:
		sprite.play(&"idle")
		return
	var frames := sprite.sprite_frames
	var seconds := frames.get_frame_count(&"walk") / frames.get_animation_speed(&"walk")
	var distance := stride * sprite.global_transform.x.length()
	var rate := speed * seconds / distance
	sprite.play(&"walk", -rate if reverse else rate, reverse)
