class_name BaseEnemy
extends CharacterBody2D

signal died(enemy: Node2D)

const LootBag := preload("res://scenes/enviroment/loot_bag/loot_bag.gd")
const Progress := preload("res://scenes/game/progress.gd")
const Crafting := preload("res://scenes/items/crafting.gd")
const LOOT_BAG_SCENE := preload("res://scenes/enviroment/loot_bag/loot_bag.tscn")

@export_category("Enemy Health")
@export var max_health := 45.0
@export var enemy_display_name := "Враг"
@export_category("Enemy Loot")
@export var spawn_chest := false
@export_range(0, 100, 0.1, "suffix:%") var crafting_drop_chance := 1.0
## Для каждого предмета создайте отдельную запись EnemyLootEntry.
@export var loot_items: Array[EnemyLootEntry] = []
## Особая добыча этого экземпляра в комнате или паке. Дополняет Loot Items.
## Для гарантированного выпадения задайте Chance = 100 у нужной записи.
@export var additional_loot_items: Array[EnemyLootEntry] = []
## Золото выпадает независимо от предметов и сундука.
@export_range(0.0, 100.0, 0.1, "suffix:%") var gold_drop_chance := 1.0
@export_range(1, 1000, 1, "or_greater") var gold_min := 1
@export_range(1, 1000, 1, "or_greater") var gold_max := 10
@export_category("Enemy Visibility")
@export var visibility_fade_start := 340.0
@export var visibility_fade_end := 480.0

var current_health := 0.0
var player: Node2D
var is_targeted := false
var is_dead := false
var target_pulse_time := 0.0
var attack_effects: Array[Dictionary] = []
var element_tint := Color.WHITE
var damage_over_time_effects: Dictionary = {}
var room_damage_taken_multiplier := 1.0
var room_lifesteal_ratio := 0.0
var room_last_rage := false
var room_last_rage_active := false
var received_slow_multiplier := 1.0
var received_slow_time := 0.0
var formation_angle := -PI * 0.5
var formation_slot_index := 0
var formation_slot_count := 1
var knockback_velocity := Vector2.ZERO
var knockback_time := 0.0
var knockback_active := false

@onready var health_bar: ProgressBar = $HealthBar
@onready var name_label: Label = $NameLabel
@onready var damage_feedback: DamageFeedback = $DamageFeedback


func _ready() -> void:
	current_health = max_health
	health_bar.max_value = max_health
	health_bar.value = current_health
	name_label.text = enemy_display_name
	player = get_tree().get_first_node_in_group("player") as Node2D


func _physics_process(delta: float) -> void:
	knockback_active = knockback_time > 0.0 and not is_dead
	if knockback_active:
		move_and_collide(knockback_velocity * minf(delta, knockback_time))
		knockback_time = maxf(0.0, knockback_time - delta)
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
		velocity = knockback_velocity
	target_pulse_time += delta
	received_slow_time = maxf(0.0, received_slow_time - delta)
	if received_slow_time <= 0.0:
		received_slow_multiplier = 1.0
	_update_damage_over_time(delta)
	if is_dead or not is_instance_valid(player):
		velocity = Vector2.ZERO
		return

	_update_visibility(distance_to_player())
	if is_targeted:
		queue_redraw()
	if room_last_rage and not room_last_rage_active and current_health <= max_health * 0.3:
		room_last_rage_active = true
		set("move_speed", float(get("move_speed")) * 1.25)
		set_element_tint(element_tint.lerp(Color(1.0, 0.2, 0.12), 0.45))


func apply_knockback(direction: Vector2, strength: float, duration: float) -> void:
	if is_dead:
		return
	knockback_velocity = direction.normalized() * strength
	knockback_time = duration
	knockback_active = true


func take_damage(amount: float, direct_hit := true) -> void:
	if is_dead:
		return
	var health_before := current_health
	current_health = maxf(0.0, current_health - amount * room_damage_taken_multiplier)
	if current_health < health_before:
		GameAudio.play(self, GameAudio.ENEMY_HURT)
		if direct_hit:
			GameAudio.play(self, GameAudio.IMPACT)
			if player is Player:
				player.reset_enemy_compass()
	damage_feedback.play(health_before - current_health)
	health_bar.value = current_health
	if current_health <= 0.0:
		_die()


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	current_health = 0.0
	remove_from_group("enemies")
	if is_instance_valid(player) and player.has_method("notify_enemy_defeated"):
		player.call("notify_enemy_defeated")
	died.emit(self)
	_finish_death()


func create_loot_bag() -> LootBag:
	var bag: LootBag
	for entry: EnemyLootEntry in loot_items + additional_loot_items:
		if entry == null:
			continue
		var item_id := entry.roll()
		if Progress.portal_open and item_id in Progress.PORTAL_ITEMS:
			continue
		if item_id.is_empty():
			continue
		if ItemDatabase.is_quest_item(item_id) and player is Player and player.get_item_count(item_id) > 0:
			continue
		if bag == null:
			bag = LOOT_BAG_SCENE.instantiate() as LootBag
		bag.items.append({"id": item_id, "upgrade": 0})
	if gold_drop_chance >= 100.0 or (gold_drop_chance > 0.0 and randf() * 100.0 < gold_drop_chance):
		if bag == null:
			bag = LOOT_BAG_SCENE.instantiate() as LootBag
		var amount := randi_range(gold_min, gold_max)
		bag.items.append({"id": ItemDatabase.GOLD_REWARD_ID, "amount": amount})
	var kind := str(get("enemy_id")) if "enemy_id" in self else ""
	for material in Crafting.roll_loot(kind, crafting_drop_chance / 100.0, attack_effects):
		if bag == null:
			bag = LOOT_BAG_SCENE.instantiate() as LootBag
		bag.items.append({"id": material, "upgrade": 0})
	if bag and bag.items.size() < LootBag.MIN_CAPACITY:
		bag.items.resize(LootBag.MIN_CAPACITY)
	return bag


func _finish_death() -> void:
	queue_free()


func set_targeted(value: bool) -> void:
	is_targeted = value
	queue_redraw()


func distance_to_player() -> float:
	if not is_instance_valid(player):
		return INF
	return global_position.distance_to(player.global_position)


func isometric_distance_to_player() -> float:
	# Compatibility for older enemy scripts. Distances are top-down now.
	return distance_to_player()


func set_formation_slot(slot_index: int, slot_count: int) -> void:
	formation_slot_index = maxi(0, slot_index)
	formation_slot_count = maxi(1, slot_count)
	formation_angle = -PI * 0.5 + TAU * float(formation_slot_index) / float(formation_slot_count)


func get_formation_target(desired_radius: float) -> Vector2:
	if not is_instance_valid(player):
		return global_position
	return player.global_position + Vector2.from_angle(formation_angle) * maxf(30.0, desired_radius)


func draw_target_highlight() -> void:
	if not is_targeted:
		return
	var pulse := sin(target_pulse_time * 5.5) * 2.5
	var points := PackedVector2Array()
	for index in range(33):
		var angle := TAU * float(index) / 32.0
		points.append(Vector2.from_angle(angle) * (28.0 + pulse))
	draw_polyline(points, Color(1.0, 0.76, 0.08), 5.0, true)
	draw_polyline(points, Color(1.0, 0.95, 0.52), 2.0, true)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0, -50 - pulse),
			Vector2(8, -42 - pulse),
			Vector2(0, -34 - pulse),
			Vector2(-8, -42 - pulse),
		]),
		Color(1.0, 0.72, 0.05)
	)


func _update_visibility(distance: float) -> void:
	if distance >= visibility_fade_end:
		visible = false
		return

	visible = true
	var visibility_alpha: float = 1.0 - smoothstep(
		visibility_fade_start,
		visibility_fade_end,
		distance
	)
	var closeness := 1.0 - clampf(distance / visibility_fade_end, 0.0, 1.0)
	var brightness := lerpf(0.32, 1.15, closeness)
	if is_targeted:
		brightness += 0.15
	modulate = Color(
		brightness * element_tint.r,
		brightness * element_tint.g,
		brightness * element_tint.b,
		visibility_alpha
	)


func add_attack_effect(effect_data: Dictionary) -> void:
	attack_effects.append(effect_data.duplicate(true))


func apply_slow(multiplier: float, duration: float) -> void:
	received_slow_multiplier = minf(received_slow_multiplier, clampf(multiplier, 0.1, 1.0))
	received_slow_time = maxf(received_slow_time, duration)


func set_element_tint(color: Color) -> void:
	element_tint = color


func deal_damage_to_player(base_damage: float) -> void:
	if not is_instance_valid(player):
		return
	if player.has_method("receive_enemy_attack"):
		player.call("receive_enemy_attack", base_damage, attack_effects, self)
		if room_lifesteal_ratio > 0.0 and float(player.get("dash_time_left")) <= 0.0:
			heal(base_damage * room_lifesteal_ratio)


func heal(amount: float) -> void:
	if is_dead:
		return
	current_health = minf(max_health, current_health + amount)
	health_bar.value = current_health


func apply_damage_over_time(effect_id: String, damage_per_tick: float, duration: float, tick_interval: float) -> void:
	damage_over_time_effects[effect_id] = {
		"damage_per_tick": damage_per_tick,
		"time_left": duration,
		"tick_left": tick_interval,
		"tick_interval": tick_interval,
	}


func _update_damage_over_time(delta: float) -> void:
	var expired: Array[String] = []
	for effect_id: String in damage_over_time_effects:
		var effect: Dictionary = damage_over_time_effects[effect_id]
		effect["time_left"] = float(effect["time_left"]) - delta
		effect["tick_left"] = float(effect["tick_left"]) - delta
		if float(effect["tick_left"]) <= 0.0 and float(effect["time_left"]) >= 0.0:
			take_damage(float(effect["damage_per_tick"]), false)
			effect["tick_left"] = float(effect["tick_interval"])
		if float(effect["time_left"]) <= 0.0:
			expired.append(effect_id)
		else:
			damage_over_time_effects[effect_id] = effect
	for effect_id: String in expired:
		damage_over_time_effects.erase(effect_id)
