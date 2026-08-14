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
	assert(String(equipment["auto_attack"]).is_empty(), "The auto attack slot must start empty")
	assert(String(equipment["active_attack"]).is_empty(), "The active attack slot must start empty")
	assert(not bool(player.call("_active_attack_uses_projectile")), "An empty active attack slot must use contact mode")

	player.set("auto_attack_cooldown_left", 0.0)
	player.set("auto_attack_windup_left", 0.0)
	await physics_frame
	assert(float(player.get("auto_attack_cooldown_left")) > 0.0, "The main attack must start automatically when its cooldown is ready")
	assert(float(player.get("auto_attack_windup_left")) > 0.0, "The auto attack must use its windup")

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
	assert(float(player.get("active_attack_visual_time")) > 0.0, "The active attack must have an independent visual timer")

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
	quit(0)
