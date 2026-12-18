class_name BaseRoom
extends Node2D

signal room_cleared
signal chest_opened(rarity_id: String)
signal enemy_defeated(loot_bag: BaseEnemy.LootBag, enemy: Node2D)
signal exit_entered(door_offer: Dictionary)

const CHEST_SCENE := preload("res://scenes/enviroment/chest/chest.tscn")
const CHEST_CHANCE := 0.2
# Sprite footprints with spacing between neighboring drops.
const BAG_SIZE := Vector2(64, 64)
const CHEST_SIZE := Vector2(80, 72)

@export_enum("dungeon") var biome := "dungeon"

@export_category("Room Geometry")
@export var room_width := 18
@export var room_height := 14
@export var tile_width := 64.0
@export var tile_height := 64.0
@export var player_spawn_position := Vector2.ZERO
@export_category("Enemy Formations")
## Copies of the selected pack, distributed together across all spawn points.
@export_range(1, 4, 1, "or_greater") var enemy_pack_count := 1
@export var first_ring_radius := 260.0
@export var ring_spacing := 82.0
@export var formation_spacing := 72.0

var pending_chests: Array[Vector2] = []
var loot_rarity_id := "common"
var remaining_enemies := 0
var enemy_pack_id := ""
var enemy_health_multiplier := 1.0
var enemy_damage_multiplier := 1.0


func _ready() -> void:
	_create_room_boundaries()
	_register_existing_enemies()
	_register_exits()
	_spawn_chests()


func _spawn_chests() -> void:
	for point in $ChestSpawnPoints.get_children():
		if point is Marker2D and randf() < CHEST_CHANCE:
			_spawn_chest(point.global_position)


func _spawn_chest(world_position: Vector2) -> void:
	var chest := CHEST_SCENE.instantiate()
	chest.position = to_local(world_position)
	chest.roll_rarity(loot_rarity_id)
	chest.opened.connect(chest_opened.emit)
	add_child(chest)


func _place_enemy_chest(world_position: Vector2) -> void:
	pending_chests.erase(world_position)
	_spawn_chest(world_position)


func _find_drop_position(origin: Vector2, size: Vector2) -> Vector2:
	# Reserve space even before deferred chests enter the physics world.
	var occupied: Array[Rect2] = []
	for position in pending_chests:
		occupied.append(Rect2(position - CHEST_SIZE / 2, CHEST_SIZE))
	for chest in get_tree().get_nodes_in_group("chests"):
		if is_ancestor_of(chest):
			occupied.append(Rect2(chest.global_position - CHEST_SIZE / 2, CHEST_SIZE))
	for bag in get_tree().get_nodes_in_group("loot_bags"):
		if is_ancestor_of(bag) and not bag.is_queued_for_deletion():
			occupied.append(Rect2(bag.global_position - BAG_SIZE / 2, BAG_SIZE))

	var shape := RectangleShape2D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 2
	var space := get_world_2d().direct_space_state
	# Try the death point first, then search outwards at half-tile intervals.
	for ring in range(33):
		var count := maxi(1, ring * 6)
		for index in count:
			var offset := Vector2.from_angle(TAU * index / count) * (ring * 32.0)
			var candidate := origin + offset.round()
			var footprint := Rect2(candidate - size / 2, size)
			if occupied.any(footprint.intersects) or not _is_spawn_inside_room(candidate):
				continue
			query.transform = Transform2D(0.0, candidate)
			if space.intersect_shape(query, 1).is_empty():
				return candidate
	push_warning("Нет свободного места для добычи рядом с %s" % origin)
	return origin


func grid_to_screen(cell: Vector2) -> Vector2:
	return Vector2(
		(cell.x + 0.5) * tile_width - room_width * tile_width * 0.5,
		(cell.y + 0.5) * tile_height - room_height * tile_height * 0.5
	)


func get_room_corners() -> PackedVector2Array:
	var half_size := Vector2(room_width * tile_width, room_height * tile_height) * 0.5
	return PackedVector2Array([
		Vector2(-half_size.x, -half_size.y),
		Vector2(half_size.x, -half_size.y),
		Vector2(half_size.x, half_size.y),
		Vector2(-half_size.x, half_size.y),
	])


func _create_room_boundaries() -> void:
	# Authored multi-room locations supply their own outline in the scene.
	if $Boundaries.get_child_count() > 0:
		return
	var corners := get_room_corners()
	_create_boundary(corners[0], corners[1])
	_create_boundary(corners[1], corners[2])
	_create_boundary(corners[2], corners[3])
	_create_boundary(corners[3], corners[0])


func _create_boundary(start: Vector2, end: Vector2) -> void:
	var collision_shape := CollisionShape2D.new()
	var segment := SegmentShape2D.new()
	segment.a = start
	segment.b = end
	collision_shape.shape = segment
	$Boundaries.add_child(collision_shape)


func _register_existing_enemies() -> void:
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if _owns_enemy(enemy):
			register_enemy(enemy)


func _owns_enemy(enemy: Node) -> bool:
	return enemy.get_parent() == self or $Enemies.is_ancestor_of(enemy) or $RoomEnemies.is_ancestor_of(enemy)


func register_enemy(enemy: Node) -> void:
	if not enemy.has_signal("died"):
		return
	_apply_enemy_progression(enemy)
	var death_callback := Callable(self, "_on_enemy_died")
	if not enemy.is_connected("died", death_callback):
		enemy.connect("died", death_callback)
	remaining_enemies += 1
	call_deferred("_refresh_formation_slots")


func install_enemy_pack(
	pack_scene: PackedScene,
	pack_id: String,
	health_multiplier: float = 1.0,
	damage_multiplier: float = 1.0
) -> Node:
	enemy_health_multiplier = maxf(1.0, health_multiplier)
	enemy_damage_multiplier = maxf(1.0, damage_multiplier)
	var pack: Node
	if enemy_pack_count > 1:
		pack = Node2D.new()
		pack.name = "EnemyPacks"
		for index in range(enemy_pack_count):
			pack.add_child(pack_scene.instantiate(), true)
	else:
		pack = pack_scene.instantiate()
	$Enemies.add_child(pack)
	enemy_pack_id = pack_id
	_spread_initial_enemies(pack)
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if pack.is_ancestor_of(enemy):
			register_enemy(enemy)
	return pack


func _spread_initial_enemies(pack: Node) -> void:
	var enemies: Array[Node2D] = []
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if pack.is_ancestor_of(enemy) and enemy is Node2D:
			enemies.append(enemy as Node2D)
	var spawn_points: Array[Node2D] = []
	for point: Node in get_tree().get_nodes_in_group("enemy_spawn_points"):
		if is_ancestor_of(point) and point is Node2D and point.has_method("get_spawn_position"):
			spawn_points.append(point as Node2D)
	if not spawn_points.is_empty():
		enemies.shuffle()
		spawn_points.shuffle()
		var enemy_index := 0
		for point_index in range(spawn_points.size()):
			var count := enemies.size() / spawn_points.size()
			if point_index < enemies.size() % spawn_points.size():
				count += 1
			for slot in range(count):
				var enemy := enemies[enemy_index]
				var spawn_position: Vector2 = spawn_points[point_index].call("get_spawn_position", slot, count)
				enemy.global_position = _keep_spawn_inside_room(spawn_position, spawn_points[point_index].global_position)
				if enemy.has_method("set_formation_slot"):
					enemy.call("set_formation_slot", enemy_index, enemies.size())
				enemy_index += 1
		return
	var safe_positions := _build_ring_formation(enemies.size())
	for index in range(mini(enemies.size(), safe_positions.size())):
		enemies[index].position = safe_positions[index]
		if enemies[index].has_method("set_formation_slot"):
			enemies[index].call("set_formation_slot", index, enemies.size())


func _keep_spawn_inside_room(preferred: Vector2, anchor: Vector2) -> Vector2:
	if _is_spawn_inside_room(preferred):
		return preferred
	# Tighten formations at a wall without changing the authored marker.
	for step in range(1, 9):
		var candidate := preferred.lerp(anchor, float(step) / 8.0)
		if _is_spawn_inside_room(candidate):
			return candidate
	# Also handle a marker placed directly on a wall.
	for ring in range(1, 11):
		for slot in range(16):
			var candidate := anchor + Vector2.from_angle(TAU * slot / 16.0) * (ring * 16.0)
			if _is_spawn_inside_room(candidate):
				return candidate
	push_warning("Enemy spawn point is outside the room: %s" % anchor)
	return anchor


func _is_spawn_inside_room(world_position: Vector2) -> bool:
	var polygon := get_room_corners()
	var local_position := to_local(world_position)
	var outline := $Boundaries.get_node_or_null("LocationOutline") as CollisionPolygon2D
	if outline != null:
		polygon = outline.polygon
		local_position = outline.to_local(world_position)
	if not Geometry2D.is_point_in_polygon(local_position, polygon):
		return false
	for index in range(polygon.size()):
		var closest := Geometry2D.get_closest_point_to_segment(local_position, polygon[index], polygon[(index + 1) % polygon.size()])
		if local_position.distance_to(closest) < 32.0:
			return false
	return true


func _build_ring_formation(enemy_count: int) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var ring_index := 0
	while positions.size() < enemy_count:
		var radius := first_ring_radius + ring_spacing * ring_index
		var capacity := maxi(6, floori(TAU * radius / formation_spacing))
		var count_on_ring := mini(capacity, enemy_count - positions.size())
		var phase := -PI * 0.5 + (PI / float(maxi(1, count_on_ring)) if ring_index % 2 == 1 else 0.0)
		for slot in range(count_on_ring):
			var angle := phase + TAU * float(slot) / float(count_on_ring)
			positions.append(player_spawn_position + Vector2.from_angle(angle) * radius)
		ring_index += 1
	return positions


func _refresh_formation_slots() -> void:
	# A deferred refresh can outlive the active room.
	if not is_inside_tree():
		return
	var enemies: Array[Node] = []
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if _owns_enemy(enemy) and not bool(enemy.get("is_dead")):
			enemies.append(enemy)
	for index in range(enemies.size()):
		if enemies[index].has_method("set_formation_slot"):
			enemies[index].call("set_formation_slot", index, enemies.size())


func _apply_enemy_progression(enemy: Node) -> void:
	if enemy.has_meta("room_progression_applied"):
		return
	enemy.set_meta("room_progression_applied", true)
	var scaled_health := float(enemy.get("max_health")) * enemy_health_multiplier
	enemy.set("max_health", scaled_health)
	enemy.set("current_health", scaled_health)
	var health_bar := enemy.get_node_or_null("HealthBar") as ProgressBar
	if health_bar != null:
		health_bar.max_value = scaled_health
		health_bar.value = scaled_health
	enemy.set("attack_damage", float(enemy.get("attack_damage")) * enemy_damage_multiplier)


func _on_enemy_died(enemy: Node2D) -> void:
	var bag: BaseEnemy.LootBag
	if enemy is BaseEnemy:
		if enemy.spawn_chest:
			var chest_position := _find_drop_position(enemy.global_position, CHEST_SIZE)
			pending_chests.append(chest_position)
			_place_enemy_chest.call_deferred(chest_position)
		bag = enemy.create_loot_bag()
		if bag:
			bag.position = to_local(_find_drop_position(enemy.global_position, BAG_SIZE))
			add_child(bag)
	remaining_enemies = maxi(0, remaining_enemies - 1)
	call_deferred("_refresh_formation_slots")
	enemy_defeated.emit(bag, enemy)
	if remaining_enemies == 0:
		unlock_exits()
		room_cleared.emit()


func unlock_exits() -> void:
	for room_exit: Node in get_room_exits():
		if room_exit.has_method("set_open"):
			room_exit.call("set_open", true)


func _register_exits() -> void:
	for room_exit: Node in get_room_exits():
		if room_exit.has_signal("exit_entered"):
			room_exit.connect("exit_entered", _on_exit_entered)


func get_room_exits() -> Array[Node]:
	var exits: Array[Node] = []
	for node: Node in get_tree().get_nodes_in_group("room_exits"):
		if is_ancestor_of(node):
			exits.append(node)
	return exits


func _on_exit_entered(door_offer: Dictionary) -> void:
	exit_entered.emit(door_offer)
