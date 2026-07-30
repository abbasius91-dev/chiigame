extends Control

const GAME_SCENE := "res://scenes/game/game.tscn"


func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)
