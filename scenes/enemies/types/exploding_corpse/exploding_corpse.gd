extends "res://scenes/enemies/catalog_enemy.gd"

const FUSE_SECONDS := 1.0
const BLAST_RADIUS := 90.0
const BLAST_DAMAGE := 12.0
const ELEMENT := "fire"

var fuse_left := 0.0


func _configure_behavior() -> void:
	super._configure_behavior()
	# The blast is the only attack. Include its element in the usual loot roll.
	add_attack_effect({"type": ELEMENT})


func uses_default_movement() -> bool:
	return fuse_left <= 0.0


func _attack_player() -> void:
	fuse_left = FUSE_SECONDS
	_play_attack()
	var frames: SpriteFrames = $OrcSprite.sprite_frames
	$OrcSprite.speed_scale = frames.get_frame_count(&"attack") / (frames.get_animation_speed(&"attack") * FUSE_SECONDS)
	queue_redraw()


func _physics_process(delta: float) -> void:
	var armed := fuse_left > 0.0
	super._physics_process(delta)
	if not armed or is_dead:
		return
	fuse_left = maxf(0.0, fuse_left - delta)
	var progress := 1.0 - fuse_left / FUSE_SECONDS
	var flash := 0.5 - 0.5 * cos(TAU * (2.0 * progress + 3.0 * progress * progress))
	$OrcSprite.self_modulate = Color.WHITE.lerp(Color(2.4, 0.45, 0.25), flash)
	queue_redraw()
	if fuse_left <= 0.00001:
		_die()


func _draw() -> void:
	super._draw()
	if is_dead or fuse_left <= 0.0:
		return
	var progress := 1.0 - fuse_left / FUSE_SECONDS
	draw_circle(Vector2.ZERO, BLAST_RADIUS, Color(1.0, 0.12, 0.02, 0.10 + 0.15 * progress))
	draw_arc(Vector2.ZERO, BLAST_RADIUS, 0, TAU, 48, Color("e34320"), 3)
	draw_arc(Vector2.ZERO, BLAST_RADIUS, -PI / 2, TAU * progress - PI / 2, 48, Color("ffdc68"), 4)


func _finish_death() -> void:
	$OrcSprite.self_modulate = Color.WHITE
	super._finish_death()
	if not is_instance_valid(player) or distance_to_player() > BLAST_RADIUS:
		return
	if player is Player:
		if not player.has_resistance(ELEMENT):
			player.take_damage(BLAST_DAMAGE * (1.0 - player.fire_resistance), ELEMENT)
	else:
		player.call("take_damage", BLAST_DAMAGE)
