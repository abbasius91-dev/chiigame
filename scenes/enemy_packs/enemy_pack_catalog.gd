class_name EnemyPackCatalog
extends RefCounted

const START_PACK_ID := "orc_pack"
const START_PACK_SCENE := preload("res://scenes/rooms/layouts/orc_pack.tscn")

static var _pack_scenes: Dictionary = {}
static var _pack_info: Dictionary = {}


static func get_pack_scenes() -> Dictionary:
	if not _pack_scenes.is_empty():
		return _pack_scenes
	_pack_scenes[START_PACK_ID] = START_PACK_SCENE
	_pack_info[START_PACK_ID] = {"name": "Орки", "difficulty": 1}
	for file_name: String in ResourceLoader.list_directory("res://scenes/enemy_packs/types"):
		if not file_name.ends_with(".tscn"):
			continue
		var scene := load("res://scenes/enemy_packs/types/%s" % file_name) as PackedScene
		if scene == null:
			continue
		var pack := scene.instantiate()
		var pack_id := String(pack.get("pack_id"))
		assert(not pack_id.is_empty(), "Enemy pack scene must declare pack_id: %s" % file_name)
		assert(not _pack_scenes.has(pack_id), "Duplicate enemy pack id: %s" % pack_id)
		_pack_scenes[pack_id] = scene
		_pack_info[pack_id] = {
			"name": String(pack.get("display_name")),
			"difficulty": int(pack.get("difficulty_stars")),
		}
		pack.free()
	return _pack_scenes


static func get_pack_info(pack_id: String) -> Dictionary:
	get_pack_scenes()
	return (_pack_info.get(pack_id, {}) as Dictionary).duplicate(true)


static func get_pack_display_name(pack_id: String, count: int = 1) -> String:
	var title := String(get_pack_info(pack_id).get("name", pack_id))
	return "%s ×%d" % [title, count] if count > 1 else title


static func get_offer_pack_ids() -> Array[String]:
	var result: Array[String] = []
	for pack_id: String in get_pack_scenes():
		if pack_id != START_PACK_ID:
			result.append(pack_id)
	return result

