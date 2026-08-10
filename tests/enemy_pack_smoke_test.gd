extends SceneTree

const EnemyPackDb := preload("res://scenes/enemy_packs/enemy_pack_catalog.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var pack_scenes := EnemyPackDb.get_pack_scenes()
	var offer_ids := EnemyPackDb.get_offer_pack_ids()
	assert(pack_scenes.size() == 18, "Start pack plus 17 offer packs must be registered")
	assert(offer_ids.size() == 17)
	for pack_id: String in offer_ids:
		var info := EnemyPackDb.get_pack_info(pack_id)
		assert(int(info.get("difficulty", 0)) in range(1, 6))
		assert(not String(info.get("name", "")).is_empty())
		var pack := (pack_scenes[pack_id] as PackedScene).instantiate()
		assert(pack.get_child_count() > 0, "Enemy pack must contain enemies: %s" % pack_id)
		pack.free()

	var game: Node = (load("res://scenes/game/game.gd") as Script).new()
	var random: RandomNumberGenerator = game.get("random")
	random.seed = 424242
	var gray_total := 0
	var gold_total := 0
	for index in range(8000):
		var gray_id := String(game.call("_roll_enemy_pack_id", "gray"))
		var gold_id := String(game.call("_roll_enemy_pack_id", "gold"))
		gray_total += int(EnemyPackDb.get_pack_info(gray_id).get("difficulty", 1))
		gold_total += int(EnemyPackDb.get_pack_info(gold_id).get("difficulty", 1))
	assert(float(gold_total) / 8000.0 > float(gray_total) / 8000.0 + 1.5)
	game.free()
	quit(0)
