class_name CatalogEnemy
extends "res://scenes/enemies/zombie.gd"

const EnemyDb := preload("res://scenes/enemies/enemy_catalog.gd")
const ZOMBIE_SCENE := preload("res://scenes/enemies/catalog_enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/enemies/enemy_projectile.tscn")
const POISON_CLOUD_SCENE := preload("res://scenes/enemies/poison_cloud.tscn")

@export var enemy_id := "zombie"

var behavior := "melee"
var damage_taken_multiplier := 1.0
var special_cooldown_left := 0.0
var summoned_zombies: Array[Node2D] = []
var hound_dash_left := 0.0


func _ready() -> void:
	_apply_definition()
	super._ready()


func _apply_definition() -> void:
	var data: Dictionary = EnemyDb.DEFINITIONS.get(enemy_id, EnemyDb.DEFINITIONS["zombie"])
	enemy_display_name = String(data.get("name", enemy_id))
	max_health = float(data.get("hp", max_health))
	attack_damage = float(data.get("damage", attack_damage))
	move_speed = float(data.get("speed", move_speed))
	attack_radius = float(data.get("radius", attack_radius))
	attack_cooldown = float(data.get("cooldown", attack_cooldown))
	detection_radius = float(data.get("detection", detection_radius))
	damage_taken_multiplier = float(data.get("damage_taken", 1.0))
	behavior = String(data.get("behavior", "melee"))
	scale = Vector2.ONE * float(data.get("scale", 1.0))
	match behavior:
		"fire": add_attack_effect({"type": "fire", "damage_per_tick": 2.0, "duration": 3.0, "tick_interval": 1.0})
		"frost": add_attack_effect({"type": "frost", "slow_multiplier": 0.7, "duration": 2.0})
		"ghost": collision_mask = collision_mask & ~4
		"plague": set_element_tint(Color(0.62, 0.9, 0.35))
		"shield": set_element_tint(Color(0.68, 0.72, 0.8))
	if behavior == "fire":
		set_element_tint(Color(1.0, 0.58, 0.24))
	elif behavior == "frost":
		set_element_tint(Color(0.55, 0.82, 1.0))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if behavior in ["ranged", "necromancer", "jailer"]:
		_process_special_ranged(delta)
		return
	if behavior == "hound":
		hound_dash_left = maxf(0.0, hound_dash_left - delta)
		if hound_dash_left <= 0.0 and is_instance_valid(player) and isometric_distance_to_player() < detection_radius:
			hound_dash_left = 3.0
			velocity = global_position.direction_to(player.global_position) * move_speed * 2.4
			move_and_collide(velocity * minf(delta * 4.0, 0.18))
			return


func uses_default_movement() -> bool:
	return not behavior in ["ranged", "necromancer", "jailer"]


func _process_special_ranged(delta: float) -> void:
	special_cooldown_left = maxf(0.0, special_cooldown_left - delta)
	if is_dead or not is_instance_valid(player):
		return
	var distance := isometric_distance_to_player()
	if distance > detection_radius:
		_roam(delta)
		return
	velocity = Vector2.ZERO
	if distance > attack_radius * 0.75:
		velocity = global_position.direction_to(player.global_position) * move_speed
		move_and_collide(velocity * delta)
	if behavior == "necromancer":
		_cleanup_summons()
		if special_cooldown_left <= 0.0 and summoned_zombies.size() < 4:
			special_cooldown_left = 5.0
			_summon_zombie()
	if attack_cooldown_left <= 0.0 and distance <= attack_radius:
		attack_cooldown_left = attack_cooldown
		_shoot_projectile(behavior == "jailer")


func _shoot_projectile(is_net: bool) -> void:
	var projectile := PROJECTILE_SCENE.instantiate() as Node2D
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	host.add_child(projectile)
	projectile.global_position = global_position
	projectile.call("launch", player, 0.0 if is_net else attack_damage, is_net)


func _summon_zombie() -> void:
	var zombie := ZOMBIE_SCENE.instantiate() as Node2D
	zombie.set("enemy_id", "zombie")
	get_parent().add_child(zombie)
	zombie.global_position = global_position + Vector2(randf_range(-45.0, 45.0), randf_range(-24.0, 24.0))
	summoned_zombies.append(zombie)
	var room := _find_room()
	if room != null and room.has_method("register_enemy"):
		room.call("register_enemy", zombie)


func _cleanup_summons() -> void:
	var alive: Array[Node2D] = []
	for zombie: Node2D in summoned_zombies:
		if is_instance_valid(zombie) and not bool(zombie.get("is_dead")):
			alive.append(zombie)
	summoned_zombies = alive


func _find_room() -> Node:
	var node: Node = self
	while node != null:
		if node.has_method("register_enemy"):
			return node
		node = node.get_parent()
	return null


func take_damage(amount: float) -> void:
	var was_alive := not is_dead
	super.take_damage(amount * damage_taken_multiplier)
	if was_alive and is_dead:
		_on_special_death()


func take_damage_from(amount: float, source_position: Vector2) -> void:
	var adjusted_amount := amount
	if behavior == "shield" and is_instance_valid(player):
		var shield_facing := global_position.direction_to(player.global_position)
		var incoming_direction := global_position.direction_to(source_position)
		if shield_facing.dot(incoming_direction) > 0.35:
			adjusted_amount *= 0.6
	take_damage(adjusted_amount)


func _on_special_death() -> void:
	if behavior == "plague":
		var cloud := POISON_CLOUD_SCENE.instantiate() as Node2D
		cloud.position = global_position
		var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
		host.call_deferred("add_child", cloud)
	elif behavior == "exploder" and is_instance_valid(player):
		if isometric_distance_to_player() <= 90.0:
			player.call("take_damage", 12.0)
