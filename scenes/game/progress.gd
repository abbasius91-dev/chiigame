extends RefCounted

const Crafting := preload("res://scenes/items/crafting.gd")
const PORTAL_ITEMS := ["jailer_key", "blacksmith_key", "necromancer_key", "warden_skull"]

# Script-based tests share progress between scenes without touching the player's file.
static var path := "" if OS.has_feature("editor") and ("--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args()) else "user://progress.json"
static var runs := 0
static var deaths := 0
static var kills := 0
static var wardens := 0
static var rooms := 0
static var best_rooms := 0
static var portal_open := false
static var portal_stone := false
static var crafting_kit := false
static var shelter_found := false
static var arsenal_restored := false
static var workbench_restored := false
static var merchant_restored := false
static var recipes: Array[String] = []


static func restore() -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		push_warning("Не удалось прочитать сохранение.")
		return
	runs = _count(data, "runs")
	deaths = _count(data, "deaths")
	kills = _count(data, "kills")
	wardens = _count(data, "wardens")
	rooms = _count(data, "rooms")
	best_rooms = _count(data, "best_rooms")
	portal_open = data.get("portal_open") == true
	portal_stone = data.get("portal_stone") == true
	crafting_kit = data.get("crafting_kit") == true
	shelter_found = data.get("shelter_found") == true
	arsenal_restored = data.get("arsenal_restored") == true
	workbench_restored = data.get("workbench_restored") == true
	merchant_restored = data.get("merchant_restored") == true
	recipes.clear()
	if data.get("recipes") is Array:
		for id in data.recipes:
			if id is String and Crafting.RECIPES.has(id) and id not in recipes:
				recipes.append(id)


static func _count(data: Dictionary, key: String) -> int:
	var value: Variant = data.get(key)
	return maxi(0, int(value)) if value is float or value is int else 0


static func save() -> void:
	if path.is_empty():
		return
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		push_error("Не удалось создать файл сохранения.")
		return
	var written := file.store_string(JSON.stringify({
		"runs": runs, "deaths": deaths, "kills": kills, "wardens": wardens,
		"rooms": rooms, "best_rooms": best_rooms,
		"portal_open": portal_open, "recipes": recipes,
		"portal_stone": portal_stone, "crafting_kit": crafting_kit,
		"shelter_found": shelter_found,
		"arsenal_restored": arsenal_restored,
		"workbench_restored": workbench_restored,
		"merchant_restored": merchant_restored,
	}))
	file.close()
	if not written or DirAccess.rename_absolute(temp, path) != OK:
		push_error("Не удалось записать прогресс.")


static func activate_portal() -> void:
	portal_open = true
	save()
