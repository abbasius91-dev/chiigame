extends SceneTree

const TYPES := [
	"armored_guard", "dark_mage", "exploding_corpse", "ghost",
	"ice_overseer", "infected_wolf", "plague_bearer", "royal_executioner",
	"shield_bearer", "skeleton_guard", "stone_golem", "torchbearer",
]
const MATERIALS := {
	"torchbearer": "fire_essence",
	"ice_overseer": "unmelting_ice",
	"plague_bearer": "poison_sample",
	"infected_wolf": "poison_sample",
	"exploding_corpse": "fire_essence",
}


func _initialize() -> void:
	_run.call_deferred()


func _spawn(kind: String) -> CatalogEnemy:
	var enemy := EnemyCatalog.create_enemy(kind) as CatalogEnemy
	root.add_child(enemy)
	enemy.set_physics_process(false)
	return enemy


func _run() -> void:
	var player := preload("res://scenes/player/player.tscn").instantiate() as Player
	root.add_child(player)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.dodge_chance = 0.0
	for kind in TYPES:
		var enemy := _spawn(kind)
		var sprite := enemy.get_node("OrcSprite") as AnimatedSprite2D
		assert(sprite.animation == &"idle" and sprite.is_playing())
		for action in [&"idle", &"walk", &"attack", &"death"]:
			var frames := sprite.sprite_frames
			assert(frames.get_animation_loop(action) == (action in [&"idle", &"walk"]))
			assert(frames.get_frame_count(action) >= 4)
			for i in frames.get_frame_count(action):
				var texture := frames.get_frame_texture(action, i) as AtlasTexture
				assert(texture.atlas != null and Rect2(Vector2.ZERO, texture.atlas.get_size()).encloses(texture.region))
		enemy._update_walk(Vector2.LEFT * 40)
		assert(sprite.animation == &"walk" and sprite.transform.x.x < 0.0)
		enemy._play_attack()
		assert(sprite.animation == &"attack")
		if kind in MATERIALS:
			_check_drops(enemy, MATERIALS[kind])
		enemy.free()
	_check_bite(player)
	_check_explosions(player)
	print("CATALOG_SPRITES_OK: animation sheets, elemental loot, timed and early explosions")
	quit()


func _check_drops(enemy: CatalogEnemy, material: String) -> void:
	var chances := BaseEnemy.Crafting.material_chances(enemy.enemy_id, 0.01, enemy.attack_effects)
	assert(chances[material] == (0.3 if material == "unmelting_ice" else 0.5))
	var extra := "poison" if material == "fire_essence" else "fire"
	enemy.add_attack_effect({"type": extra})
	enemy.add_attack_effect({"type": extra})
	chances = BaseEnemy.Crafting.material_chances(enemy.enemy_id, 0.01, enemy.attack_effects)
	assert(chances.fire_essence == 0.5 and chances.has(material))
	if extra == "poison":
		assert(chances.poison_sample == 0.5)
	seed(12345)
	var found := false
	for i in 40:
		var bag := enemy.create_loot_bag()
		if bag:
			var items := bag.items.map(func(item): return item.get("id", ""))
			assert(items.count("fire_essence") <= 1)
			assert(items.count("poison_sample") <= 1)
			found = found or material in items
			bag.free()
	assert(found)


func _check_bite(player: Player) -> void:
	var wolf := _spawn("infected_wolf")
	var health := player.current_health
	wolf._attack_player()
	assert(player.current_health == health - wolf.attack_damage)
	for i in 3:
		player._update_damage_over_time(1.0)
	assert(player.current_health == health - wolf.attack_damage - 1.5)
	player.equipment_resistances.append("poison")
	wolf.attack_cooldown_left = 0
	wolf._attack_player()
	assert(not player.damage_over_time_effects.has("poison"))
	player.equipment_resistances.erase("poison")
	wolf.free()


func _check_explosions(player: Player) -> void:
	for mode in ["timeout", "escape", "early", "resist", "immune"]:
		player.fire_resistance = 0.5 if mode == "resist" else 0.0
		if mode == "immune":
			player.equipment_resistances.append("fire")
		player.position = Vector2.ZERO
		var enemy := _spawn("exploding_corpse")
		enemy.position = Vector2(40, 0)
		var health := player.current_health
		var deaths := []
		enemy.died.connect(func(unit): deaths.append(unit))
		enemy._physics_process(0.01)
		assert(enemy.get_node("OrcSprite").animation == &"attack")
		enemy._physics_process(0.99)
		assert(not enemy.is_dead and enemy.position == Vector2(40, 0))
		if mode == "escape":
			player.position = Vector2(-51, 0)
		if mode == "early":
			enemy.take_damage(1000)
			assert(enemy.is_dead)
		enemy._physics_process(0.01)
		enemy.take_damage(1000)
		assert(deaths.size() == 1 and enemy.is_dead)
		assert(enemy.get_node("OrcSprite").animation == &"death")
		var damage := 0.0 if mode in ["escape", "immune"] else 12.0 * (1.0 - player.fire_resistance)
		assert(player.current_health == health - damage)
		enemy.free()
