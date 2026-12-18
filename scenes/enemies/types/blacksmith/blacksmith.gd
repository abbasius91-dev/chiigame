extends BaseEnemy

const Blast := preload("res://scenes/enemies/types/blacksmith/forge_blast.gd")

@export var enemy_id := "blacksmith"
@export var detection_radius := 360.0
@export var attack_damage := 5.0
@export_range(1.0, 10.0) var attack_cooldown := 2.5
@export_range(0.5, 5.0) var warning_duration := 1.2
@export_range(24, 160, 4) var blast_radius := 64

var move_speed := 0.0
var strike_left := 0.8


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return
	if distance_to_player() > detection_radius:
		strike_left = maxf(0.8, strike_left - delta)
		$Forge.set_pose(0)
		return

	strike_left -= delta
	if strike_left <= 0.0:
		strike_left = attack_cooldown
		var blast := Blast.new()
		var host := get_tree().current_scene
		if host == null:
			host = get_tree().root
		host.add_child(blast)
		blast.arm(self, player.global_position, blast_radius, warning_duration, attack_damage)
		tree_exiting.connect(blast.queue_free, CONNECT_ONE_SHOT)

	if attack_cooldown - strike_left < 0.16:
		$Forge.set_pose(3)
	elif strike_left < 0.10:
		$Forge.set_pose(2)
	elif strike_left < 0.65:
		$Forge.set_pose(1)
	else:
		$Forge.set_pose(0)


func apply_knockback(_direction: Vector2, _strength: float, _duration: float) -> void:
	pass


func _draw() -> void:
	draw_target_highlight()
