class_name RoomTransition
extends CanvasLayer

signal continue_requested(destination_room_id: String)
signal exit_to_main_menu_requested
signal transition_cancelled
signal item_drop_requested(source_kind: String, source_key: Variant, target_kind: String, target_key: Variant)
signal purchase_requested(item_id: String)
signal cheat_offer_changed(door_offer: Dictionary)

const ItemIcons := preload("res://scenes/ui/item_icons.gd")
const ItemDb := preload("res://scenes/items/item_database.gd")
const DragSlot := preload("res://scenes/ui/inventory_drag_slot.gd")
const EnemyPackDb := preload("res://scenes/enemy_packs/enemy_pack_catalog.gd")
const ModifierDb := preload("res://scenes/modifiers/modifier_catalog.gd")
const EQUIPMENT_SLOTS: Array[String] = [
	"head", "necklace", "auto_attack", "chest", "active_attack", "hands", "legs", "ring_left", "ring_right"
]
const RARITY_NAMES := {"gray": "СЕРАЯ", "blue": "СИНЯЯ", "purple": "ФИОЛЕТОВАЯ", "gold": "ЗОЛОТАЯ"}
const DOOR_RARITY_IDS: Array[String] = ["gray", "blue", "purple", "gold"]
const LOOT_RARITY_NAMES := {"common": "ОБЫЧНЫЙ", "quality": "КАЧЕСТВЕННЫЙ", "rare": "РЕДКИЙ", "epic": "ЭПИЧЕСКИЙ"}
const ITEM_RARITY_COLORS := {
	"common": Color(0.58, 0.61, 0.64),
	"quality": Color(0.22, 0.52, 0.95),
	"rare": Color(0.64, 0.28, 0.9),
	"epic": Color(0.95, 0.68, 0.16),
}
const TOOLTIP_GRAY := Color(0.7, 0.71, 0.72)
const TOOLTIP_GREEN := Color(0.35, 0.9, 0.42)

const GLYPHS := preload("res://assets/ui/transition/glyphs.png")
const SLOT_ICONS := {
	"head": 0, "chest": 1, "legs": 2, "hands": 3,
	"auto_attack": 5, "active_attack": 18, "ring": 7, "ring_left": 7, "ring_right": 7, "necklace": 8,
}
const SLOT_RECTS := {
	"auto_attack": Rect2(9, 10, 79, 133), "active_attack": Rect2(328, 10, 79, 133),
	"necklace": Rect2(264, 43, 50, 62),
	"head": Rect2(174, 7, 68, 57), "chest": Rect2(165, 70, 86, 83),
	"hands": Rect2(16, 152, 70, 63), "legs": Rect2(330, 152, 70, 63),
	"ring_left": Rect2(119, 165, 52, 52), "ring_right": Rect2(245, 165, 52, 52),
}

var destination_room_id := ""
var current_inventory_state: Dictionary = {}
var current_character_stats: Dictionary = {}
var current_door_offer: Dictionary = {}
var cheat_pack_ids: Array[String] = []
var cheat_modifier_ids: Array[String] = []

@onready var overlay: Control = $Overlay
@onready var enemies_value: Label = %EnemiesValue
@onready var rooms_value: Label = %RoomsValue
@onready var door_choice: RichTextLabel = %DoorChoice
@onready var character_stats_grid: GridContainer = %CharacterStats
@onready var equipment_grid: Control = %EquipmentGrid
@onready var backpack_grid: GridContainer = %BackpackGrid
@onready var item_description: Label = %ItemDescription
@onready var consumable_target: Button = %ConsumableTarget
@onready var gold_value: Label = %GoldValue
@onready var sell_target: Button = %SellTarget
@onready var cheat_room_rarity: OptionButton = %RoomRarity
@onready var cheat_enemy_pack: OptionButton = %EnemyPack
@onready var cheat_modifiers: MenuButton = %Modifiers
@onready var cheat_loot_rarity: OptionButton = %LootRarity


func _ready() -> void:
	_setup_cheat_controls()
	%Settings.toggled.connect(_toggle_settings)
	%SellTarget.tooltip_text = "Перетащите предмет сюда, чтобы продать"
	%BuyTools.tooltip_text = "Купить инструменты для улучшения снаряжения"
	%BuyTools.text = "Инструменты · %d" % ItemDb.UPGRADE_TOOLS_PRICE
	overlay.hide()


func _toggle_settings(enabled: bool) -> void:
	%RoomInfo.visible = not enabled
	%CheatPanel.visible = enabled
	%Settings.text = "К описанию комнаты" if enabled else "Читы · Настройка комнаты"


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
	%Settings.button_pressed = false
	$Overlay/Center.scroll_vertical = 0
	enemies_value.text = str(enemies_killed)
	rooms_value.text = str(rooms_cleared)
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
	%Loot.add_theme_color_override("font_color", ITEM_RARITY_COLORS.get(loot, Color.WHITE).lightened(0.32))
	door_choice.text = "Без модификаторов" if entries.is_empty() else "\n\n".join(entries)
	(door_choice.get_parent() as ScrollContainer).scroll_vertical = 0


func update_inventory(inventory_state: Dictionary) -> void:
	current_inventory_state = inventory_state.duplicate(true)
	_clear_container(equipment_grid)
	_clear_container(backpack_grid)
	var equipped: Dictionary = inventory_state.get("equipment", {})
	var backpack: Array = inventory_state.get("backpack", [])
	var capacity := int(inventory_state.get("capacity", ItemDb.BACKPACK_CAPACITY))

	for slot: String in EQUIPMENT_SLOTS:
		var item_instance: Variant = equipped.get(slot, "")
		var button := _create_item_button(item_instance, String(ItemDb.SLOT_NAMES.get(slot, slot)), "equipment", slot)
		equipment_grid.add_child(button)

	var occupied := 0
	for index in range(capacity):
		var item_instance: Variant = backpack[index] if index < backpack.size() else ""
		if not _item_instance_id(item_instance).is_empty():
			occupied += 1
		var button := _create_item_button(item_instance, "", "backpack", index)
		backpack_grid.add_child(button)
	consumable_target.set("item_instance", "")
	consumable_target.call("setup", self, "stats", "character", "")
	%BackpackTitle.text = "РЮКЗАК    %d / %d" % [occupied, capacity]
	var price: float = inventory_state.get("expansion_price", ItemDb.BACKPACK_EXPANSION_BASE_PRICE)
	%ExpandBackpack.text = "Увеличить инвентарь (+%d) · %.0f зол." % [ItemDb.BACKPACK_EXPANSION_SLOTS, price]
	gold_value.text = "Золото    %d" % int(inventory_state.get("gold", 0))
	sell_target.set("item_instance", "")
	sell_target.call("setup", self, "sell", "shop", "")
	item_description.text = "Щелчок по предмету — надеть, снять или применить.\nДля продажи перетащите его на кнопку."


func _glyph(index: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = GLYPHS
	texture.region = Rect2(index % 6 * 16, index / 6 * 16, 16, 16)
	texture.filter_clip = true
	return texture


func _create_item_button(item_instance: Variant, empty_text: String, slot_kind: String, slot_key: Variant) -> Button:
	var button := DragSlot.new()
	button.setup(self, slot_kind, slot_key, item_instance)
	var item_id := _item_instance_id(item_instance)
	var equipped := slot_kind == "equipment"
	var side := 32
	if equipped:
		var rect: Rect2 = SLOT_RECTS[slot_key]
		button.name = String(slot_key)
		button.position = rect.position + Vector2(2, 0)
		button.size = rect.size
		side = 64 if rect.size.x >= 78 else (48 if rect.size.x >= 60 else 32)
		button.tooltip_text = "Активная атака · Лук, оружие ближнего боя или щит" if slot_key == "active_attack" else empty_text
	else:
		button.custom_minimum_size = Vector2(41, 41)
	var icon_id: int = SLOT_ICONS.get(slot_key, -1)
	if not item_id.is_empty():
		var item := ItemDb.get_item(item_id)
		button.tooltip_text = String(item.get("name", item_id))
		if item_id == "soul_stone" and item_instance.has("souls"):
			button.tooltip_text = ItemDb.SOUL_NAMES[item_instance.souls[0].set_id]
		button.pressed.connect(_use_slot.bind(slot_kind, slot_key, item))
	var show_choices: bool = equipped and slot_key == "active_attack" and item_id.is_empty()
	if show_choices:
		side = 48
	if not item_id.is_empty() or icon_id >= 0:
		var glyph := TextureRect.new()
		glyph.name = "Glyph"
		glyph.texture = _glyph(icon_id) if item_id.is_empty() else ItemIcons.get_icon(item_id)
		glyph.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.custom_minimum_size = Vector2(side, side)
		glyph.size = glyph.custom_minimum_size
		glyph.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
		if item_id.is_empty():
			glyph.modulate = Color(0.72, 0.72, 0.76, 0.69)
		button.add_child(glyph)
		if show_choices:
			glyph.set_anchors_preset(Control.PRESET_TOP_LEFT)
			glyph.position = Vector2(15, 6)
			var dagger := glyph.duplicate() as TextureRect
			dagger.name = "Dagger"
			dagger.texture = _glyph(6)
			button.add_child(dagger)
			dagger.position = Vector2(15, 79)
			var alternative := Label.new()
			alternative.text = "или"
			alternative.mouse_filter = Control.MOUSE_FILTER_IGNORE
			alternative.add_theme_font_size_override("font_size", 12)
			alternative.modulate = Color("ab987e")
			button.add_child(alternative)
			alternative.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			alternative.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			alternative.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if item_instance is Dictionary and item_instance.has("souls"):
		var mark := Label.new()
		mark.text = "◆"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.add_theme_color_override("font_color", Color("df99ff"))
		mark.add_theme_constant_override("outline_size", 4)
		button.add_child(mark)
	var level := _item_upgrade_level(item_instance)
	if level > 0:
		var badge := Label.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.text = "+%d" % level
		badge.add_theme_font_size_override("font_size", 13)
		badge.add_theme_color_override("font_color", Color("ffd47e"))
		badge.add_theme_constant_override("outline_size", 5)
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		button.add_child(badge)
	set_slot_drop_highlight(button, false)
	return button


func _use_slot(kind: String, key: Variant, item: Dictionary) -> void:
	var bag: Array = current_inventory_state.get("backpack", [])
	if kind == "equipment":
		for i in bag.size():
			if _item_instance_id(bag[i]).is_empty():
				item_drop_requested.emit(kind, key, "backpack", i)
				return
		show_inventory_message("В рюкзаке нет места")
	elif item.get("type") == "consumable":
		var data := {"source_kind": kind, "source_key": key, "item_instance": bag[key]}
		if can_accept_item_drop(data, "stats", "character"):
			handle_item_drop(data, "stats", "character")
		else:
			show_inventory_message("Сейчас этот предмет применить нельзя")
	elif item.get("id") == "soul_stone":
		if bag[key].has("souls"):
			show_inventory_message("Перетащите камень на снаряжение без камня")
		else:
			_offer_absorption(key)
	elif item.get("id") == "upgrade_tools":
		show_inventory_message("Перетащите инструменты на надетый предмет")
	else:
		var slot := String(item.get("slot", ""))
		if slot == "ring":
			var worn: Dictionary = current_inventory_state.get("equipment", {})
			slot = "ring_left" if _item_instance_id(worn.get("ring_left", "")).is_empty() else "ring_right"
		item_drop_requested.emit(kind, key, "equipment", slot)


func _offer_absorption(index: int) -> void:
	var worn: Dictionary = current_inventory_state.equipment
	var groups := ItemDb.absorbable_sets(worn)
	if groups.is_empty():
		show_inventory_message("Нужен полный надетый сет со всеми частями +5")
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = "Поглотить сет?"
	dialog.ok_button_text = "Поглотить"
	dialog.cancel_button_text = "Отмена"
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	var content := VBoxContainer.new()
	var choice := OptionButton.new()
	var details := Label.new()
	content.add_child(choice)
	content.add_child(details)
	dialog.add_child(content)
	add_child(dialog)
	var ids := groups.keys()
	for id: String in ids:
		choice.add_item(ItemDb.SET_NAMES[id])
	var preview := func(selected: int) -> void:
		var id: String = ids[selected]
		var lines := PackedStringArray(["Эти вещи исчезнут безвозвратно:"])
		for slot: String in groups[id]:
			lines.append("• " + ItemDb.get_item(worn[slot].id).name + " +5")
		lines.append("\nВсе бонусы перейдут в «%s»." % ItemDb.SOUL_NAMES[id])
		details.text = "\n".join(lines)
	choice.item_selected.connect(preview)
	preview.call(0)
	dialog.confirmed.connect(func() -> void:
		item_drop_requested.emit("backpack", index, "absorb", ids[choice.selected])
	)
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			dialog.queue_free()
	)
	dialog.popup_centered()


func create_item_tooltip(item_id: String, instance: Variant = "") -> Control:
	var item := ItemDb.get_item(item_id)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.05, 0.06, 0.98)
	style.border_color = ITEM_RARITY_COLORS.get(String(item.get("rarity", "common")), ITEM_RARITY_COLORS["common"])
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(16.0)
	panel.add_theme_stylebox_override("panel", style)
	var description := RichTextLabel.new()
	description.bbcode_enabled = true
	description.fit_content = true
	description.scroll_active = false
	description.custom_minimum_size = Vector2(428, 0)
	description.add_theme_font_size_override("normal_font_size", 16)
	description.add_theme_font_size_override("bold_font_size", 18)
	if item_id == "soul_stone" and instance is Dictionary and instance.has("souls"):
		item.name = ItemDb.SOUL_NAMES[instance.souls[0].set_id]
		item.description = "Перетащите на снаряжение. Камень исчезнет и передаст все бонусы. Один камень на предмет."
	description.text = _build_item_tooltip_text(item)
	if instance is Dictionary:
		for soul: Dictionary in instance.get("souls", []):
			var names := PackedStringArray()
			for id: String in soul.ids:
				names.append(ItemDb.get_item(id).name + " +5")
			if item.name != ItemDb.SOUL_NAMES[soul.set_id]:
				description.text += "\n[color=#df99ff]%s[/color]" % ItemDb.SOUL_NAMES[soul.set_id]
			description.text += "\n%s\n%s" % [", ".join(names), ItemDb.get_set_bonus_text(soul.set_id)]
	var price := ItemDb.get_sell_price(instance if instance is Dictionary else item_id)
	description.text += "\n[color=#edc78c]Цена продажи  %d золота[/color]" % price
	panel.add_child(description)
	return panel


func _build_item_tooltip_text(item: Dictionary) -> String:
	var rarity_color: Color = ITEM_RARITY_COLORS.get(String(item.get("rarity", "common")), ITEM_RARITY_COLORS["common"])
	var rarity_hex := rarity_color.lightened(0.22).to_html(false)
	var gray_hex := TOOLTIP_GRAY.to_html(false)
	var green_hex := TOOLTIP_GREEN.to_html(false)
	var lines: Array[String] = ["[color=#%s][b]%s[/b][/color]" % [rarity_hex, String(item.get("name", "")).to_upper()]]
	for characteristic: String in ItemDb.get_characteristic_lines(item):
		lines.append("[color=#%s]%s[/color]" % [gray_hex, characteristic])
	var set_id := String(item.get("set_id", ""))
	if set_id.is_empty():
		return "\n".join(lines)
	lines.append("")
	lines.append("[color=#%s]СЕТ: %s[/color]" % [gray_hex, String(ItemDb.SET_NAMES.get(set_id, set_id)).to_upper()])
	var equipped_ids := _get_equipped_item_ids()
	for set_item_id: String in ItemDb.get_set_item_ids(set_id):
		var set_item := ItemDb.get_item(set_item_id)
		var piece_color: String = green_hex if set_item_id in equipped_ids else String(ITEM_RARITY_COLORS.get(
			String(set_item.get("rarity", "common")), ITEM_RARITY_COLORS["common"]
		).lightened(0.22).to_html(false))
		lines.append("[color=#%s]%s[/color]" % [piece_color, String(set_item.get("name", set_item_id)).to_upper()])
	var bonus_color: String = green_hex if set_id in current_character_stats.get("active_sets", []) else gray_hex
	var bonus_text := ItemDb.get_set_bonus_text(set_id)
	if not ItemDb.SET_DEFINITIONS.get(set_id, {}).has("hidden_description"):
		bonus_text = "БОНУС ПОЛНОГО СЕТА: " + bonus_text
	lines.append("[color=#%s]%s[/color]" % [bonus_color, bonus_text])
	return "\n".join(lines)


func _get_equipped_item_ids() -> Array[String]:
	var result: Array[String] = []
	var equipment: Dictionary = current_inventory_state.get("equipment", {})
	for item_instance: Variant in equipment.values():
		var item_id := String(item_instance.get("id", "")) if item_instance is Dictionary else String(item_instance)
		if not item_id.is_empty():
			result.append(item_id)
	return result


func can_accept_item_drop(data: Dictionary, target_kind: String, target_key: Variant) -> bool:
	var source_kind := String(data.get("source_kind", ""))
	var source_key: Variant = data.get("source_key")
	var item_instance: Variant = data.get("item_instance", "")
	var item_id := _item_instance_id(item_instance)
	var item := ItemDb.get_item(item_id)
	if item.is_empty():
		return false

	if source_kind == "backpack" and item_id == "soul_stone" and item_instance.has("souls"):
		if target_kind == "equipment":
			return ItemDb.can_enchant(current_inventory_state.equipment.get(target_key))
		if target_kind == "backpack":
			var target: Dictionary = current_inventory_state.backpack[target_key]
			if ItemDb.get_item(_item_instance_id(target)).get("type") == "equipment":
				return ItemDb.can_enchant(target)

	if target_kind == "equipment":
		var target_slot := String(target_key)
		if item_id == "upgrade_tools":
			if source_kind != "backpack":
				return false
			var equipped: Dictionary = current_inventory_state.get("equipment", {})
			var equipped_item: Variant = equipped.get(target_slot, "")
			return ItemDb.can_upgrade(_item_instance_id(equipped_item), _item_upgrade_level(equipped_item))
		if String(item.get("type", "")) != "equipment" or source_kind != "backpack":
			return false
		var intended_slot := String(item.get("slot", ""))
		return target_slot in ["ring_left", "ring_right"] if intended_slot == "ring" else intended_slot == target_slot

	if target_kind == "backpack":
		if source_kind == "backpack":
			return int(source_key) != int(target_key)
		if source_kind == "equipment":
			var backpack: Array = current_inventory_state.get("backpack", [])
			return _item_instance_id(backpack[int(target_key)]).is_empty()

	if target_kind == "stats" and source_kind == "backpack":
		if String(item.get("type", "")) != "consumable":
			return false
		var active_effects: Dictionary = current_inventory_state.get("active_effects", {})
		if active_effects.has(item_id):
			return false
		if item_id == "healing_potion":
			return float(current_character_stats.get("current_health", 0.0)) < float(current_character_stats.get("max_health", 0.0))
		return true
	if target_kind == "sell":
		return source_kind in ["backpack", "equipment"]
	return false


func handle_item_drop(data: Dictionary, target_kind: String, target_key: Variant) -> void:
	item_drop_requested.emit(
		String(data.get("source_kind", "")),
		data.get("source_key"),
		target_kind,
		target_key
	)


func set_slot_drop_highlight(slot: Button, enabled: bool) -> void:
	if enabled:
		var green := Color(0.25, 0.95, 0.38)
		slot.add_theme_stylebox_override("normal", _create_item_slot_style(green, 0.16, 4))
		slot.add_theme_stylebox_override("hover", _create_item_slot_style(green, 0.24, 4))
		return
	var item_instance: Variant = slot.get("item_instance")
	var item_id := _item_instance_id(item_instance)
	if slot == consumable_target or slot == sell_target:
		slot.add_theme_stylebox_override("normal", %BuyTools.get_theme_stylebox("normal"))
		slot.add_theme_stylebox_override("hover", %BuyTools.get_theme_stylebox("hover"))
		return
	var color := Color("9b815b") if slot.get("slot_kind") == "equipment" else Color("635545")
	if not item_id.is_empty():
		var rarity := String(ItemDb.get_item(item_id).get("rarity", "common"))
		color = ITEM_RARITY_COLORS.get(rarity, ITEM_RARITY_COLORS["common"])
	slot.add_theme_stylebox_override("normal", _create_item_slot_style(color, 0.15, 2))
	slot.add_theme_stylebox_override("hover", _create_item_slot_style(color.lightened(0.35), 0.3, 2))


func _create_item_slot_style(rarity_color: Color, background_strength: float, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(
		rarity_color.r * background_strength,
		rarity_color.g * background_strength,
		rarity_color.b * background_strength,
		1.0
	)
	style.border_color = rarity_color
	style.set_border_width_all(border_width)
	style.set_content_margin_all(0)
	return style


func show_inventory_message(message: String) -> void:
	item_description.text = message


func _item_instance_id(item_instance: Variant) -> String:
	if item_instance is Dictionary:
		return String(item_instance.get("id", ""))
	return String(item_instance)


func _item_upgrade_level(item_instance: Variant) -> int:
	return int(item_instance.get("upgrade", 0)) if item_instance is Dictionary else 0


func update_character_stats(stats: Dictionary) -> void:
	current_character_stats = stats.duplicate(true)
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
	overlay.hide()
	get_tree().paused = false
	continue_requested.emit(destination_room_id)


func _on_cancel_pressed() -> void:
	overlay.hide()
	get_tree().paused = false
	destination_room_id = ""
	transition_cancelled.emit()


func _on_exit_to_menu_pressed() -> void:
	overlay.hide()
	get_tree().paused = false
	exit_to_main_menu_requested.emit()


func _on_expand_backpack_pressed() -> void:
	purchase_requested.emit("backpack_expansion")


func _on_buy_tools_pressed() -> void:
	purchase_requested.emit("upgrade_tools")
