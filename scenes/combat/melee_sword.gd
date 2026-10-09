extends Node2D
## Swept hitbox for the sword already drawn in the Soldier attack animation.

const WINDUP := 0.14
const SWING_TIME := 0.22
const RECOVERY := 0.07
const HALF_ARC := 1.22
const BLADE_WIDTH := 3.0

var wielder: Player
var attacking := false
var elapsed := 0.0
var aim := 0.0
var reach := 58.0
var damage := 8.0
var previous_center := Vector2.ZERO
var hit_ids: Dictionary = {}


func _ready() -> void:
	wielder = get_parent() as Player
	visible = false


func start(direction: Vector2, attack_reach: float, attack_damage: float) -> void:
	attacking = true
	elapsed = 0.0
	aim = direction.angle()
	reach = maxf(20.0, attack_reach)
	damage = attack_damage
	hit_ids.clear()
	previous_center = wielder.global_position
	_update_pose(previous_center, 0.0)
	visible = true


func _physics_process(delta: float) -> void:
	if not attacking:
		return
	if wielder.is_dead:
		attacking = false
		visible = false
		return
	var end_time := minf(elapsed + delta, WINDUP + SWING_TIME + RECOVERY)
	var center := wielder.global_position
	if previous_center.distance_to(center) > 256.0:
		previous_center = center
	var travel := previous_center.distance_to(center) + reach * HALF_ARC * 2.0 * delta / SWING_TIME
	var steps := maxi(1, ceili(travel / 2.0))
	var enemies := get_tree().get_nodes_in_group("enemies")
	for index in range(1, steps + 1):
		var fraction := float(index) / float(steps)
		var time := lerpf(elapsed, end_time, fraction)
		_update_pose(previous_center.lerp(center, fraction), time)
		if time >= WINDUP and time <= WINDUP + SWING_TIME:
			_damage_contacts(enemies)
	elapsed = end_time
	previous_center = center
	if elapsed >= WINDUP + SWING_TIME + RECOVERY:
		attacking = false
		visible = false


func _update_pose(center: Vector2, time: float) -> void:
	global_position = center
	var phase := clampf((time - WINDUP) / SWING_TIME, 0.0, 1.0)
	global_rotation = aim + lerpf(-HALF_ARC, HALF_ARC, phase)


func _damage_contacts(enemies: Array[Node]) -> void:
	var blade_start := to_global(Vector2(10.0 + (reach - 10.0) * 0.3, 0))
	var blade_end := to_global(Vector2(reach, 0))
	for enemy in enemies:
		if not is_instance_valid(enemy) or not enemy is Node2D or not enemy.has_method("take_damage"):
			continue
		if bool(enemy.get("is_dead")) or hit_ids.has(enemy.get_instance_id()):
			continue
		var shape := enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
		var enemy_center: Vector2 = shape.global_position if shape != null else enemy.global_position
		var closest := Geometry2D.get_closest_point_to_segment(enemy_center, blade_start, blade_end)
		if closest.distance_to(enemy_center) > wielder._enemy_hit_radius(enemy) + BLADE_WIDTH:
			continue
		hit_ids[enemy.get_instance_id()] = true
		wielder._damage_attack_target(enemy, damage, "active")
		if is_instance_valid(enemy) and not bool(enemy.get("is_dead")) and enemy.has_method("apply_knockback"):
			var direction := wielder.global_position.direction_to(enemy.global_position)
			if direction.is_zero_approx():
				direction = Vector2.from_angle(aim)
			enemy.call("apply_knockback", direction, 300.0, 0.18)
