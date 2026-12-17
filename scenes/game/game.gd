extends Node2D

const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const ROOM_ORIGIN := Vector2(640, 350)
const ROOM_SCENES := {
	"dark-dangeon": preload("res://scenes/rooms/types/dark-dangeon/dark-dangeon.tscn"),
	"kennel": preload("res://scenes/rooms/types/kennel/kennel.tscn"),
	"fetid_sewers": preload("res://scenes/rooms/types/fetid_sewers/fetid_sewers.tscn"),
}
const ROOM_IDS: Array[String] = ["dark-dangeon", "kennel", "fetid_sewers"]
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

var active_room: Node2D
var enemies_killed := 0
var rooms_cleared := 0
var current_room_number := 1
var pending_door_offer: Dictionary = {}
var random := RandomNumberGenerator.new()
var item_reward_pools: Dictionary = {}
var pending_gold_amount := 0
var pending_reward_ids: Array[String] = []
var current_room_loot_rarity_id := "common"

@onready var player: Player = $Player
@onready var room_container: Node2D = $RoomContainer
@onready var reward_selection: CanvasLayer = $RewardSelection
@onready var room_transition: CanvasLayer = $RoomTransition
@onready var player_health_bar: ProgressBar = $HUD/PlayerHealth/Content/HealthBar
@onready var player_health_label: Label = $HUD/PlayerHealth/Content/HealthText
@onready var potion_label: Label = $HUD/PlayerHealth/Content/PotionText
@onready var room_counter_label: Label = $HUD/RoomCounter/Label
@onready var active_effects_container: HBoxContainer = $HUD/ActiveEffects/Effects
@onready var ability_cooldowns: Control = $HUD/AbilityCooldowns


func _ready() -> void:
	random.randomize()
	item_reward_pools = ItemDb.create_reward_pools()
	active_room = room_container.get_child(0) as Node2D
	player.health_changed.connect(_on_player_health_changed)
	player.inventory_changed.connect(_on_player_inventory_changed)
	player.active_effects_changed.connect(_on_player_active_effects_changed)
	player.died.connect(_on_player_died)
	reward_selection.connect("reward_selected", _on_reward_selected)
	room_transition.connect("continue_requested", _on_transition_continue_requested)
	room_transition.connect("transition_cancelled", _on_transition_cancelled)
	room_transition.connect("item_drop_requested", _on_item_drop_requested)
	room_transition.connect("purchase_requested", _on_purchase_requested)
	room_transition.connect("cheat_offer_changed", _on_cheat_offer_changed)
	room_transition.connect("exit_to_main_menu_requested", _on_exit_to_main_menu_requested)
	_connect_active_room()
	_install_enemy_pack(active_room, EnemyPackDb.START_PACK_ID)
	_configure_active_room_routes()
	_on_player_health_changed(player.current_health, player.max_health)
	_on_player_inventory_changed()
	_update_room_counter()
	_on_player_active_effects_changed(player.get_active_effects())
	_update_ability_cooldowns()


func _process(_delta: float) -> void:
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
	$HUD/Minimap.set_room(active_room, player)
	active_room.connect("room_cleared", _on_room_cleared)
	active_room.connect("chest_opened", _show_reward.bind("СУНДУК ОТКРЫТ"))
	active_room.connect("enemy_defeated", _on_enemy_defeated)
	active_room.connect("exit_entered", _on_room_exit_entered)


func _on_player_health_changed(current_health: float, maximum_health: float) -> void:
	player_health_bar.max_value = maximum_health
	player_health_bar.value = current_health
	player_health_label.text = "%d / %d" % [roundi(current_health), roundi(maximum_health)]


func _on_player_inventory_changed() -> void:
	potion_label.text = "Зелья лечения: %d" % player.get_item_count("healing_potion")


func _on_player_died() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_exit_to_main_menu_requested() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_transition_cancelled() -> void:
	pending_door_offer.clear()
	for room_exit: Node in active_room.call("get_room_exits"):
		room_exit.call("reset_transition_request")


func _on_enemy_defeated() -> void:
	enemies_killed += 1


func _on_room_cleared() -> void:
	rooms_cleared += 1
	player.clear_room_consumable_effects()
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


func _on_room_exit_entered(door_offer: Dictionary) -> void:
	pending_door_offer = door_offer.duplicate(true)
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
	if source_kind == "backpack" and target_kind == "absorb":
		var removed := player.absorb_set(int(source_key), String(target_key))
		for id: String in removed:
			_restore_equipment_reward(id)
		changed = not removed.is_empty()
	elif source_kind == "backpack" and target_kind == "equipment":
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
		var sale: Dictionary = player.sell_backpack_item(int(source_key)) if source_kind == "backpack" else player.sell_equipped_item(String(source_key))
		changed = not sale.is_empty()
		if changed:
			_restore_equipment_reward(String(sale.get("item_id", "")))

	room_transition.call("update_inventory", player.get_inventory_state())
	room_transition.call("update_character_stats", player.get_character_stats())
	room_transition.call("show_inventory_message", "ДЕЙСТВИЕ ВЫПОЛНЕНО" if changed else "ДЕЙСТВИЕ НЕДОСТУПНО")


func _on_purchase_requested(item_id: String) -> void:
	if item_id == "backpack_expansion":
		var expanded := player.buy_backpack_expansion()
		room_transition.call("update_inventory", player.get_inventory_state())
		room_transition.call("show_inventory_message", "РЮКЗАК РАСШИРЕН" if expanded else "НЕДОСТАТОЧНО ЗОЛОТА")
		return
	var changed := item_id == "upgrade_tools" and player.buy_upgrade_tools()
	room_transition.call("update_inventory", player.get_inventory_state())
	room_transition.call("update_character_stats", player.get_character_stats())
	room_transition.call("show_inventory_message", "ИНСТРУМЕНТЫ КУПЛЕНЫ" if changed else "НЕДОСТАТОЧНО ЗОЛОТА ИЛИ НЕТ МЕСТА")


func _restore_equipment_reward(item_id: String) -> void:
	var item := ItemDb.get_item(item_id)
	if item.get("set_id") == "worn" or String(item.get("type", "")) != "equipment":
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
	_change_room(destination_room_id)


func _change_room(room_id: String) -> void:
	if not ROOM_SCENES.has(room_id):
		return

	room_container.remove_child(active_room)
	active_room.queue_free()
	var room_scene := ROOM_SCENES[room_id] as PackedScene
	active_room = room_scene.instantiate() as Node2D
	current_room_loot_rarity_id = String(pending_door_offer.get(
		"loot_rarity_id",
		DOOR_TO_ITEM_RARITY.get(String(pending_door_offer.get("rarity_id", "gray")), "common")
	))
	active_room.loot_rarity_id = current_room_loot_rarity_id
	room_container.add_child(active_room)
	active_room.position = ROOM_ORIGIN
	_connect_active_room()
	_install_enemy_pack(active_room, _get_pending_enemy_pack_id())
	_apply_room_modifiers(active_room, _get_pending_modifier_ids())
	_configure_active_room_routes()

	var spawn_position: Vector2 = active_room.get("player_spawn_position")
	player.global_position = active_room.global_position + spawn_position
	player.velocity = Vector2.ZERO
	current_room_number += 1
	_update_room_counter()


func _update_room_counter() -> void:
	room_counter_label.text = "КОМНАТА %d" % current_room_number


func _get_room_pack_count(room_id: String) -> int:
	# Read the root override without instantiating the destination and its contents.
	var state := (ROOM_SCENES[room_id] as PackedScene).get_state()
	for index in range(state.get_node_property_count(0)):
		if state.get_node_property_name(0, index) == &"enemy_pack_count":
			return maxi(1, int(state.get_node_property_value(0, index)))
	return 1


func _configure_active_room_routes() -> void:
	var next_room_id := ROOM_IDS[random.randi_range(0, ROOM_IDS.size() - 1)]
	var pack_count := _get_room_pack_count(next_room_id)
	var exits: Array = active_room.call("get_room_exits")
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
