extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game: Node2D = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	var player: Node2D = game.get_node("Player")
	player.set_physics_process(false)
	player.get_node("OrbitingSword").set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	var hud: HBoxContainer = game.get_node("HUD/ActiveEffects/Effects")
	_check_damage_colors(game, player)
	player.active_consumable_effects["speed_potion"] = true
	player.apply_damage_over_time("poison", 1.0, 10.0, 10.0)
	player.apply_slow(0.5, 2.0)
	player.apply_movement_lock(3.0)
	assert(player.get_active_effects().has("immobilized"))
	assert(player.get_node("NetOverlay").visible)
	assert(hud.get_child_count() == 3)
	var found_boot := false
	for icon in hud.get_children():
		if icon is TextureRect:
			found_boot = icon.tooltip_text.begins_with("Обездвижен")
	assert(found_boot, "HUD must show the crossed boot while rooted")
	player.dash_cooldown_left = 0.5
	player._start_dash()
	assert(player.movement_lock_time > 0.0, "Unavailable dash must not cleanse")
	player.dash_cooldown_left = 0.0
	player._start_dash()
	assert(player.dash_time_left > 0.0)
	assert(player.movement_lock_time == 0.0 and player.slow_time == 0.0 and player.slow_multiplier == 1.0)
	assert(not player.get_active_effects().has("immobilized"))
	assert(not player.get_node("NetOverlay").visible)
	assert(hud.get_child_count() == 1, "HUD must remove control while preserving potion icons")
	assert(player.damage_over_time_effects.has("poison"), "Dash must preserve damage over time")
	assert(player.active_consumable_effects.has("speed_potion"))
	player.apply_movement_lock(3.0)
	player.apply_slow(0.5, 2.0)
	assert(player.movement_lock_time == 0.0 and player.slow_time == 0.0, "Dash must resist new control")
	player.dash_time_left = 0.0
	player.apply_movement_lock(0.1)
	player.apply_slow(0.5, 0.1)
	player._physics_process(0.2)
	assert(player.movement_lock_time == 0.0 and player.slow_multiplier == 1.0)
	assert(hud.get_child_count() == 1, "Expired control must disappear from HUD")
	var net: Area2D = load("res://scenes/enemies/effects/enemy_projectile.tscn").instantiate()
	game.add_child(net)
	net.set_physics_process(false)
	net.global_position = player.global_position + Vector2(-30, 0)
	net.launch(player, 0.0, true)
	net._physics_process(0.1)
	assert(player.movement_lock_time > 0.0, "Net impact must root the player")
	player.dash_cooldown_left = 0.0
	player._start_dash()
	assert(player.movement_lock_time == 0.0 and player.dash_time_left > 0.0, "Dash must escape an actual net")
	print("PLAYER_CONTROL_SMOKE_TEST_OK: HUD, dash cleanse, cooldown, immunity, expiry and net impact")
	quit()


func _check_damage_colors(game: Node, hero: Player) -> void:
	var bar := game.get_node("HUD/PlayerHealth/HealthBar") as ProgressBar
	var fill := bar.get_theme_stylebox("fill")
	var sprite := hero.get_node("CharacterSprite/Sprite") as AnimatedSprite2D
	hero.take_damage(0.0)
	assert(sprite.material == null and bar.get_theme_stylebox("fill") == fill)
	hero.take_damage(1.0)
	assert(sprite.material.get_shader_parameter("flash_color") == Color.WHITE)
	assert(bar.get_theme_stylebox("fill").bg_color == Color("ff3030"))
	for kind in ["fire", "poison"]:
		hero.apply_damage_over_time(kind, 1.0, 1.0, 1.0)
		hero._update_damage_over_time(1.0)
		var expected := Color("ff2420") if kind == "fire" else Color("48ff51")
		assert(sprite.material.get_shader_parameter("flash_color") == expected)
		assert(bar.get_theme_stylebox("fill").bg_color == Color("ff3030"))
		hero.damage_feedback._process(DamageFeedback.FLASH_DURATION)
		assert(sprite.material == null and bar.get_theme_stylebox("fill") == fill)
	hero.heal(3.0)
	assert(sprite.material == null and bar.get_theme_stylebox("fill") == fill)
