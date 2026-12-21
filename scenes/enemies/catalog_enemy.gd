class_name CatalogEnemy
extends "res://scenes/enemies/types/orc/orc.gd"

const PROJECTILE_SCENE := preload("res://scenes/enemies/effects/enemy_projectile.tscn")
const POISON_CLOUD_SCENE := preload("res://scenes/enemies/effects/poison_cloud.tscn")

@export var behavior := "melee"
@export var damage_taken_multiplier := 1.0
var hound_dash_left := 0.0
var executioner_windup_left := 0.0


func _ready() -> void:
	_configure_behavior()
	super._ready()


func _configure_behavior() -> void:
	match behavior:
		"fire":
			add_attack_effect({"type": "fire", "damage_per_tick": 0.5, "duration": 3.0, "tick_interval": 1.0})
			_add_torch_light()
		"frost": add_attack_effect({"type": "frost", "slow_multiplier": 0.7, "duration": 2.0})
		"poison":
			add_attack_effect({"type": "poison", "damage_per_tick": 0.5, "duration": 3.0, "tick_interval": 1.0})
		"ghost": collision_mask = collision_mask & ~4
		"plague": set_element_tint(Color(0.62, 0.9, 0.35))
		"shield": set_element_tint(Color(0.68, 0.72, 0.8))
	if behavior == "fire":
		set_element_tint(Color(1.0, 0.58, 0.24))
	elif behavior == "frost":
		set_element_tint(Color(0.55, 0.82, 1.0))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead or knockback_active:
		return
	if behavior in ["ranged", "executioner"]:
		var before := global_position
		if behavior == "ranged":
			_process_special_ranged(delta)
		else:
			_process_executioner(delta)
		_update_walk((global_position - before) / maxf(delta, 0.000001))
		return
	if behavior in ["necromancer", "jailer"]:
		_process_special_ranged(delta)
		return
	if behavior == "hound":
		hound_dash_left = maxf(0.0, hound_dash_left - delta)
		if hound_dash_left <= 0.0 and is_instance_valid(player) and attack_radius < distance_to_player() and distance_to_player() < detection_radius:
			hound_dash_left = 3.0
			velocity = global_position.direction_to(player.global_position) * move_speed * received_slow_multiplier * 2.4
			move_and_collide(velocity * minf(delta * 4.0, 0.18))
			return


func uses_default_movement() -> bool:
	return not behavior in ["ranged", "necromancer", "jailer", "executioner"]


func _process_executioner(delta: float) -> void:
	if is_dead or not is_instance_valid(player):
		return
	var distance := distance_to_player()
	if executioner_windup_left > 0.0:
		executioner_windup_left = maxf(0.0, executioner_windup_left - delta)
		velocity = Vector2.ZERO
		set_element_tint(Color(1.0, 0.55, 0.32))
		if executioner_windup_left <= 0.0:
			set_element_tint(Color.WHITE)
			if distance <= attack_radius:
				deal_damage_to_player(attack_damage)
		return
	if distance > detection_radius:
		_roam(delta)
	elif distance > attack_radius:
		velocity = global_position.direction_to(get_formation_target(attack_radius * 0.72)) * move_speed * received_slow_multiplier
		move_and_slide()
	elif attack_cooldown_left <= 0.0:
		attack_cooldown_left = attack_cooldown
		executioner_windup_left = 0.9
		_play_attack()


func _add_torch_light() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.72, 0.34, 0.9))
	gradient.set_color(1, Color(1.0, 0.28, 0.05, 0.0))
	var texture := GradientTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = gradient
	var light := PointLight2D.new()
	light.name = "TorchLight"
	light.texture = texture
	light.energy = 0.85
	light.texture_scale = 1.8
	add_child(light)
	light.add_to_group("room_light")


func _process_special_ranged(delta: float) -> void:
	if is_dead or not is_instance_valid(player):
		return
	var distance := distance_to_player()
	if distance > detection_radius:
		_roam(delta)
		return
	velocity = Vector2.ZERO
	if distance > attack_radius * 0.75:
		velocity = global_position.direction_to(get_formation_target(attack_radius * 0.7)) * move_speed * received_slow_multiplier
		move_and_slide()
	if attack_cooldown_left <= 0.0 and distance <= attack_radius:
		attack_cooldown_left = attack_cooldown
		_shoot_projectile(behavior == "jailer")


func _projectile_origin() -> Vector2:
	return global_position


func _shoot_projectile(is_net: bool) -> void:
	if behavior == "ranged":
		_play_attack()
	var projectile := PROJECTILE_SCENE.instantiate() as Node2D
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	host.add_child(projectile)
	projectile.global_position = _projectile_origin()
	projectile.call("launch", player, 0.0 if is_net else attack_damage, is_net)


func take_damage(amount: float, direct_hit := true) -> void:
	var was_alive := not is_dead
	super.take_damage(amount * damage_taken_multiplier, direct_hit)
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
