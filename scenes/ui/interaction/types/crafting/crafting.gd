extends "res://scenes/ui/interaction/interaction_module.gd"

const Recipes := preload("res://scenes/items/crafting.gd")
const Icons := preload("res://scenes/ui/components/item_icons/item_icons.gd")
const GOLD := Color("efc580")
const RADIUS := 164.0

var recipe := ""
var choosing := false
# Reserve backpack indices until the exact moment the recipe is committed.
var reserved: Dictionary[int, int] = {}
var output := -1
var animation: Tween
var slots: Array[Button] = []
var flame_time := 0.0

@onready var center: Control = $Board/Center


func _ready() -> void:
	set_process(false)


func _remaining_items() -> Array[Dictionary]:
	var items := player.backpack.duplicate()
	for index in reserved.values():
		ItemDatabase.take_one(items, index)
	return items


func display_inventory() -> Dictionary:
	var state := player.get_inventory_state()
	state.backpack = _remaining_items()
	if output >= 0:
		state.backpack[output] = {}
	return state


func _complete() -> bool:
	return not recipe.is_empty() and reserved.size() == Recipes.RECIPES[recipe].size()


func _process(delta: float) -> void:
	flame_time += delta
	queue_redraw()


func _draw() -> void:
	var origin := (size / 2).round()
	for radius in [RADIUS - 9, RADIUS, RADIUS + 9]:
		draw_arc(origin, radius, 0, TAU, 96, Color("886442") if radius == RADIUS else Color("48372f"), 2)
	for i in 32:
		var ray := Vector2.RIGHT.rotated(i * TAU / 32)
		draw_line(origin + ray * 154, origin + ray * (182 if i % 4 == 0 else 168), Color("b68a52"), 3)
	if not is_processing():
		return
	var tick := floorf(flame_time * 12.0)
	for i in 7:
		var base := origin + Vector2((i - 3) * 17, -56)
		var height := 4 + roundi(1.5 * sin(tick * 0.7 + i * 2.6))
		for row in height:
			var offset := roundi(sin(i + tick * 0.5 - row * 0.9)) * 4
			var tip := base + Vector2(offset, -row * 4)
			var width := 2 + 2 * (height - row)
			draw_rect(Rect2(tip - Vector2(width, 4), Vector2(width * 2, 4)), Color("e34e22"))
			if row < height - 1:
				draw_rect(Rect2(tip - Vector2(width - 3, 4), Vector2(width * 2 - 6, 4)), Color("ffac30"))
			if row < 2:
				draw_rect(Rect2(tip - Vector2(4, 4), Vector2(8, 4)), Color("fff191"))
		var rise := int(tick + i * 3) % 8
		draw_rect(Rect2(base + Vector2(3, -16 - rise * 3), Vector2(3, 3)), Color("ffb537", 1.0 - rise / 8.0))
	draw_rect(Rect2(origin - Vector2(61, 61), Vector2(122, 122)), Color("ff9934"), false, 5)


func _label(text: String, point: Vector2, font_size := 16, color := GOLD) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(label)
	label.size = label.get_minimum_size()
	label.position = (point - label.size / 2).round()
	return label


func _button(text: String, point: Vector2, extent: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size = extent
	button.position = point - extent / 2
	button.add_theme_stylebox_override("normal", preload("res://scenes/ui/components/inventory/button.tres"))
	button.add_theme_stylebox_override("hover", preload("res://scenes/ui/components/inventory/hover.tres"))
	button.add_theme_color_override("font_color", GOLD)
	button.pressed.connect(action)
	center.add_child(button)
	return button


func _choose() -> void:
	choosing = not choosing
	refresh()


func select_recipe(id: String) -> void:
	if id not in player.learned_recipes or not Recipes.RECIPES.has(id) or output >= 0:
		return
	recipe = id
	choosing = false
	reserved.clear()
	refresh()


func refresh() -> void:
	for child in center.get_children():
		center.remove_child(child)
		child.queue_free()
	slots.clear()
	set_process(_complete() and not choosing)
	queue_redraw()
	changed.emit()
	_label("КРАФТ" if recipe.is_empty() else ItemDatabase.get_item(recipe).name.to_upper(), Vector2(0, -248), 22)
	if choosing:
		_label("ИЗУЧЕННЫЕ РЕЦЕПТЫ", Vector2(0, -116), 18)
		if player.learned_recipes.is_empty():
			_label("Найдите свиток в добыче врагов", Vector2.ZERO)
		for i in player.learned_recipes.size():
			var id := player.learned_recipes[i]
			var row := _button(ItemDatabase.get_item(id).name, Vector2(0, (i - 1) * 56), Vector2(270, 48), select_recipe.bind(id))
			row.icon = Icons.get_icon(id)
		_button("Назад", Vector2(0, 116), Vector2(128, 40), _choose)
		return
	if output >= 0:
		var result: Button = make_slot.call(player.backpack[output], "", "external", "output")
		center.add_child(result)
		result.size = Vector2(104, 104)
		result.position = -result.size / 2
		result.get_node("Glyph").pivot_offset = Vector2(16, 16)
		result.get_node("Glyph").scale = Vector2(2, 2)
		result.pressed.connect(_collect.bind(output))
		_label("Перетащите предмет в рюкзак или нажмите на него", Vector2(0, 239))
		return
	if not recipe.is_empty():
		var needs: Array = Recipes.RECIPES[recipe]
		for i in needs.size():
			var point := (Vector2.RIGHT.rotated(i * TAU / needs.size()) * RADIUS).round()
			var filled := reserved.has(i)
			var item: Dictionary = player.backpack[reserved[i]].duplicate() if filled else {}
			item.erase("count")
			var slot: Button = make_slot.call(item, "", "external", i)
			center.add_child(slot)
			slots.append(slot)
			slot.size = Vector2(68, 68)
			slot.position = point - slot.size / 2
			if filled:
				slot.pressed.connect(_release.bind(i))
			else:
				var silhouette := TextureRect.new()
				silhouette.texture = Icons.get_icon(needs[i])
				silhouette.modulate = Color(0.45, 0.45, 0.48, 0.85)
				silhouette.size = Vector2(48, 48)
				silhouette.position = Vector2(10, 10)
				silhouette.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slot.add_child(silhouette)
			_label(ItemDatabase.get_item(needs[i]).name, point + Vector2(0, 49), 15, GOLD if filled else Color("bfb4a4"))
		_button("Сменить рецепт", Vector2(220, 241), Vector2(176, 40), _choose)
	var button := _button("Создать" if _complete() else "Рецепты", Vector2.ZERO, Vector2(112, 112), craft if _complete() else _choose)
	button.icon = Icons.get_icon("open_scroll" if recipe.is_empty() else recipe)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 64)


func _release(index: int) -> void:
	if output < 0:
		reserved.erase(index)
		refresh()


func can_transfer(data: Dictionary, kind: String, key: Variant) -> bool:
	if not visible or choosing or animation != null:
		return false
	var source: Variant = data.get("source_key")
	if kind == "backpack" and data.get("source_kind") == "external":
		if not key is int or key < 0 or key >= player.backpack.size():
			return false
		if source == "output":
			return output >= 0 and (key == output or player.backpack[key].is_empty())
		if not reserved.has(source):
			return false
		var unit := player.backpack[reserved[source]]
		return key == reserved[source] or player.backpack[key].is_empty() or (unit.id == player.backpack[key].id and ItemDatabase.can_move_one(unit, player.backpack[key]))
	if kind != "external" or data.get("source_kind") != "backpack" or output >= 0:
		return false
	if not source is int or source < 0 or source >= player.backpack.size():
		return false
	var available := _remaining_items()[source]
	return key is int and key >= 0 and key < slots.size() and not reserved.has(key) \
		and available == data.get("item_instance") \
		and available.get("id") == Recipes.RECIPES[recipe][key]


func transfer(data: Dictionary, kind: String, key: Variant) -> void:
	if not can_transfer(data, kind, key):
		return
	if kind == "external":
		reserved[key] = data.source_key
		refresh()
	elif data.source_key == "output":
		_collect(key)
	else:
		player.move_backpack_item(reserved[data.source_key], key)
		_release(data.source_key)


func craft() -> void:
	if not _complete() or choosing or output >= 0:
		return
	for i in slots.size():
		if player.backpack[reserved[i]].get("id") != Recipes.RECIPES[recipe][i]:
			return
	var remaining := _remaining_items()
	output = remaining.find({})
	if output < 0:
		message_requested.emit("Освободите ячейку для готового предмета")
		return
	player.backpack.assign(remaining)
	reserved.clear()
	player.backpack[output] = {"id": recipe, "upgrade": 0}
	player.inventory_changed.emit()
	set_process(false)
	queue_redraw()
	animation = create_tween().set_parallel()
	for child in center.get_children():
		if not child is Button or child not in slots:
			child.hide()
	for slot in slots:
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.pivot_offset = slot.size / 2
		animation.tween_property(slot, "position", -slot.size / 2, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		animation.tween_property(slot, "scale", Vector2(0.3, 0.3), 0.55)
	animation.chain().tween_callback(_reveal)


func _reveal() -> void:
	animation = null
	refresh()


func _collect(index: int) -> void:
	if index != output:
		player.move_backpack_item(output, index)
	output = -1
	refresh()


func finish() -> void:
	if animation:
		animation.kill()
		animation = null
	set_process(false)
	reserved.clear()
	output = -1
	choosing = false
	recipe = ""
