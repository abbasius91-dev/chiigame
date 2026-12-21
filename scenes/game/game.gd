extends Node2D

const Progress := preload("res://scenes/game/progress.gd")

const LootBag := preload("res://scenes/enviroment/loot_bag/loot_bag.gd")
const LOOT_MODULE := preload("res://scenes/ui/interaction/types/loot/loot.tscn")
const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const ROOM_ORIGIN := Vector2(640, 350)
const WardenDoor := preload("res://scenes/enviroment/warden_door/warden_door.gd")
const SHELTER := "hidden_shelter"
const SHELTER_PORTAL_CHANCE := 0.25
const BOSS_IDS := ["jailer", "blacksmith", "elder_necromancer", "warden"]
const SHELTER_PORTAL := preload("res://scenes/enviroment/shelter_portal/shelter_portal.tscn")
const ROOM_SCENES := {
	SHELTER: preload("res://scenes/rooms/types/hidden_shelter/hidden_shelter.tscn"),
	WardenDoor.DESTINATION: preload("res://scenes/rooms/types/warden_chambers/warden_chambers.tscn"),
	"warden_corridor": preload("res://scenes/rooms/types/warden_corridor/warden_corridor.tscn"),
	"prison_portal": preload("res://scenes/rooms/types/prison_portal/prison_portal.tscn"),
	"dark-dangeon": preload("res://scenes/rooms/types/dark-dangeon/dark-dangeon.tscn"),
	"kennel": preload("res://scenes/rooms/types/kennel/kennel.tscn"),
	"fetid_sewers": preload("res://scenes/rooms/types/fetid_sewers/fetid_sewers.tscn"),
	"crypt": preload("res://scenes/rooms/types/crypt/crypt.tscn"),
	"prison_forge": preload("res://scenes/rooms/types/prison_forge/prison_forge.tscn"),
	"prison_crossroads": preload("res://scenes/rooms/types/prison_crossroads/prison_crossroads.tscn"),
}
const ROOM_IDS: Array[String] = ["dark-dangeon", "kennel", "fetid_sewers", "crypt", "prison_forge", "prison_crossroads", "prison_portal", "warden_corridor"]
const ItemDb := preload("res://scenes/items/item_database.gd")
const EnemyPackDb := preload("res://scenes/enemy_packs/enemy_pack_catalog.gd")
const ModifierDb := preload("res://scenes/modifiers/modifier_catalog.gd")
const GOLD_BY_RARITY := {
	"common": 20,
	"quality": 50,
	"rare": 100,
	"epic": 200,
}
const DOOR_TO_ITEM_RARITY := {
	"gray": "common",
	"blue": "quality",
	"purple": "rare",
	"gold": "epic",
}
const ENEMY_HEALTH_GROWTH_PER_ROOM := 0.10
const ENEMY_DAMAGE_GROWTH_PER_ROOM := 0.05

var nearest_bag: LootBag
var portal: PrisonPortal
var active_room: Node2D
var active_room_id := "start_room"
# Detached rooms keep their loot and opened chests, outside physics and scene groups.
var visited_rooms: Dictionary[String, BaseRoom] = {}
const ROOM_NAMES := {
	SHELTER: "Скрытое убежище",
	"start_room": "Темница проклятого",
	"dark-dangeon": "Тёмное подземелье",
	"kennel": "Псарня",
	"fetid_sewers": "Зловонная канализация",
}
var enemies_killed := 0
var rooms_cleared := 0
var current_room_number := 1
var pending_door_offer: Dictionary = {}
var pending_exit: RoomExit
var random := RandomNumberGenerator.new()
var item_reward_pools: Dictionary = {}
var pending_gold_amount := 0
var pending_reward_ids: Array[String] = []
var current_room_loot_rarity_id := "common"

@onready var interaction := $Interaction
@onready var player: Player = $Player
@onready var room_container: Node2D = $RoomContainer
@onready var reward_selection: CanvasLayer = $RewardSelection
@onready var room_transition: CanvasLayer = $RoomTransition
@onready var player_health_bar: ProgressBar = $HUD/PlayerHealth/HealthBar
@onready var health_fill := player_health_bar.get_theme_stylebox("fill") as StyleBoxFlat
@onready var damage_fill := health_fill.duplicate() as StyleBoxFlat
@onready var player_health_label: Label = $HUD/PlayerHealth/HealthBar/HealthText
@onready var room_counter_label: Label = $HUD/RoomCounter/Label
@onready var active_effects_container: HBoxContainer = $HUD/ActiveEffects/Effects
@onready var ability_cooldowns: Control = $HUD/AbilityCooldowns


func _ready() -> void:
	Progress.restore()
	Progress.runs += 1
	Progress.save()
	player.learned_recipes.assign(Progress.recipes)
	player.has_portal_stone = Progress.portal_stone
	player.has_crafting_kit = Progress.crafting_kit
	random.randomize()
	item_reward_pools = ItemDb.create_reward_pools()
	active_room = room_container.get_child(0) as Node2D
	visited_rooms[active_room_id] = active_room
	player.health_changed.connect(_on_player_health_changed)
	damage_fill.bg_color = Color("ff3030")
	player.damage_feedback.flash_changed.connect(_on_damage_flash)
	player.active_effects_changed.connect(_on_player_active_effects_changed)
	player.died.connect(_on_player_died)
	player.recipe_learned.connect(_on_recipe_learned)
	reward_selection.connect("reward_selected", _on_reward_selected)
	room_transition.connect("continue_requested", _on_transition_continue_requested)
	room_transition.connect("transition_cancelled", _on_transition_cancelled)
	room_transition.connect("item_drop_requested", _on_item_drop_requested)
	room_transition.connect("purchase_requested", _on_purchase_requested)
	if Cheats.ENABLED:
		room_transition.connect("cheat_offer_changed", _on_cheat_offer_changed)
	$Cheats.exit_to_main_menu_requested.connect(_on_exit_to_main_menu_requested)
	interaction.inventory.item_drop_requested.connect(_on_item_drop_requested)
	interaction.inventory.purchase_requested.connect(_on_purchase_requested)
	_connect_active_room()
	_install_enemy_pack(active_room, EnemyPackDb.START_PACK_ID)
	_configure_active_room_routes()
	_on_player_health_changed(player.current_health, player.max_health)
	_update_room_counter()
	_on_player_active_effects_changed(player.get_active_effects())
	_update_ability_cooldowns()


func _exit_tree() -> void:
	for room in visited_rooms.values():
		if is_instance_valid(room) and room.get_parent() == null:
			room.free()


func _process(_delta: float) -> void:
	_update_nearest_bag()
	_shelter_target()
	if portal:
		portal.update_prompt(player, not is_instance_valid(nearest_bag))
	_update_ability_cooldowns()


func _update_ability_cooldowns() -> void:
	if not is_instance_valid(player) or not is_instance_valid(ability_cooldowns):
		return
	var uses_projectile := bool(player.call("_active_attack_uses_projectile"))
	var attack_left := player.active_attack_projectile_cooldown_left if uses_projectile else player.active_attack_cooldown_left
	var attack_total := player.active_attack_projectile_cooldown if uses_projectile else player.active_attack_cooldown
	ability_cooldowns.call(
		"set_cooldowns",
		attack_left,
		attack_total,
		player.dash_cooldown_left,
		player.dash_cooldown + player.room_dash_cooldown_penalty
	)


func _connect_active_room() -> void:
	active_room.connect("room_cleared", _on_room_cleared)
	active_room.connect("chest_opened", _show_reward.bind("СУНДУК ОТКРЫТ"))
	active_room.connect("enemy_defeated", _on_enemy_defeated)
	active_room.connect("exit_entered", _on_room_exit_entered)


func _on_damage_flash(color: Color) -> void:
	player_health_bar.add_theme_stylebox_override("fill", damage_fill if color.a > 0.0 else health_fill)


func _on_player_health_changed(current_health: float, maximum_health: float) -> void:
	player_health_bar.max_value = maximum_health
	player_health_bar.value = current_health
	player_health_label.text = "%d / %d" % [roundi(current_health), roundi(maximum_health)]


func _on_player_died() -> void:
	Progress.deaths += 1
	Progress.save()
	get_tree().paused = true
	$HUD.hide()
	player.character_sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	player.damage_feedback.process_mode = Node.PROCESS_MODE_ALWAYS
	await player.character_sprite.death_finished

	$DeathScreen.show()
	var fade := $DeathScreen.create_tween()
	fade.tween_property($DeathScreen/Shade, "color:a", 0.9, 0.8).set_trans(Tween.TRANS_SINE)
	await fade.finished
	$DeathScreen/Center/Retry.show()
	$DeathScreen/Center/Retry.grab_focus()


func _on_retry_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_exit_to_main_menu_requested() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_transition_cancelled() -> void:
	pending_exit = null
	pending_door_offer.clear()
	for room_exit: Node in active_room.call("get_room_exits"):
		room_exit.call("reset_transition_request")


func _on_enemy_defeated(bag: LootBag, enemy: Node2D) -> void:
	enemies_killed += 1
	Progress.kills += 1
	if enemy.get("enemy_id") == "warden":
		Progress.wardens += 1
	Progress.save()
	if bag:
		for item in bag.items:
			if not item.is_empty():
				_remove_equipment_reward(item.id)
	if enemy.get("enemy_id") == "blacksmith" and not player.has_crafting_kit:
		_grant_crafting_kit()


func _update_nearest_bag() -> void:
	var closest: LootBag
	var distance := LootBag.REACH * LootBag.REACH
	for bag: LootBag in get_tree().get_nodes_in_group("loot_bags"):
		var d := player.global_position.distance_squared_to(bag.global_position)
		if d < distance and not bag.is_queued_for_deletion():
			closest = bag
			distance = d
	if nearest_bag == closest:
		return
	if is_instance_valid(nearest_bag):
		nearest_bag.get_node("Prompt").hide()
	nearest_bag = closest
	if nearest_bag:
		nearest_bag.get_node("Prompt").show()


func _shelter_target() -> Node2D:
	var target: Node2D
	var ready_to_use: bool = not is_instance_valid(nearest_bag) and active_room.remaining_enemies == 0
	for key in ["ShelterPortal", "Arsenal", "Workbench", "Merchant"]:
		var point := active_room.get_node_or_null(key) as Node2D
		if not point:
			continue
		var prompt := point.get_node("Prompt") as Label
		prompt.visible = ready_to_use and not target and player.global_position.distance_to(point.global_position) <= 116
		if prompt.visible:
			target = point
	return target


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or get_tree().paused:
		return
	if not is_instance_valid(nearest_bag):
		var target := _shelter_target()
		if target:
			get_viewport().set_input_as_handled()
			if target.name != &"ShelterPortal":
				target.interact(interaction, player)
			elif active_room_id == SHELTER:
				_on_room_exit_entered({"shelter_return": true})
			else:
				_change_room(SHELTER, true)
		elif portal and portal.in_reach(player):
			get_viewport().set_input_as_handled()
			portal.interact(interaction, player)
		return
	get_viewport().set_input_as_handled()
	var module := LOOT_MODULE.instantiate()
	module.bag = nearest_bag
	interaction.open(module, player)


func _on_recipe_learned(result_id: String) -> void:
	Progress.recipes.assign(player.learned_recipes)
	Progress.save()
	var was_paused := get_tree().paused
	interaction.set_process_input(false)
	var item := ItemDb.get_item(result_id)
	await reward_selection.show_discovery("open_scroll", "НОВЫЙ РЕЦЕПТ", item.name.to_upper(),
		ItemDb.get_item("recipe_" + result_id).description, "Рецепт изучен. Для изготовления предмета нужен\nнабор кузнеца и стол в Скрытом убежище.")
	interaction.set_process_input(true)
	get_tree().paused = was_paused


func _grant_crafting_kit() -> void:
	player.has_crafting_kit = true
	Progress.crafting_kit = true
	Progress.save()
	await reward_selection.show_discovery("crafting_kit", "КУЗНЕЦ ПОБЕЖДЁН", "НАБОР ДЛЯ КРАФТА",
		"Герой забрал инструменты кузнеца.", "За столом в Скрытом убежище выберите рецепт,\nперетащите материалы на круг и нажмите на огонь.\nНовые рецепты можно найти в мешках врагов.")
	if active_room.remaining_enemies > 0:
		get_tree().paused = false


func _on_room_cleared() -> void:
	if active_room_id == SHELTER:
		player.clear_room_consumable_effects()
		return
	rooms_cleared += 1
	Progress.rooms += 1
	Progress.best_rooms = maxi(Progress.best_rooms, rooms_cleared)
	Progress.save()
	player.clear_room_consumable_effects()
	if reward_selection.get_node("Discovery").visible:
		await reward_selection.get_node("Discovery").hidden
	if active_room_id == "crypt" and not player.has_portal_stone:
		player.has_portal_stone = true
		Progress.portal_stone = true
		Progress.save()
		await reward_selection.show_portal_stone()
	_show_reward(current_room_loot_rarity_id, "КОМНАТА ОЧИЩЕНА")


func _show_reward(maximum_rarity_id: String, title: String) -> void:
	pending_reward_ids = _draw_reward_item_ids(maximum_rarity_id, 2)
	pending_gold_amount = GOLD_BY_RARITY.get(maximum_rarity_id, GOLD_BY_RARITY.common)
	reward_selection.call(
		"show_reward_choices", pending_reward_ids, pending_gold_amount, player.get_inventory_state(), title
	)


func _on_player_active_effects_changed(active_effects: Dictionary) -> void:
	for child: Node in active_effects_container.get_children():
		active_effects_container.remove_child(child)
		child.queue_free()
	var effect_icons := {
		"healing_potion": "♥",
		"fire_resistance_potion": "🔥",
		"poison_resistance_potion": "☣",
		"frost_resistance_potion": "❄",
		"active_attack_potion": "⚔",
		"auto_attack_potion": "🔨",
		"active_attack_projectile_potion": "➶",
		"speed_potion": "➤",
		"dash_potion": "✦",
		"greater_healing_potion": "♥+",
		"endurance_elixir": "◆",
		"light_elixir": "☀",
		"sharpening_stone": "◇",
		"throwing_poison": "☠",
		"fire_oil": "🔥⚔",
	}
	for effect_id: String in active_effects:
		if effect_id == "immobilized":
			var control_icon := TextureRect.new()
			control_icon.texture = preload("res://assets/ui/effects/immobilized.svg")
			control_icon.custom_minimum_size = Vector2(32, 32)
			control_icon.tooltip_text = "Обездвижен — рывок снимает контроль"
			active_effects_container.add_child(control_icon)
			continue
		var icon := Label.new()
		icon.text = String(effect_icons.get(effect_id, "◆"))
		icon.tooltip_text = String(ItemDb.get_item(effect_id).get("name", effect_id))
		if effect_id == "slowed":
			icon.text = "↓"
			icon.tooltip_text = "Замедлен — рывок снимает контроль"
		icon.add_theme_font_size_override("font_size", 28)
		active_effects_container.add_child(icon)


func _on_reward_selected(reward_id: String) -> void:
	if reward_id == RewardSelection.GOLD_REWARD_ID:
		player.gold += pending_gold_amount
		GameAudio.play(self, GameAudio.PICKUP)
	elif player.add_inventory_item(reward_id):
		_remove_equipment_reward(reward_id)
	pending_gold_amount = 0
	pending_reward_ids.clear()


func _draw_reward_item_ids(maximum_rarity_id: String, amount: int) -> Array[String]:
	var result: Array[String] = []
	var eligible_ids: Array[String] = []
	var maximum_rarity_index := ItemDb.RARITY_IDS.find(maximum_rarity_id)
	if maximum_rarity_index < 0:
		maximum_rarity_index = 0
	for rarity_index in range(maximum_rarity_index + 1):
		var rarity_id: String = ItemDb.RARITY_IDS[rarity_index]
		var rarity_pool: Array[String] = item_reward_pools.get(rarity_id, [])
		eligible_ids.append_array(rarity_pool)
	eligible_ids.shuffle()
	for item_id: String in eligible_ids:
		if result.size() >= amount:
			break
		result.append(item_id)

	if result.size() < amount:
		var repeatable_ids: Array[String] = []
		for item_id: String in eligible_ids:
			if String(ItemDb.get_item(item_id).get("type", "")) != "equipment":
				repeatable_ids.append(item_id)
		while result.size() < amount and not repeatable_ids.is_empty():
			result.append(repeatable_ids[random.randi_range(0, repeatable_ids.size() - 1)])
	return result


func _remove_equipment_reward(item_id: String) -> void:
	var item := ItemDb.get_item(item_id)
	if String(item.get("type", "")) != "equipment":
		return
	var rarity_id := String(item.get("rarity", "common"))
	var rarity_pool: Array[String] = item_reward_pools.get(rarity_id, [])
	rarity_pool.erase(item_id)
	item_reward_pools[rarity_id] = rarity_pool


func _room_name(id: String) -> String:
	return visited_rooms[id].get_meta("display_name", ROOM_NAMES.get(id, id))


func _on_room_exit_entered(door_offer: Dictionary) -> void:
	var door = door_offer.get("exit")
	if door is WardenDoor and not door.is_open:
		door.interact(interaction, player)
		return
	pending_exit = door
	pending_door_offer = door_offer.duplicate(true)
	pending_door_offer.erase("exit")
	if door is WardenDoor and not visited_rooms.has(WardenDoor.DESTINATION):
		pending_door_offer["boss_destination"] = "Покои надзирателя"
	if pending_exit and not pending_exit.visited_destination.is_empty():
		pending_door_offer["visited_destination"] = pending_exit.visited_destination
	var destinations := {}
	if player.has_portal_stone and Progress.shelter_found and active_room_id != SHELTER:
		destinations[SHELTER] = ROOM_NAMES[SHELTER]
	if player.has_portal_stone or active_room_id == SHELTER:
		for id in visited_rooms:
			if id not in [active_room_id, WardenDoor.DESTINATION, SHELTER]:
				destinations[id] = _room_name(id)
	pending_door_offer["portal_rooms"] = destinations
	room_transition.call(
		"show_transition",
		pending_door_offer,
		enemies_killed,
		rooms_cleared,
		player.get_inventory_state(),
		player.get_character_stats()
	)


func _on_cheat_offer_changed(door_offer: Dictionary) -> void:
	pending_door_offer = door_offer.duplicate(true)


func _on_item_drop_requested(
	source_kind: String,
	source_key: Variant,
	target_kind: String,
	target_key: Variant
) -> void:
	var changed := false
	if source_kind == "backpack" and target_kind == "equipment":
		var source_index := int(source_key)
		var item_id := _backpack_item_id(source_index)
		if item_id == "soul_stone":
			changed = player.apply_soul_stone(source_index, target_kind, target_key)
		elif item_id == "upgrade_tools":
			changed = player.upgrade_equipped_item(String(target_key), source_index)
		else:
			changed = player.equip_from_backpack_to_slot(source_index, String(target_key))
	elif source_kind == "equipment" and target_kind == "backpack":
		changed = player.unequip_to_backpack_slot(String(source_key), int(target_key))
	elif source_kind == "backpack" and target_kind == "backpack":
		changed = player.move_backpack_item(int(source_key), int(target_key))
	elif source_kind == "backpack" and target_kind == "stats":
		changed = player.use_consumable_from_backpack(int(source_key))
	elif target_kind == "sell":
		if not interaction.visible or not interaction.module.sell_target or source_kind not in ["backpack", "equipment"]:
			return
		var sale: Dictionary = player.sell_backpack_item(int(source_key)) if source_kind == "backpack" else player.sell_equipped_item(String(source_key))
		changed = not sale.is_empty()
		if changed:
			_restore_equipment_reward(String(sale.get("item_id", "")))
			_refresh_inventory("Продано · +%d золота" % sale.price)
			return

	_refresh_inventory("ДЕЙСТВИЕ ВЫПОЛНЕНО" if changed else "ДЕЙСТВИЕ НЕДОСТУПНО")


func _on_purchase_requested(item_id: String) -> void:
	if item_id == "backpack_expansion":
		var expanded := player.buy_backpack_expansion()
		_refresh_inventory("РЮКЗАК РАСШИРЕН" if expanded else "НЕДОСТАТОЧНО ЗОЛОТА")
		return
	var changed := item_id == "upgrade_tools" and player.buy_upgrade_tools()
	_refresh_inventory("ИНСТРУМЕНТЫ КУПЛЕНЫ" if changed else "НЕДОСТАТОЧНО ЗОЛОТА ИЛИ НЕТ МЕСТА")


func _refresh_inventory(message: String) -> void:
	if interaction.visible:
		interaction.refresh()
		interaction.inventory.show_inventory_message(message)
	else:
		room_transition.call("update_inventory", player.get_inventory_state())
		room_transition.call("update_character_stats", player.get_character_stats())
		room_transition.call("show_inventory_message", message)


func _restore_equipment_reward(item_id: String) -> void:
	var item := ItemDb.get_item(item_id)
	if item.get("set_id") == "worn" or String(item.get("type", "")) != "equipment":
		return
	# Several enemies can drop the same equipment.
	if player.get_item_count(item_id) > 0:
		return
	for equipped in player.equipment.values():
		if equipped is Dictionary and equipped.get("id") == item_id:
			return
	for room in visited_rooms.values():
		var containers: Array = room.get_children()
		if room.has_node("Arsenal"):
			containers.append(room.get_node("Arsenal").stash)
		for bag in containers:
			if not bag is LootBag:
				continue
			for stored in bag.items:
				if stored.get("id") == item_id:
					return
	var rarity_id := String(item.get("rarity", "common"))
	var rarity_pool: Array[String] = item_reward_pools.get(rarity_id, [])
	if not item_id in rarity_pool:
		rarity_pool.append(item_id)
	item_reward_pools[rarity_id] = rarity_pool


func _backpack_item_id(index: int) -> String:
	var backpack: Array = player.get("backpack")
	if index < 0 or index >= backpack.size():
		return ""
	var item_instance: Variant = backpack[index]
	return String(item_instance.get("id", "")) if item_instance is Dictionary else String(item_instance)


func _on_transition_continue_requested(destination_room_id: String) -> void:
	var door := pending_exit
	pending_exit = null
	var discovering := not visited_rooms.has(destination_room_id)
	_change_room(destination_room_id)
	if discovering and destination_room_id != SHELTER and door and active_room_id == destination_room_id:
		door.remember_destination(_room_name(destination_room_id))


func _change_room(room_id: String, via_pedestal := false) -> void:
	if via_pedestal and room_id != SHELTER:
		return
	if room_id == SHELTER and not (via_pedestal or (Progress.shelter_found and player.has_portal_stone)):
		return
	if active_room_id == SHELTER and (active_room.remaining_enemies > 0 or not visited_rooms.has(room_id)):
		return
	if room_id == WardenDoor.DESTINATION:
		var gate := active_room.get_node_or_null("Exits/WardenDoor") as WardenDoor
		if not gate or not gate.is_open or not gate.transition_requested:
			return
	var returning := visited_rooms.has(room_id)
	var chamber_passage: bool = room_id == WardenDoor.DESTINATION or (
		active_room_id == WardenDoor.DESTINATION and room_id == "warden_corridor"
		and active_room.remaining_enemies == 0
	)
	var portal_travel := player.has_portal_stone or active_room_id == SHELTER or via_pedestal
	if returning and (room_id == active_room_id or not (portal_travel or chamber_passage)):
		return
	if not returning and not ROOM_SCENES.has(room_id):
		return

	if is_instance_valid(nearest_bag):
		nearest_bag.get_node("Prompt").hide()
	nearest_bag = null
	room_container.remove_child(active_room)
	active_room_id = room_id
	if returning:
		active_room = visited_rooms[room_id]
		room_container.add_child(active_room)
		current_room_loot_rarity_id = active_room.loot_rarity_id
	else:
		_create_room(room_id)
	portal = active_room.get_node_or_null("Portal") as PrisonPortal
	if portal and not portal.active:
		if Progress.portal_open:
			portal.activate()
		elif not returning:
			portal.activated.connect(Progress.activate_portal)
	if Progress.portal_open:
		var door := active_room.get_node_or_null("Exits/WardenDoor") as WardenDoor
		if door:
			door.unlock()
	_configure_active_room_routes()
	if returning:
		active_room.unlock_exits()
	var spawn_position: Vector2 = active_room.get("player_spawn_position")
	player.global_position = active_room.global_position + spawn_position
	player.velocity = Vector2.ZERO
	var numbered_rooms := visited_rooms.keys()
	numbered_rooms.erase(SHELTER)
	current_room_number = numbered_rooms.find(room_id) + 1
	_update_room_counter()


func _create_room(room_id: String) -> void:
	var room_scene := ROOM_SCENES[room_id] as PackedScene
	active_room = room_scene.instantiate() as Node2D
	visited_rooms[room_id] = active_room
	if room_id == SHELTER:
		if Progress.shelter_found:
			for guard in active_room.get_node("RoomEnemies").get_children():
				guard.free()
		else:
			Progress.shelter_found = true
			Progress.save()
		active_room.get_node("ShelterPortal/Prompt").text = "K — ВЕРНУТЬСЯ В КОМНАТУ"
		current_room_loot_rarity_id = ""
	else:
		current_room_loot_rarity_id = String(pending_door_offer.get(
			"loot_rarity_id",
			DOOR_TO_ITEM_RARITY.get(String(pending_door_offer.get("rarity_id", "gray")), "common")
		))
	active_room.loot_rarity_id = current_room_loot_rarity_id
	room_container.add_child(active_room)
	active_room.position = ROOM_ORIGIN
	_connect_active_room()
	if room_id == SHELTER:
		return
	if room_id == WardenDoor.DESTINATION:
		active_room.get_node("Exits/SouthExit").remember_destination(_room_name("warden_corridor"))
		return
	_install_enemy_pack(active_room, _get_pending_enemy_pack_id())
	_apply_room_modifiers(active_room, _get_pending_modifier_ids())
	_place_shelter_portal()


func _place_shelter_portal() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if active_room.is_ancestor_of(enemy) and enemy.get("enemy_id") in BOSS_IDS:
			return
	if active_room_id != "prison_crossroads" and random.randf() >= SHELTER_PORTAL_CHANCE:
		return
	var pedestal := SHELTER_PORTAL.instantiate()
	pedestal.position = active_room.player_spawn_position + Vector2(0, -128)
	active_room.add_child(pedestal)


func _update_room_counter() -> void:
	room_counter_label.text = "СКРЫТОЕ УБЕЖИЩЕ" if active_room_id == SHELTER else "КОМНАТА %d" % current_room_number


func _get_room_pack_count(room_id: String) -> int:
	# Read the root override without instantiating the destination and its contents.
	var state := (ROOM_SCENES[room_id] as PackedScene).get_state()
	for index in range(state.get_node_property_count(0)):
		if state.get_node_property_name(0, index) == &"enemy_pack_count":
			return maxi(1, int(state.get_node_property_value(0, index)))
	return 1


func _configure_active_room_routes() -> void:
	$HUD/Minimap.set_room(active_room, player)
	var available := ROOM_IDS.filter(func(id: String) -> bool: return not visited_rooms.has(id))
	var all_exits: Array = active_room.get_room_exits()
	var exits := all_exits.filter(func(door: RoomExit) -> bool: return not door is WardenDoor and door.visited_destination.is_empty())
	if exits.is_empty() or exits[0].destination_room_id in available:
		return
	if available.is_empty():
		for door in exits:
			door.close_unused()
		return
	var next_room_id: String = available[random.randi_range(0, available.size() - 1)]
	var pack_count := _get_room_pack_count(next_room_id)
	var used_modifier_signatures: Array[String] = []
	for exit_index in range(exits.size()):
		var room_exit := exits[exit_index] as Node
		var rarity_id := _roll_door_rarity_id()
		var next_enemy_pack_id := _roll_enemy_pack_id(rarity_id)
		var pack_info := EnemyPackDb.get_pack_info(next_enemy_pack_id)
		var stars := int(pack_info.get("difficulty", 1))
		var modifier_ids := _roll_unique_modifier_offer(rarity_id, used_modifier_signatures)
		used_modifier_signatures.append(",".join(modifier_ids))
		room_exit.call(
			"configure_offer",
			next_room_id,
			next_enemy_pack_id,
			modifier_ids,
			stars,
			rarity_id,
			pack_count
		)


func _get_door_rarity_probabilities(completed_rooms: int = rooms_cleared) -> Dictionary:
	var progression := clampf(float(completed_rooms) / 40.0, 0.0, 1.0)
	return {
		"gold": lerpf(0.002, 0.10, progression),
		"purple": lerpf(0.028, 0.25, progression),
		"blue": lerpf(0.15, 0.35, progression),
		"gray": lerpf(0.82, 0.30, progression),
	}


func _roll_door_rarity_id(completed_rooms: int = rooms_cleared) -> String:
	var probabilities := _get_door_rarity_probabilities(completed_rooms)
	var roll := random.randf()
	var gold_threshold := float(probabilities["gold"])
	var purple_threshold := gold_threshold + float(probabilities["purple"])
	var blue_threshold := purple_threshold + float(probabilities["blue"])
	if roll < gold_threshold:
		return "gold"
	if roll < purple_threshold:
		return "purple"
	if roll < blue_threshold:
		return "blue"
	return "gray"


func _get_modifier_probabilities(door_rarity_id: String) -> Dictionary:
	match door_rarity_id:
		"gold":
			return {"first": 0.90, "second": 0.55}
		"purple":
			return {"first": 0.65, "second": 0.30}
		"blue":
			return {"first": 0.35, "second": 0.10}
		_:
			return {"first": 0.10, "second": 0.0}


func _roll_modifier_ids(door_rarity_id: String) -> Array[String]:
	var probabilities := _get_modifier_probabilities(door_rarity_id)
	if random.randf() >= float(probabilities["first"]):
		return []
	var item_rarity := String(DOOR_TO_ITEM_RARITY.get(door_rarity_id, "common"))
	var available_ids := ModifierDb.get_eligible_modifier_ids(item_rarity)
	if available_ids.is_empty():
		return []
	available_ids.shuffle()
	var result: Array[String] = [available_ids[0]]
	if available_ids.size() > 1 and random.randf() < float(probabilities["second"]):
		result.append(available_ids[1])
	return result


func _roll_unique_modifier_offer(
	door_rarity_id: String,
	used_signatures: Array[String]
) -> Array[String]:
	for _attempt in range(8):
		var modifier_ids := _roll_modifier_ids(door_rarity_id)
		if not ",".join(modifier_ids) in used_signatures:
			return modifier_ids
	var fallback_options: Array[Array] = [[]]
	var item_rarity := String(DOOR_TO_ITEM_RARITY.get(door_rarity_id, "common"))
	for modifier_id: String in ModifierDb.get_eligible_modifier_ids(item_rarity):
		fallback_options.append([modifier_id])
	for raw_option: Array in fallback_options:
		var option: Array[String] = []
		option.assign(raw_option)
		if not ",".join(option) in used_signatures:
			return option
	return []


func _get_pending_modifier_ids() -> Array[String]:
	var result: Array[String] = []
	var raw_modifier_ids: Array = pending_door_offer.get("modifier_ids", [])
	for modifier_id: String in raw_modifier_ids:
		result.append(modifier_id)
	return result


func _get_pack_difficulty_weights(door_rarity_id: String) -> Array[float]:
	match door_rarity_id:
		"gold": return [0.02, 0.08, 0.20, 0.35, 0.35]
		"purple": return [0.08, 0.22, 0.35, 0.25, 0.10]
		"blue": return [0.25, 0.40, 0.25, 0.08, 0.02]
		_: return [0.70, 0.25, 0.05, 0.0, 0.0]


func _roll_enemy_pack_id(door_rarity_id: String) -> String:
	var weights := _get_pack_difficulty_weights(door_rarity_id)
	var roll := random.randf()
	var cumulative := 0.0
	var selected_difficulty := 1
	for index in range(weights.size()):
		cumulative += weights[index]
		if roll <= cumulative:
			selected_difficulty = index + 1
			break
	var candidates: Array[String] = []
	for pack_id: String in EnemyPackDb.get_offer_pack_ids():
		if int(EnemyPackDb.get_pack_info(pack_id).get("difficulty", 1)) == selected_difficulty:
			candidates.append(pack_id)
	if candidates.is_empty():
		return EnemyPackDb.START_PACK_ID
	return candidates[random.randi_range(0, candidates.size() - 1)]


func _get_pending_enemy_pack_id() -> String:
	var pack_id := String(pending_door_offer.get("enemy_pack_id", ""))
	return _roll_enemy_pack_id("gray") if pack_id.is_empty() else pack_id


func _install_enemy_pack(room: Node2D, pack_id: String) -> void:
	var pack_scenes := EnemyPackDb.get_pack_scenes()
	if not pack_scenes.has(pack_id):
		return
	var pack_scene := pack_scenes[pack_id] as PackedScene
	var health_multiplier := 1.0 + ENEMY_HEALTH_GROWTH_PER_ROOM * rooms_cleared
	var damage_multiplier := 1.0 + ENEMY_DAMAGE_GROWTH_PER_ROOM * rooms_cleared
	room.call("install_enemy_pack", pack_scene, pack_id, health_multiplier, damage_multiplier)


func _apply_room_modifiers(room: Node2D, modifier_ids: Array[String]) -> void:
	var modifiers_container := room.get_node("Modifiers") as Node
	var modifier_scenes := ModifierDb.get_modifier_scenes()
	for modifier_id: String in modifier_ids:
		if not modifier_scenes.has(modifier_id):
			continue
		var modifier_scene := modifier_scenes[modifier_id] as PackedScene
		modifiers_container.add_child(modifier_scene.instantiate())
