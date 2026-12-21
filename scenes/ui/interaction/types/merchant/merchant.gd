extends "res://scenes/ui/interaction/interaction_module.gd"

const Icons := preload("res://scenes/ui/components/item_icons/item_icons.gd")
const Recipes := preload("res://scenes/items/crafting.gd")
var prices: Dictionary[String, int] = {"healing_potion": 50}


func _ready() -> void:
	sell_target = %SellTarget
	for ingredients in Recipes.RECIPES.values():
		for id in ingredients:
			prices[id] = 30
	prices["soul_stone"] = 300
	for id in prices:
		var item := ItemDatabase.get_item(id)
		var button := Button.new()
		button.name = id
		button.icon = Icons.get_icon(id)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 32)
		button.add_theme_constant_override("h_separation", 12)
		button.custom_minimum_size.y = 38
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = item.name
		button.tooltip_text = item.description
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, sell_target.get_theme_stylebox(state))
		var cost := Label.new()
		cost.text = "%d мон." % prices[id]
		cost.add_theme_color_override("font_color", Color("ffcc74"))
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(cost)
		cost.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		cost.position.x -= 14
		button.pressed.connect(_buy.bind(id))
		$Content/Stock.add_child(button)


func _buy(id: String) -> void:
	if not prices.has(id):
		return
	var price := prices[id]
	if player.gold < price:
		message_requested.emit("Недостаточно золота")
		return
	player.gold -= price
	if not player.add_inventory_item(id):
		player.gold += price
		message_requested.emit("В рюкзаке нет места")
		return
	changed.emit()
	message_requested.emit("Куплено · %s" % ItemDatabase.get_item(id).name)
