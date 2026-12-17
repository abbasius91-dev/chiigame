extends "res://scenes/enemies/catalog_enemy.gd"

const BITE_FRAME := 3


func _attack_player() -> void:
	if attack_cooldown_left > 0.0:
		return
	attack_cooldown_left = attack_cooldown
	var sprite := $OrcSprite as AnimatedSprite2D
	sprite.scale.x = -absf(sprite.scale.x) if player.global_position.x < global_position.x else absf(sprite.scale.x)
	sprite.play(&"attack")


func _on_bite_frame() -> void:
	var sprite := $OrcSprite as AnimatedSprite2D
	if is_dead or sprite.animation != &"attack" or sprite.frame != BITE_FRAME:
		return
	if not knockback_active and is_instance_valid(player) and distance_to_player() <= attack_radius:
		deal_damage_to_player(attack_damage)
