class_name InventoryDragSlot
extends Button

var controller: Node
var slot_kind := ""
var slot_key: Variant
var item_instance: Variant = ""


func setup(
	new_controller: Node,
	new_slot_kind: String,
	new_slot_key: Variant,
	new_item_instance: Variant
) -> void:
	controller = new_controller
	slot_kind = new_slot_kind
	slot_key = new_slot_key
	item_instance = new_item_instance


func _get_drag_data(_position: Vector2) -> Variant:
	if slot_kind == "stats" or _item_id().is_empty():
		return null
	var preview := Label.new()
	preview.text = text
	preview.custom_minimum_size = Vector2(92, 62)
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preview.modulate = Color(1.0, 1.0, 1.0, 0.9)
	set_drag_preview(preview)
	return {
		"source_kind": slot_kind,
		"source_key": slot_key,
		"item_instance": item_instance,
	}


func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not is_instance_valid(controller):
		return false
	var accepted := bool(controller.call("can_accept_item_drop", data, slot_kind, slot_key))
	controller.call("set_slot_drop_highlight", self, accepted)
	return accepted


func _drop_data(_position: Vector2, data: Variant) -> void:
	if is_instance_valid(controller):
		controller.call("set_slot_drop_highlight", self, false)
		controller.call("handle_item_drop", data, slot_kind, slot_key)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and is_instance_valid(controller):
		controller.call("set_slot_drop_highlight", self, false)


func _make_custom_tooltip(_for_text: String) -> Object:
	if _item_id().is_empty() or not is_instance_valid(controller) or not controller.has_method("create_item_tooltip"):
		return null
	return controller.call("create_item_tooltip", _item_id())


func _item_id() -> String:
	if item_instance is Dictionary:
		return String(item_instance.get("id", ""))
	return String(item_instance)
