class_name RewardSelection
extends CanvasLayer

signal reward_selected(reward_id: String)

const REWARD_TEXT := {
	"max_health": "КРЕПКОЕ ТЕЛО\n\n+20 к максимальному здоровью",
	"quick_attack_damage": "БЫСТРЫЙ УДАР\n\n+4 к урону быстрой атаки",
	"heavy_attack_damage": "МОЩНЫЙ УДАР\n\n+10 к урону мощной атаки",
	"healing_potion": "ЗЕЛЬЕ ЛЕЧЕНИЯ\n\nДобавляется в инвентарь",
}

@onready var overlay: Control = $Overlay
@onready var first_card: Button = $Overlay/Center/Content/Cards/FirstCard
@onready var second_card: Button = $Overlay/Center/Content/Cards/SecondCard


func _ready() -> void:
	overlay.hide()


func show_reward_choices() -> void:
	var reward_pool: Array[String] = [
		"max_health",
		"quick_attack_damage",
		"heavy_attack_damage",
		"healing_potion",
	]
	reward_pool.shuffle()
	_configure_card(first_card, reward_pool[0])
	_configure_card(second_card, reward_pool[1])
	overlay.show()
	get_tree().paused = true


func _configure_card(card: Button, reward_id: String) -> void:
	card.text = REWARD_TEXT[reward_id]
	card.set_meta("reward_id", reward_id)
	if not card.pressed.is_connected(_on_card_pressed.bind(card)):
		card.pressed.connect(_on_card_pressed.bind(card))


func _on_card_pressed(card: Button) -> void:
	var reward_id := String(card.get_meta("reward_id"))
	overlay.hide()
	reward_selected.emit(reward_id)
	get_tree().paused = false
