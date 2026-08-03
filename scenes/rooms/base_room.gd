class_name BaseRoom
extends Node2D

signal room_cleared
signal enemy_defeated
signal exit_entered(door_offer: Dictionary)

@export_category("Room Geometry")
@export var room_width := 18
@export var room_height := 14
@export var tile_width := 96.0
@export var tile_height := 48.0
@export var wall_height := 72.0
@export var player_spawn_position := Vector2(96, 360)
@export_category("Room Colors")
@export var floor_color_a := Color(0.19, 0.20, 0.22)
@export var floor_color_b := Color(0.15, 0.16, 0.18)
@export var grid_color := Color(0.31, 0.32, 0.33, 0.55)

var remaining_enemies := 0
var enemy_pack_id := ""


func _ready() -> void:
	_create_room_boundaries()
	_register_existing_enemies()
	_register_exits()


func _draw() -> void:
	_draw_floor()
	_draw_walls()


func grid_to_screen(cell: Vector2) -> Vector2:
	return Vector2(
		(cell.x - cell.y) * tile_width * 0.5,
		(cell.x + cell.y) * tile_height * 0.5
	)


func get_room_corners() -> PackedVector2Array:
	var top := grid_to_screen(Vector2(0, 0)) + Vector2(0, -tile_height * 0.5)
	var right := grid_to_screen(Vector2(room_width - 1, 0)) + Vector2(tile_width * 0.5, 0)
	var bottom := grid_to_screen(Vector2(room_width - 1, room_height - 1)) + Vector2(0, tile_height * 0.5)
	var left := grid_to_screen(Vector2(0, room_height - 1)) + Vector2(-tile_width * 0.5, 0)
	return PackedVector2Array([top, right, bottom, left])


func _draw_floor() -> void:
	for row in range(room_height):
		for column in range(room_width):
			var center := grid_to_screen(Vector2(column, row))
			var corners := PackedVector2Array([
				center + Vector2(0, -tile_height * 0.5),
				center + Vector2(tile_width * 0.5, 0),
				center + Vector2(0, tile_height * 0.5),
				center + Vector2(-tile_width * 0.5, 0),
			])
			var tile_color := floor_color_a if (column + row) % 2 == 0 else floor_color_b
			draw_colored_polygon(corners, tile_color)
			var outline := corners.duplicate()
			outline.append(corners[0])
			draw_polyline(outline, grid_color, 1.0)


func _draw_walls() -> void:
	var corners := get_room_corners()
	var top := corners[0]
	var right := corners[1]
	var bottom := corners[2]
	var left := corners[3]
	var raised := Vector2(0, -wall_height)

	draw_colored_polygon(PackedVector2Array([left, top, top + raised, left + raised]), Color(0.12, 0.13, 0.15))
	draw_colored_polygon(PackedVector2Array([top, right, right + raised, top + raised]), Color(0.16, 0.17, 0.19))
	draw_polyline(PackedVector2Array([left + raised, top + raised, right + raised]), Color(0.38, 0.35, 0.3), 3.0)
	draw_polyline(PackedVector2Array([left, bottom, right]), Color(0.34, 0.30, 0.24), 5.0)


func _create_room_boundaries() -> void:
	var corners := get_room_corners()
	_create_boundary(corners[3], corners[0])
	_create_boundary(corners[0], corners[1])
	_create_boundary(corners[1], corners[2])
	_create_boundary(corners[2], corners[3])


func _create_boundary(start: Vector2, end: Vector2) -> void:
	var collision_shape := CollisionShape2D.new()
	var segment := SegmentShape2D.new()
	segment.a = start
	segment.b = end
	collision_shape.shape = segment
	$Boundaries.add_child(collision_shape)


func _register_existing_enemies() -> void:
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if $Enemies.is_ancestor_of(enemy):
			register_enemy(enemy)


func register_enemy(enemy: Node) -> void:
	if not enemy.has_signal("died"):
		return
	var death_callback := Callable(self, "_on_enemy_died")
	if not enemy.is_connected("died", death_callback):
		enemy.connect("died", death_callback)
	remaining_enemies += 1


func install_enemy_pack(pack_scene: PackedScene, pack_id: String) -> Node:
	var pack := pack_scene.instantiate()
	$Enemies.add_child(pack)
	enemy_pack_id = pack_id
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if pack.is_ancestor_of(enemy):
			register_enemy(enemy)
	return pack


func _on_enemy_died(_enemy: Node2D) -> void:
	remaining_enemies = maxi(0, remaining_enemies - 1)
	enemy_defeated.emit()
	if remaining_enemies == 0:
		unlock_exits()
		room_cleared.emit()


func unlock_exits() -> void:
	for room_exit: Node in $Exits.get_children():
		if room_exit.has_method("set_open"):
			room_exit.call("set_open", true)


func _register_exits() -> void:
	for room_exit: Node in $Exits.get_children():
		if room_exit.has_signal("exit_entered"):
			room_exit.connect("exit_entered", _on_exit_entered)


func _on_exit_entered(door_offer: Dictionary) -> void:
	exit_entered.emit(door_offer)
