class_name RoomModifier
extends Node

@export var modifier_id := ""
@export var display_name := "Модификатор"
@export_enum("common", "quality", "rare", "epic") var minimum_rarity := "common"
@export var effect_type := ""

var room: Node
var player: Node2D
var tick_left := 0.0
var active := true
var frenzy_stacks := 0
var storm_state := "normal"
var storm_time_left := 0.0
var random := RandomNumberGenerator.new()


func _ready() -> void:
	random.randomize()
	room = get_parent().get_parent()
	player = get_tree().get_first_node_in_group("player") as Node2D
	if room.has_signal("room_cleared"):
		room.connect("room_cleared", _on_room_cleared)
	_apply.call_deferred()


func _apply() -> void:
	match effect_type:
		"fire_enemies": _apply_element("fire")
		"frost_enemies": _apply_element("frost")
		"poison_enemies": _apply_element("poison")
		"poison_room": tick_left = 1.5
		"enemy_health":
			for enemy: Node in _enemies():
				enemy.set("max_health", float(enemy.get("max_health")) * 1.25)
				enemy.set("current_health", float(enemy.get("current_health")) * 1.25)
				(enemy.get_node("HealthBar") as ProgressBar).max_value = float(enemy.get("max_health"))
				(enemy.get_node("HealthBar") as ProgressBar).value = float(enemy.get("current_health"))
		"enemy_damage": _multiply_enemy_property("attack_damage", 1.2)
		"enemy_speed": _multiply_enemy_property("move_speed", 1.2)
		"hunting_frenzy":
			for enemy: Node in _enemies():
				enemy.connect("died", _on_frenzy_enemy_died)
		"elite": _apply_elite()
		"torch_heat": tick_left = 1.0
		"storm":
			storm_time_left = random.randf_range(5.0, 9.0)
			_set_storm_state("normal")
		"tough_enemies":
			for enemy: Node in _enemies(): enemy.set("room_damage_taken_multiplier", 0.85)
		"enemy_vampirism":
			for enemy: Node in _enemies(): enemy.set("room_lifesteal_ratio", 0.2)
		"weak_healing":
			if is_instance_valid(player): player.set("room_healing_multiplier", 0.5)
		"dash_penalty":
			if is_instance_valid(player): player.set("room_dash_cooldown_penalty", 0.5)
		"sticky_floor":
			if is_instance_valid(player): player.set("dash_disabled", true)
		"sharp_walls":
			if is_instance_valid(player): player.set("sharp_wall_damage", 5.0)
		"last_rage":
			for enemy: Node in _enemies(): enemy.set("room_last_rage", true)
		"long_watch": _multiply_enemy_property("detection_radius", 1.25)
		"dual_elements": _apply_dual_elements()


func _physics_process(delta: float) -> void:
	if not active:
		return
	if effect_type == "poison_room":
		tick_left -= delta
		if tick_left <= 0.0:
			tick_left = 1.5
			if is_instance_valid(player) and not bool(player.call("has_resistance", "poison")):
				player.call("take_damage", 2.0)
	elif effect_type == "torch_heat":
		tick_left -= delta
		if tick_left <= 0.0:
			tick_left = 1.0
			_apply_torch_heat()
	elif effect_type == "storm":
		storm_time_left -= delta
		if storm_time_left <= 0.0:
			if storm_state == "normal":
				_set_storm_state("blackout")
				storm_time_left = 1.0
			elif storm_state == "blackout":
				_set_storm_state("flash")
				storm_time_left = 2.0
			else:
				_set_storm_state("normal")
				storm_time_left = random.randf_range(5.0, 9.0)


func _apply_element(element: String) -> void:
	for enemy: Node in _enemies():
		match element:
			"fire":
				enemy.call("add_attack_effect", {"type": "fire", "damage_per_tick": 2.0, "duration": 3.0, "tick_interval": 1.0})
				enemy.call("set_element_tint", Color(1.0, 0.48, 0.22))
			"frost":
				enemy.call("add_attack_effect", {"type": "frost", "bonus_damage": 3.0})
				enemy.call("set_element_tint", Color(0.48, 0.78, 1.0))
			"poison":
				enemy.call("add_attack_effect", {"type": "poison", "damage_per_tick": 2.0, "duration": 3.0, "tick_interval": 1.0})
				enemy.call("set_element_tint", Color(0.55, 0.9, 0.28))


func _apply_dual_elements() -> void:
	var elements: Array[String] = ["fire", "frost", "poison"]
	elements.shuffle()
	_apply_element(elements[0])
	_apply_element(elements[1])


func _multiply_enemy_property(property_name: String, multiplier: float) -> void:
	for enemy: Node in _enemies():
		enemy.set(property_name, float(enemy.get(property_name)) * multiplier)


func _apply_elite() -> void:
	var enemies := _enemies()
	if enemies.is_empty():
		return
	var elite: Node = enemies[random.randi_range(0, enemies.size() - 1)]
	elite.set("max_health", float(elite.get("max_health")) * 2.0)
	elite.set("current_health", float(elite.get("current_health")) * 2.0)
	elite.set("attack_damage", float(elite.get("attack_damage")) * 1.5)
	(elite.get_node("HealthBar") as ProgressBar).max_value = float(elite.get("max_health"))
	(elite.get_node("HealthBar") as ProgressBar).value = float(elite.get("current_health"))
	(elite.get_node("NameLabel") as Label).add_theme_color_override("font_color", Color(1.0, 0.72, 0.12))
	elite.call("set_element_tint", Color(1.0, 0.76, 0.22))


func _on_frenzy_enemy_died(_dead_enemy: Node2D) -> void:
	if frenzy_stacks >= 5:
		return
	frenzy_stacks += 1
	for enemy: Node in _enemies():
		enemy.set("move_speed", float(enemy.get("move_speed")) * 1.05)


func _apply_torch_heat() -> void:
	var targets: Array[Node] = _enemies()
	if is_instance_valid(player):
		targets.append(player)
	for torch: Node in room.get_node("Torches").get_children():
		if not torch is Node2D:
			continue
		for target: Node in targets:
			if not target is Node2D or (target as Node2D).global_position.distance_to((torch as Node2D).global_position) > 58.0:
				continue
			if target == player:
				player.call("receive_enemy_attack", 0.0, [{"type": "fire", "damage_per_tick": 2.0, "duration": 3.0, "tick_interval": 1.0}])
			elif target.has_method("apply_damage_over_time"):
				target.call("apply_damage_over_time", "fire", 2.0, 3.0, 1.0)


func _set_storm_state(state: String) -> void:
	storm_state = state
	var darkness := room.get_node("Darkness") as CanvasModulate
	darkness.color = {"blackout": Color(0.01, 0.012, 0.018), "flash": Color(0.88, 0.9, 1.0)}.get(state, Color(0.14, 0.15, 0.17))
	for light: Node in get_tree().get_nodes_in_group("room_light"):
		light.visible = state != "blackout"
	if is_instance_valid(player):
		var vision := player.get_node("VisionLight") as PointLight2D
		vision.visible = state != "blackout"
	for enemy: Node in _enemies():
		if state == "flash":
			enemy.set_meta("storm_fade_start", enemy.get("visibility_fade_start"))
			enemy.set_meta("storm_fade_end", enemy.get("visibility_fade_end"))
			enemy.set("visibility_fade_start", 100000.0)
			enemy.set("visibility_fade_end", 100001.0)
		elif enemy.has_meta("storm_fade_start"):
			enemy.set("visibility_fade_start", enemy.get_meta("storm_fade_start"))
			enemy.set("visibility_fade_end", enemy.get_meta("storm_fade_end"))


func _enemies() -> Array[Node]:
	var result: Array[Node] = []
	var enemies_root := room.get_node("Enemies") as Node
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if enemies_root.is_ancestor_of(enemy):
			result.append(enemy)
	return result


func _on_room_cleared() -> void:
	active = false
	if is_instance_valid(player):
		player.set("dash_disabled", false)
		player.set("room_dash_cooldown_penalty", 0.0)
		player.set("room_healing_multiplier", 1.0)
		player.set("sharp_wall_damage", 0.0)
	if effect_type == "storm":
		_set_storm_state("normal")

