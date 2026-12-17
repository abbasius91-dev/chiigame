class_name ModifierCatalog
extends RefCounted

const RARITY_IDS: Array[String] = ["common", "quality", "rare", "epic"]

static var _modifier_scenes: Dictionary = {}
static var _modifier_info: Dictionary = {}


static func get_modifier_scenes() -> Dictionary:
	if not _modifier_scenes.is_empty():
		return _modifier_scenes
	for folder_name: String in DirAccess.get_directories_at("res://scenes/modifiers/types"):
		var scene_path := "res://scenes/modifiers/types/%s/%s.tscn" % [folder_name, folder_name]
		var scene := load(scene_path) as PackedScene
		if scene == null:
			continue
		var modifier := scene.instantiate()
		var modifier_id := String(modifier.get("modifier_id"))
		assert(not modifier_id.is_empty(), "Modifier scene must declare modifier_id: %s" % scene_path)
		assert(not _modifier_scenes.has(modifier_id), "Duplicate modifier id: %s" % modifier_id)
		_modifier_scenes[modifier_id] = scene
		_modifier_info[modifier_id] = {
			"name": String(modifier.get("display_name")),
			"description": String(modifier.get("description")),
			"minimum_rarity": String(modifier.get("minimum_rarity")),
		}
		modifier.free()
	return _modifier_scenes


static func get_modifier_info(modifier_id: String) -> Dictionary:
	get_modifier_scenes()
	return (_modifier_info.get(modifier_id, {}) as Dictionary).duplicate(true)


static func get_eligible_modifier_ids(maximum_rarity: String) -> Array[String]:
	var result: Array[String] = []
	var maximum_index := maxi(0, RARITY_IDS.find(maximum_rarity))
	for modifier_id: String in get_modifier_scenes():
		var minimum := String(get_modifier_info(modifier_id).get("minimum_rarity", "common"))
		if RARITY_IDS.find(minimum) <= maximum_index:
			result.append(modifier_id)
	return result
