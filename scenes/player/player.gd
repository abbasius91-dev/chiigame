class_name Player
extends CharacterBody2D

signal health_changed(current_health: float, maximum_health: float)
signal died
signal inventory_changed
signal recipe_learned(result_id: String)
signal active_effects_changed(active_effects: Dictionary)

const WardenFire := preload("res://scenes/combat/effects/warden_fire.gd")
const DAGGER_SCENE := preload("res://scenes/combat/dagger.tscn")
const ARROW_SCENE := preload("res://scenes/combat/arrow.tscn")
const ItemDb := preload("res://scenes/items/item_database.gd")
const COMPASS_DELAY := 20.0
const ENEMY_COMPASS_RADIUS := 66.0
const CHEST_COMPASS_RADIUS := 102.0
const DAMAGE_COLORS := {"poison": Color("48ff51"), "fire": Color("ff2420")}

@export var move_speed := 220.0
@export_group("Health")
@export var max_health := 100.0
@export_group("Dash")
@export var dash_speed := 650.0
@export var dash_duration := 0.14
@export var dash_cooldown := 1.4
@export_group("Active Attack")
@export var active_attack_damage := 8.0:
	get:
		return (active_attack_damage + float(attack_potion_bonuses.get("active_attack", 0.0))) * attack_damage_multiplier
@export var active_attack_radius := 58.0
@export var active_attack_cooldown := 0.48
@export_group("Auto Attack")
@export var auto_attack_damage := 32.0:
	get:
		return (auto_attack_damage + float(attack_potion_bonuses.get("auto_attack", 0.0))) * attack_damage_multiplier
@export var auto_attack_radius := 115.0
@export var auto_attack_windup := 0.55
@export var auto_attack_cooldown := 1.25
@export_group("Active Attack Projectile")
@export var active_attack_projectile_damage := 18.0:
	get:
		return (active_attack_projectile_damage + float(attack_potion_bonuses.get("active_attack_projectile", 0.0))) * attack_damage_multiplier
@export var active_attack_projectile_range := 200.0
@export var active_attack_projectile_cooldown := 2.0

var facing := Vector2.RIGHT
var time_without_damage := 0.0
var visual_actual_speed := 0.0
var dash_direction := Vector2.ZERO
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var dash_hit_enemy_ids: Dictionary = {}
var active_attack_cooldown_left := 0.0
var auto_attack_cooldown_left := 0.0
var active_attack_projectile_cooldown_left := 0.0
var auto_attack_windup_left := 0.0
var auto_attack_visual_time := 0.0
var auto_attack_visual_radius := 0.0
var auto_attack_visual_color := Color.WHITE
var active_attack_visual_time := 0.0
var active_attack_visual_radius := 0.0
var active_attack_visual_color := Color.WHITE
var current_health := 0.0
var selected_target: Node2D
var pending_arrow_targets: Array[Node2D] = []
var is_dead := false
var backpack: Array[Dictionary] = []
var equipment: Dictionary = {
	"head": {"id": "worn_helmet", "upgrade": 0},
	"chest": {"id": "worn_armor", "upgrade": 0},
	"hands": {"id": "worn_gloves", "upgrade": 0},
	"legs": {"id": "worn_boots", "upgrade": 0},
	"auto_attack": {"id": "rusty_sword", "upgrade": 0},
	"active_attack": {"id": "rusty_dagger", "upgrade": 0},
	"ring_left": "",
	"ring_right": "",
	"necklace": "",
}
var active_consumable_effects: Dictionary = {}
var attack_potion_bonuses: Dictionary = {}
var attack_damage_multiplier := 1.0
var base_max_health := 0.0
var base_active_attack_damage := 0.0
var base_active_attack_projectile_damage := 0.0
var base_auto_attack_damage := 0.0
var base_move_speed := 0.0
var base_dash_speed := 0.0
var base_dash_cooldown := 0.0
var base_dash_duration := 0.0
var base_active_attack_projectile_range := 0.0
var base_active_attack_projectile_cooldown := 0.0
var base_active_attack_cooldown := 0.0
var base_active_attack_radius := 0.0
var base_auto_attack_radius := 0.0
var base_auto_attack_windup := 0.0
var base_vision_scale := 0.0
var damage_over_time_effects: Dictionary = {}
var equipment_resistances: Array[String] = []
var dodge_chance := 0.0
var frost_resistance := 0.0
var fire_resistance := 0.0
var incoming_damage_reduction := 0.0
var active_set_effects: Dictionary = {}
var active_set_ids: Array[String] = []
var movement_lock_time := 0.0
var slow_time := 0.0
var slow_multiplier := 1.0
var active_attack_counter := 0
var auto_attack_counter := 0
var double_dagger_active := false
var auto_fire_active := false
var dagger_poison_active := false
var target_range_bonus := 0.0
var pending_next_kill_heal := 0.0
var gold := 0
var has_portal_stone := false
var has_crafting_kit := false
var learned_recipes: Array[String] = []
var dash_disabled := false
var room_dash_cooldown_penalty := 0.0
var room_healing_multiplier := 1.0
var sharp_wall_damage := 0.0

@onready var vision_light: PointLight2D = $VisionLight
@onready var damage_feedback: DamageFeedback = $DamageFeedback
@onready var character_sprite: Node2D = $CharacterSprite
@onready var net_overlay: Sprite2D = $NetOverlay
@onready var chest_compass: Node2D = $ChestCompass
@onready var enemy_compass: Node2D = $EnemyCompass


func _ready() -> void:
	damage_feedback.flash_changed.connect(character_sprite.set_damage_flash)
	character_sprite.connect(&"bow_released", _release_arrows)
	_initialize_backpack_slots()
	base_max_health = max_health
	base_active_attack_damage = active_attack_damage
	base_active_attack_projectile_damage = active_attack_projectile_damage
	base_auto_attack_damage = auto_attack_damage
	base_move_speed = move_speed
	base_dash_speed = dash_speed
	base_dash_cooldown = dash_cooldown
	base_dash_duration = dash_duration
	base_active_attack_projectile_range = active_attack_projectile_range
	base_active_attack_projectile_cooldown = active_attack_projectile_cooldown
	base_active_attack_cooldown = active_attack_cooldown
	base_active_attack_radius = active_attack_radius
	base_auto_attack_radius = auto_attack_radius
	base_auto_attack_windup = auto_attack_windup
	base_vision_scale = vision_light.texture_scale
	current_health = max_health
	vision_light.texture = _create_radial_vision_texture()
	_refresh_equipment_bonuses()


func _physics_process(delta: float) -> void:
	_update_cooldowns(delta)
	_update_damage_over_time(delta)
	if not is_inside_tree():
		return
	if is_dead:
		velocity = Vector2.ZERO
		visual_actual_speed = 0.0
		_update_visual_state()
		return
	_update_enemy_compass(delta)
	_update_chest_compass()
	_update_combat_health_regeneration(delta)
	var was_locked := movement_lock_time > 0.0
	var was_slowed := slow_time > 0.0
	movement_lock_time = maxf(0.0, movement_lock_time - delta)
	slow_time = maxf(0.0, slow_time - delta)
	if slow_time <= 0.0:
		slow_multiplier = 1.0
	if was_locked != (movement_lock_time > 0.0) or was_slowed != (slow_time > 0.0):
		net_overlay.visible = movement_lock_time > 0.0
		active_effects_changed.emit(get_active_effects())
	_update_selected_target()

	if Input.is_action_just_pressed("switch_target"):
		_cycle_selected_target()

	if dash_time_left > 0.0:
		dash_time_left -= delta
		velocity = dash_direction * dash_speed
		var dash_start := global_position
		var dash_collision := move_and_collide(velocity * delta)
		visual_actual_speed = global_position.distance_to(dash_start) / maxf(delta, 0.000001)
		_damage_enemies_crossed_by_dash(dash_start, global_position)
		if dash_collision != null and sharp_wall_damage > 0.0:
			take_environment_damage(sharp_wall_damage)
			dash_time_left = 0.0
		_update_visual_state()
		return

	var input_vector := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)
	if input_vector.length_squared() > 0.0:
		facing = input_vector.normalized()
	if movement_lock_time > 0.0:
		velocity = Vector2.ZERO
	elif input_vector.length_squared() > 0.0:
		velocity = facing * move_speed * slow_multiplier
	else:
		velocity = Vector2.ZERO

	if Input.is_action_just_pressed("dash"):
		_start_dash()
		if dash_time_left > 0.0:
			velocity = dash_direction * dash_speed
	elif Input.is_action_just_pressed("active_attack"):
		_use_active_attack()

	var movement_start := global_position
	move_and_slide()
	visual_actual_speed = global_position.distance_to(movement_start) / maxf(delta, 0.000001)
	_update_visual_state()


func _update_visual_state() -> void:
	character_sprite.call(&"set_motion", facing, visual_actual_speed, dash_time_left > 0.0, is_dead)
	queue_redraw()


func _draw() -> void:
	if active_attack_visual_time > 0.0:
		_draw_attack_range(active_attack_visual_radius, active_attack_visual_color)
	if auto_attack_visual_time > 0.0:
		_draw_attack_range(auto_attack_visual_radius, auto_attack_visual_color)


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(24):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)


func _draw_attack_range(radius: float, color: Color) -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, color, 4.0, true)


func _create_radial_vision_texture() -> ImageTexture:
	const TEXTURE_SIZE := 256
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var center := Vector2(TEXTURE_SIZE * 0.5, TEXTURE_SIZE * 0.5)
	var radius := TEXTURE_SIZE * 0.5

	for y in range(TEXTURE_SIZE):
		for x in range(TEXTURE_SIZE):
			var offset := Vector2(x, y) - center
			var distance_ratio := offset.length() / radius
			var intensity := 1.0 - smoothstep(0.12, 1.0, distance_ratio)
			image.set_pixel(x, y, Color(intensity, intensity, intensity, intensity))

	return ImageTexture.create_from_image(image)


func _update_cooldowns(delta: float) -> void:
	dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	active_attack_cooldown_left = maxf(0.0, active_attack_cooldown_left - delta)
	auto_attack_cooldown_left = maxf(0.0, auto_attack_cooldown_left - delta)
	active_attack_projectile_cooldown_left = maxf(0.0, active_attack_projectile_cooldown_left - delta)
	active_attack_visual_time = maxf(0.0, active_attack_visual_time - delta)
	auto_attack_visual_time = maxf(0.0, auto_attack_visual_time - delta)


func _start_dash() -> void:
	if is_dead or dash_disabled or dash_cooldown_left > 0.0:
		return
	clear_control_effects()
	dash_direction = facing.normalized()
	dash_hit_enemy_ids.clear()
	dash_time_left = dash_duration
	dash_cooldown_left = dash_cooldown + room_dash_cooldown_penalty


func _damage_enemies_crossed_by_dash(from_position: Vector2, to_position: Vector2) -> void:
	if not bool(active_set_effects.get("dash_damage_active", false)):
		return
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D or not enemy.has_method("take_damage"):
			continue
		var enemy_id := enemy.get_instance_id()
		if dash_hit_enemy_ids.has(enemy_id):
			continue
		var enemy_position := (enemy as Node2D).global_position
		var closest_point := Geometry2D.get_closest_point_to_segment(enemy_position, from_position, to_position)
		# Player and enemy collision radii are 13 and 15 pixels respectively.
		if enemy_position.distance_to(closest_point) > 28.0:
			continue
		dash_hit_enemy_ids[enemy_id] = true
		var dash_damage := active_attack_projectile_damage if _active_attack_uses_projectile() else active_attack_damage
		if enemy.has_method("take_damage_from"):
			enemy.call("take_damage_from", dash_damage, global_position)
		else:
			enemy.call("take_damage", dash_damage)


func _start_active_attack() -> void:
	if active_attack_cooldown_left > 0.0:
		return
	active_attack_cooldown_left = active_attack_cooldown
	active_attack_counter += 1
	pending_arrow_targets.clear()
	character_sprite.call(&"play_attack", false, facing)
	GameAudio.play(self, GameAudio.SWORD)
	$MeleeSword.start(facing, active_attack_radius, active_attack_damage)


func _active_attack_uses_projectile() -> bool:
	var item_id := _item_instance_id(equipment.get("active_attack", ""))
	return String(ItemDb.get_item(item_id).get("attack_mode", "melee")) == "projectile"


func _use_active_attack() -> void:
	if _active_attack_uses_projectile():
		_throw_dagger()
	else:
		_start_active_attack()


func _perform_attack(radius: float, damage: float, color: Color, visual_duration: float, attack_kind := "active") -> void:
	# Autoattack damage is exclusively driven by OrbitingSword contact.
	if attack_kind == "auto":
		return
	active_attack_visual_radius = radius
	active_attack_visual_color = color
	active_attack_visual_time = visual_duration
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node2D and enemy.has_method("take_damage") and _attack_overlaps_enemy(enemy, radius):
			_damage_attack_target(enemy, damage, attack_kind)


func _hit_with_orbiting_sword(enemy: Node2D) -> void:
	auto_attack_counter += 1
	var damage := auto_attack_damage
	if bool(active_set_effects.get("third_auto_bonus", false)) and auto_attack_counter % 3 == 0:
		damage += 20.0 * attack_damage_multiplier
	_damage_attack_target(enemy, damage, "auto")


func _damage_attack_target(enemy: Node, damage: float, attack_kind: String) -> void:
	if enemy.has_method("take_damage_from"):
		enemy.call("take_damage_from", damage, global_position)
	else:
		enemy.call("take_damage", damage)
	if attack_kind == "auto" and enemy.has_method("apply_damage_over_time"):
		var weapon: Variant = equipment.auto_attack
		if _item_instance_id(weapon) == "warden_axe":
			WardenFire.ignite(enemy, _item_upgrade_level(weapon) == ItemDb.MAX_UPGRADE_LEVEL)
		elif bool(active_set_effects.get("auto_fire", false)):
			var fire_duration := float(active_set_effects.get("auto_fire_duration", 20.0))
			var fire_tick_interval := float(active_set_effects.get("auto_fire_tick_interval", 1.0))
			var fire_tick_count := maxf(1.0, fire_duration / fire_tick_interval)
			var fire_total_damage := damage * float(active_set_effects.get("auto_fire_damage_ratio", 0.2))
			enemy.call("apply_damage_over_time", "fire", fire_total_damage / fire_tick_count, fire_duration, fire_tick_interval)
		elif auto_fire_active:
			enemy.call("apply_damage_over_time", "fire", 2.0, 3.0, 1.0)
	if attack_kind == "auto" and bool(active_set_effects.get("auto_poison", false)) and enemy.has_method("apply_damage_over_time"):
		var poison_duration := float(active_set_effects.get("auto_poison_duration", 10.0))
		var poison_tick_interval := float(active_set_effects.get("auto_poison_tick_interval", 1.0))
		var poison_tick_count := maxf(1.0, poison_duration / poison_tick_interval)
		var poison_total_damage := damage * float(active_set_effects.get("auto_poison_damage_ratio", 0.5))
		enemy.call("apply_damage_over_time", "poison", poison_total_damage / poison_tick_count, poison_duration, poison_tick_interval)
	if attack_kind == "auto" and bool(active_set_effects.get("auto_frost", false)) and enemy.has_method("apply_slow"):
		enemy.call(
			"apply_slow",
			float(active_set_effects.get("auto_frost_slow_multiplier", 0.65)),
			float(active_set_effects.get("auto_frost_duration", 2.0))
		)


func _throw_dagger() -> void:
	if active_attack_projectile_cooldown_left > 0.0:
		return
	if not is_instance_valid(selected_target):
		return
	active_attack_projectile_cooldown_left = active_attack_projectile_cooldown
	pending_arrow_targets.assign([selected_target])
	if bool(active_set_effects.get("secondary_projectile", false)):
		var secondary_target := _get_secondary_projectile_target(selected_target)
		if is_instance_valid(secondary_target):
			pending_arrow_targets.append(secondary_target)
	if double_dagger_active:
		pending_arrow_targets.append(selected_target)
	character_sprite.call(&"play_attack", true, global_position.direction_to(selected_target.global_position))


func _release_arrows() -> void:
	if not is_dead:
		for index in range(pending_arrow_targets.size()):
			var arrow_target := pending_arrow_targets[index]
			if is_instance_valid(arrow_target) and not bool(arrow_target.get("is_dead")):
				_launch_projectile(arrow_target, Vector2(float(index) * 8.0, 0))
	pending_arrow_targets.clear()


func _launch_projectile(projectile_target: Node2D, spawn_offset := Vector2.ZERO) -> void:
	var dagger := ARROW_SCENE.instantiate() as Node2D
	GameAudio.play(self, GameAudio.BOW)
	get_tree().current_scene.add_child(dagger)
	dagger.global_position = global_position + spawn_offset
	dagger.set("damage", active_attack_projectile_damage)
	dagger.set("poison_on_hit", dagger_poison_active)
	dagger.set("frost_on_hit", _active_projectile_effect() == "frost")
	dagger.set("piercing", bool(active_set_effects.get("projectile_pierce", false)))
	dagger.call("launch", projectile_target)


func _get_secondary_projectile_target(primary_target: Node2D) -> Node2D:
	var candidates := _get_enemies_in_attack_range()
	candidates.erase(primary_target)
	if candidates.is_empty():
		return null
	candidates.sort_custom(
		func(a: Node2D, b: Node2D) -> bool:
			var a_offset := a.global_position - primary_target.global_position
			var b_offset := b.global_position - primary_target.global_position
			return a_offset.length_squared() < b_offset.length_squared()
	)
	return candidates[0]


func _active_projectile_effect() -> String:
	var item_id := _item_instance_id(equipment.get("active_attack", ""))
	return String(ItemDb.get_item(item_id).get("projectile_effect", ""))


func reset_enemy_compass() -> void:
	time_without_damage = 0.0
	enemy_compass.hide()


func _update_enemy_compass(delta: float) -> void:
	if is_dead:
		reset_enemy_compass()
		return
	time_without_damage = minf(COMPASS_DELAY, time_without_damage + delta)
	if time_without_damage < COMPASS_DELAY:
		return

	_point_compass(enemy_compass, _nearest_target(&"enemies"), ENEMY_COMPASS_RADIUS)


func _update_chest_compass() -> void:
	var chest := _nearest_target(&"unopened_chests") if not is_dead else null
	if chest is Area2D and chest.overlaps_body(self):
		chest_compass.hide()
		return
	_point_compass(chest_compass, chest, CHEST_COMPASS_RADIUS)


func _nearest_target(group: StringName) -> Node2D:
	var nearest: Node2D
	var closest_distance_squared := INF
	for target in get_tree().get_nodes_in_group(group):
		if not target is Node2D or target.is_queued_for_deletion():
			continue
		var distance_squared := global_position.distance_squared_to(target.global_position)
		if distance_squared < closest_distance_squared:
			closest_distance_squared = distance_squared
			nearest = target
	return nearest


func _point_compass(compass: Node2D, target: Node2D, radius: float) -> void:
	if target == null:
		compass.hide()
		return
	var offset := target.global_position - global_position
	compass.visible = not offset.is_zero_approx()
	compass.position = (offset.normalized() * radius).round()
	compass.rotation = offset.angle()


func _get_enemies_in_attack_range() -> Array[Node2D]:
	var enemies_in_range: Array[Node2D] = []
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		var distance := _distance_to(enemy_2d.global_position)
		if distance <= active_attack_projectile_range + target_range_bonus:
			enemies_in_range.append(enemy_2d)
	enemies_in_range.sort_custom(
		func(a: Node2D, b: Node2D) -> bool:
			return _distance_to(a.global_position) < _distance_to(b.global_position)
	)
	return enemies_in_range


func _update_selected_target() -> void:
	# Target death also queues this method for the end of the frame.
	if is_dead or not is_inside_tree():
		return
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


func _distance_to(world_position: Vector2) -> float:
	return global_position.distance_to(world_position)


func _attack_overlaps_enemy(enemy: Node2D, radius: float) -> bool:
	var hit_radius := _enemy_hit_radius(enemy)
	return global_position.distance_to(enemy.global_position) <= radius + hit_radius


func _enemy_hit_radius(enemy: Node2D) -> float:
	var collision_shape := enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape != null and collision_shape.shape is CircleShape2D:
		var circle := collision_shape.shape as CircleShape2D
		return circle.radius * maxf(absf(collision_shape.global_scale.x), absf(collision_shape.global_scale.y))
	return 0.0


func take_damage(amount: float, damage_type := "") -> void:
	if is_dead or dash_time_left > 0.0:
		return
	if dodge_chance > 0.0 and randf() < dodge_chance:
		return
	_apply_damage(amount, damage_type)


func take_environment_damage(amount: float) -> void:
	if is_dead:
		return
	_apply_damage(amount)


func _apply_damage(amount: float, damage_type := "") -> void:
	var health_before := current_health
	current_health = maxf(0.0, current_health - amount * (1.0 - incoming_damage_reduction))
	if current_health < health_before:
		GameAudio.play(self, GameAudio.HERO_HURT)
		reset_enemy_compass()
	damage_feedback.play(health_before - current_health, DAMAGE_COLORS.get(damage_type, Color.WHITE))
	health_changed.emit(current_health, max_health)
	queue_redraw()
	if current_health <= 0.0:
		is_dead = true
		chest_compass.hide()
		net_overlay.hide()
		$OrbitingSword.hide()
		$MeleeSword.hide()
		active_attack_visual_time = 0.0
		auto_attack_visual_time = 0.0
		_set_selected_target(null)
		_update_visual_state()
		died.emit()


func receive_enemy_attack(base_damage: float, attack_effects: Array, attacker: Node = null) -> void:
	if is_dead or dash_time_left > 0.0:
		return
	take_damage(base_damage)
	var reflection_ratio := float(active_set_effects.get("damage_reflection_ratio", 0.0))
	if reflection_ratio > 0.0 and is_instance_valid(attacker) and attacker.has_method("take_damage"):
		attacker.call("take_damage", base_damage * reflection_ratio)
	for effect: Dictionary in attack_effects:
		match String(effect.get("type", "")):
			"fire":
				if has_resistance("fire"):
					continue
				apply_damage_over_time(
					"fire",
					float(effect.get("damage_per_tick", 2.0)) * (1.0 - fire_resistance),
					float(effect.get("duration", 4.0)),
					float(effect.get("tick_interval", 1.0))
				)
			"frost":
				if has_resistance("frost"):
					continue
				take_damage(float(effect.get("bonus_damage", 0.0)) * (1.0 - frost_resistance))
				if bool(effect.get("apply_slow", effect.has("slow_multiplier"))):
					apply_slow(float(effect.get("slow_multiplier", 0.7)), float(effect.get("duration", 2.0)))
			"poison":
				if not has_resistance("poison"):
					apply_damage_over_time(
						"poison",
						float(effect.get("damage_per_tick", 2.0)),
						float(effect.get("duration", 3.0)),
						float(effect.get("tick_interval", 1.0))
					)
			"root":
				apply_movement_lock(float(effect.get("duration", 3.0)))


func apply_slow(multiplier: float, duration: float) -> void:
	if is_dead or dash_time_left > 0.0 or duration <= 0.0:
		return
	slow_multiplier = minf(slow_multiplier, clampf(multiplier, 0.1, 1.0))
	slow_time = maxf(slow_time, duration)
	active_effects_changed.emit(get_active_effects())


func apply_movement_lock(duration: float) -> void:
	if is_dead or dash_time_left > 0.0 or duration <= 0.0:
		return
	movement_lock_time = maxf(movement_lock_time, duration)
	net_overlay.visible = true
	velocity = Vector2.ZERO
	active_effects_changed.emit(get_active_effects())
	queue_redraw()


func clear_control_effects() -> void:
	var had_control := movement_lock_time > 0.0 or slow_time > 0.0
	movement_lock_time = 0.0
	net_overlay.visible = false
	slow_time = 0.0
	slow_multiplier = 1.0
	if had_control:
		active_effects_changed.emit(get_active_effects())
		queue_redraw()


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
		if float(effect["tick_left"]) <= 0.0 and float(effect["time_left"]) >= 0.0:
			take_damage(float(effect["damage_per_tick"]), effect_id)
			effect["tick_left"] = float(effect["tick_interval"])
		if float(effect["time_left"]) <= 0.0:
			expired_effects.append(effect_id)
		else:
			damage_over_time_effects[effect_id] = effect
	for effect_id: String in expired_effects:
		damage_over_time_effects.erase(effect_id)


func learn_recipe(item_id: String) -> void:
	if not item_id.begins_with("recipe_"):
		return
	var result := item_id.trim_prefix("recipe_")
	if result in learned_recipes:
		return
	learned_recipes.append(result)
	GameAudio.play(self, GameAudio.PICKUP)
	recipe_learned.emit(result)


func add_inventory_item(item_id: String, amount := 1) -> bool:
	var item := ItemDb.get_item(item_id)
	if item.is_empty():
		return false
	if item.type == "recipe" and amount > 0:
		learn_recipe(item_id)
		return true
	if ItemDb.is_quest_item(item_id) and (amount != 1 or get_item_count(item_id) > 0):
		return false
	var added_count := 0
	for _index in range(amount):
		var index := ItemDb.find_space(backpack, item_id)
		if index < 0:
			break
		if backpack[index].is_empty():
			backpack[index] = {"id": item_id, "upgrade": 0}
		else:
			backpack[index]["count"] = int(backpack[index].get("count", 1)) + 1
		added_count += 1
	if added_count > 0:
		GameAudio.play(self, GameAudio.PICKUP)
	inventory_changed.emit()
	return added_count == amount


func equip_from_backpack(index: int) -> bool:
	if index < 0 or index >= backpack.size():
		return false
	var item_id := _item_instance_id(backpack[index])
	var target_slot := String(ItemDb.get_item(item_id).get("slot", ""))
	if target_slot == "ring":
		target_slot = "ring_left" if _item_instance_id(equipment["ring_left"]).is_empty() else "ring_right"
	return equip_from_backpack_to_slot(index, target_slot)


func equip_from_backpack_to_slot(index: int, target_slot: String) -> bool:
	if index < 0 or index >= backpack.size():
		return false
	var item_instance: Dictionary = backpack[index]
	var item_id := _item_instance_id(item_instance)
	var item := ItemDb.get_item(item_id)
	if String(item.get("type", "")) != "equipment":
		return false
	if not can_equip_item_in_slot(item_id, target_slot):
		return false
	var previous: Variant = equipment[target_slot]
	backpack[index] = previous if previous is Dictionary else {}
	equipment[target_slot] = item_instance
	_refresh_equipment_bonuses()
	inventory_changed.emit()
	return true


func unequip_to_backpack(slot: String) -> bool:
	return unequip_to_backpack_slot(slot, _find_empty_backpack_slot())


func unequip_to_backpack_slot(slot: String, backpack_index: int) -> bool:
	if backpack_index < 0 or backpack_index >= backpack.size():
		return false
	if not _item_instance_id(backpack[backpack_index]).is_empty():
		return false
	var item_instance: Variant = equipment.get(slot, "")
	var item_id := _item_instance_id(item_instance)
	if item_id.is_empty():
		return false
	equipment[slot] = ""
	backpack[backpack_index] = item_instance
	_refresh_equipment_bonuses()
	inventory_changed.emit()
	return true


func use_backpack_item(index: int) -> bool:
	if index < 0 or index >= backpack.size():
		return false
	var item_id := _item_instance_id(backpack[index])
	var item := ItemDb.get_item(item_id)
	if String(item.get("type", "")) == "equipment":
		return equip_from_backpack(index)
	if item.get("type") == "consumable":
		return use_consumable_from_backpack(index)
	return false


func apply_soul_stone(index: int, kind: String, key: Variant) -> bool:
	if index < 0 or index >= backpack.size():
		return false
	var stone := backpack[index]
	if stone.get("id") != "soul_stone" or not stone.has("souls"):
		return false
	var target: Variant
	if kind == "equipment":
		target = equipment.get(key)
	elif kind == "backpack" and key is int and key >= 0 and key < backpack.size():
		target = backpack[key]
	if not ItemDb.can_enchant(target):
		return false
	target["souls"] = stone.souls
	backpack[index] = {}
	if kind == "equipment":
		_refresh_equipment_bonuses()
	inventory_changed.emit()
	return true


func _refresh_equipment_bonuses() -> void:
	character_sprite.call(
		&"set_equipment", _item_instance_id(equipment["head"]), _item_instance_id(equipment["chest"])
	)
	var health_bonus := 0.0
	var active_bonus := 0.0
	var active_projectile_bonus := 0.0
	var auto_bonus := 0.0
	var weapon_id := ""
	var move_bonus := 0.0
	var dash_speed_bonus := 0.0
	var range_bonus := 0.0
	var vision_bonus := 0.0
	var dash_cooldown_reduction := 0.0
	var active_projectile_cooldown_reduction := 0.0
	var active_cooldown_reduction := 0.0
	var auto_windup_reduction := 0.0
	var active_radius_bonus := 0.0
	var auto_radius_bonus := 0.0
	var auto_radius_percent := 0.0
	var dash_duration_bonus := 0.0
	var equipment_healing_bonus := 0.0
	var equipment_dodge_chance := 0.0
	var equipment_frost_resistance := 0.0
	var equipment_fire_resistance := 0.0
	var equipment_incoming_damage_reduction := 0.0
	var set_counts: Dictionary = {}
	equipment_resistances.clear()
	var on_kill_heal := 0.0
	# Apply each soul's piece stats and full bonus separately from worn set progress.
	var sources := equipment.values()
	var worn_slots := equipment.keys()
	var worn_count := worn_slots.size()
	var soul_sets: Array[String] = []
	for host: Variant in equipment.values():
		if host is Dictionary:
			for soul: Dictionary in host.get("souls", []):
				soul_sets.append(soul.set_id)
				for id: String in soul.ids:
					sources.append({"id": id, "upgrade": ItemDb.MAX_UPGRADE_LEVEL})
	for i in sources.size():
		var item_instance: Variant = sources[i]
		var item_id := _item_instance_id(item_instance)
		var item := ItemDb.get_item(item_id)
		if item.is_empty():
			continue
		if i < worn_count and worn_slots[i] == "auto_attack" and item.get("can_auto_attack", false):
			weapon_id = item_id
		var upgrade_level := float(_item_upgrade_level(item_instance))
		var upgrade_bonuses: Dictionary = item.get("upgrade_bonuses", {})
		if item.get("set_id") != "worn":
			health_bonus += ItemDb.EQUIPPED_ITEM_HEALTH_BONUS
		health_bonus += float(item.get("max_health", 0.0)) + float(upgrade_bonuses.get("max_health", 0.0)) * upgrade_level
		active_bonus += float(item.get("active_attack_damage", 0.0)) + float(upgrade_bonuses.get("active_attack_damage", 0.0)) * upgrade_level
		active_projectile_bonus += float(item.get("active_attack_projectile_damage", 0.0)) + float(upgrade_bonuses.get("active_attack_projectile_damage", 0.0)) * upgrade_level
		auto_bonus += float(item.get("auto_attack_damage", 0.0)) + float(upgrade_bonuses.get("auto_attack_damage", 0.0)) * upgrade_level
		move_bonus += float(item.get("move_speed", 0.0)) + float(upgrade_bonuses.get("move_speed", 0.0)) * upgrade_level
		dash_speed_bonus += float(item.get("dash_speed", 0.0)) + float(upgrade_bonuses.get("dash_speed", 0.0)) * upgrade_level
		range_bonus += float(item.get("active_attack_projectile_range", 0.0)) + float(upgrade_bonuses.get("active_attack_projectile_range", 0.0)) * upgrade_level
		vision_bonus += float(item.get("vision_radius", 0.0)) + float(upgrade_bonuses.get("vision_radius", 0.0)) * upgrade_level
		dash_cooldown_reduction += float(item.get("dash_cooldown_reduction", 0.0)) + float(upgrade_bonuses.get("dash_cooldown_reduction", 0.0)) * upgrade_level
		on_kill_heal += float(item.get("on_kill_heal", 0.0)) + float(upgrade_bonuses.get("on_kill_heal", 0.0)) * upgrade_level
		active_radius_bonus += float(item.get("active_attack_radius", 0.0)) + float(upgrade_bonuses.get("active_attack_radius", 0.0)) * upgrade_level
		auto_radius_bonus += float(item.get("auto_attack_radius", 0.0)) + float(upgrade_bonuses.get("auto_attack_radius", 0.0)) * upgrade_level
		auto_radius_percent += float(item.get("auto_attack_radius_percent", 0.0)) + float(upgrade_bonuses.get("auto_attack_radius_percent", 0.0)) * upgrade_level
		auto_windup_reduction += float(item.get("auto_attack_windup_reduction", 0.0)) + float(upgrade_bonuses.get("auto_attack_windup_reduction", 0.0)) * upgrade_level
		dash_duration_bonus += float(item.get("dash_duration", 0.0)) + float(upgrade_bonuses.get("dash_duration", 0.0)) * upgrade_level
		active_projectile_cooldown_reduction += float(item.get("active_attack_projectile_cooldown_reduction", 0.0)) + float(upgrade_bonuses.get("active_attack_projectile_cooldown_reduction", 0.0)) * upgrade_level
		active_cooldown_reduction += float(item.get("active_attack_cooldown_reduction", 0.0)) + float(upgrade_bonuses.get("active_attack_cooldown_reduction", 0.0)) * upgrade_level
		equipment_healing_bonus += float(item.get("healing_bonus", 0.0)) + float(upgrade_bonuses.get("healing_bonus", 0.0)) * upgrade_level
		equipment_dodge_chance += float(item.get("dodge_chance", 0.0)) + float(upgrade_bonuses.get("dodge_chance", 0.0)) * upgrade_level
		equipment_frost_resistance += float(item.get("frost_resistance", 0.0)) + float(upgrade_bonuses.get("frost_resistance", 0.0)) * upgrade_level
		equipment_fire_resistance += float(item.get("fire_resistance", 0.0)) + float(upgrade_bonuses.get("fire_resistance", 0.0)) * upgrade_level
		equipment_incoming_damage_reduction += float(item.get("incoming_damage_reduction", 0.0)) + float(upgrade_bonuses.get("incoming_damage_reduction", 0.0)) * upgrade_level
		for resistance: String in item.get("resistances", []):
			if not resistance in equipment_resistances:
				equipment_resistances.append(resistance)
		var set_id := String(item.get("set_id", ""))
		if i < worn_count and not set_id.is_empty() and upgrade_level >= ItemDb.SET_DEFINITIONS.get(set_id, {}).get("min_upgrade", 0):
			set_counts[set_id] = int(set_counts.get(set_id, 0)) + 1
	active_set_effects = {"on_kill_heal": on_kill_heal, "healing_bonus": equipment_healing_bonus}
	dodge_chance = clampf(equipment_dodge_chance, 0.0, 1.0)
	frost_resistance = clampf(equipment_frost_resistance, 0.0, 1.0)
	fire_resistance = clampf(equipment_fire_resistance, 0.0, 1.0)
	incoming_damage_reduction = clampf(equipment_incoming_damage_reduction, 0.0, 0.9)
	active_set_ids.clear()
	target_range_bonus = 0.0
	var sets := set_counts.keys()
	sets.append_array(soul_sets)
	for i in sets.size():
		var set_id: String = sets[i]
		var definition: Dictionary = ItemDb.SET_DEFINITIONS.get(set_id, {})
		var piece_count := int(set_counts[set_id] if i < set_counts.size() else definition.full_count)
		if piece_count >= int(definition.get("full_count", 999)) and not definition["tiers"].is_empty():
			if set_id not in active_set_ids:
				active_set_ids.append(set_id)
		var tiers: Dictionary = definition.get("tiers", {})
		for threshold: Variant in tiers:
			if piece_count < int(threshold):
				continue
			var bonus: Dictionary = tiers[threshold]
			health_bonus += float(bonus.get("health", 0.0))
			active_bonus += float(bonus.get("active_attack_damage", 0.0))
			auto_bonus += float(bonus.get("auto_attack_damage", 0.0))
			active_projectile_bonus += float(bonus.get("active_attack_projectile_damage", 0.0))
			move_bonus += float(bonus.get("move_speed", 0.0))
			dash_speed_bonus += float(bonus.get("dash_speed", 0.0))
			range_bonus += float(bonus.get("active_projectile_range", 0.0))
			vision_bonus += float(bonus.get("vision_radius", 0.0))
			dash_cooldown_reduction += float(bonus.get("dash_cooldown_reduction", 0.0))
			active_projectile_cooldown_reduction += float(bonus.get("active_projectile_cooldown_reduction", 0.0))
			auto_windup_reduction += float(bonus.get("auto_windup_reduction", 0.0))
			active_radius_bonus += float(bonus.get("active_radius", 0.0))
			auto_radius_bonus += float(bonus.get("auto_radius", 0.0))
			dash_duration_bonus += float(bonus.get("dash_duration", 0.0))
			target_range_bonus += float(bonus.get("target_range", 0.0))
			for effect_key: String in ["third_auto_bonus", "auto_fire", "auto_fire_damage_ratio", "auto_fire_duration", "auto_fire_tick_interval", "auto_frost", "auto_frost_slow_multiplier", "auto_frost_duration", "auto_poison", "auto_poison_damage_ratio", "auto_poison_duration", "auto_poison_tick_interval", "heal_after_potion", "combat_health_regen", "dash_damage_active", "projectile_pierce", "secondary_projectile", "damage_reflection_ratio"]:
				if bonus.has(effect_key):
					active_set_effects[effect_key] = bonus[effect_key]
			active_set_effects["healing_bonus"] = float(active_set_effects.get("healing_bonus", 0.0)) + float(bonus.get("healing_bonus", 0.0))
			var resistance := String(bonus.get("resistance", ""))
			if not resistance.is_empty() and not resistance in equipment_resistances:
				equipment_resistances.append(resistance)
			for set_resistance: String in bonus.get("resistances", []):
				if not set_resistance in equipment_resistances:
					equipment_resistances.append(set_resistance)
			active_set_effects["on_kill_heal"] = float(active_set_effects.get("on_kill_heal", 0.0)) + float(bonus.get("on_kill_heal", 0.0))
	max_health = base_max_health + health_bonus
	active_attack_damage = base_active_attack_damage + active_bonus
	active_attack_projectile_damage = base_active_attack_projectile_damage + active_projectile_bonus
	auto_attack_damage = base_auto_attack_damage + auto_bonus if not weapon_id.is_empty() else 0.0
	$OrbitingSword.set_weapon(weapon_id)
	move_speed = base_move_speed + move_bonus
	dash_speed = base_dash_speed + dash_speed_bonus
	dash_cooldown = maxf(0.15, base_dash_cooldown - dash_cooldown_reduction)
	dash_duration = base_dash_duration + dash_duration_bonus
	active_attack_projectile_range = base_active_attack_projectile_range + range_bonus
	active_attack_projectile_cooldown = maxf(0.15, base_active_attack_projectile_cooldown - active_projectile_cooldown_reduction)
	active_attack_cooldown = maxf(0.1, base_active_attack_cooldown - active_cooldown_reduction)
	active_attack_radius = base_active_attack_radius + active_radius_bonus
	auto_attack_radius = (base_auto_attack_radius + auto_radius_bonus) * (1.0 + auto_radius_percent)
	auto_attack_windup = maxf(0.1, base_auto_attack_windup - auto_windup_reduction)
	vision_light.texture_scale = base_vision_scale + vision_bonus / 128.0
	# Equipment changes maximum health, but never heals. Otherwise repeatedly
	# removing and restoring a max-health bonus becomes a source of free healing.
	current_health = minf(current_health, max_health)
	health_changed.emit(current_health, max_health)


func heal(amount: float) -> void:
	if is_dead:
		return
	current_health = minf(max_health, current_health + amount * room_healing_multiplier)
	health_changed.emit(current_health, max_health)


func _update_combat_health_regeneration(delta: float) -> void:
	var regeneration := float(active_set_effects.get("combat_health_regen", 0.0))
	if regeneration <= 0.0 or is_dead or current_health >= max_health:
		return
	if get_tree().get_nodes_in_group("enemies").is_empty():
		return
	heal(regeneration * delta)


func use_healing_potion() -> bool:
	var potion_index := _find_backpack_item("healing_potion")
	return use_backpack_item(potion_index)


func get_item_count(item_id: String) -> int:
	var count := 0
	for item_instance: Dictionary in backpack:
		if _item_instance_id(item_instance) == item_id:
			count += int(item_instance.get("count", 1))
	return count


func can_equip_item_in_slot(item_id: String, target_slot: String) -> bool:
	var item := ItemDb.get_item(item_id)
	if String(item.get("type", "")) != "equipment":
		return false
	var intended_slot := String(item.get("slot", ""))
	if intended_slot == "ring":
		return target_slot in ["ring_left", "ring_right"]
	return intended_slot == target_slot


func move_backpack_item(source_index: int, target_index: int) -> bool:
	if source_index < 0 or source_index >= backpack.size():
		return false
	if target_index < 0 or target_index >= backpack.size() or source_index == target_index:
		return false
	var source_item := backpack[source_index]
	if _item_instance_id(source_item).is_empty():
		return false
	var target_item := backpack[target_index]
	if source_item.get("id") == "soul_stone" and source_item.has("souls"):
		if ItemDb.get_item(_item_instance_id(target_item)).get("type") == "equipment":
			return apply_soul_stone(source_index, "backpack", target_index)
	if not ItemDb.move_one(backpack, source_index, backpack, target_index):
		return false
	inventory_changed.emit()
	return true


func sell_backpack_item(index: int) -> Dictionary:
	if index < 0 or index >= backpack.size():
		return {}
	var item_instance: Dictionary = backpack[index]
	var item_id := _item_instance_id(item_instance)
	if item_id.is_empty():
		return {}
	var price := ItemDb.get_sell_price(item_instance)
	if price <= 0:
		return {}
	ItemDb.take_one(backpack, index)
	gold += price
	inventory_changed.emit()
	return {"item_id": item_id, "price": price}


func sell_equipped_item(slot: String) -> Dictionary:
	var item_instance: Variant = equipment.get(slot, "")
	var item_id := _item_instance_id(item_instance)
	if item_id.is_empty():
		return {}
	var price := ItemDb.get_sell_price(item_instance)
	if price <= 0:
		return {}
	equipment[slot] = ""
	gold += price
	_refresh_equipment_bonuses()
	inventory_changed.emit()
	return {"item_id": item_id, "price": price}


func get_backpack_expansion_price() -> float:
	var extra_slots := maxi(0, backpack.size() - ItemDb.BACKPACK_CAPACITY)
	var expansions := extra_slots / ItemDb.BACKPACK_EXPANSION_SLOTS
	return ItemDb.BACKPACK_EXPANSION_BASE_PRICE * pow(2.0, expansions)


func buy_backpack_expansion() -> bool:
	var price := get_backpack_expansion_price()
	# Check before converting to int so a price above the gold range cannot wrap.
	if price > gold or gold < int(price):
		return false
	gold -= int(price)
	for _slot in ItemDb.BACKPACK_EXPANSION_SLOTS:
		backpack.append({})
	inventory_changed.emit()
	return true


func buy_upgrade_tools() -> bool:
	if gold < ItemDb.UPGRADE_TOOLS_PRICE or _find_empty_backpack_slot() < 0:
		return false
	gold -= ItemDb.UPGRADE_TOOLS_PRICE
	if add_inventory_item("upgrade_tools"):
		return true
	gold += ItemDb.UPGRADE_TOOLS_PRICE
	return false


func use_consumable_from_backpack(index: int) -> bool:
	if index < 0 or index >= backpack.size():
		return false
	var item_id := _item_instance_id(backpack[index])
	var item := ItemDb.get_item(item_id)
	if String(item.get("type", "")) != "consumable":
		return false
	if active_consumable_effects.has(item_id):
		return false
	match item_id:
		"healing_potion":
			if current_health >= max_health:
				return false
			_apply_consumable_healing(40.0)
		"fire_resistance_potion", "poison_resistance_potion", "frost_resistance_potion":
			pass
		_:
			var effect_id := String(item.get("effect", ""))
			var value := float(item.get("value", 0.0))
			match effect_id:
				"healing":
					if current_health >= max_health:
						return false
					_apply_consumable_healing(value)
				"active_attack", "auto_attack", "active_attack_projectile":
					attack_potion_bonuses[effect_id] = value
				"move_speed": move_speed += value
				"dash_cooldown": dash_cooldown = maxf(0.15, dash_cooldown - value)
				"temporary_health":
					max_health += value
					current_health += value
					health_changed.emit(current_health, max_health)
				"vision_radius": vision_light.texture_scale += value / 128.0
				"all_attack_damage_percent":
					attack_damage_multiplier = 1.0 + value / 100.0
				"double_dagger": double_dagger_active = true
				"dagger_poison": dagger_poison_active = true
				"auto_fire": auto_fire_active = true
				_: return false
	backpack[index] = {}
	active_consumable_effects[item_id] = true
	inventory_changed.emit()
	active_effects_changed.emit(get_active_effects())
	return true


func _apply_consumable_healing(amount: float) -> void:
	heal(amount + float(active_set_effects.get("healing_bonus", 0.0)))
	pending_next_kill_heal = float(active_set_effects.get("heal_after_potion", 0.0))


func has_resistance(effect_id: String) -> bool:
	return active_consumable_effects.has("%s_resistance_potion" % effect_id) or effect_id in equipment_resistances


func clear_room_consumable_effects() -> void:
	if active_consumable_effects.is_empty():
		return
	active_consumable_effects.clear()
	attack_potion_bonuses.clear()
	attack_damage_multiplier = 1.0
	damage_over_time_effects.clear()
	double_dagger_active = false
	dagger_poison_active = false
	auto_fire_active = false
	pending_next_kill_heal = 0.0
	_refresh_equipment_bonuses()
	active_effects_changed.emit(get_active_effects())


func get_active_consumable_effects() -> Dictionary:
	return active_consumable_effects.duplicate(true)


func get_active_effects() -> Dictionary:
	var effects := get_active_consumable_effects()
	if movement_lock_time > 0.0:
		effects["immobilized"] = true
	if slow_time > 0.0:
		effects["slowed"] = true
	return effects


func notify_enemy_defeated() -> void:
	var heal_amount := float(active_set_effects.get("on_kill_heal", 0.0)) + pending_next_kill_heal
	pending_next_kill_heal = 0.0
	if heal_amount > 0.0:
		heal(heal_amount)


func _find_backpack_item(item_id: String) -> int:
	for index in range(backpack.size()):
		if _item_instance_id(backpack[index]) == item_id:
			return index
	return -1


func _initialize_backpack_slots() -> void:
	while backpack.size() < ItemDb.BACKPACK_CAPACITY:
		backpack.append({})


func _find_empty_backpack_slot() -> int:
	for index in range(backpack.size()):
		if _item_instance_id(backpack[index]).is_empty():
			return index
	return -1


func upgrade_equipped_item(slot: String, tools_index: int) -> bool:
	if tools_index < 0 or tools_index >= backpack.size():
		return false
	if _item_instance_id(backpack[tools_index]) != "upgrade_tools":
		return false
	var item_instance: Variant = equipment.get(slot, "")
	var upgrade_level := _item_upgrade_level(item_instance)
	if not ItemDb.can_upgrade(_item_instance_id(item_instance), upgrade_level):
		return false
	item_instance["upgrade"] = upgrade_level + 1
	equipment[slot] = item_instance
	backpack[tools_index] = {}
	_refresh_equipment_bonuses()
	inventory_changed.emit()
	return true


func _item_instance_id(item_instance: Variant) -> String:
	if item_instance is Dictionary:
		return String(item_instance.get("id", ""))
	return String(item_instance)


func _item_upgrade_level(item_instance: Variant) -> int:
	return int(item_instance.get("upgrade", 0)) if item_instance is Dictionary else 0


func get_inventory_state() -> Dictionary:
	return {
		"backpack": backpack.duplicate(true),
		"equipment": equipment.duplicate(true),
		"capacity": backpack.size(),
		"expansion_price": get_backpack_expansion_price(),
		"active_effects": active_consumable_effects.duplicate(true),
		"gold": gold,
	}


func get_character_stats() -> Dictionary:
	return {
		"current_health": current_health,
		"max_health": max_health,
		"move_speed": move_speed,
		"dash_speed": dash_speed,
		"dash_duration": dash_duration,
		"dash_cooldown": dash_cooldown,
		"active_attack_damage": active_attack_damage,
		"active_attack_radius": active_attack_radius,
		"active_attack_cooldown": active_attack_cooldown,
		"auto_attack_damage": auto_attack_damage,
		"auto_attack_radius": auto_attack_radius,
		"auto_attack_windup": auto_attack_windup,
		"auto_attack_cooldown": auto_attack_cooldown,
		"active_attack_projectile_damage": active_attack_projectile_damage,
		"active_attack_projectile_range": active_attack_projectile_range,
		"active_attack_projectile_cooldown": active_attack_projectile_cooldown,
		"dodge_chance": dodge_chance,
		"frost_resistance": frost_resistance,
		"fire_resistance": fire_resistance,
		"incoming_damage_reduction": incoming_damage_reduction,
		"active_attack_mode": "projectile" if _active_attack_uses_projectile() else "melee",
		"active_sets": active_set_ids.duplicate(),
	}
	
