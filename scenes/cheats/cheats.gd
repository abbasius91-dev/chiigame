class_name Cheats
extends CanvasLayer

signal exit_to_main_menu_requested

const ENABLED := false

enum CheatAction {
	CLEAR_ROOM,
}

var owns_pause := false

@onready var overlay: Control = $Overlay
@onready var cheat_select: OptionButton = $Overlay/Center/Panel/Layout/CheatSelect
@onready var status_label: Label = $Overlay/Center/Panel/Layout/Status


func _ready() -> void:
	for key in ["CheatLabel", "CheatSelect", "Execute", "Status"]:
		$Overlay/Center/Panel/Layout.get_node(key).visible = ENABLED
	if ENABLED:
		cheat_select.add_item("Очистить комнату", CheatAction.CLEAR_ROOM)
	overlay.hide()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode != KEY_ESCAPE:
		return
	if get_tree().paused and not owns_pause:
		return
	_set_cheat_pause(not owns_pause)
	get_viewport().set_input_as_handled()


func _set_cheat_pause(enabled: bool) -> void:
	owns_pause = enabled
	get_tree().paused = enabled
	status_label.text = ""
	if enabled:
		overlay.show()
	else:
		overlay.hide()


func _on_execute_pressed() -> void:
	match cheat_select.get_selected_id():
		CheatAction.CLEAR_ROOM:
			if _clear_active_room():
				status_label.text = "Комната очищена"


func _on_continue_pressed() -> void:
	_set_cheat_pause(false)


func _on_exit_to_menu_pressed() -> void:
	exit_to_main_menu_requested.emit()


func _clear_active_room() -> bool:
	if not ENABLED:
		return false
	var game := get_parent()
	var active_room: Node = game.get("active_room")
	if not is_instance_valid(active_room):
		status_label.text = "Активная комната не найдена"
		return false
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if active_room.is_ancestor_of(enemy) and enemy.has_method("take_damage"):
			enemy.call("take_damage", maxf(1.0, float(enemy.get("max_health"))) * 1000.0)
	return true
