class_name EnemySpawnPoint
extends Marker2D

## Distance between enemies around this point. Set to zero to spawn exactly here.
@export_range(0.0, 128.0, 1.0) var spawn_spacing := 40.0


func _enter_tree() -> void:
	# Register nodes created directly through Add Node as well as scene instances.
	add_to_group("enemy_spawn_points")


func get_spawn_position(index: int, count: int) -> Vector2:
	var columns := ceili(sqrt(float(count)))
	var rows := ceili(float(count) / float(maxi(1, columns)))
	var row := index / maxi(1, columns)
	var column := index % maxi(1, columns)
	var row_count := mini(columns, count - row * columns)
	var offset := Vector2(column - (row_count - 1) * 0.5, row - (rows - 1) * 0.5)
	return to_global(offset * spawn_spacing)
