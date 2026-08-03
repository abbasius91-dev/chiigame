class_name FireEnemiesModifier
extends Node

@export var damage_per_tick := 2.0
@export var duration := 4.0
@export var tick_interval := 1.0


func _ready() -> void:
	_apply_to_enemies.call_deferred()


func _apply_to_enemies() -> void:
	var room := get_parent().get_parent() as Node
	var enemies_root := room.get_node("Enemies") as Node
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemies_root.is_ancestor_of(enemy):
			continue
		enemy.call("add_attack_effect", {
			"type": "fire",
			"damage_per_tick": damage_per_tick,
			"duration": duration,
			"tick_interval": tick_interval,
		})
		enemy.call("set_element_tint", Color(1.0, 0.48, 0.22))
