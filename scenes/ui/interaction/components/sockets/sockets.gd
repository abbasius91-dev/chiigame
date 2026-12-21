extends "res://scenes/ui/interaction/interaction_module.gd"

signal activated

const Icons := preload("res://scenes/ui/components/item_icons/item_icons.gd")
const Fire := preload("res://scenes/ui/effects/slot_fire.gd")

var required: Array[String]
var reserved: Array[int] = []
var slots: Array[Button] = []
var flame_time := 0.0
var instruction: String


func _init() -> void:
	transfer_only = true


func _ready() -> void:
	reserved.resize(required.size())
	reserved.fill(-1)


func display_inventory() -> Dictionary:
	var state := player.get_inventory_state()
	state.backpack = player.backpack.duplicate()
	for index in reserved:
		if index >= 0:
			state.backpack[index] = {}
	return state


func refresh() -> void:
	for button in slots:
		%Socket.remove_child(button)
		button.queue_free()
	slots.clear()
	var full := not reserved.has(-1)
	%Activate.visible = full
	%Hint.visible = not full
	message_requested.emit("Нажмите на предмет, чтобы вернуть его в рюкзак." if full else instruction)
	set_process(full)
	%Socket.queue_redraw()
	for i in required.size():
		var index := reserved[i]
		var button: Button = make_slot.call(player.backpack[index] if index >= 0 else {}, "", "external", i)
		slots.append(button)
		%Socket.add_child(button)
		button.size = Vector2(112, 112)
		button.position = _center(i) - button.size / 2
		var icon: TextureRect
		if index >= 0:
			icon = button.get_node("Glyph")
			button.pressed.connect(_release.bind(i))
		else:
			icon = TextureRect.new()
			icon.texture = Icons.get_icon(required[i])
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.modulate = Color(0.44, 0.44, 0.53)
			button.add_child(icon)
		icon.size = Vector2(80, 80)
		icon.position = Vector2(16, 16)


func _center(i: int) -> Vector2:
	return Vector2((2 * i - required.size() + 1) * 70, 0)


func _process(delta: float) -> void:
	flame_time += delta
	%Socket.queue_redraw()


func _draw_fire() -> void:
	if not reserved.has(-1):
		for i in required.size():
			Fire.draw(%Socket, _center(i), flame_time + i * 0.3)


func can_transfer(data: Dictionary, kind: String, key: Variant) -> bool:
	var source: Variant = data.get("source_key")
	if not source is int or not key is int or source < 0 or key < 0:
		return false
	if kind == "external" and data.get("source_kind") == "backpack":
		return key < required.size() and reserved[key] < 0 and source not in reserved \
			and source < player.backpack.size() and player.backpack[source].get("id") == required[key] \
			and player.backpack[source] == data.get("item_instance")
	return kind == "backpack" and data.get("source_kind") == "external" and source < reserved.size() \
		and reserved[source] >= 0 and player.backpack[reserved[source]] == data.get("item_instance") \
		and key < player.backpack.size() and (key == reserved[source] or player.backpack[key].is_empty())


func transfer(data: Dictionary, kind: String, key: Variant) -> void:
	if not can_transfer(data, kind, key):
		return
	if kind == "external":
		reserved[key] = data.source_key
		changed.emit()
	else:
		var index := reserved[data.source_key]
		if key != index:
			player.move_backpack_item(index, key)
		_release(data.source_key)


func _release(i: int) -> void:
	reserved[i] = -1
	changed.emit()


func _activate() -> void:
	for i in required.size():
		if reserved[i] < 0 or player.backpack[reserved[i]].get("id") != required[i]:
			return
	for index in reserved:
		ItemDatabase.take_one(player.backpack, index)
	reserved.fill(-1)
	player.inventory_changed.emit()
	activated.emit()
