class_name EnemyLootEntry
extends Resource

## Сцена предмета из scenes/items/<редкость>/.
@export var item: PackedScene
## Независимый шанс выпадения этой копии предмета.
@export_range(0.0, 100.0, 0.1, "suffix:%") var chance := 100.0


func roll() -> String:
	if item == null or chance <= 0.0:
		return ""
	if chance < 100.0 and randf() * 100.0 >= chance:
		return ""
	var id: Variant = ItemDatabase.get_item_scenes().find_key(item)
	if id == null:
		push_warning("Предмет не найден в каталоге: %s" % item.resource_path)
		return ""
	return id
