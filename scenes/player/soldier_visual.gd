extends Node2D
## Mirror the front-facing Soldier horizontally when moving left.

signal bow_released
signal death_finished

const WalkCycle := preload("res://scenes/components/walk_cycle/walk_cycle.gd")

# Columns follow the animation strips. Row zero shows the unequipped slot.
const FIRST_COLUMN := {&"idle": 0, &"walk": 6, &"sword": 14, &"bow": 20, &"death": 29}
const PRISONER_HOOD := preload("res://assets/characters/player/soldier/prisoner_hood.png")
const PRISONER_LEATHER := preload("res://assets/characters/player/soldier/prisoner_leather.png")
const HEAD_ROWS := [
	"", "worn_helmet", "health_helmet", "guard_helmet", "shadow_hood",
	"ice_helmet", "plague_mask", "hunter_hood",
]
const CHEST_ROWS := [
	"", "worn_armor", "health_armor", "guard_armor", "shadow_cloak",
	"ice_armor", "flame_ring_mail", "hunter_cloak", "titan_armor", "ranger_cloak",
]

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var head: Sprite2D = $Sprite/Head
@onready var chest: Sprite2D = $Sprite/Chest
@onready var head_atlas := head.texture
@onready var chest_atlas := chest.texture
var flash_material := ShaderMaterial.new()


func _ready() -> void:
	flash_material.shader = preload("res://scenes/player/damage_flash.gdshader")
	# Godot emits animation_changed while frame can still belong to the previous strip.
	sprite.animation_changed.connect(_sync_equipment_frame.bind(true))
	sprite.frame_changed.connect(_sync_equipment_frame)
	sprite.frame_changed.connect(_on_frame_changed)
	set_equipment("worn_helmet", "worn_armor")
	_sync_equipment_frame()


func set_damage_flash(color: Color) -> void:
	if color.a == 0.0:
		sprite.material = null
	else:
		flash_material.set_shader_parameter("flash_color", color)
		sprite.material = flash_material


func set_equipment(head_id: String, chest_id: String) -> void:
	_set_layer(head, HEAD_ROWS, head_id, head_atlas, PRISONER_HOOD)
	_set_layer(chest, CHEST_ROWS, chest_id, chest_atlas, PRISONER_LEATHER)


func _set_layer(layer: Sprite2D, rows: Array, item_id: String, atlas: Texture2D, starter: Texture2D) -> void:
	var column := layer.frame_coords.x
	var row := maxi(0, rows.find(item_id))
	layer.texture = starter if row == 1 else atlas
	layer.vframes = 1 if row == 1 else rows.size()
	layer.frame_coords = Vector2i(column, 0 if row == 1 else row)


func _sync_equipment_frame(starting := false) -> void:
	var column: int = FIRST_COLUMN[sprite.animation] + (0 if starting else sprite.frame)
	head.frame_coords.x = column
	chest.frame_coords.x = column


func play_attack(ranged: bool, direction: Vector2) -> void:
	if absf(direction.x) > 0.01:
		scale.x = -1.0 if direction.x < 0.0 else 1.0
	sprite.speed_scale = 1.0
	sprite.stop()
	sprite.play(&"bow" if ranged else &"sword")


func _on_frame_changed() -> void:
	if sprite.animation == &"bow" and sprite.frame == 6:
		bow_released.emit()


func set_motion(direction: Vector2, speed: float, dashing: bool, dead: bool) -> void:
	if not dead and sprite.animation in [&"sword", &"bow"] and sprite.is_playing():
		return
	if speed > 1.0 and not dead:
		if direction.x < -0.01:
			scale.x = -1.0
		elif direction.x > 0.01:
			scale.x = 1.0
	if dead:
		if sprite.animation != &"death":
			sprite.speed_scale = 1.0
			sprite.play(&"death")
			await sprite.animation_finished
			death_finished.emit()
		return
	var prisoner := chest.texture == PRISONER_LEATHER
	var walk_speed := minf(speed, 300.0) if dashing else speed
	WalkCycle.play(sprite, walk_speed, 20.0 if prisoner else 11.0, not prisoner)
