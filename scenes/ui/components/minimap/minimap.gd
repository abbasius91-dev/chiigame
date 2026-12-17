extends Control

const PANEL_SIZE := Vector2(244, 190)
const INK := Color("#0b0d16")

var room: BaseRoom
var hero: Node2D
var outline: PackedVector2Array
var bounds: Rect2
var obstacles: Array[Rect2] = []
var projection: Transform2D


func set_room(next_room: BaseRoom, player: Node2D) -> void:
	room = next_room
	hero = player
	var boundary := room.get_node_or_null("Boundaries/LocationOutline") as CollisionPolygon2D
	outline = room.get_room_corners()
	if boundary:
		outline = (room.global_transform.affine_inverse() * boundary.global_transform) * boundary.polygon
	bounds = Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	outline.append(outline[0])

	obstacles.clear()
	for collider: CollisionShape2D in room.find_children("*", "CollisionShape2D", true, false):
		if collider.disabled or not collider.get_parent() is StaticBody2D:
			continue
		if collider.shape is RectangleShape2D:
			var local := room.global_transform.affine_inverse() * collider.global_transform
			obstacles.append(local * collider.shape.get_rect())
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(room) or not is_instance_valid(hero):
		return
	var expanded := Input.is_key_pressed(KEY_TAB)
	var panel := Rect2(Vector2(size.x - PANEL_SIZE.x - 20, 20), PANEL_SIZE)
	if expanded:
		var available := size - Vector2(576, 160)
		panel.size = available.max(PANEL_SIZE)
		panel.position = ((size - panel.size) / 2).round()
	draw_rect(panel, Color("#090c14df"))
	draw_rect(panel, Color("#938060"), false, 2)

	var fit := (panel.size - Vector2(32, 32)) / bounds.size
	var zoom := minf(fit.x, fit.y)
	projection = Transform2D.IDENTITY.scaled(Vector2.ONE * zoom)
	projection.origin = panel.get_center() - bounds.get_center() * zoom
	var floor_points := projection * outline
	for i in floor_points.size():
		floor_points[i] = floor_points[i].round()
	draw_colored_polygon(floor_points, Color("#374152"))
	draw_polyline(floor_points, Color("#a5afbc"), 2)
	for obstacle in obstacles:
		var rect := projection * obstacle
		draw_rect(Rect2(rect.position.round(), rect.size.round().max(Vector2(2, 2))), INK)

	var unit := 2 if expanded else 1
	for door: RoomExit in room.get_room_exits():
		var color: Color = RoomExit.RARITY_COLORS.get(door.rarity_id, RoomExit.RARITY_COLORS.gray)
		var frame := Color("#fff4c6") if door.is_open else INK
		var center := _point(door)
		_box(center, Vector2(12, 12) * unit, frame)
		_box(center, Vector2(8, 8) * unit, color)
		if door.is_open:
			_box(center, Vector2(4, 4) * unit, INK)
	for chest: Node2D in get_tree().get_nodes_in_group("unopened_chests"):
		if room.is_ancestor_of(chest):
			var center := _point(chest)
			_box(center, Vector2(10, 8) * unit, INK)
			_box(center, Vector2(8, 6) * unit, RewardSelection.RARITY_COLORS[chest.rarity_id])
			_box(center, Vector2(2, 2) * unit, INK)
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		if room.is_ancestor_of(enemy):
			_box(_point(enemy), Vector2(6, 6) * unit, INK)
			_box(_point(enemy), Vector2(4, 4) * unit, Color("#ff6363"))
	var player_pos := _point(hero)
	_box(player_pos, Vector2(12, 12) * unit, INK)
	_box(player_pos, Vector2(8, 8) * unit, Color("#47f799"))
	_box(player_pos, Vector2(4, 4) * unit, Color.WHITE)


func _point(node: Node2D) -> Vector2:
	return (projection * room.to_local(node.global_position)).round()


func _box(center: Vector2, extent: Vector2, color: Color) -> void:
	draw_rect(Rect2(center - extent / 2, extent), color)
