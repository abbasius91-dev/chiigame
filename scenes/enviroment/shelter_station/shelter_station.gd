extends Node2D

const Progress := preload("res://scenes/game/progress.gd")
const Repair := preload("res://scenes/ui/interaction/types/restoration/restoration.tscn")
const Craft := preload("res://scenes/ui/interaction/types/crafting/crafting.tscn")
const Merchant := preload("res://scenes/ui/interaction/types/merchant/merchant.tscn")
const Storage := preload("res://scenes/ui/interaction/types/loot/loot.tscn")
const LootBag := preload("res://scenes/enviroment/loot_bag/loot_bag.gd")

@export_enum("workbench", "arsenal", "merchant") var kind := "workbench"
var stash: LootBag


func _ready() -> void:
	if kind == "arsenal":
		stash = LootBag.new()
		for i in LootBag.MIN_CAPACITY:
			stash.items.append({})
		add_child(stash)
	if kind == "merchant":
		$Prompt.position.y = -26
		$Prompt.add_theme_font_size_override("font_size", 15)
	_update_art()


func title() -> String:
	match kind:
		"arsenal": return "АРСЕНАЛ"
		"merchant": return "ЛАВКА ТОРГОВЦА"
		_: return "СТОЛ ДЛЯ КРАФТА"


func restored() -> bool:
	match kind:
		"arsenal": return Progress.arsenal_restored
		"merchant": return Progress.merchant_restored
		_: return Progress.workbench_restored


func _update_art() -> void:
	$Visual.kind = kind
	$Visual.repaired = restored()
	$Visual.queue_redraw()
	$Prompt.text = "K — " + title()


func restore() -> void:
	if kind == "arsenal":
		Progress.arsenal_restored = true
	elif kind == "merchant":
		Progress.merchant_restored = true
	else:
		Progress.workbench_restored = true
	Progress.save()
	_update_art()


func interact(screen: CanvasLayer, hero: Player) -> void:
	if not restored() or (kind == "workbench" and not hero.has_crafting_kit):
		var panel := Repair.instantiate()
		panel.station = self
		panel.restored.connect(screen.close)
		screen.open(panel, hero)
	elif kind == "arsenal":
		var panel := Storage.instantiate()
		panel.bag = stash
		panel.storage = true
		screen.open(panel, hero)
	elif kind == "merchant":
		screen.open(Merchant.instantiate(), hero)
	else:
		screen.open(Craft.instantiate(), hero)
