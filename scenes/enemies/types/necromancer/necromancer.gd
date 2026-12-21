extends "res://scenes/enemies/catalog_enemy.gd"

const ARCHER := preload("res://scenes/enemies/types/skeleton_archer/skeleton_archer.tscn")
const SPEARMAN := preload("res://scenes/enemies/types/skeleton_spearman/skeleton_spearman.tscn")
const CAST_FRAME := 5
const SUMMON_INTERVAL := 5.0

@export_range(1, 2) var summons_per_cast := 1
var summons: Array[BaseEnemy] = []
var summon_cooldown := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	super._ready()
	sprite.frame_changed.connect(_on_frame_changed)


func _draw() -> void:
	draw_target_highlight()


func _process_special_ranged(delta: float) -> void:
	summon_cooldown = maxf(0.0, summon_cooldown - delta)
	if sprite.animation == &"attack" and sprite.is_playing():
		velocity = Vector2.ZERO
		return
	if is_instance_valid(player) and distance_to_player() <= detection_radius:
		sprite.flip_h = player.global_position.x < global_position.x
		if summon_cooldown <= 0.0:
			summons = summons.filter(func(unit): return is_instance_valid(unit) and not unit.is_dead)
			if summons.size() < 4 * summons_per_cast:
				summon_cooldown = SUMMON_INTERVAL
				velocity = Vector2.ZERO
				sprite.play(&"attack")
				return
	var before := global_position
	super._process_special_ranged(delta)
	var motion := (global_position - before) / maxf(delta, 0.000001)
	if absf(motion.x) > 1.0:
		sprite.flip_h = motion.x < 0.0
	WalkCycle.play(sprite, motion.length(), 14.0)


func _on_frame_changed() -> void:
	if is_dead or sprite.animation != &"attack" or sprite.frame != CAST_FRAME:
		return
	var room := get_parent()
	while room != null and not room is BaseRoom:
		room = room.get_parent()
	var count := mini(summons_per_cast, 4 * summons_per_cast - summons.size())
	for index in range(count):
		var offset := Vector2(0, 64) if count == 1 else Vector2(-64 if index == 0 else 64, 48)
		var target := global_position + offset
		if room is BaseRoom:
			target = room._keep_spawn_inside_room(target, global_position)
		var scene := ARCHER if random.randi_range(0, 1) == 0 else SPEARMAN
		var skeleton := scene.instantiate() as BaseEnemy
		skeleton.position = get_parent().to_local(target)
		get_parent().add_child(skeleton)
		summons.append(skeleton)
		if room is BaseRoom:
			room.register_enemy(skeleton)


func _finish_death() -> void:
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	is_targeted = false
	health_bar.hide()
	name_label.hide()
	queue_redraw()
	sprite.play(&"death")
	await sprite.animation_finished
	queue_free()
