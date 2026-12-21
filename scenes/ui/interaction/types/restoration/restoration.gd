extends "res://scenes/ui/interaction/interaction_module.gd"

signal restored

const PRICE := 100
var station: Node2D


func _ready() -> void:
	$Content/Title.text = station.title()
	var art := station.get_node("Visual").duplicate()
	art.scale = Vector2(5, 5) if station.kind == "merchant" else Vector2(7, 7)
	art.position = Vector2(0, 32)
	$Content/Art/Origin.add_child(art)
	$Content/Restore.text = "ВОССТАНОВИТЬ ЗА %d МОНЕТ" % PRICE
	$Content/Restore.pressed.connect(_restore)


func refresh() -> void:
	if station.kind == "merchant":
		$Content/Info.text = "Торговец покупает вещи и продаёт зелья лечения, материалы для крафта и камни душ."
	elif station.kind == "arsenal":
		$Content/Info.text = "Храните предметы до конца забега. После смерти содержимое арсенала пропадёт."
	elif station.restored():
		$Content/Info.text = "Для работы за столом получите набор, победив кузнеца."
	else:
		$Content/Info.text = "Создавайте предметы по изученным рецептам. Понадобится набор кузнеца."
	$Content/Restore.visible = not station.restored()
	$Content/Restore.disabled = player.gold < PRICE


func _restore() -> void:
	if station.restored() or player.gold < PRICE:
		return
	player.gold -= PRICE
	player.inventory_changed.emit()
	station.restore()
	restored.emit()
