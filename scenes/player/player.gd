class_name Player
extends CharacterBody2D

signal health_changed(current_health: float, maximum_health: float)
signal died
signal inventory_changed
signal active_effects_changed(active_effects: Dictionary)

const DAGGER_SCENE := preload("res://scenes/combat/dagger.tscn")
const ItemDb := preload("res://scenes/items/item_database.gd")

@export var move_speed := 220.0
@export_group("Health")
@export var max_health := 100.0
@export_group("Dash")
@export var dash_speed := 650.0
@export var dash_duration := 0.14
@export var dash_cooldown := 0.7
@export_group("Active Attack")
@export var active_attack_damage := 8.0
@export var active_attack_radius := 58.0
@export var active_attack_cooldown := 0.24
@export_group("Auto Attack")
@export var auto_attack_damage := 32.0
@export var auto_attack_radius := 115.0
@export var auto_attack_windup := 0.55
@export var auto_attack_cooldown := 1.25
@export_group("Active Attack Projectile")
@export var active_attack_projectile_damage := 18.0
@export var active_attack_projectile_range := 200.0
@export var active_attack_projectile_cooldown := 1.0

var facing := Vector2(1.0, 0.5)
var dash_direction := Vector2.ZERO
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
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
var is_dead := false
var backpack: Array[Dictionary] = []
var equipment: Dictionary = {
	"head": "",
	"chest": "",
	"hands": "",
	"legs": "",
	"auto_attack": "",
	"off_hand": "",
	"active_attack": "",
	"ring_left": "",
	"ring_right": "",
	"necklace": "",
}
var active_consumable_effects: Dictionary = {}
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
var dash_disabled := false
var room_dash_cooldown_penalty := 0.0
var room_healing_multiplier := 1.0
var sharp_wall_damage := 0.0

@onready var vision_light: PointLight2D = $VisionLight


func _ready() -> void:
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
	vision_light.texture = _create_isometric_vision_texture()
	health_changed.emit(current_health, max_health)


func _physics_process(delta: float) -> void:
	_update_cooldowns(delta)
	_update_damage_over_time(delta)
	movement_lock_time = maxf(0.0, movement_lock_time - delta)
	slow_time = maxf(0.0, slow_time - delta)
	if slow_time <= 0.0:
		slow_multiplier = 1.0
	_update_selected_target()

	if Input.is_action_just_pressed("switch_target"):
		_cycle_selected_target()

	if is_dead:
		velocity = Vector2.ZERO
		return

	if dash_time_left > 0.0:
		dash_time_left -= delta
		velocity = dash_direction * dash_speed
		var dash_collision := move_and_collide(velocity * delta)
		if dash_collision != null and sharp_wall_damage > 0.0:
			take_environment_damage(sharp_wall_damage)
			dash_time_left = 0.0
		_update_visual_state()
		return

	if auto_attack_cooldown_left <= 0.0 and auto_attack_windup_left <= 0.0:
		_start_auto_attack()

	if auto_attack_windup_left > 0.0:
		auto_attack_windup_left -= delta
		if auto_attack_windup_left <= 0.0:
			auto_attack_counter += 1
			var auto_damage := auto_attack_damage + (20.0 if bool(active_set_effects.get("third_auto_bonus", false)) and auto_attack_counter % 3 == 0 else 0.0)
			auto_damage += 5.0 if bool(active_set_effects.get("auto_frost", false)) else 0.0
			_perform_attack(auto_attack_radius, auto_damage, Color(1.0, 0.32, 0.16, 0.8), 0.28, "auto")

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

	if movement_lock_time > 0.0:
		velocity = Vector2.ZERO
	elif iso_direction.length_squared() > 0.0:
		facing = iso_direction.normalized()
		velocity = facing * move_speed * slow_multiplier
	else:
		velocity = Vector2.ZERO

	if Input.is_action_just_pressed("dash"):
		_start_dash()
	elif Input.is_action_just_pressed("active_attack"):
		_use_active_attack()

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
	if active_attack_visual_time > 0.0:
		_draw_isometric_attack_range(active_attack_visual_radius, active_attack_visual_color)
	if auto_attack_visual_time > 0.0:
		_draw_isometric_attack_range(auto_attack_visual_radius, auto_attack_visual_color)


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
	active_attack_cooldown_left = maxf(0.0, active_attack_cooldown_left - delta)
	auto_attack_cooldown_left = maxf(0.0, auto_attack_cooldown_left - delta)
	active_attack_projectile_cooldown_left = maxf(0.0, active_attack_projectile_cooldown_left - delta)
	active_attack_visual_time = maxf(0.0, active_attack_visual_time - delta)
	auto_attack_visual_time = maxf(0.0, auto_attack_visual_time - delta)


func _start_dash() -> void:
	if dash_disabled or dash_cooldown_left > 0.0 or movement_lock_time > 0.0:
		return
	dash_direction = facing.normalized()
	dash_time_left = dash_duration
	dash_cooldown_left = dash_cooldown + room_dash_cooldown_penalty


func _start_active_attack() -> void:
	if active_attack_cooldown_left > 0.0:
		return
	active_attack_cooldown_left = active_attack_cooldown
	active_attack_counter += 1
	_perform_attack(active_attack_radius, active_attack_damage, Color(0.4, 0.85, 1.0, 0.8), 0.1)


func _start_auto_attack() -> void:
	if auto_attack_cooldown_left > 0.0 or auto_attack_windup_left > 0.0:
		return
	auto_attack_cooldown_left = auto_attack_cooldown
	auto_attack_windup_left = auto_attack_windup
	auto_attack_visual_radius = auto_attack_radius
	auto_attack_visual_color = Color(1.0, 0.65, 0.18, 0.45)
	auto_attack_visual_time = auto_attack_windup


func _active_attack_uses_projectile() -> bool:
	var item_id := _item_instance_id(equipment.get("active_attack", ""))
	return String(ItemDb.get_item(item_id).get("attack_mode", "melee")) == "projectile"


func _use_active_attack() -> void:
	if _active_attack_uses_projectile():
		_throw_dagger()
	else:
		_start_active_attack()


func _perform_attack(radius: float, damage: float, color: Color, visual_duration: float, attack_kind := "active") -> void:
	if attack_kind == "auto":
		auto_attack_visual_radius = radius
		auto_attack_visual_color = color
		auto_attack_visual_time = visual_duration
	else:
		active_attack_visual_radius = radius
		active_attack_visual_color = color
		active_attack_visual_time = visual_duration
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if _isometric_distance_to(enemy_2d.global_position) <= radius and enemy.has_method("take_damage"):
			if enemy.has_method("take_damage_from"):
				enemy.call("take_damage_from", damage, global_position)
			else:
				enemy.call("take_damage", damage)
			if attack_kind == "auto" and (auto_fire_active or bool(active_set_effects.get("auto_fire", false))):
				if enemy.has_method("apply_damage_over_time"):
					enemy.call("apply_damage_over_time", "fire", 2.0, 3.0, 1.0)
			if attack_kind == "auto" and bool(active_set_effects.get("auto_poison", false)) and enemy.has_method("apply_damage_over_time"):
				enemy.call("apply_damage_over_time", "poison", 2.0, 3.0, 1.0)


func _throw_dagger() -> void:
	if active_attack_projectile_cooldown_left > 0.0:
		return
	if not is_instance_valid(selected_target):
		return
	active_attack_projectile_cooldown_left = active_attack_projectile_cooldown
	var dagger := DAGGER_SCENE.instantiate() as Node2D
	get_tree().current_scene.add_child(dagger)
	dagger.global_position = global_position
	dagger.set("damage", active_attack_projectile_damage)
	dagger.set("poison_on_hit", dagger_poison_active)
	dagger.set("frost_on_hit", _active_projectile_effect() == "frost")
	dagger.call("launch", selected_target)
	if double_dagger_active:
		var second_dagger := DAGGER_SCENE.instantiate() as Node2D
		get_tree().current_scene.add_child(second_dagger)
		second_dagger.global_position = global_position + Vector2(8, 0)
		second_dagger.set("damage", active_attack_projectile_damage)
		second_dagger.set("poison_on_hit", dagger_poison_active)
		second_dagger.set("frost_on_hit", _active_projectile_effect() == "frost")
		second_dagger.call("launch", selected_target)


func _active_projectile_effect() -> String:
	var item_id := _item_instance_id(equipment.get("active_attack", ""))
	return String(ItemDb.get_item(item_id).get("projectile_effect", ""))


func _get_enemies_in_attack_range() -> Array[Node2D]:
	var enemies_in_range: Array[Node2D] = []
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		var distance := _isometric_distance_to(enemy_2d.global_position)
		if distance <= active_attack_projectile_range + target_range_bonus:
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


func take_environment_damage(amount: float) -> void:
	if is_dead:
		return
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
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
				if has_resistance("fire"):
					continue
				apply_damage_over_time(
					"fire",
					float(effect.get("damage_per_tick", 2.0)),
					float(effect.get("duration", 4.0)),
					float(effect.get("tick_interval", 1.0))
				)
			"frost":
				if not has_resistance("frost"):
					take_damage(float(effect.get("bonus_damage", 0.0)))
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
	slow_multiplier = minf(slow_multiplier, clampf(multiplier, 0.1, 1.0))
	slow_time = maxf(slow_time, duration)


func apply_movement_lock(duration: float) -> void:
	movement_lock_time = maxf(movement_lock_time, duration)
	dash_time_left = 0.0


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
			take_damage(float(effect["damage_per_tick"]))
			effect["tick_left"] = float(effect["tick_interval"])
		if float(effect["time_left"]) <= 0.0:
			expired_effects.append(effect_id)
		else:
			damage_over_time_effects[effect_id] = effect
	for effect_id: String in expired_effects:
		damage_over_time_effects.erase(effect_id)


func add_inventory_item(item_id: String, amount := 1) -> bool:
	if ItemDb.get_item(item_id).is_empty():
		return false
	var added_count := 0
	for _index in range(amount):
		var empty_index := _find_empty_backpack_slot()
		if empty_index < 0:
			break
		backpack[empty_index] = {"id": item_id, "upgrade": 0}
		added_count += 1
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
	var slot := target_slot
	var returned_items: Array[Dictionary] = []
	var equipped_in_slot: Variant = equipment.get(slot, "")
	if not _item_instance_id(equipped_in_slot).is_empty():
		returned_items.append(equipped_in_slot)

	if bool(item.get("two_handed", false)):
		var off_hand_item: Variant = equipment.get("off_hand", "")
		if not _item_instance_id(off_hand_item).is_empty():
			returned_items.append(off_hand_item)
	elif slot == "off_hand":
		for attack_slot: String in ["auto_attack", "active_attack"]:
			var attack_item_instance: Variant = equipment.get(attack_slot, "")
			var attack_item := ItemDb.get_item(_item_instance_id(attack_item_instance))
			if bool(attack_item.get("two_handed", false)):
				returned_items.append(attack_item_instance)

	var extra_returned_count := maxi(0, returned_items.size() - 1)
	if _empty_backpack_slot_count() < extra_returned_count:
		return false
	if bool(item.get("two_handed", false)):
		equipment["off_hand"] = ""
	elif slot == "off_hand":
		for attack_slot: String in ["auto_attack", "active_attack"]:
			var attack_item := ItemDb.get_item(_item_instance_id(equipment.get(attack_slot, "")))
			if bool(attack_item.get("two_handed", false)):
				equipment[attack_slot] = ""

	backpack[index] = returned_items.pop_front() if not returned_items.is_empty() else {}
	equipment[slot] = item_instance
	for returned_item: Dictionary in returned_items:
		var empty_index := _find_empty_backpack_slot()
		backpack[empty_index] = returned_item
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
	return use_consumable_from_backpack(index)


func _refresh_equipment_bonuses() -> void:
	var health_bonus := 0.0
	var active_bonus := 0.0
	var active_projectile_bonus := 0.0
	var auto_bonus := 0.0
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
	var dash_duration_bonus := 0.0
	var equipment_healing_bonus := 0.0
	var set_counts: Dictionary = {}
	equipment_resistances.clear()
	var on_kill_heal := 0.0
	for item_instance: Variant in equipment.values():
		var item_id := _item_instance_id(item_instance)
		var item := ItemDb.get_item(item_id)
		if item.is_empty():
			continue
		var upgrade_level := float(_item_upgrade_level(item_instance))
		var upgrade_bonuses: Dictionary = item.get("upgrade_bonuses", {})
		health_bonus += ItemDb.EQUIPPED_ITEM_HEALTH_BONUS + float(item.get("max_health", 0.0)) + float(upgrade_bonuses.get("max_health", 0.0)) * upgrade_level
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
		auto_windup_reduction += float(item.get("auto_attack_windup_reduction", 0.0)) + float(upgrade_bonuses.get("auto_attack_windup_reduction", 0.0)) * upgrade_level
		dash_duration_bonus += float(item.get("dash_duration", 0.0)) + float(upgrade_bonuses.get("dash_duration", 0.0)) * upgrade_level
		active_projectile_cooldown_reduction += float(item.get("active_attack_projectile_cooldown_reduction", 0.0)) + float(upgrade_bonuses.get("active_attack_projectile_cooldown_reduction", 0.0)) * upgrade_level
		active_cooldown_reduction += float(item.get("active_attack_cooldown_reduction", 0.0)) + float(upgrade_bonuses.get("active_attack_cooldown_reduction", 0.0)) * upgrade_level
		equipment_healing_bonus += float(item.get("healing_bonus", 0.0)) + float(upgrade_bonuses.get("healing_bonus", 0.0)) * upgrade_level
		for resistance: String in item.get("resistances", []):
			if not resistance in equipment_resistances:
				equipment_resistances.append(resistance)
		var set_id := String(item.get("set_id", ""))
		if not set_id.is_empty():
			set_counts[set_id] = int(set_counts.get(set_id, 0)) + 1
	active_set_effects = {"on_kill_heal": on_kill_heal, "healing_bonus": equipment_healing_bonus}
	active_set_ids.clear()
	target_range_bonus = 0.0
	for set_id: String in set_counts:
		var definition: Dictionary = ItemDb.SET_DEFINITIONS.get(set_id, {})
		var piece_count := int(set_counts[set_id])
		if piece_count >= int(definition.get("full_count", 999)):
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
			for effect_key: String in ["third_auto_bonus", "auto_fire", "auto_frost", "auto_poison", "heal_after_potion"]:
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
	auto_attack_damage = base_auto_attack_damage + auto_bonus
	move_speed = base_move_speed + move_bonus
	dash_speed = base_dash_speed + dash_speed_bonus
	dash_cooldown = maxf(0.15, base_dash_cooldown - dash_cooldown_reduction)
	dash_duration = base_dash_duration + dash_duration_bonus
	active_attack_projectile_range = base_active_attack_projectile_range + range_bonus
	active_attack_projectile_cooldown = maxf(0.15, base_active_attack_projectile_cooldown - active_projectile_cooldown_reduction)
	active_attack_cooldown = maxf(0.1, base_active_attack_cooldown - active_cooldown_reduction)
	active_attack_radius = base_active_attack_radius + active_radius_bonus
	auto_attack_radius = base_auto_attack_radius + auto_radius_bonus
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


func use_healing_potion() -> bool:
	var potion_index := _find_backpack_item("healing_potion")
	return use_backpack_item(potion_index)


func get_item_count(item_id: String) -> int:
	var count := 0
	for item_instance: Dictionary in backpack:
		if _item_instance_id(item_instance) == item_id:
			count += 1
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
	backpack[target_index] = source_item
	backpack[source_index] = target_item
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
	backpack[index] = {}
	gold += price
	inventory_changed.emit()
	return {"item_id": item_id, "price": price}


func sell_equipped_item(slot: String) -> Dictionary:
	var item_instance: Variant = equipment.get(slot, "")
	var item_id := _item_instance_id(item_instance)
	if item_id.is_empty():
		return {}
	var price := ItemDb.get_sell_price(item_instance)
	equipment[slot] = ""
	gold += price
	_refresh_equipment_bonuses()
	inventory_changed.emit()
	return {"item_id": item_id, "price": price}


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
				"active_attack": active_attack_damage += value
				"auto_attack": auto_attack_damage += value
				"active_attack_projectile": active_attack_projectile_damage += value
				"move_speed": move_speed += value
				"dash_cooldown": dash_cooldown = maxf(0.15, dash_cooldown - value)
				"temporary_health":
					max_health += value
					current_health += value
					health_changed.emit(current_health, max_health)
				"vision_radius": vision_light.texture_scale += value / 128.0
				"all_melee":
					active_attack_damage += value
					auto_attack_damage += value
				"double_dagger": double_dagger_active = true
				"dagger_poison": dagger_poison_active = true
				"auto_fire": auto_fire_active = true
				_: return false
	backpack[index] = {}
	active_consumable_effects[item_id] = true
	inventory_changed.emit()
	active_effects_changed.emit(active_consumable_effects.duplicate(true))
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
	damage_over_time_effects.clear()
	double_dagger_active = false
	dagger_poison_active = false
	auto_fire_active = false
	pending_next_kill_heal = 0.0
	_refresh_equipment_bonuses()
	active_effects_changed.emit({})


func get_active_consumable_effects() -> Dictionary:
	return active_consumable_effects.duplicate(true)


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
	if backpack.size() > ItemDb.BACKPACK_CAPACITY:
		backpack.resize(ItemDb.BACKPACK_CAPACITY)


func _find_empty_backpack_slot() -> int:
	for index in range(backpack.size()):
		if _item_instance_id(backpack[index]).is_empty():
			return index
	return -1


func _empty_backpack_slot_count() -> int:
	var count := 0
	for item_instance: Dictionary in backpack:
		if _item_instance_id(item_instance).is_empty():
			count += 1
	return count


func upgrade_equipped_item(slot: String, tools_index: int) -> bool:
	if tools_index < 0 or tools_index >= backpack.size():
		return false
	if _item_instance_id(backpack[tools_index]) != "upgrade_tools":
		return false
	var item_instance: Variant = equipment.get(slot, "")
	var item_id := _item_instance_id(item_instance)
	if item_id.is_empty() or String(ItemDb.get_item(item_id).get("type", "")) != "equipment":
		return false
	var upgrade_level := _item_upgrade_level(item_instance)
	if upgrade_level >= ItemDb.MAX_UPGRADE_LEVEL:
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
		"capacity": ItemDb.BACKPACK_CAPACITY,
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
		"active_attack_mode": "projectile" if _active_attack_uses_projectile() else "melee",
		"active_sets": active_set_ids.duplicate(),
	}
	
