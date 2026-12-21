extends "res://scenes/enemies/catalog_enemy.gd"

const ARROW_TEXTURE := preload("res://assets/characters/player/soldier/Arrow.png")

@onready var skeleton_visual: Node2D = $SkeletonVisual


func _ready() -> void:
	super._ready()
	skeleton_visual.arrow_released.connect(_release_arrow)


func _physics_process(delta: float) -> void:
	var before := global_position
	super._physics_process(delta)
	if is_dead:
		return
	var motion := (global_position - before) / maxf(delta, 0.000001)
	var direction := motion.normalized()
	if motion.length_squared() <= 1.0 and is_instance_valid(player):
		direction = global_position.direction_to(player.global_position)
	skeleton_visual.set_motion(direction, motion.length())


func _shoot_projectile(_is_net: bool) -> void:
	if not is_instance_valid(player) or is_dead:
		return
	skeleton_visual.shoot(global_position.direction_to(player.global_position))


func _release_arrow() -> void:
	if is_dead or not is_instance_valid(player):
		return
	var projectile := PROJECTILE_SCENE.instantiate() as Node2D
	projectile.set("projectile_texture", ARROW_TEXTURE)
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	host.add_child(projectile)
	projectile.global_position = global_position
	projectile.call("launch", player, attack_damage, false)


func _finish_death() -> void:
	velocity = Vector2.ZERO
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	is_targeted = false
	health_bar.hide()
	name_label.hide()
	queue_redraw()
	var sprite: AnimatedSprite2D = skeleton_visual.get_node("Sprite")
	sprite.speed_scale = 1.0
	sprite.play(&"death")
	await sprite.animation_finished
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.65)
	fade.tween_callback(queue_free)
