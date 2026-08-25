extends Node

const KILL_ROOM_CHEAT := "AEZAKMI"

var input_buffer := ""
var owns_pause := false


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		_toggle_cheat_pause()
		get_viewport().set_input_as_handled()
		return
	if event.unicode <= 0:
		return
	var typed_character := String.chr(event.unicode).to_upper()
	if typed_character.length() != 1 or not typed_character in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
		input_buffer = ""
		return
	input_buffer += typed_character
	if input_buffer.length() > KILL_ROOM_CHEAT.length():
		input_buffer = input_buffer.right(KILL_ROOM_CHEAT.length())
	if input_buffer == KILL_ROOM_CHEAT:
		input_buffer = ""
		_kill_all_enemies_in_active_room()


func _toggle_cheat_pause() -> void:
	if get_tree().paused and not owns_pause:
		return
	_set_cheat_pause(not owns_pause)


func _set_cheat_pause(enabled: bool) -> void:
	owns_pause = enabled
	get_tree().paused = enabled
	get_node("../CheatPauseOverlay").visible = enabled


func _kill_all_enemies_in_active_room() -> void:
	var active_room: Node = get_parent().get("active_room")
	if not is_instance_valid(active_room):
		return
	var enemies_root := active_room.get_node_or_null("Enemies")
	if enemies_root == null:
		return
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if enemies_root.is_ancestor_of(enemy) and enemy.has_method("take_damage"):
			enemy.call("take_damage", maxf(1.0, float(enemy.get("max_health"))) * 1000.0)
