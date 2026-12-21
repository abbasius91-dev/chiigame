extends CanvasLayer

const InteractionModule := preload("res://scenes/ui/interaction/interaction_module.gd")

var module: InteractionModule

@onready var inventory := %Inventory


func open(next_module: InteractionModule, player: Player) -> void:
	module = next_module
	module.player = player
	module.make_slot = inventory.create_item_button
	module.changed.connect(refresh)
	module.message_requested.connect(inventory.show_inventory_message)
	inventory.transfer_only = module.transfer_only
	inventory.interaction = module
	%Left.add_child(module)
	if module.sell_target:
		module.sell_target.setup(inventory, "sell", "shop", "")
	refresh()
	show()
	get_tree().paused = true


func refresh() -> void:
	inventory.update_inventory(module.display_inventory())
	inventory.update_character_stats(module.player.get_character_stats())
	module.refresh()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	module.finish()
	inventory.interaction = null
	inventory.transfer_only = false
	%Left.remove_child(module)
	module.queue_free()
	module = null
	hide()
	get_tree().paused = false
