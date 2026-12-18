extends Node2D
## Mirror the front-facing Soldier horizontally when moving left.

signal bow_released

# Columns follow the animation strips. Row zero shows the unequipped slot.
const FIRST_COLUMN := {&"idle": 0, &"walk": 6, &"sword": 14, &"bow": 20, &"death": 29}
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
var flash_material := ShaderMaterial.new()


func _ready() -> void:
	flash_material.shader = preload("res://scenes/player/damage_flash.gdshader")
	# Godot emits animation_changed while frame can still belong to the previous strip.
	sprite.animation_changed.connect(_sync_equipment_frame.bind(true))
	sprite.frame_changed.connect(_sync_equipment_frame)
	sprite.frame_changed.connect(_on_frame_changed)
	_sync_equipment_frame()


func set_damage_flash(color: Color) -> void:
	if color.a == 0.0:
		sprite.material = null
	else:
		flash_material.set_shader_parameter("flash_color", color)
		sprite.material = flash_material


func set_equipment(head_id: String, chest_id: String) -> void:
	head.frame_coords.y = maxi(0, HEAD_ROWS.find(head_id))
	chest.frame_coords.y = maxi(0, CHEST_ROWS.find(chest_id))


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
	var action: StringName = &"death" if dead else (&"walk" if speed > 1.0 else &"idle")
	if sprite.animation != action or not sprite.is_playing() and action != &"death":
		sprite.play(action)
	sprite.speed_scale = clampf(speed / 220.0, 0.65, 1.8) if action == &"walk" else 1.0
	if dashing and not dead:
		sprite.speed_scale = 1.8
