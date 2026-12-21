extends Node2D

const ALERT := Color("ff5639")
const HOT := Color("ffbd45")
const RADIUS := 70.0
var rings: Array[Dictionary] = []
var pools: Array[Dictionary] = []
var fire_delay := 0.0
@onready var boss = get_parent()


func clear() -> void:
	rings.clear()
	pools.clear()


func wave() -> void:
	var reach := PackedFloat32Array()
	for i in 96:
		reach.append(boss.clear_length(global_position, Vector2.from_angle(TAU * i / 96), 1400))
	rings.append({"center": global_position, "radius": 0.0, "hit": false, "reach": reach})


func mark(point: Vector2) -> void:
	pools.append({"center": point, "life": 1.28, "warning": 1.0, "radius": RADIUS})


func leave_fire(rushing: bool) -> void:
	pools.append({"center": global_position, "life": 2.3 if rushing else 0.65,
		"warning": 0.0, "radius": 27.0 if rushing else 14.0})


func tick(delta: float) -> void:
	queue_redraw()
	fire_delay = maxf(0, fire_delay - delta)
	var target: Vector2 = boss.player.global_position
	var damage := 0.0
	for i in range(rings.size() - 1, -1, -1):
		var ring := rings[i]
		var distance := target.distance_to(ring.center)
		var before: float = ring.radius
		ring.radius += delta * 360
		if not ring.hit and distance >= before - 12 and distance <= ring.radius + 12:
			ring.hit = true
			var dir: Vector2 = ring.center.direction_to(target)
			if boss.clear_length(ring.center, dir, distance) >= distance:
				damage = boss.attack_damage
		if ring.radius > 1400:
			rings.remove_at(i)
	for i in range(pools.size() - 1, -1, -1):
		var pool := pools[i]
		pool.life -= delta
		pool.warning -= delta
		if pool.life <= 0:
			pools.remove_at(i)
		elif pool.warning <= 0 and target.distance_to(pool.center) <= pool.radius:
			if pool.radius == RADIUS and pool.warning > -delta:
				damage = boss.attack_damage
			elif pool.radius < RADIUS and fire_delay <= 0:
				fire_delay = 0.55
				damage = maxf(damage, boss.attack_damage * 0.25)
	# Reflection can interrupt the attack and clear both collections.
	if damage > 0:
		boss.deal_damage_to_player(damage)


func _draw() -> void:
	for pool in pools:
		var point := to_local(pool.center)
		var radius: float = pool.radius
		if pool.warning > 0:
			_disc(point, radius, 1.0 - pool.warning)
		else:
			draw_circle(point, radius, Color("dc3b17a0"))
			for i in 7:
				var spark := point + Vector2.from_angle(i * 2.4) * radius * i / 8
				var height := 4 + int(boss.target_pulse_time * 32 + i * 7) % 16
				draw_rect(Rect2(spark.round(), Vector2(5, -height)), HOT)
	for ring in rings:
		var center := to_local(ring.center)
		for i in 96:
			if ring.radius > ring.reach[i]:
				continue
			var a: Vector2 = center + Vector2.from_angle(TAU * (i - 0.5) / 96) * ring.radius
			var b: Vector2 = center + Vector2.from_angle(TAU * (i + 0.5) / 96) * ring.radius
			draw_line(a, b, Color("d6311eab"), 24)
			draw_line(a, b, HOT, 5)
	var warning: bool = boss.state == boss.State.WINDUP
	var impact: bool = boss.state == boss.State.STRIKE
	var progress: float = 1.0 - boss.timer / boss.duration
	if boss.state == boss.State.PULL:
		_chain(to_local(boss.player.global_position))
	elif boss.state == boss.State.SPIN:
		_disc(Vector2.ZERO, boss.REACH, 1.0)
	elif boss.state == boss.State.TRANSFORM and progress > 0.7:
		_disc(Vector2.ZERO, 98, (progress - 0.7) / 0.3)
	elif warning or impact:
		match boss.attack:
			boss.Attack.SWEEP:
				_disc(Vector2.ZERO, boss.REACH, progress if warning else 1.0)
			boss.Attack.STOMP, boss.Attack.VERDICT:
				if warning:
					_disc(Vector2.ZERO, 98, progress)
			boss.Attack.RAM:
				_lane(boss.aim, boss.lane_lengths[0], 55, progress, false)
			boss.Attack.CHAINS:
				for i in boss.lane_lengths.size():
					var dir: Vector2 = boss.directions[i]
					if warning:
						_lane(dir, boss.lane_lengths[i], 21, progress, false)
					else:
						_chain(dir * boss.lane_lengths[i])
			boss.Attack.EXECUTE:
				for i in boss.lane_lengths.size():
					var dir: Vector2 = boss.directions[i]
					_lane(dir, boss.lane_lengths[i], 38, progress, impact)


func _disc(point: Vector2, radius: float, progress: float) -> void:
	draw_circle(point, radius, Color("eb302438"))
	draw_arc(point, radius, 0, TAU, 48, ALERT, 3)
	draw_arc(point, radius * progress, 0, TAU, 48, HOT, 4)


func _lane(dir: Vector2, length: float, width: float, progress: float, impact: bool) -> void:
	if length < 1:
		return
	var side := dir.orthogonal() * width
	var end := dir * length
	draw_colored_polygon(PackedVector2Array([side, side + end, end - side, -side]),
		Color("ff7b29b0") if impact else Color("e938303d"))
	for edge in [side, -side]:
		draw_line(edge, end + edge, ALERT, 3)
		draw_line(edge, edge + end * progress, HOT, 4)
	if impact:
		draw_line(Vector2.ZERO, end, Color("fff396"), 7)
		for i in 24:
			var at := end * i / 24
			draw_rect(Rect2(at.round(), Vector2(8, -8 - (i * 13 % 24))), HOT)


func _chain(end: Vector2) -> void:
	draw_line(Vector2.ZERO, end, Color("2a2029"), 10)
	for i in range(0, int(end.length()), 13):
		draw_rect(Rect2((end.normalized() * i).round() - Vector2(5, 5), Vector2(10, 10)),
			HOT if boss.burning else Color("d6cab7"), false, 3)
