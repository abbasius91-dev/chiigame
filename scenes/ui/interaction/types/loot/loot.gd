extends "res://scenes/ui/interaction/interaction_module.gd"

const LootBag := preload("res://scenes/enviroment/loot_bag/loot_bag.gd")

var bag: LootBag
var storage := false


func _ready() -> void:
	if storage:
		$Content/Title.text = "АРСЕНАЛ"
		$Content/Hint.text = "Перетаскивайте предметы между арсеналом и рюкзаком.\nПосле смерти содержимое арсенала пропадёт."


func refresh() -> void:
	for child in %Grid.get_children():
		%Grid.remove_child(child)
		child.queue_free()
	for index in bag.items.size():
		var item := bag.items[index]
		var slot: Button = make_slot.call(item, "", "external", index)
		%Grid.add_child(slot)
		if not item.is_empty():
			slot.pressed.connect(_take.bind(index))


func _is_instant_pickup(id: String) -> bool:
	return id == ItemDatabase.GOLD_REWARD_ID or id.begins_with("recipe_")


func _collect_pickup(index: int) -> void:
	var item := bag.items[index]
	bag.items[index] = {}
	if item.id == ItemDatabase.GOLD_REWARD_ID:
		player.gold += int(item.amount)
		GameAudio.play(self, GameAudio.PICKUP)
	else:
		player.learn_recipe(item.id)
	player.inventory_changed.emit()
	changed.emit()


func _take(index: int) -> void:
	if _is_instant_pickup(bag.items[index].id):
		_collect_pickup(index)
		return
	var free := ItemDatabase.find_space(player.backpack, bag.items[index].id)
	if free < 0:
		message_requested.emit("В рюкзаке нет места")
		return
	transfer({"source_kind": "external", "source_key": index, "item_instance": bag.items[index]}, "backpack", free)


func can_transfer(data: Dictionary, kind: String, key: Variant) -> bool:
	var from := String(data.get("source_kind", ""))
	if from not in ["backpack", "external"] or kind not in ["backpack", "external"]:
		return false
	var source := bag.items if from == "external" else player.backpack
	var target := bag.items if kind == "external" else player.backpack
	var index: Variant = data.get("source_key")
	if not index is int or index < 0 or index >= source.size() or not key is int or key < 0 or key >= target.size():
		return false
	if source[index].is_empty() or source[index] != data.get("item_instance"):
		return false
	if from == kind:
		return kind == "external" and index != key and ItemDatabase.can_move_one(source[index], target[key])
	var outgoing := player.backpack[index if from == "backpack" else key]
	var incoming := bag.items[key if from == "backpack" else index]
	var id := String(incoming.get("id", ""))
	if _is_instant_pickup(id):
		return from == "external"
	if ItemDatabase.is_quest_item(outgoing.get("id", "")):
		return false
	if not ItemDatabase.can_move_one(source[index], target[key]):
		return false
	return not ItemDatabase.is_quest_item(id) or player.get_item_count(id) == 0


func transfer(data: Dictionary, kind: String, key: Variant) -> void:
	if not can_transfer(data, kind, key):
		return
	var source := bag.items if data.source_kind == "external" else player.backpack
	var target := bag.items if kind == "external" else player.backpack
	var moved := source[data.source_key]
	if kind == "backpack" and _is_instant_pickup(moved.id):
		_collect_pickup(data.source_key)
		return
	if not ItemDatabase.move_one(source, data.source_key, target, key):
		return
	if kind == "backpack":
		GameAudio.play(self, GameAudio.PICKUP)
	if kind == "backpack" or data.source_kind == "backpack":
		player.inventory_changed.emit()
	changed.emit()


func finish() -> void:
	if not storage and bag.items.all(func(item: Dictionary) -> bool: return item.is_empty()):
		bag.queue_free()
