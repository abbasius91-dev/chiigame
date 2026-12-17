extends Area2D

signal opened(rarity_id: String)

var rarity_id := "common"

var player_in_range := false


func roll_rarity(maximum_rarity_id: String) -> void:
	var limit := maxi(0, ItemDatabase.RARITY_IDS.find(maximum_rarity_id))
	var tier := randi_range(0, limit) if limit > 0 else 0
	rarity_id = ItemDatabase.RARITY_IDS[tier]
	$Sprite.frame_coords = Vector2i(0, tier)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and is_in_group("unopened_chests"):
		player_in_range = true
		$InteractionPrompt.show()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_range = false
		$InteractionPrompt.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not player_in_range or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	player_in_range = false
	remove_from_group("unopened_chests")
	$InteractionPrompt.hide()
	$Sprite.frame_coords.x = 1
	monitoring = false
	set_process_unhandled_input(false)
	opened.emit(rarity_id)
