extends Control

const GAME_SCENE := "res://scenes/game/game.tscn"
const Progress := preload("res://scenes/game/progress.gd")


func _ready() -> void:
	Progress.restore()
	$CenterContainer/Menu/StartButton.grab_focus()
	var stats := {
		"Рекорд зачисток за забег": Progress.best_rooms,
		"Всего комнат зачищено": Progress.rooms,
		"Монстров убито": Progress.kills,
		"Побед над Надзирателем": Progress.wardens,
		"Забегов начато": Progress.runs,
		"Смертей": Progress.deaths,
		"Рецептов изучено": Progress.recipes.size(),
		"Камень портала": "Получен" if Progress.portal_stone else "Не найден",
		"Набор кузнеца": "Получен" if Progress.crafting_kit else "Не найден",
		"Тюремный портал": "Активен" if Progress.portal_open else "Закрыт",
	}
	for title in stats:
		var label := Label.new()
		label.text = title
		label.add_theme_font_size_override("font_size", 21)
		$CenterContainer/Stats/Rows.add_child(label)
		var value := Label.new()
		value.text = str(stats[title])
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_size_override("font_size", 21)
		value.add_theme_color_override("font_color", Color("edcc89"))
		$CenterContainer/Stats/Rows.add_child(value)


func _show_stats() -> void:
	$CenterContainer/Menu.hide()
	$CenterContainer/Stats.show()
	$CenterContainer/Stats/Back.grab_focus()


func _hide_stats() -> void:
	$CenterContainer/Stats.hide()
	$CenterContainer/Menu.show()
	$CenterContainer/Menu/StatsButton.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if $CenterContainer/Stats.visible and event.is_action_pressed("ui_cancel"):
		_hide_stats()


func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)
