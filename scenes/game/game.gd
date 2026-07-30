extends Node2D

const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"

@onready var player: Player = $StartRoom/Player
@onready var player_health_bar: ProgressBar = $HUD/PlayerHealth/Content/HealthBar
@onready var player_health_label: Label = $HUD/PlayerHealth/Content/HealthText


func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	_on_player_health_changed(player.current_health, player.max_health)


func _on_player_health_changed(current_health: float, maximum_health: float) -> void:
	player_health_bar.max_value = maximum_health
	player_health_bar.value = current_health
	player_health_label.text = "%d / %d" % [roundi(current_health), roundi(maximum_health)]


func _on_player_died() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
