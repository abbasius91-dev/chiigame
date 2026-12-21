class_name PrisonPortal
extends Node2D

signal activated

const PANEL := preload("res://scenes/ui/interaction/types/portal/portal.tscn")
const ENTER := "K — ВОЙТИ В ПОРТАЛ"
var active := false


func in_reach(player: Player) -> bool:
	return global_position.distance_to(player.global_position) <= 128.0


func update_prompt(player: Player, available: bool) -> void:
	$Prompt.visible = available and in_reach(player)
	if active and not $Prompt.visible and $Prompt.text != ENTER:
		$Prompt.remove_theme_stylebox_override("normal")
		$Prompt.text = ENTER


func interact(interaction: CanvasLayer, player: Player) -> void:
	if active:
		$Prompt.add_theme_stylebox_override("normal", preload("res://scenes/ui/components/inventory/button.tres"))
		$Prompt.text = "Портал ведёт в следующий биом.\nОн пока в разработке."
		return
	var panel := PANEL.instantiate()
	panel.activated.connect(_activate.bind(interaction))
	interaction.open(panel, player)


func _activate(interaction: CanvasLayer) -> void:
	activate()
	activated.emit()
	interaction.close()


func activate() -> void:
	active = true
	$Visual.activate()
	$Light.color = Color("937bff")
	$Light.energy = 2.4
	$Prompt.text = ENTER
