extends BaseRoom

const STEP := 32
var navigation := AStarGrid2D.new()


func _ready() -> void:
	super()
	# Account for the boss's collision radius when routing around furniture.
	var radius: float = $RoomEnemies/Warden/CollisionShape2D.shape.radius
	navigation.region = Rect2i(-12, -12, 25, 25)
	navigation.cell_size = Vector2.ONE * STEP
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for item in $Furniture.get_children():
		var collider: CollisionShape2D = item.get_node("Body/Shape")
		var bounds: Rect2 = collider.shape.get_rect().grow(radius + 4)
		for x in range(-12, 13):
			for y in range(-12, 13):
				var point := Vector2(x, y) * STEP
				if bounds.has_point(collider.to_local(to_global(point))):
					navigation.set_point_solid(Vector2i(x, y))
	$RoomEnemies/Warden.next_waypoint = _waypoint


func _waypoint(start: Vector2, target: Vector2) -> Vector2:
	var first := _cell(start)
	var last := _cell(target)
	if navigation.is_point_solid(first):
		return to_global(navigation.get_point_position(_nearest_free(first)))
	var route := navigation.get_point_path(first, _nearest_free(last))
	if route.size() > 1:
		return to_global(route[1])
	return target


func _cell(point: Vector2) -> Vector2i:
	return Vector2i((to_local(point) / STEP).round()).clampi(-12, 12)


func _nearest_free(cell: Vector2i) -> Vector2i:
	if not navigation.is_point_solid(cell):
		return cell
	for radius in range(1, 6):
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var candidate: Vector2i = cell + direction * radius
			if navigation.is_in_boundsv(candidate) and not navigation.is_point_solid(candidate):
				return candidate
	return cell
