class_name RoomExit
extends Area2D

signal exit_entered(door_offer: Dictionary)

const EnemyPackDb := preload("res://scenes/enemy_packs/enemy_pack_catalog.gd")
const ModifierDb := preload("res://scenes/modifiers/modifier_catalog.gd")

@export var destination_room_id := ""
@export var is_top_wall := true

var is_open := false
var transition_requested := false
var difficulty_stars := 1
var rarity_id := "gray"
var modifier_ids: Array[String] = []
var enemy_pack_id := ""
var player_in_range := false

const RARITY_COLORS := {
	"gray": Color(0.42, 0.44, 0.48),
	"blue": Color(0.2, 0.48, 0.92),
	"purple": Color(0.58, 0.28, 0.88),
	"gold": Color(0.95, 0.68, 0.16),
}

func configure_offer(
	new_destination_room_id: String,
	new_enemy_pack_id: String,
	new_modifier_ids: Array[String],
	new_difficulty_stars: int,
	new_rarity_id: String
) -> void:
	destination_room_id = new_destination_room_id
	enemy_pack_id = new_enemy_pack_id
	modifier_ids = new_modifier_ids.duplicate()
	difficulty_stars = clampi(new_difficulty_stars, 1, 5)
	rarity_id = new_rarity_id
	queue_redraw()


func set_open(value: bool) -> void:
	is_open = value
	transition_requested = false
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	player_in_range = true
	queue_redraw()


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	player_in_range = false
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if player_in_range and event.is_action_pressed("quick_attack"):
		_try_enter()


func _try_enter() -> void:
	if not is_open or transition_requested or not player_in_range:
		return
	transition_requested = true
	exit_entered.emit(get_offer())


func reset_transition_request() -> void:
	transition_requested = false


func get_offer() -> Dictionary:
	return {
		"destination_room_id": destination_room_id,
		"enemy_pack_id": enemy_pack_id,
		"modifier_ids": modifier_ids.duplicate(),
		"difficulty_stars": difficulty_stars,
		"rarity_id": rarity_id,
	}


func _draw() -> void:
	var direction := Vector2(1, 0.5) if is_top_wall else Vector2(-1, 0.5)
	var half_direction := direction.normalized() * 37.0
	var a := -half_direction
	var b := half_direction
	var rarity_color: Color = RARITY_COLORS.get(rarity_id, RARITY_COLORS["gray"])
	draw_colored_polygon(
		PackedVector2Array([a, b, b - Vector2(0, 55), a - Vector2(0, 55)]),
		rarity_color.darkened(0.55)
	)
	draw_polyline(PackedVector2Array([a, b, b - Vector2(0, 55), a - Vector2(0, 55), a]), rarity_color, 4.0)

	if not is_open:
		for plank in range(3):
			var y_offset := Vector2(0, -12.0 - plank * 15.0)
			draw_line(a + y_offset, b + y_offset, Color(0.52, 0.37, 0.2), 7.0)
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

	var stars := ""
	for _star in range(difficulty_stars):
		stars += "★"
	var pack_text := String(EnemyPackDb.get_pack_info(enemy_pack_id).get("name", enemy_pack_id)).to_upper()
	var modifier_text := "ОБЫЧНЫЕ" if modifier_ids.is_empty() else _get_modifier_text()
	draw_string(ThemeDB.fallback_font, Vector2(-80, -74), stars, HORIZONTAL_ALIGNMENT_CENTER, 160, 17, rarity_color)
	draw_string(ThemeDB.fallback_font, Vector2(-100, -94), pack_text + " / " + modifier_text, HORIZONTAL_ALIGNMENT_CENTER, 200, 12, Color(0.92, 0.9, 0.84))
	if is_open and player_in_range:
		draw_string(ThemeDB.fallback_font, Vector2(-70, 48), "K - ВОЙТИ", HORIZONTAL_ALIGNMENT_CENTER, 140, 17, Color(1.0, 0.88, 0.42))


func _get_modifier_text() -> String:
	var names: Array[String] = []
	for modifier_id: String in modifier_ids:
		names.append(String(ModifierDb.get_modifier_info(modifier_id).get("name", modifier_id)).to_upper())
	return " + ".join(names)
