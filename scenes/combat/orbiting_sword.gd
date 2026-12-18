extends Node2D
## Continuous orbit; swept blade contact prevents misses during fast movement.

const ItemIcons := preload("res://scenes/ui/components/item_icons/item_icons.gd")
const SWORD_LENGTH := 76.0
const BLADE_HALF_WIDTH := 4.0

var orbit_angle := 0.0
var spin_angle := 0.0
var elapsed := 0.0
var hit_ready_at: Dictionary = {}
var previous_center := Vector2.ZERO
var previous_radius := 0.0
var weapon_id := ""
var initialized := false
var sprite: Sprite2D
var wielder: Player


func _ready() -> void:
	wielder = get_parent() as Player
	sprite = Sprite2D.new()
	# The atlas draws weapons from lower left to upper right. Align them with the hit segment.
	sprite.rotation = PI / 4.0
	sprite.scale = Vector2.ONE * 4
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	hide()
	z_index = 2
	previous_center = wielder.global_position
	previous_radius = wielder.auto_attack_radius
	_update_pose(previous_center, previous_radius, orbit_angle, spin_angle)
	initialized = true


func set_weapon(item_id: String) -> void:
	if weapon_id == item_id:
		return
	if weapon_id.is_empty() or item_id.is_empty():
		initialized = false
		hit_ready_at.clear()
	weapon_id = item_id
	sprite.texture = null if weapon_id.is_empty() else ItemIcons.get_icon(weapon_id)
	visible = not weapon_id.is_empty() and not wielder.is_dead


func _physics_process(delta: float) -> void:
	if weapon_id.is_empty() or wielder.is_dead:
		visible = false
		return
	visible = true
	elapsed += delta
	var radius := wielder.auto_attack_radius
	var orbit_step := TAU * delta / maxf(0.15, wielder.auto_attack_cooldown)
	var spin_step := TAU * 1.5 * delta
	var center := wielder.global_position
	# A room teleport must not cut a damaging path across the whole room.
	if not initialized or previous_center.distance_to(center) > 256.0:
		previous_center = center
		previous_radius = radius
	var travel := previous_center.distance_to(center) + absf(radius - previous_radius)
	travel += absf(orbit_step) * maxf(radius, previous_radius) + absf(spin_step) * SWORD_LENGTH * 0.5
	var steps := maxi(1, ceili(travel / 3.0))
	var enemies := get_tree().get_nodes_in_group("enemies")
	for step in range(1, steps + 1):
		var phase := float(step) / float(steps)
		var sample_center := previous_center.lerp(center, phase)
		var sample_radius := lerpf(previous_radius, radius, phase)
		_update_pose(sample_center, sample_radius, orbit_angle + orbit_step * phase, spin_angle + spin_step * phase)
		_damage_contacts(enemies)
	orbit_angle = fposmod(orbit_angle + orbit_step, TAU)
	spin_angle = fposmod(spin_angle + spin_step, TAU)
	previous_center = center
	previous_radius = radius
	for enemy_id in hit_ready_at.keys():
		if float(hit_ready_at[enemy_id]) <= elapsed:
			hit_ready_at.erase(enemy_id)


func _update_pose(center: Vector2, radius: float, orbit: float, spin: float) -> void:
	global_position = center + Vector2.from_angle(orbit) * radius
	global_rotation = spin


func _damage_contacts(enemies: Array[Node]) -> void:
	# Keep the grip outside the damaging part of the weapon.
	var blade_start := to_global(Vector2(-SWORD_LENGTH * 0.2, 0))
	var blade_end := to_global(Vector2(SWORD_LENGTH * 0.5, 0))
	for enemy in enemies:
		if not is_instance_valid(enemy) or not enemy is Node2D or not enemy.has_method("take_damage"):
			continue
		if bool(enemy.get("is_dead")):
			continue
		var enemy_id := enemy.get_instance_id()
		if float(hit_ready_at.get(enemy_id, 0.0)) > elapsed:
			continue
		var shape := enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
		var enemy_center: Vector2 = shape.global_position if shape != null else enemy.global_position
		var enemy_radius := wielder._enemy_hit_radius(enemy)
		var closest := Geometry2D.get_closest_point_to_segment(enemy_center, blade_start, blade_end)
		if enemy_center.distance_to(closest) > enemy_radius + BLADE_HALF_WIDTH:
			continue
		# One full-damage hit per enemy per orbit, only while touching the blade.
		hit_ready_at[enemy_id] = elapsed + maxf(0.15, wielder.auto_attack_cooldown)
		wielder._hit_with_orbiting_sword(enemy)
