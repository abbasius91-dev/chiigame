class_name RoomTransition
extends CanvasLayer

signal continue_requested(destination_room_id: String)
signal exit_to_main_menu_requested
signal transition_cancelled
signal item_drop_requested(source_kind: String, source_key: Variant, target_kind: String, target_key: Variant)
signal purchase_requested(item_id: String)
signal cheat_offer_changed(door_offer: Dictionary)

const ItemDb := preload("res://scenes/items/item_database.gd")
const EnemyPackDb := preload("res://scenes/enemy_packs/enemy_pack_catalog.gd")
const ModifierDb := preload("res://scenes/modifiers/modifier_catalog.gd")
const RARITY_NAMES := {"gray": "СЕРАЯ", "blue": "СИНЯЯ", "purple": "ФИОЛЕТОВАЯ", "gold": "ЗОЛОТАЯ"}
const DOOR_RARITY_IDS: Array[String] = ["gray", "blue", "purple", "gold"]
const LOOT_RARITY_NAMES := {"common": "ОБЫЧНЫЙ", "quality": "КАЧЕСТВЕННЫЙ", "rare": "РЕДКИЙ", "epic": "ЭПИЧЕСКИЙ"}
const Inventory := preload("res://scenes/ui/components/inventory/inventory.gd")

var destination_room_id := ""
var current_door_offer: Dictionary = {}
var cheat_pack_ids: Array[String] = []
var cheat_modifier_ids: Array[String] = []

@onready var overlay: Control = $Overlay
@onready var enemies_value: Label = %EnemiesValue
@onready var rooms_value: Label = %RoomsValue
@onready var door_choice: RichTextLabel = %DoorChoice
@onready var character_stats_grid: GridContainer = %CharacterStats
@onready var inventory: Inventory = %InventoryPanelFrame
@onready var cheat_room_rarity: OptionButton = %RoomRarity
@onready var cheat_enemy_pack: OptionButton = %EnemyPack
@onready var cheat_modifiers: MenuButton = %Modifiers
@onready var cheat_loot_rarity: OptionButton = %LootRarity


func _ready() -> void:
	_setup_cheat_controls()
	%Settings.toggled.connect(_toggle_settings)
	%PortalStone.toggled.connect(_toggle_portal)
	%PortalStone.icon = preload("res://assets/portal_stone.svg")
	%PortalStone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	inventory.consumable_target = %ConsumableTarget
	inventory.item_drop_requested.connect(item_drop_requested.emit)
	inventory.purchase_requested.connect(purchase_requested.emit)
	overlay.hide()


func setup_crafting(hero: Player) -> void:
	%Crafting.player = hero
	%Crafting.make_slot = inventory.create_item_button
	%Crafting.changed.connect(_refresh_crafting)
	%Crafting.message_requested.connect(inventory.show_inventory_message)
	%CraftTab.toggled.connect(_toggle_crafting)


func _refresh_crafting() -> void:
	inventory.update_inventory(%Crafting.display_inventory())
	var hint := "Перетащите материалы из рюкзака на круг.\nНажмите на заполненную ячейку, чтобы вернуть предмет."
	if %Crafting.output >= 0:
		hint = "При закрытии вкладки готовый предмет\nавтоматически попадёт в рюкзак."
	elif %Crafting.recipe.is_empty() or %Crafting.choosing:
		hint = "Выберите изученный рецепт в центре круга.\nНовые свитки можно найти у врагов."
	inventory.show_inventory_message(hint)


func _toggle_crafting(enabled: bool) -> void:
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	%NextRoomFrame.visible = not enabled
	%DetailsFrame.visible = not enabled
	%Crafting.visible = enabled
	%CraftTab.text = "К КОМНАТЕ" if enabled else "КРАФТ"
	%PortalStone.visible = not enabled and not destination_room_id.is_empty() and not current_door_offer.get("portal_rooms", {}).is_empty()
	%Continue.visible = not enabled and not %PortalRooms.visible
	inventory.crafting = enabled
	inventory.interaction = %Crafting if enabled else null
	inventory.get_node("InventoryPanel/Market").visible = not enabled
	inventory.get_node("%ExpandBackpack").disabled = enabled
	if enabled:
		%Crafting.refresh()
	else:
		%Crafting.finish()
		inventory.update_inventory(%Crafting.player.get_inventory_state())


func _toggle_settings(enabled: bool) -> void:
	%RoomInfo.visible = not enabled
	%CheatPanel.visible = enabled
	%Settings.text = "К описанию комнаты" if enabled else "Читы · Настройка комнаты"


func _toggle_portal(enabled: bool) -> void:
	var normal := not enabled
	var visited := current_door_offer.has("visited_destination")
	%Settings.button_pressed = false
	%Settings.visible = normal and not visited
	%RoomInfo.visible = normal and not visited
	%VisitedRoom.visible = normal and visited
	%Continue.visible = normal
	%PortalRooms.visible = enabled
	%NextRoomTitle.text = "СЛЕДУЮЩАЯ КОМНАТА" if normal else "ПОРТАЛЬНЫЙ КАМЕНЬ"
	%PortalStone.text = "К ВЫБОРУ ДВЕРИ" if enabled else "ПОРТАЛЬНЫЙ КАМЕНЬ"


func _setup_portal() -> void:
	%CollapseNotice.visible = current_door_offer.get("collapsed", false)
	var rooms: Dictionary = current_door_offer.get("portal_rooms", {})
	_clear_container(%PortalRooms)
	for id: String in rooms:
		var button := Button.new()
		button.text = rooms[id]
		button.custom_minimum_size.y = 48
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, %PortalStone.get_theme_stylebox(state))
		button.pressed.connect(_travel.bind(id))
		%PortalRooms.add_child(button)
	var exhausted := destination_room_id.is_empty()
	%PortalStone.visible = not rooms.is_empty() and not exhausted
	%PortalStone.set_pressed_no_signal(exhausted)
	_toggle_portal(exhausted)


func _setup_cheat_controls() -> void:
	for rarity_id: String in DOOR_RARITY_IDS:
		cheat_room_rarity.add_item(String(RARITY_NAMES[rarity_id]))
		cheat_room_rarity.set_item_metadata(cheat_room_rarity.item_count - 1, rarity_id)
	for rarity_id: String in ItemDb.RARITY_IDS:
		cheat_loot_rarity.add_item(String(LOOT_RARITY_NAMES[rarity_id]))
		cheat_loot_rarity.set_item_metadata(cheat_loot_rarity.item_count - 1, rarity_id)
	cheat_pack_ids.assign(EnemyPackDb.get_pack_scenes().keys())
	cheat_pack_ids.sort()
	for pack_id: String in cheat_pack_ids:
		var info := EnemyPackDb.get_pack_info(pack_id)
		cheat_enemy_pack.add_item("%s  ★%d" % [info.get("name", pack_id), info.get("difficulty", 1)])
		cheat_enemy_pack.set_item_metadata(cheat_enemy_pack.item_count - 1, pack_id)
	cheat_modifier_ids.assign(ModifierDb.get_modifier_scenes().keys())
	cheat_modifier_ids.sort_custom(func(a: String, b: String) -> bool:
		return String(ModifierDb.get_modifier_info(a).get("name", a)) < String(ModifierDb.get_modifier_info(b).get("name", b))
	)
	var popup := cheat_modifiers.get_popup()
	popup.hide_on_checkable_item_selection = false
	for modifier_id: String in cheat_modifier_ids:
		popup.add_check_item(String(ModifierDb.get_modifier_info(modifier_id).get("name", modifier_id)))
	cheat_room_rarity.item_selected.connect(_on_cheat_room_rarity_selected)
	cheat_enemy_pack.item_selected.connect(_on_cheat_enemy_pack_selected)
	cheat_loot_rarity.item_selected.connect(_on_cheat_loot_rarity_selected)
	popup.index_pressed.connect(_on_cheat_modifier_pressed)


func show_transition(
	door_offer: Dictionary,
	enemies_killed: int,
	rooms_cleared: int,
	inventory_state: Dictionary,
	character_stats: Dictionary
) -> void:
	current_door_offer = door_offer.duplicate(true)
	if not current_door_offer.has("loot_rarity_id"):
		current_door_offer["loot_rarity_id"] = {"gray": "common", "blue": "quality", "purple": "rare", "gold": "epic"}.get(
			String(current_door_offer.get("rarity_id", "gray")), "common"
		)
	destination_room_id = String(door_offer.get("destination_room_id", ""))
	_setup_portal()
	%CraftTab.visible = %Crafting.player != null and %Crafting.player.has_crafting_kit
	$Overlay/Center.scroll_vertical = 0
	enemies_value.text = str(enemies_killed)
	rooms_value.text = str(rooms_cleared)
	if current_door_offer.has("visited_destination"):
		%VisitedName.text = current_door_offer.visited_destination
	elif not destination_room_id.is_empty():
		_sync_cheat_controls()
		_update_door_choice(current_door_offer)
	update_inventory(inventory_state)
	update_character_stats(character_stats)
	overlay.show()
	get_tree().paused = true


func _sync_cheat_controls() -> void:
	_select_option_by_metadata(cheat_room_rarity, String(current_door_offer.get("rarity_id", "gray")))
	_select_option_by_metadata(cheat_enemy_pack, String(current_door_offer.get("enemy_pack_id", "")))
	_select_option_by_metadata(cheat_loot_rarity, String(current_door_offer.get("loot_rarity_id", "common")))
	var selected_modifiers: Array = current_door_offer.get("modifier_ids", [])
	var popup := cheat_modifiers.get_popup()
	for index: int in cheat_modifier_ids.size():
		popup.set_item_checked(index, cheat_modifier_ids[index] in selected_modifiers)
	_update_modifier_button_text()


func _select_option_by_metadata(option: OptionButton, value: String) -> void:
	for index: int in option.item_count:
		if String(option.get_item_metadata(index)) == value:
			option.select(index)
			return


func _on_cheat_room_rarity_selected(index: int) -> void:
	current_door_offer["rarity_id"] = String(cheat_room_rarity.get_item_metadata(index))
	_emit_cheat_offer()


func _on_cheat_enemy_pack_selected(index: int) -> void:
	var pack_id := String(cheat_enemy_pack.get_item_metadata(index))
	current_door_offer["enemy_pack_id"] = pack_id
	current_door_offer["difficulty_stars"] = int(EnemyPackDb.get_pack_info(pack_id).get("difficulty", 1))
	_emit_cheat_offer()


func _on_cheat_loot_rarity_selected(index: int) -> void:
	current_door_offer["loot_rarity_id"] = String(cheat_loot_rarity.get_item_metadata(index))
	_emit_cheat_offer()


func _on_cheat_modifier_pressed(index: int) -> void:
	var popup := cheat_modifiers.get_popup()
	popup.set_item_checked(index, not popup.is_item_checked(index))
	var selected: Array[String] = []
	for modifier_index: int in cheat_modifier_ids.size():
		if popup.is_item_checked(modifier_index):
			selected.append(cheat_modifier_ids[modifier_index])
	current_door_offer["modifier_ids"] = selected
	_update_modifier_button_text()
	_emit_cheat_offer()


func _update_modifier_button_text() -> void:
	var amount := (current_door_offer.get("modifier_ids", []) as Array).size()
	cheat_modifiers.text = "НЕТ" if amount == 0 else "ВЫБРАНО: %d" % amount


func _emit_cheat_offer() -> void:
	_update_door_choice(current_door_offer)
	cheat_offer_changed.emit(current_door_offer.duplicate(true))


func _update_door_choice(door_offer: Dictionary) -> void:
	var rarity_id := String(door_offer.get("rarity_id", "gray"))
	var enemy_pack_id := String(door_offer.get("enemy_pack_id", ""))
	var enemy_pack_name := EnemyPackDb.get_pack_display_name(enemy_pack_id, int(door_offer.get("enemy_pack_count", 1)))
	var stars := "★".repeat(int(door_offer.get("difficulty_stars", 1)))
	var entries: Array[String] = []
	var raw_modifier_ids: Array = door_offer.get("modifier_ids", [])
	for modifier_id: String in raw_modifier_ids:
		var info := ModifierDb.get_modifier_info(modifier_id)
		var entry := String(info.get("name", modifier_id))
		var description := String(info.get("description", ""))
		if not description.is_empty():
			entry += "\n[font_size=14][color=#c8bca9]%s[/color][/font_size]" % description
		entries.append(entry)
	%PackName.text = enemy_pack_name
	%Stars.text = stars
	%Rarity.text = RARITY_NAMES.get(rarity_id, rarity_id)
	var colors := {"blue": Color("78b7ff"), "purple": Color("c499ff"), "gold": Color("ffcf61")}
	%Rarity.add_theme_color_override("font_color", colors.get(rarity_id, Color("d3d4db")))
	var loot := String(door_offer.get("loot_rarity_id", "common"))
	%Loot.text = LOOT_RARITY_NAMES.get(loot, loot)
	%Loot.add_theme_color_override("font_color", Inventory.ITEM_RARITY_COLORS.get(loot, Color.WHITE).lightened(0.32))
	door_choice.text = "Без модификаторов" if entries.is_empty() else "\n\n".join(entries)
	(door_choice.get_parent() as ScrollContainer).scroll_vertical = 0


func update_inventory(state: Dictionary) -> void:
	inventory.update_inventory(state)


func show_inventory_message(message: String) -> void:
	inventory.show_inventory_message(message)


func update_character_stats(stats: Dictionary) -> void:
	inventory.update_character_stats(stats)
	_clear_container(character_stats_grid)
	var hp := roundi(float(stats.get("current_health", 0.0)))
	var maximum := roundi(float(stats.get("max_health", 0.0)))
	%Health.max_value = maxi(1, maximum)
	%Health.value = hp
	%HealthValue.text = "%d / %d" % [hp, maximum]
	_add_stat("Автоатака", _number(stats, "auto_attack_damage"))
	_add_stat("Активная атака", _number(stats, "active_attack_damage"))
	var active_mode := String(stats.get("active_attack_mode", "melee"))
	_add_stat("Тип атаки", "Снаряд" if active_mode == "projectile" else "Контактный")
	character_stats_grid.add_theme_constant_override("v_separation", 5 if active_mode == "projectile" else 9)
	if active_mode == "projectile":
		_add_stat("Урон снаряда", _number(stats, "active_attack_projectile_damage"))
		_add_stat("Дальность снаряда", _number(stats, "active_attack_projectile_range"))
	_add_stat("Скорость", _number(stats, "move_speed"))
	_add_stat("Скорость рывка", _number(stats, "dash_speed"))
	_add_stat("Шанс уклонения", "%d%%" % roundi(float(stats.get("dodge_chance", 0.0)) * 100.0))
	_add_stat("Сопротивление холоду", "%d%%" % roundi(float(stats.get("frost_resistance", 0.0)) * 100.0))
	_add_stat("Сопротивление огню", "%d%%" % roundi(float(stats.get("fire_resistance", 0.0)) * 100.0))
	_add_stat("Снижение урона", "%d%%" % roundi(float(stats.get("incoming_damage_reduction", 0.0)) * 100.0))
	var active_sets: Array = stats.get("active_sets", [])
	if not active_sets.is_empty():
		var set_names: Array[String] = []
		for set_id: String in active_sets:
			set_names.append(String(ItemDb.SET_NAMES.get(set_id, set_id)))
		_add_stat("Активные сеты", ", ".join(set_names))


func _clear_container(container: Control) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _add_stat(title: String, value: String) -> void:
	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 15)
	title_label.add_theme_color_override("font_color", Color(0.72, 0.72, 0.69))
	character_stats_grid.add_child(title_label)
	var value_label := Label.new()
	value_label.text = value
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value_label.add_theme_font_size_override("font_size", 15)
	value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
	character_stats_grid.add_child(value_label)


func _number(stats: Dictionary, key: String) -> String:
	var value := float(stats.get(key, 0.0))
	return str(roundi(value)) if is_equal_approx(value, float(roundi(value))) else "%.2f" % value


func _on_continue_pressed() -> void:
	if %Continue.visible:
		_travel(destination_room_id)


func _travel(room_id: String) -> void:
	%CraftTab.button_pressed = false
	overlay.hide()
	get_tree().paused = false
	continue_requested.emit(room_id)


func _on_cancel_pressed() -> void:
	%CraftTab.button_pressed = false
	overlay.hide()
	get_tree().paused = false
	destination_room_id = ""
	transition_cancelled.emit()


func _on_exit_to_menu_pressed() -> void:
	%CraftTab.button_pressed = false
	overlay.hide()
	get_tree().paused = false
	exit_to_main_menu_requested.emit()
