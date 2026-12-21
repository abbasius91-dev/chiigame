@tool
extends RoomExit

const PANEL := preload("res://scenes/ui/interaction/types/warden_door/warden_door.tscn")
const DESTINATION := "warden_chambers"
var cleared := false


func set_open(value: bool) -> void:
	cleared = value
	super(value and not destination_room_id.is_empty())
	_refresh_description()


func _refresh_description() -> void:
	$Description.text = "ПОКОИ НАДЗИРАТЕЛЯ" if is_open else "ТЯЖЁЛАЯ ДВЕРЬ"


func _refresh_interaction() -> void:
	super()
	$Description.visible = not player_in_range
	$InteractionPrompt.position.y = 128
	if cleared and not is_open:
		$InteractionPrompt.text = "K — КЛЮЧИ"
		$InteractionPrompt.visible = player_in_range


func _try_enter() -> void:
	if is_open:
		super()
	elif cleared and player_in_range:
		exit_entered.emit({"exit": self})


func interact(interaction: CanvasLayer, player: Player) -> void:
	var panel := PANEL.instantiate()
	panel.activated.connect(_unlock.bind(interaction))
	interaction.open(panel, player)


func _unlock(interaction: CanvasLayer) -> void:
	unlock()
	interaction.close()


func unlock() -> void:
	destination_room_id = DESTINATION
	$Leaves.hide()
	set_open(cleared)


func get_offer() -> Dictionary:
	return {"destination_room_id": destination_room_id}
