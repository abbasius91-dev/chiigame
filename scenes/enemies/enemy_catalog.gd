class_name EnemyCatalog
extends RefCounted

static var _enemy_scenes: Dictionary = {}


static func get_enemy_scenes() -> Dictionary:
	if not _enemy_scenes.is_empty():
		return _enemy_scenes
	_enemy_scenes["zombie"] = load("res://scenes/enemies/zombie.tscn") as PackedScene
	for file_name: String in DirAccess.get_files_at("res://scenes/enemies/types"):
		if not file_name.ends_with(".tscn"):
			continue
		var scene := load("res://scenes/enemies/types/%s" % file_name) as PackedScene
		if scene == null:
			continue
		var enemy := scene.instantiate()
		var enemy_id := String(enemy.get("enemy_id"))
		enemy.free()
		assert(not enemy_id.is_empty(), "Enemy scene must declare enemy_id: %s" % file_name)
		assert(not _enemy_scenes.has(enemy_id), "Duplicate enemy scene id: %s" % enemy_id)
		_enemy_scenes[enemy_id] = scene
	return _enemy_scenes


static func create_enemy(enemy_id: String) -> Node2D:
	var enemy_scenes := get_enemy_scenes()
	if not enemy_scenes.has(enemy_id):
		return null
	return (enemy_scenes[enemy_id] as PackedScene).instantiate() as Node2D


static func get_enemy_ids() -> Array[String]:
	var result: Array[String] = []
	for enemy_id: String in get_enemy_scenes():
		result.append(enemy_id)
	return result
