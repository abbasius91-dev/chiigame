extends BaseEnemy

enum State { HUNT, WINDUP, STRIKE, CHARGE, PULL, SPIN, REST, TRANSFORM }
enum Attack { EXECUTE, SWEEP, RAM, CHAINS, STOMP, ERUPTION, VERDICT }

const WINDUP := [0.95, 0.86, 0.9, 0.85, 0.8, 0.65, 1.2]
const TRANSFORM_TIME := 4.0
const REACH := 144.0
const CHAIN_LENGTH := 520.0
const CLEAVE_LENGTH := 580.0

@export var enemy_id := "warden"
@export var move_speed := 86.0
@export var attack_damage := 16.0

var state := State.HUNT
var attack := Attack.EXECUTE
var previous := -1
var timer := 1.0
var duration := 1.0
var burning := false
var verdict_used := false
var aim := Vector2.RIGHT
var combo := 0
var hit_delay := 0.0
var trail_delay := 0.0
var ram_hit := false
var stunned := false
var choices: Array[int] = []
var next_waypoint: Callable
var lane_lengths: Array[float] = []
var directions: Array[Vector2] = []

@onready var hazards := $Hazards
@onready var art := $Visual
@onready var bar: ProgressBar = $BossHUD/Bar


func _ready() -> void:
	super()
	$BossHUD/Bar/Title.text = enemy_display_name
	_sync_bar()


func _sync_bar() -> void:
	bar.max_value = max_health
	bar.value = current_health


func apply_knockback(_direction: Vector2, _strength: float, _duration: float) -> void:
	pass


func take_damage(amount: float, direct_hit := true) -> void:
	if is_dead or state == State.TRANSFORM:
		return
	var half := max_health * 0.5
	if not burning and amount > 0 and room_damage_taken_multiplier > 0 and current_health - amount * room_damage_taken_multiplier <= half:
		super((current_health - half) / room_damage_taken_multiplier, direct_hit)
		current_health = half
		health_bar.value = half
		_set_state(State.TRANSFORM, TRANSFORM_TIME)
		hazards.clear()
		choices.clear()
		$BossHUD/Bar/Title.text = "Пробуждение · Неуязвим"
	else:
		super(amount, direct_hit)
	_sync_bar()


func _set_state(next: State, seconds: float) -> void:
	state = next
	timer = seconds
	duration = seconds
	velocity = Vector2.ZERO
	stunned = false


func _physics_process(delta: float) -> void:
	super(delta)
	if is_dead or not is_instance_valid(player):
		return
	_sync_bar()
	timer = maxf(0.0, timer - delta)
	hit_delay = maxf(0.0, hit_delay - delta)
	trail_delay = maxf(0.0, trail_delay - delta)
	hazards.tick(delta)
	if is_dead:
		return
	match state:
		State.TRANSFORM:
			_transform()
		State.HUNT:
			if distance_to_player() > 95:
				_walk(move_speed * (1.35 if burning else 1.0))
			if timer <= 0:
				_choose()
		State.WINDUP:
			if timer <= 0:
				_strike()
		State.STRIKE:
			if timer <= 0:
				_continue_combo()
		State.CHARGE:
			_charge(delta)
		State.PULL:
			var distance := distance_to_player()
			if player.dash_time_left <= 0 and distance > 76 and can_see_player():
				player.move_and_collide(player.global_position.direction_to(global_position) * minf(970 * delta, distance - 76))
			if timer <= 0 or distance <= 78 or player.dash_time_left > 0 or not can_see_player():
				_warn(Attack.EXECUTE, 0.65)
				previous = Attack.EXECUTE
		State.SPIN:
			_walk(move_speed * 1.65)
			if timer <= 0:
				_rest()
			elif distance_to_player() <= REACH and hit_delay <= 0 and can_see_player():
				hit_delay = 0.6
				deal_damage_to_player(attack_damage * 0.5)
		State.REST:
			if timer <= 0:
				_set_state(State.HUNT, 0.4 if burning else 0.65)
	if burning and velocity.length_squared() > 0 and trail_delay <= 0:
		hazards.leave_fire(state == State.CHARGE)
		trail_delay = 0.045 if state == State.CHARGE else 0.22
	art.animate(self, delta)
	queue_redraw()


func _walk(speed: float) -> void:
	var target := player.global_position
	if next_waypoint.is_valid() and (distance_to_player() > 140 or not can_see_player()):
		target = next_waypoint.call(global_position, target)
	aim = global_position.direction_to(target)
	velocity = aim * speed * received_slow_multiplier
	move_and_slide()


func _transform() -> void:
	var progress := 1.0 - timer / TRANSFORM_TIME
	$BossHUD/Shade.color.a = 0.48 * sin(progress * PI)
	$Glow.color = Color("ff762c")
	$Glow.energy = 0.7 + progress * 1.1
	if timer > 0:
		return
	burning = true
	$BossHUD/Shade.color.a = 0.0
	$BossHUD/Bar/Title.text = "Пылающий надзиратель"
	bar.get_theme_stylebox("fill").bg_color = Color("ec5b1b")
	add_attack_effect({"type": "fire", "damage_per_tick": 2.0, "duration": 2.1})
	hazards.wave()
	_rest()


func _choose() -> void:
	combo = 0
	if burning and not verdict_used and current_health <= max_health * 0.15:
		verdict_used = true
		_warn(Attack.VERDICT)
		return
	if choices.is_empty():
		choices.assign([Attack.EXECUTE, Attack.SWEEP, Attack.RAM, Attack.CHAINS, Attack.ERUPTION if burning else Attack.STOMP])
		choices.shuffle()
	var near := distance_to_player() < REACH + 35
	for candidate in choices:
		if candidate == previous or (not near and candidate == Attack.SWEEP):
			continue
		choices.erase(candidate)
		previous = candidate
		_warn(candidate)
		return
	# Close distance when only a melee move remains.
	choices.clear()
	_warn(Attack.RAM if previous != Attack.RAM else Attack.CHAINS)
	previous = attack


func _warn(kind: Attack, delay := 0.0) -> void:
	attack = kind
	aim = global_position.direction_to(player.global_position)
	if aim.is_zero_approx():
		aim = Vector2.RIGHT
	directions = lanes()
	lane_lengths.clear()
	var reach := CHAIN_LENGTH if attack == Attack.CHAINS else CLEAVE_LENGTH
	if attack == Attack.RAM:
		reach = 612.0
	for dir in directions:
		lane_lengths.append(clear_length(global_position, dir, reach))
	_set_state(State.WINDUP, delay if delay > 0 else WINDUP[kind] * (0.83 if burning else 1.0))


func _strike() -> void:
	GameAudio.play(self, GameAudio.SWORD)
	_set_state(State.STRIKE, 0.23)
	match attack:
		Attack.EXECUTE:
			for i in directions.size():
				if _in_lane(directions[i], lane_lengths[i], 38):
					deal_damage_to_player(attack_damage)
					break
		Attack.SWEEP:
			if burning:
				_set_state(State.SPIN, 3.0)
			elif distance_to_player() <= REACH and can_see_player():
				deal_damage_to_player(attack_damage)
		Attack.RAM:
			ram_hit = false
			trail_delay = 0
			_set_state(State.CHARGE, 0.85)
		Attack.CHAINS:
			for i in directions.size():
				if _in_lane(directions[i], lane_lengths[i], 21) and player.dash_time_left <= 0:
					_set_state(State.PULL, 0.5)
					deal_damage_to_player(attack_damage * 0.35)
					break
		Attack.STOMP, Attack.VERDICT:
			hazards.wave()
		Attack.ERUPTION:
			hazards.mark(player.global_position)


func lanes() -> Array[Vector2]:
	if burning and attack in [Attack.CHAINS, Attack.EXECUTE]:
		return [aim.rotated(-0.36), aim, aim.rotated(0.36)]
	return [aim]


func _in_lane(dir: Vector2, length: float, width: float) -> bool:
	var offset := player.global_position - global_position
	return offset.dot(dir) >= 0 and offset.dot(dir) <= length and absf(offset.cross(dir)) <= width and can_see_player()


func clear_length(origin: Vector2, direction: Vector2, reach: float) -> float:
	var ray := PhysicsRayQueryParameters2D.create(origin, origin + direction * reach, 2)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	return reach if hit.is_empty() else origin.distance_to(hit.position)


func can_see_player() -> bool:
	var dir := global_position.direction_to(player.global_position)
	return clear_length(global_position, dir, distance_to_player()) >= distance_to_player()


func _charge(delta: float) -> void:
	velocity = aim * 720
	var collision := move_and_collide(velocity * delta)
	if collision or timer <= 0:
		if burning and combo == 0:
			combo += 1
			_warn(Attack.RAM, 0.6)
		else:
			_rest()
			if collision:
				_set_state(State.REST, 2.0)
				stunned = true
	if not ram_hit and distance_to_player() <= 55 and can_see_player():
		ram_hit = true
		deal_damage_to_player(attack_damage)


func _continue_combo() -> void:
	combo += 1
	if burning and attack == Attack.EXECUTE and combo < 3:
		_warn(attack, 0.48)
	elif attack == Attack.ERUPTION and combo < 5:
		_warn(attack, 0.27)
	elif attack == Attack.VERDICT and combo < 3:
		_warn(attack, 1.32)
	else:
		_rest()


func _rest() -> void:
	_set_state(State.REST, 0.72 if burning else 1.15)


func _draw() -> void:
	if is_targeted:
		draw_arc(Vector2.ZERO, 46, 0, TAU, 32, Color("ffce4d"), 4)
