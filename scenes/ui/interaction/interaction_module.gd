extends PanelContainer

signal changed
signal message_requested(text: String)

var player: Player
var make_slot: Callable


func refresh() -> void:
	pass


func can_transfer(_data: Dictionary, _kind: String, _key: Variant) -> bool:
	return false


func transfer(_data: Dictionary, _kind: String, _key: Variant) -> void:
	pass


func finish() -> void:
	pass
