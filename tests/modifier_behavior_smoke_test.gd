extends SceneTree

const ModifierDb := preload("res://scenes/modifiers/modifier_catalog.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var room: Node = game.get("active_room")
	var player: Node = game.get_node("Player")
	var enemy: Node = get_nodes_in_group("enemies")[0]
	var modifiers: Array[Node] = []
	for modifier_id: String in ["sticky_floor", "dash_penalty", "weak_healing", "sharp_walls"]:
		modifiers.append(_add_modifier(room, modifier_id))
	await process_frame
	await process_frame
	assert(bool(player.get("dash_disabled")))
	assert(float(player.get("room_dash_cooldown_penalty")) == 0.5)
	assert(float(player.get("room_healing_multiplier")) == 0.5)
	assert(float(player.get("sharp_wall_damage")) == 5.0)

	var elite_enemies := get_nodes_in_group("enemies")
	var elite_base_stats: Array[Dictionary] = []
	for elite_enemy: Node in elite_enemies:
		elite_base_stats.append({
			"health": float(elite_enemy.get("max_health")),
			"damage": float(elite_enemy.get("attack_damage")),
		})
	modifiers.append(_add_modifier(room, "elite"))
	await process_frame
	await process_frame
	for index: int in elite_enemies.size():
		var elite_enemy := elite_enemies[index] as Node
		assert(float(elite_enemy.get("max_health")) == elite_base_stats[index]["health"] * 2.0)
		assert(float(elite_enemy.get("attack_damage")) == elite_base_stats[index]["damage"] * 1.5)

	var base_health := float(enemy.get("max_health"))
	var base_damage := float(enemy.get("attack_damage"))
	var base_speed := float(enemy.get("move_speed"))
	for modifier_id: String in ["enemy_health", "enemy_damage", "enemy_speed", "tough_enemies", "enemy_vampirism", "last_rage", "long_watch"]:
		modifiers.append(_add_modifier(room, modifier_id))
	await process_frame
	await process_frame
	assert(float(enemy.get("max_health")) == base_health * 1.25)
	assert(float(enemy.get("attack_damage")) == base_damage * 1.2)
	assert(float(enemy.get("move_speed")) == base_speed * 1.2)
	assert(float(enemy.get("room_damage_taken_multiplier")) == 0.85)
	assert(float(enemy.get("room_lifesteal_ratio")) == 0.2)
	assert(bool(enemy.get("room_last_rage")))

	var storm := _add_modifier(room, "storm")
	modifiers.append(storm)
	await process_frame
	await process_frame
	storm.call("_set_storm_state", "blackout")
	assert((room.get_node("Darkness") as CanvasModulate).color.is_equal_approx(Color(0.01, 0.012, 0.018)))
	storm.call("_set_storm_state", "flash")
	assert((room.get_node("Darkness") as CanvasModulate).color.r > 0.8)

	for modifier: Node in modifiers:
		modifier.call("_on_room_cleared")
	assert(not bool(player.get("dash_disabled")))
	assert(float(player.get("room_dash_cooldown_penalty")) == 0.0)
	assert(float(player.get("room_healing_multiplier")) == 1.0)
	assert(float(player.get("sharp_wall_damage")) == 0.0)
	game.queue_free()
	quit(0)


func _add_modifier(room: Node, modifier_id: String) -> Node:
	var scene := ModifierDb.get_modifier_scenes()[modifier_id] as PackedScene
	var modifier := scene.instantiate()
	room.get_node("Modifiers").add_child(modifier)
	return modifier
