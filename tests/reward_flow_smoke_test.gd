extends SceneTree


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var game_scene := load("res://scenes/game/game.tscn") as PackedScene
	var game := game_scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame

	for enemy: Node in get_nodes_in_group("enemies"):
		enemy.call("take_damage", 9999.0)
	await process_frame

	var overlay := game.get_node("RewardSelection/Overlay") as Control
	assert(overlay.visible, "Reward overlay must appear after the room is cleared")
	assert(paused, "The game must pause while choosing a reward")

	var first_card := game.get_node("RewardSelection/Overlay/Center/Content/Cards/FirstCard") as Button
	first_card.pressed.emit()
	await process_frame

	assert(not overlay.visible, "Reward overlay must close after a choice")
	assert(not paused, "The game must resume after a reward is selected")
	quit(0)
