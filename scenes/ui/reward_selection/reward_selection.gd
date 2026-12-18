class_name RewardSelection
extends CanvasLayer

signal reward_selected(reward_id: String)

const GOLD_REWARD_ID := ItemDatabase.GOLD_REWARD_ID
const ItemIcons := preload("res://scenes/ui/components/item_icons/item_icons.gd")
const ItemDb := preload("res://scenes/items/item_database.gd")
const RARITY_NAMES := {
	"common": "ОБЫЧНЫЙ",
	"quality": "ХОРОШИЙ",
	"rare": "РЕДКИЙ",
	"epic": "ЭПИЧЕСКИЙ",
}
const RARITY_COLORS := {
	"common": Color(0.58, 0.61, 0.64),
	"quality": Color(0.22, 0.52, 0.95),
	"rare": Color(0.64, 0.28, 0.9),
	"epic": Color(0.95, 0.68, 0.16),
}

@onready var gold_card: Button = $Overlay/Center/Content/Cards/GoldCard
@onready var overlay: Control = $Overlay
@onready var first_card: Button = $Overlay/Center/Content/Cards/FirstCard
@onready var second_card: Button = $Overlay/Center/Content/Cards/SecondCard


func _ready() -> void:
	overlay.hide()
	for card: Button in [first_card, second_card, gold_card]:
		var art := TextureRect.new()
		art.name = "Art"
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(art)
		art.set_anchors_preset(Control.PRESET_CENTER_TOP)
		art.position = Vector2((card.size.x - 96) / 2, 24)
		art.size = Vector2(96, 96)
	_set_art(gold_card, GOLD_REWARD_ID)
	gold_card.set_meta("reward_id", GOLD_REWARD_ID)
	gold_card.pressed.connect(_on_card_pressed.bind(gold_card))


func show_portal_stone() -> void:
	await show_discovery("portal_stone", "СКЛЕП ЗАЧИЩЕН", "ПОРТАЛЬНЫЙ КАМЕНЬ",
		"Герой нашёл камень у старшего некроманта.", "У открытой двери нажмите «Портальный камень»\nи выберите посещённую комнату. Там можно забрать\nоставшуюся добычу. Враги не возродятся.")


func show_discovery(icon_id: String, heading: String, title: String, origin: String, instructions: String) -> void:
	get_tree().paused = true
	$Discovery/Panel/Heading.text = heading
	$Discovery/Panel/Title.text = title
	$Discovery/Panel/Origin.text = origin
	$Discovery/Panel/Instructions.text = instructions
	$Discovery/Panel/Stone/Icon.texture = preload("res://assets/portal_stone.svg") if icon_id == "portal_stone" else ItemIcons.get_icon(icon_id)
	var stone: Node2D = $Discovery/Panel/Stone
	var glow: TextureRect = $Discovery/Panel/Glow
	var accept: Button = $Discovery/Panel/Accept
	stone.scale = Vector2.ZERO
	glow.modulate.a = 0.0
	$Discovery.show()
	accept.grab_focus()
	var reveal := create_tween().set_parallel()
	reveal.tween_property(stone, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	reveal.tween_property(glow, "modulate:a", 1.0, 0.36)
	var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_interval(0.36)
	pulse.tween_property(glow, "modulate:a", 0.52, 0.85).from(1.0)
	pulse.tween_property(glow, "modulate:a", 1.0, 0.85)
	await accept.pressed
	reveal.kill()
	pulse.kill()
	$Discovery.hide()


func _set_art(card: Button, reward_id: String) -> void:
	var art: TextureRect = card.get_node("Art")
	art.texture = ItemIcons.get_icon(reward_id)


func show_reward_choices(
	reward_ids: Array[String], gold_amount: int, inventory_state: Dictionary = {}, title := "КОМНАТА ОЧИЩЕНА"
) -> void:
	$Overlay/Center/Content/Title.text = title
	gold_card.text = "%d ЗОЛОТЫХ" % gold_amount
	assert(reward_ids.size() >= 2, "Two reward item ids are required")
	_configure_card(first_card, reward_ids[0], inventory_state)
	_configure_card(second_card, reward_ids[1], inventory_state)
	overlay.show()
	get_tree().paused = true


func _configure_card(card: Button, reward_id: String, inventory_state: Dictionary) -> void:
	var item := ItemDb.get_item(reward_id)
	var rarity_id := String(item.get("rarity", "common"))
	var rarity_color: Color = RARITY_COLORS.get(rarity_id, RARITY_COLORS["common"])
	card.text = ""
	_set_art(card, reward_id)
	var description := _get_or_create_description(card)
	description.text = _build_card_text(item, rarity_color, inventory_state)
	card.add_theme_color_override("font_color", rarity_color.lightened(0.22))
	card.add_theme_color_override("font_hover_color", rarity_color.lightened(0.38))
	card.add_theme_stylebox_override("normal", _create_card_style(rarity_color, 0.12, 3))
	card.add_theme_stylebox_override("hover", _create_card_style(rarity_color, 0.22, 4))
	card.add_theme_stylebox_override("pressed", _create_card_style(rarity_color, 0.3, 4))
	card.set_meta("reward_id", reward_id)
	if not card.pressed.is_connected(_on_card_pressed.bind(card)):
		card.pressed.connect(_on_card_pressed.bind(card))


func _get_or_create_description(card: Button) -> RichTextLabel:
	var existing := card.get_node_or_null("Description") as RichTextLabel
	if existing != null:
		return existing
	var description := RichTextLabel.new()
	description.name = "Description"
	description.set_anchors_preset(Control.PRESET_FULL_RECT)
	description.offset_left = 16.0
	description.offset_top = 128.0
	description.offset_right = -16.0
	description.offset_bottom = -14.0
	description.bbcode_enabled = true
	description.add_theme_constant_override("line_separation", 0)
	description.scroll_active = false
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description.add_theme_font_size_override("normal_font_size", 16)
	description.add_theme_font_size_override("bold_font_size", 20)
	card.add_child(description)
	return description


func _build_card_text(item: Dictionary, rarity_color: Color, inventory_state: Dictionary) -> String:
	var rarity_hex := rarity_color.lightened(0.22).to_html(false)
	var gray_hex := Color(0.7, 0.71, 0.72).to_html(false)
	var green_hex := Color(0.35, 0.9, 0.42).to_html(false)
	var lines: Array[String] = [
		"[center][color=#%s][b]%s[/b][/color]" % [rarity_hex, String(item.get("name", "")).to_upper()],
	]
	for characteristic: String in ItemDb.get_characteristic_lines(item):
		lines.append("[color=#%s]%s[/color]" % [gray_hex, characteristic])
	var set_id := String(item.get("set_id", ""))
	if not set_id.is_empty():
		lines.append("[color=#%s]СЕТ: %s[/color]" % [gray_hex, String(ItemDb.SET_NAMES.get(set_id, set_id)).to_upper()])
		var equipped_ids := _get_equipped_item_ids(inventory_state)
		for set_item_id: String in ItemDb.get_set_item_ids(set_id):
			var set_item := ItemDb.get_item(set_item_id)
			var piece_color: String = green_hex if set_item_id in equipped_ids else String(RARITY_COLORS.get(
				String(set_item.get("rarity", "common")), RARITY_COLORS["common"]
			).lightened(0.22).to_html(false))
			lines.append("[color=#%s]%s[/color]" % [piece_color, String(set_item.get("name", set_item_id)).to_upper()])
		var definition: Dictionary = ItemDb.SET_DEFINITIONS.get(set_id, {})
		var full_count := int(definition.get("full_count", 0))
		var bonus_color: String = green_hex if _count_equipped_set_items(set_id, equipped_ids) >= full_count else gray_hex
		lines.append("[color=#%s]БОНУС ПОЛНОГО СЕТА: %s[/color]" % [bonus_color, ItemDb.get_set_bonus_text(set_id)])
	lines.append("[/center]")
	return "\n".join(lines)


func _get_equipped_item_ids(inventory_state: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var equipment: Dictionary = inventory_state.get("equipment", {})
	for item_instance: Variant in equipment.values():
		var item_id := String(item_instance.get("id", "")) if item_instance is Dictionary else String(item_instance)
		if not item_id.is_empty():
			result.append(item_id)
	return result


func _count_equipped_set_items(set_id: String, equipped_ids: Array[String]) -> int:
	var count := 0
	for item_id: String in equipped_ids:
		if String(ItemDb.get_item(item_id).get("set_id", "")) == set_id:
			count += 1
	return count


func _create_card_style(rarity_color: Color, background_strength: float, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(
		rarity_color.r * background_strength,
		rarity_color.g * background_strength,
		rarity_color.b * background_strength,
		0.98
	)
	style.border_color = rarity_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(10)
	style.content_margin_left = 24.0
	style.content_margin_top = 20.0
	style.content_margin_right = 24.0
	style.content_margin_bottom = 20.0
	return style


func _on_card_pressed(card: Button) -> void:
	if not overlay.visible:
		return
	var reward_id := String(card.get_meta("reward_id"))
	overlay.hide()
	reward_selected.emit(reward_id)
	get_tree().paused = false
