class_name RewardSelection
extends CanvasLayer

signal reward_selected(reward_id: String)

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

@onready var overlay: Control = $Overlay
@onready var first_card: Button = $Overlay/Center/Content/Cards/FirstCard
@onready var second_card: Button = $Overlay/Center/Content/Cards/SecondCard


func _ready() -> void:
	overlay.hide()


func show_reward_choices(reward_ids: Array[String]) -> void:
	assert(reward_ids.size() >= 2, "Two reward item ids are required")
	_configure_card(first_card, reward_ids[0])
	_configure_card(second_card, reward_ids[1])
	overlay.show()
	get_tree().paused = true


func _configure_card(card: Button, reward_id: String) -> void:
	var item := ItemDb.get_item(reward_id)
	var rarity_id := String(item.get("rarity", "common"))
	var rarity_color: Color = RARITY_COLORS.get(rarity_id, RARITY_COLORS["common"])
	card.text = "%s ПРЕДМЕТ\n\n%s" % [
		String(RARITY_NAMES.get(rarity_id, rarity_id.to_upper())),
		ItemDb.get_reward_text(reward_id),
	]
	card.add_theme_color_override("font_color", rarity_color.lightened(0.22))
	card.add_theme_color_override("font_hover_color", rarity_color.lightened(0.38))
	card.add_theme_stylebox_override("normal", _create_card_style(rarity_color, 0.12, 3))
	card.add_theme_stylebox_override("hover", _create_card_style(rarity_color, 0.22, 4))
	card.add_theme_stylebox_override("pressed", _create_card_style(rarity_color, 0.3, 4))
	card.set_meta("reward_id", reward_id)
	if not card.pressed.is_connected(_on_card_pressed.bind(card)):
		card.pressed.connect(_on_card_pressed.bind(card))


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
	var reward_id := String(card.get_meta("reward_id"))
	overlay.hide()
	reward_selected.emit(reward_id)
	get_tree().paused = false
