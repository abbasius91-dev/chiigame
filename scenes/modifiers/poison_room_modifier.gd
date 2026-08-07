class_name PoisonRoomModifier
extends Node

@export var damage_per_tick := 2.0
@export var tick_interval := 1.5

var tick_left := 0.0
var is_active := true
var player: Node2D


func _ready() -> void:
	tick_left = tick_interval
	player = get_tree().get_first_node_in_group("player") as Node2D
	var room := get_parent().get_parent() as Node
	room.connect("room_cleared", _on_room_cleared)


func _physics_process(delta: float) -> void:
	if not is_active or not is_instance_valid(player):
		return
	tick_left -= delta
	if tick_left <= 0.0:
		tick_left = tick_interval
		if player.has_method("has_resistance") and bool(player.call("has_resistance", "poison")):
			return
		if player.has_method("take_damage"):
			player.call("take_damage", damage_per_tick)


func _on_room_cleared() -> void:
	is_active = false
