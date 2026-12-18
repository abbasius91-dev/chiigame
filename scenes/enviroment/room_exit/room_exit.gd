@tool
class_name RoomExit
extends Area2D

signal exit_entered(door_offer: Dictionary)

const EnemyPackDb := preload("res://scenes/enemy_packs/enemy_pack_catalog.gd")
const ModifierDb := preload("res://scenes/modifiers/modifier_catalog.gd")
const WALL_SCENES := {
	"north": preload("res://scenes/enviroment/room_exit/doorways/north.tscn"),
	"east": preload("res://scenes/enviroment/room_exit/doorways/east.tscn"),
	"south": preload("res://scenes/enviroment/room_exit/doorways/south.tscn"),
	"west": preload("res://scenes/enviroment/room_exit/doorways/west.tscn"),
}

@export var destination_room_id := ""
var is_top_wall := true
@export var draw_placeholder := false
var wall_side := ""
var inward_direction := Vector2.DOWN

var is_open := false
var visited_destination := ""
var exhausted := false
var portal_only := false
var transition_requested := false
var difficulty_stars := 1
var rarity_id := "gray"
var modifier_ids: Array[String] = []
var enemy_pack_id := ""
var enemy_pack_count := 1
var player_in_range := false

const RARITY_COLORS := {
	"gray": Color(0.42, 0.44, 0.48),
	"blue": Color(0.2, 0.48, 0.92),
	"purple": Color(0.58, 0.28, 0.88),
	"gold": Color(0.95, 0.68, 0.16),
}


func _ready() -> void:
	add_to_group("room_exits")
	_update_placement()
	_refresh_description()


func _exit_tree() -> void:
	player_in_range = false


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		_update_placement()


func _update_placement() -> void:
	var room := get_parent()
	while room != null and not room.has_method("get_room_corners"):
		room = room.get_parent()
	var outward := Vector2.UP
	if room != null:
		var half_size := Vector2(float(room.get("room_width")) * float(room.get("tile_width")), float(room.get("room_height")) * float(room.get("tile_height"))) * 0.5
		var polygon := PackedVector2Array([-half_size, Vector2(half_size.x, -half_size.y), half_size, Vector2(-half_size.x, half_size.y)])
		var local_position: Vector2 = (room as Node2D).to_local(global_position)
		var outline := room.get_node_or_null("Boundaries/LocationOutline") as CollisionPolygon2D
		if outline != null:
			polygon = outline.polygon
			local_position = outline.to_local(global_position)
		var best_distance := INF
		for index in range(polygon.size()):
			var start := polygon[index]
			var end := polygon[(index + 1) % polygon.size()]
			var closest := Geometry2D.get_closest_point_to_segment(local_position, start, end)
			var distance := local_position.distance_squared_to(closest)
			if distance < best_distance:
				best_distance = distance
				var edge := (end - start).normalized()
				outward = Vector2(-edge.y, edge.x)
				if Geometry2D.is_point_in_polygon((start + end) * 0.5 + outward * 4.0, polygon):
					outward = -outward
	var side := "east" if outward.x > 0 else "west"
	if absf(outward.y) >= absf(outward.x):
		side = "south" if outward.y > 0 else "north"
	if side == wall_side and has_node("Doorway"):
		_align_doorway(room, $Doorway)
		return
	wall_side = side
	is_top_wall = side in ["north", "south"]
	inward_direction = -outward
	var old_visual := get_node_or_null("Doorway")
	if old_visual != null:
		remove_child(old_visual)
		old_visual.queue_free()
	var visual: Node2D = (WALL_SCENES[side] as PackedScene).instantiate()
	visual.name = "Doorway"
	visual.z_index = 1 if side == "north" else 3
	add_child(visual)
	_align_doorway(room, visual)
	_refresh_interaction()
	_refresh_description()
	queue_redraw()


func _align_doorway(room: Node, visual: Node2D) -> void:
	if room == null:
		return
	var walls := room.get_node_or_null("DungeonStone/Walls") as TileMapLayer
	if walls == null or walls.tile_set == null or not walls.tile_set.has_source(2):
		return
	var tiles := visual.get_node("DoorTiles") as TileMapLayer
	if tiles.tile_set != walls.tile_set:
		tiles.tile_set = walls.tile_set
	tiles.scale = walls.scale
	# Only the artwork follows the wall grid. The exit trigger stays where it was placed.
	var anchor := walls.to_local(global_position)
	var grid := Vector2(walls.tile_set.tile_size)
	visual.global_position = walls.to_global(anchor.snapped(grid))


func _refresh_description() -> void:
	var description := get_node_or_null("Description") as Label
	if description == null:
		return
	description.position = Vector2(-140, 144) if wall_side == "south" else Vector2(-140, -178)
	description.size = Vector2(280, 48)
	description.add_theme_color_override("font_color", RARITY_COLORS.get(rarity_id, RARITY_COLORS["gray"]))
	if Engine.is_editor_hint():
		description.text = "ПАК ВРАГОВ\nМОДИФИКАТОРЫ\n★"
		return
	if exhausted:
		description.text = "ПРОХОД ЗАВАЛЕН"
		return
	if not visited_destination.is_empty():
		description.text = visited_destination.to_upper() + "\nЗАЧИЩЕНО"
		description.add_theme_color_override("font_color", Color("92dbbf"))
		return
	if destination_room_id.is_empty():
		description.text = ""
		return
	var stars := ""
	for _star in range(difficulty_stars):
		stars += "★"
	var pack_text := EnemyPackDb.get_pack_display_name(enemy_pack_id, enemy_pack_count).to_upper()
	var modifier_text := "ОБЫЧНЫЕ" if modifier_ids.is_empty() else _get_modifier_text()
	description.text = pack_text + "\n" + modifier_text + "\n" + stars

func configure_offer(
	new_destination_room_id: String,
	new_enemy_pack_id: String,
	new_modifier_ids: Array[String],
	new_difficulty_stars: int,
	new_rarity_id: String,
	new_enemy_pack_count: int = 1
) -> void:
	destination_room_id = new_destination_room_id
	enemy_pack_id = new_enemy_pack_id
	enemy_pack_count = new_enemy_pack_count
	modifier_ids = new_modifier_ids.duplicate()
	difficulty_stars = clampi(new_difficulty_stars, 1, 5)
	rarity_id = new_rarity_id
	_refresh_description()
	queue_redraw()


func remember_destination(room_name: String) -> void:
	visited_destination = room_name
	_refresh_description()


func close_unused() -> void:
	exhausted = true
	var empty_modifiers: Array[String] = []
	configure_offer("", "", empty_modifiers, 0, "gray")
	set_open(false)


func set_open(value: bool) -> void:
	is_open = value and not exhausted
	portal_only = value and exhausted
	transition_requested = false
	_refresh_interaction()
	queue_redraw()


func _refresh_interaction() -> void:
	var trigger := get_node_or_null("Trigger") as CollisionShape2D
	if trigger != null:
		trigger.position = inward_direction * 48.0
	var prompt := get_node_or_null("InteractionPrompt") as Label
	if prompt != null:
		var prompt_distance := 32.0 if wall_side == "south" else 80.0
		prompt.position = inward_direction * prompt_distance + Vector2(-70, -12)
		prompt.text = "K — ТЕЛЕПОРТ" if portal_only else "K — ВОЙТИ"
		prompt.visible = not Engine.is_editor_hint() and (is_open or portal_only) and player_in_range and not transition_requested


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	player_in_range = true
	_refresh_interaction()
	queue_redraw()


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	player_in_range = false
	_refresh_interaction()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if player_in_range and event.is_action_pressed("interact"):
		if portal_only and not transition_requested:
			transition_requested = true
			_refresh_interaction()
			exit_entered.emit({"collapsed": true})
		else:
			_try_enter()


func _try_enter() -> void:
	if not is_open or transition_requested or not player_in_range:
		return
	transition_requested = true
	_refresh_interaction()
	var offer := get_offer()
	offer["exit"] = self
	exit_entered.emit(offer)


func reset_transition_request() -> void:
	transition_requested = false
	_refresh_interaction()


func get_offer() -> Dictionary:
	return {
		"destination_room_id": destination_room_id,
		"enemy_pack_id": enemy_pack_id,
		"enemy_pack_count": enemy_pack_count,
		"modifier_ids": modifier_ids.duplicate(),
		"difficulty_stars": difficulty_stars,
		"rarity_id": rarity_id,
	}


func _draw() -> void:
	var rarity_color: Color = RARITY_COLORS.get(rarity_id, RARITY_COLORS["gray"])
	if draw_placeholder:
		_draw_placeholder(rarity_color)

func _get_modifier_text() -> String:
	var names: Array[String] = []
	for modifier_id: String in modifier_ids:
		names.append(String(ModifierDb.get_modifier_info(modifier_id).get("name", modifier_id)).to_upper())
	return " + ".join(names)


func _draw_placeholder(rarity_color: Color) -> void:
	var direction := Vector2.RIGHT if is_top_wall else Vector2.DOWN
	var half_direction := direction * 37.0
	var a := -half_direction
	var b := half_direction
	var inward := inward_direction
	draw_colored_polygon(
		PackedVector2Array([a, b, b + inward * 55.0, a + inward * 55.0]),
		rarity_color.darkened(0.55)
	)
	draw_polyline(PackedVector2Array([a, b, b + inward * 55.0, a + inward * 55.0, a]), rarity_color, 4.0)

	if not is_open:
		for plank in range(3):
			var plank_offset := inward * (12.0 + plank * 15.0)
			draw_line(a + plank_offset, b + plank_offset, Color(0.52, 0.37, 0.2), 7.0)
	else:
		draw_line(a, b, Color(0.9, 0.68, 0.25), 4.0)
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(0, 22),
				Vector2(12, 10),
				Vector2(5, 10),
				Vector2(5, -2),
				Vector2(-5, -2),
				Vector2(-5, 10),
				Vector2(-12, 10),
			]),
			Color(1.0, 0.78, 0.25, 0.9)
		)
