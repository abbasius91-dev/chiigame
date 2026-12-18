extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var player = load("res://scenes/player/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var sword = player.get_node("OrbitingSword")
	sword.set_physics_process(false)
	var icons := preload("res://scenes/ui/components/item_icons/item_icons.gd")
	assert(sword.sprite.texture.region == icons.get_icon("rusty_sword").region)
	var enemy = load("res://scenes/enemies/base_enemy.tscn").instantiate()
	enemy.max_health = 1000.0
	root.add_child(enemy)
	enemy.set_physics_process(false)
	# Being inside the old attack circle alone must never deal damage.
	enemy.position = Vector2.ZERO
	player._perform_attack(player.auto_attack_radius, 100.0, Color.WHITE, 0.1, "auto")
	sword._physics_process(0.01)
	assert(enemy.current_health == 1000.0)
	# The blade hits a target on the orbit, and respects per-target cooldown.
	enemy.position = sword.position - Vector2(0, 4)
	player.active_set_effects = {"auto_frost": true, "auto_frost_slow_multiplier": 0.65, "auto_frost_duration": 2.0}
	sword._physics_process(0.001)
	assert(enemy.current_health == 1000.0 - player.auto_attack_damage)
	assert(enemy.received_slow_multiplier == 0.65)
	var after_hit: float = enemy.current_health
	sword._physics_process(0.001)
	assert(enemy.current_health == after_hit)
	# A fast sweep must catch enemies between its start/end positions.
	sword.hit_ready_at.clear()
	sword.orbit_angle = 0.0
	sword.spin_angle = 0.0
	sword.previous_center = Vector2.ZERO
	enemy.position = Vector2(0, player.auto_attack_radius - 4.0)
	sword._physics_process(player.auto_attack_cooldown * 0.5)
	assert(enemy.current_health == after_hit - player.auto_attack_damage)
	# Removing the weapon stops both drawing and contact damage.
	assert(player.unequip_to_backpack("auto_attack"))
	assert(not sword.visible and player.auto_attack_damage == 0.0)
	assert(sword.sprite.texture == null)
	enemy.position = sword.position - Vector2(0, 4)
	after_hit = enemy.current_health
	sword._physics_process(player.auto_attack_cooldown)
	assert(enemy.current_health == after_hit)
	assert(player.equip_from_backpack(0))
	sword._physics_process(0.001)
	assert(sword.visible and enemy.current_health == after_hit - player.auto_attack_damage)
	assert(sword.sprite.texture.region == icons.get_icon("rusty_sword").region)
	# Swapping weapons without emptying the slot updates the art immediately.
	assert(player.add_inventory_item("ice_hammer"))
	assert(player.equip_from_backpack(0))
	assert(sword.sprite.texture.region == icons.get_icon("ice_hammer").region)
	assert(sword.hit_ready_at.has(enemy.get_instance_id()))
	# A main weapon may grant bonuses without enabling an orbiting attack.
	var catalog = preload("res://scenes/items/item_database.gd").get_item_scenes()
	var passive = preload("res://scenes/items/base_item.tscn").instantiate()
	passive.item_id = "passive_weapon"
	passive.equipment_slot = "auto_attack"
	passive.auto_attack_damage_bonus = 100.0
	var scene := PackedScene.new()
	assert(scene.pack(passive) == OK)
	passive.free()
	catalog["passive_weapon"] = scene
	assert(player.add_inventory_item("passive_weapon"))
	assert(player.equip_from_backpack(1))
	assert(player.equipment.auto_attack.id == "passive_weapon")
	assert(not sword.visible and sword.sprite.texture == null and player.auto_attack_damage == 0.0)
	after_hit = enemy.current_health
	enemy.position = sword.position
	sword._physics_process(player.auto_attack_cooldown)
	assert(enemy.current_health == after_hit)
	assert(player.equip_from_backpack(1))
	assert(sword.visible and sword.sprite.texture.region == icons.get_icon("ice_hammer").region)
	catalog.erase("passive_weapon")
	# Radius upgrades change orbit immediately, and dead heroes stop damaging.
	player.auto_attack_radius = 180.0
	enemy.position = Vector2(1000, 1000)
	sword._physics_process(0.016)
	assert(is_equal_approx(sword.position.length(), 180.0))
	assert(not is_zero_approx(sword.spin_angle))
	player.is_dead = true
	enemy.position = sword.position
	var before_death: float = enemy.current_health
	sword._physics_process(2.0)
	assert(enemy.current_health == before_death and not sword.visible)
	player.free()
	enemy.free()
	print("ORBITING_SWORD_TESTS_OK: contact only, sweep, cooldown, effects, radius upgrades, death")
	quit()
