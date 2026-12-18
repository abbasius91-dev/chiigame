extends SceneTree


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	await process_frame

	var equipment: Dictionary = player.get("equipment")
	assert(equipment.has("auto_attack"), "The inventory must expose an auto attack slot")
	assert(equipment.has("active_attack"), "The inventory must expose an active attack slot")
	assert(equipment["auto_attack"].id == "rusty_sword")
	assert(equipment["active_attack"].id == "rusty_dagger")
	assert(player.call("unequip_to_backpack_slot", "active_attack", ItemDatabase.BACKPACK_CAPACITY - 1))
	assert(String(equipment["active_attack"]).is_empty(), "The active attack slot must be empty after removing the dagger")
	assert(not bool(player.call("_active_attack_uses_projectile")), "An empty active attack slot must use contact mode")

	var sword: Node2D = player.get_node("OrbitingSword")
	var orbit_before := float(sword.get("orbit_angle"))
	await physics_frame
	await physics_frame
	assert(not is_equal_approx(float(sword.get("orbit_angle")), orbit_before), "Sword must orbit automatically")
	assert(is_equal_approx(sword.position.length(), float(player.get("auto_attack_radius"))), "Sword orbit must use autoattack radius")

	Input.action_press("move_right")
	await physics_frame
	Input.action_release("move_right")
	assert(is_equal_approx((player.get("velocity") as Vector2).length(), float(player.get("move_speed"))), "Auto attack windup must not stop or slow movement")

	player.set("active_attack_cooldown_left", 0.0)
	var auto_windup_before_input := float(player.get("auto_attack_windup_left"))
	var auto_visual_time_before_input := float(player.get("auto_attack_visual_time"))
	var auto_visual_radius_before_input := float(player.get("auto_attack_visual_radius"))
	player.call("_use_active_attack")
	assert(float(player.get("active_attack_cooldown_left")) > 0.0, "An empty active attack slot must use the default active attack")
	assert(is_equal_approx(float(player.get("auto_attack_windup_left")), auto_windup_before_input), "The active attack button must not restart the auto attack")
	assert(is_equal_approx(float(player.get("auto_attack_visual_time")), auto_visual_time_before_input), "The active attack must not replace the auto attack windup indicator")
	assert(is_equal_approx(float(player.get("auto_attack_visual_radius")), auto_visual_radius_before_input), "The active attack must preserve the auto attack radius indicator")
	assert(bool(player.get_node("MeleeSword").get("attacking")), "The active attack must start its independent sword swing")

	player.call("add_inventory_item", "frost_bow")
	assert(player.call("equip_from_backpack", 0))
	assert(bool(player.call("_active_attack_uses_projectile")), "A projectile item must change only the active attack mode")
	assert(String(player.call("_active_projectile_effect")) == "frost")
	assert(player.call("unequip_to_backpack", "active_attack"))
	assert(not bool(player.call("_active_attack_uses_projectile")), "Unequipping a projectile item must restore contact mode")
	player.call("add_inventory_item", "short_sword")
	assert(player.call("equip_from_backpack", 1))
	assert(not bool(player.call("_active_attack_uses_projectile")), "A contact item must preserve contact mode")

	var enemy := (load("res://scenes/enemies/base_enemy.tscn") as PackedScene).instantiate()
	root.add_child(enemy)
	await process_frame
	var attack_radius := float(player.get("active_attack_radius"))
	enemy.global_position = player.global_position + Vector2(attack_radius + 10.0, 0.0)
	var health_before_contact := float(enemy.get("current_health"))
	player.call("_perform_attack", attack_radius, 1.0, Color.WHITE, 0.1)
	assert(float(enemy.get("current_health")) < health_before_contact, "A melee attack that overlaps an enemy hitbox must deal damage")
	await process_frame
	print("ATTACK_ROLES_OK")
	quit(0)
