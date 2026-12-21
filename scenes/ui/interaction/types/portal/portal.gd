extends "res://scenes/ui/interaction/components/sockets/sockets.gd"

var slot: Button:
	get: return slots[0]


func _init() -> void:
	super()
	required = ["warden_skull"]
	instruction = "Перетащите череп в углубление портала."
