class_name FrostEnemiesModifier
extends Node

@export var bonus_damage := 3.0


func _ready() -> void:
	_apply_to_enemies.call_deferred()


func _apply_to_enemies() -> void:
	var room := get_parent().get_parent() as Node
	var enemies_root := room.get_node("Enemies") as Node
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemies_root.is_ancestor_of(enemy):
			continue
		enemy.call("add_attack_effect", {
			"type": "frost",
			"bonus_damage": bonus_damage,
		})
		enemy.call("set_element_tint", Color(0.48, 0.78, 1.0))
