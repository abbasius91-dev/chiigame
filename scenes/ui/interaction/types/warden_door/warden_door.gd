extends "res://scenes/ui/interaction/components/sockets/sockets.gd"


func _init() -> void:
	super()
	required = ["jailer_key", "blacksmith_key", "necromancer_key"]
	instruction = "Перетащите каждый ключ в соответствующий замок."
