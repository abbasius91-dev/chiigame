class_name Player
extends CharacterBody2D

signal health_changed(current_health: float, maximum_health: float)
signal died
signal inventory_changed(item_id: String, amount: int)

const DAGGER_SCENE := preload("res://scenes/combat/dagger.tscn")

@export var move_speed := 220.0
@export_group("Health")
@export var max_health := 100.0
@export_group("Dash")
@export var dash_speed := 650.0
@export var dash_duration := 0.14
@export var dash_cooldown := 0.7
@export_group("Quick Attack")
@export var quick_attack_damage := 8.0
@export var quick_attack_radius := 58.0
@export var quick_attack_cooldown := 0.24
@export_group("Heavy Attack")
@export var heavy_attack_damage := 32.0
@export var heavy_attack_radius := 115.0
@export var heavy_attack_windup := 0.55
@export var heavy_attack_cooldown := 1.25
@export_group("Ranged Attack")
@export var ranged_attack_damage := 18.0
@export var ranged_attack_range := 200.0
@export var ranged_attack_cooldown := 1.0

var facing := Vector2(1.0, 0.5)
var dash_direction := Vector2.ZERO
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var quick_cooldown_left := 0.0
var heavy_cooldown_left := 0.0
var ranged_attack_cooldown_left := 0.0
var heavy_windup_left := 0.0
var attack_visual_time := 0.0
var attack_visual_radius := 0.0
var attack_visual_color := Color.WHITE
var current_health := 0.0
var selected_target: Node2D
var is_dead := false
var inventory: Dictionary = {"healing_potion": 0}
var damage_over_time_effects: Dictionary = {}

@onready var vision_light: PointLight2D = $VisionLight


func _ready() -> void:
	current_health = max_health
	vision_light.texture = _create_isometric_vision_texture()
	health_changed.emit(current_health, max_health)


func _physics_process(delta: float) -> void:
	_update_cooldowns(delta)
	_update_damage_over_time(delta)
	_update_selected_target()

	if Input.is_action_just_pressed("switch_target"):
		_cycle_selected_target()

	if is_dead:
		velocity = Vector2.ZERO
		return

	if dash_time_left > 0.0:
		dash_time_left -= delta
		velocity = dash_direction * dash_speed
		move_and_collide(velocity * delta)
		_update_visual_state()
		return

	if heavy_windup_left > 0.0:
		heavy_windup_left -= delta
		velocity = Vector2.ZERO
		if heavy_windup_left <= 0.0:
			_perform_attack(heavy_attack_radius, heavy_attack_damage, Color(1.0, 0.32, 0.16, 0.8), 0.28)
		_update_visual_state()
		return

	var input_vector := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)
	var iso_direction := Vector2(
		input_vector.x - input_vector.y,
		(input_vector.x + input_vector.y) * 0.5
	)

	if iso_direction.length_squared() > 0.0:
		facing = iso_direction.normalized()
		velocity = facing * move_speed
	else:
		velocity = Vector2.ZERO

	if Input.is_action_just_pressed("dash"):
		_start_dash()
	elif Input.is_action_just_pressed("quick_attack"):
		_start_quick_attack()
	elif Input.is_action_just_pressed("heavy_attack"):
		_start_heavy_attack()
	elif Input.is_action_just_pressed("ability"):
		_throw_dagger()

	# A blocked move stops completely instead of being projected along the wall.
	move_and_collide(velocity * delta)
	_update_visual_state()


func _update_visual_state() -> void:
	z_index = int(global_position.y)
	queue_redraw()


func _draw() -> void:
	_draw_ellipse(Vector2(0, 13), Vector2(17, 7), Color(0.0, 0.0, 0.0, 0.35))
	var body_color := Color(0.2, 0.62, 0.86) if not is_dead else Color(0.22, 0.22, 0.24)
	draw_circle(Vector2.ZERO, 15.0, body_color)
	draw_circle(Vector2(-4, -5), 5.0, Color(0.48, 0.82, 1.0))
	draw_line(Vector2.ZERO, facing * 21.0, Color(0.95, 0.9, 0.55), 4.0, true)
	if attack_visual_time > 0.0:
		_draw_isometric_attack_range(attack_visual_radius, attack_visual_color)


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(24):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)


func _draw_isometric_attack_range(radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(49):
		var angle := TAU * float(index) / 48.0
		points.append(Vector2(cos(angle) * radius, sin(angle) * radius * 0.5))
	draw_polyline(points, color, 4.0, true)


func _create_isometric_vision_texture() -> ImageTexture:
	const TEXTURE_SIZE := 256
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var center := Vector2(TEXTURE_SIZE * 0.5, TEXTURE_SIZE * 0.5)
	var radius := TEXTURE_SIZE * 0.5

	for y in range(TEXTURE_SIZE):
		for x in range(TEXTURE_SIZE):
			var offset := Vector2(x, y) - center
			# A circle on an isometric floor is projected as a 2:1 ellipse.
			var isometric_offset := Vector2(offset.x, offset.y * 2.0)
			var distance_ratio := isometric_offset.length() / radius
			var intensity := 1.0 - smoothstep(0.12, 1.0, distance_ratio)
			image.set_pixel(x, y, Color(intensity, intensity, intensity, intensity))

	return ImageTexture.create_from_image(image)


func _update_cooldowns(delta: float) -> void:
	dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	quick_cooldown_left = maxf(0.0, quick_cooldown_left - delta)
	heavy_cooldown_left = maxf(0.0, heavy_cooldown_left - delta)
	ranged_attack_cooldown_left = maxf(0.0, ranged_attack_cooldown_left - delta)
	attack_visual_time = maxf(0.0, attack_visual_time - delta)


func _start_dash() -> void:
	if dash_cooldown_left > 0.0:
		return
	dash_direction = facing.normalized()
	dash_time_left = dash_duration
	dash_cooldown_left = dash_cooldown


func _start_quick_attack() -> void:
	if quick_cooldown_left > 0.0:
		return
	quick_cooldown_left = quick_attack_cooldown
	_perform_attack(quick_attack_radius, quick_attack_damage, Color(0.4, 0.85, 1.0, 0.8), 0.1)


func _start_heavy_attack() -> void:
	if heavy_cooldown_left > 0.0:
		return
	heavy_cooldown_left = heavy_attack_cooldown
	heavy_windup_left = heavy_attack_windup
	attack_visual_radius = heavy_attack_radius
	attack_visual_color = Color(1.0, 0.65, 0.18, 0.45)
	attack_visual_time = heavy_attack_windup


func _perform_attack(radius: float, damage: float, color: Color, visual_duration: float) -> void:
	attack_visual_radius = radius
	attack_visual_color = color
	attack_visual_time = visual_duration
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if _isometric_distance_to(enemy_2d.global_position) <= radius and enemy.has_method("take_damage"):
			enemy.call("take_damage", damage)


func _throw_dagger() -> void:
	if ranged_attack_cooldown_left > 0.0:
		return
	if not is_instance_valid(selected_target):
		return
	ranged_attack_cooldown_left = ranged_attack_cooldown
	var dagger := DAGGER_SCENE.instantiate() as Node2D
	get_tree().current_scene.add_child(dagger)
	dagger.global_position = global_position
	dagger.set("damage", ranged_attack_damage)
	dagger.call("launch", selected_target)


func _get_enemies_in_attack_range() -> Array[Node2D]:
	var enemies_in_range: Array[Node2D] = []
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		var distance := _isometric_distance_to(enemy_2d.global_position)
		if distance <= ranged_attack_range:
			enemies_in_range.append(enemy_2d)
	enemies_in_range.sort_custom(
		func(a: Node2D, b: Node2D) -> bool:
			return _isometric_distance_to(a.global_position) < _isometric_distance_to(b.global_position)
	)
	return enemies_in_range


func _update_selected_target() -> void:
	var enemies_in_range := _get_enemies_in_attack_range()
	if enemies_in_range.is_empty():
		_set_selected_target(null)
		return
	if not is_instance_valid(selected_target) or not selected_target in enemies_in_range:
		_set_selected_target(enemies_in_range[0])


func _cycle_selected_target() -> void:
	var enemies_in_range := _get_enemies_in_attack_range()
	if enemies_in_range.is_empty():
		_set_selected_target(null)
		return
	var current_index := enemies_in_range.find(selected_target)
	var next_index := (current_index + 1) % enemies_in_range.size()
	_set_selected_target(enemies_in_range[next_index])


func _set_selected_target(new_target: Node2D) -> void:
	if selected_target == new_target:
		return
	if is_instance_valid(selected_target):
		if selected_target.has_method("set_targeted"):
			selected_target.call("set_targeted", false)
		var death_callback := Callable(self, "_on_selected_target_died")
		if selected_target.has_signal("died") and selected_target.is_connected("died", death_callback):
			selected_target.disconnect("died", death_callback)
	selected_target = new_target
	if is_instance_valid(selected_target):
		if selected_target.has_method("set_targeted"):
			selected_target.call("set_targeted", true)
		var death_callback := Callable(self, "_on_selected_target_died")
		if selected_target.has_signal("died") and not selected_target.is_connected("died", death_callback):
			selected_target.connect("died", death_callback)


func _on_selected_target_died(dead_target: Node2D) -> void:
	if selected_target != dead_target:
		return
	selected_target = null
	call_deferred("_update_selected_target")


func _isometric_distance_to(world_position: Vector2) -> float:
	var offset := world_position - global_position
	return Vector2(offset.x, offset.y * 2.0).length()


func take_damage(amount: float) -> void:
	if is_dead or dash_time_left > 0.0:
		return
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	queue_redraw()
	if current_health <= 0.0:
		is_dead = true
		_set_selected_target(null)
		died.emit()


func receive_enemy_attack(base_damage: float, attack_effects: Array[Dictionary]) -> void:
	if is_dead or dash_time_left > 0.0:
		return
	take_damage(base_damage)
	for effect: Dictionary in attack_effects:
		match String(effect.get("type", "")):
			"fire":
				apply_damage_over_time(
					"fire",
					float(effect.get("damage_per_tick", 2.0)),
					float(effect.get("duration", 4.0)),
					float(effect.get("tick_interval", 1.0))
				)
			"frost":
				take_damage(float(effect.get("bonus_damage", 3.0)))


func apply_damage_over_time(
	effect_id: String,
	damage_per_tick: float,
	duration: float,
	tick_interval: float
) -> void:
	damage_over_time_effects[effect_id] = {
		"damage_per_tick": damage_per_tick,
		"time_left": duration,
		"tick_left": tick_interval,
		"tick_interval": tick_interval,
	}


func _update_damage_over_time(delta: float) -> void:
	var expired_effects: Array[String] = []
	for effect_id: String in damage_over_time_effects.keys():
		var effect: Dictionary = damage_over_time_effects[effect_id]
		effect["time_left"] = float(effect["time_left"]) - delta
		effect["tick_left"] = float(effect["tick_left"]) - delta
		if float(effect["tick_left"]) <= 0.0 and float(effect["time_left"]) > 0.0:
			take_damage(float(effect["damage_per_tick"]))
			effect["tick_left"] = float(effect["tick_interval"])
		if float(effect["time_left"]) <= 0.0:
			expired_effects.append(effect_id)
		else:
			damage_over_time_effects[effect_id] = effect
	for effect_id: String in expired_effects:
		damage_over_time_effects.erase(effect_id)


func add_max_health_bonus(amount: float) -> void:
	max_health += amount
	current_health += amount
	health_changed.emit(current_health, max_health)


func add_quick_attack_damage_bonus(amount: float) -> void:
	quick_attack_damage += amount


func add_heavy_attack_damage_bonus(amount: float) -> void:
	heavy_attack_damage += amount


func add_inventory_item(item_id: String, amount := 1) -> void:
	var current_amount: int = int(inventory.get(item_id, 0))
	inventory[item_id] = current_amount + amount
	inventory_changed.emit(item_id, int(inventory[item_id]))


func heal(amount: float) -> void:
	if is_dead:
		return
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)


func use_healing_potion() -> bool:
	var potion_count: int = int(inventory.get("healing_potion", 0))
	if potion_count <= 0 or current_health >= max_health:
		return false
	inventory["healing_potion"] = potion_count - 1
	heal(40.0)
	inventory_changed.emit("healing_potion", int(inventory["healing_potion"]))
	return true


func get_character_stats() -> Dictionary:
	return {
		"current_health": current_health,
		"max_health": max_health,
		"move_speed": move_speed,
		"dash_speed": dash_speed,
		"dash_duration": dash_duration,
		"dash_cooldown": dash_cooldown,
		"quick_attack_damage": quick_attack_damage,
		"quick_attack_radius": quick_attack_radius,
		"quick_attack_cooldown": quick_attack_cooldown,
		"heavy_attack_damage": heavy_attack_damage,
		"heavy_attack_radius": heavy_attack_radius,
		"heavy_attack_windup": heavy_attack_windup,
		"heavy_attack_cooldown": heavy_attack_cooldown,
		"ranged_attack_damage": ranged_attack_damage,
		"ranged_attack_range": ranged_attack_range,
		"ranged_attack_cooldown": ranged_attack_cooldown,
	}
	
