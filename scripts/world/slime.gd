extends CharacterBody2D
## The slime: the first basic enemy.
##
## It wanders in small hops. When a player comes close it squashes down (a
## warning), then jumps at them; being hit by the jump costs life. After the
## jump it rests for a moment. Slimes far from every player sleep, so a large
## island does not cost more to run.
##
## States: idle, wander, windup (warning), jump (the attack), recover, hurt.
## Origin is at the slime's feet.

signal died(enemy: Node2D)

const FloatingText = preload("res://scripts/world/floating_text.gd")
const SPRITE_PATH := "res://assets/sprites/slime.png"
const FROST_SPRITE_PATH := "res://assets/sprites/slime_frost.png"
const SCORPION_SPRITE_PATH := "res://assets/sprites/scorpion.png"
const ACTIVE_RADIUS := 480.0
const JUMP_TIME := 0.35
## A slime that comes closer than this to a player is nudged away, so it never
## stands inside the character's picture.
const PERSONAL_SPACE := 30.0
const PUSH_SPEED := 110.0

## Stays the same every time the island is built (so a slain slime is remembered).
var uid := 0
var max_health := 6
var health := 6
var contact_damage := 2
var xp_reward := 7
## "green" (everywhere) or "frost" (snow islands: a little stronger).
var variant := "green"
var gold_bonus := 0
var detect_radius := 150.0
## How fast and how long this enemy does things (the scorpion is quicker).
var windup_time := 0.6
var jump_speed := 140.0
var recover_time := 0.95
var wander_speed := 45.0

var _state := "idle"
var _state_time := 0.0
var _hop_dir := Vector2.ZERO
var _hit_done := false
var _knockback := Vector2.ZERO
var _sprite: Sprite2D
var _shape: CollisionShape2D
var _target: Node2D = null
var _check_counter := 0
var _active := false
var _idle_delay := 2.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	# Slimes are on layer 2 and collide with layer 1 (the world and players), so
	# they are blocked by walls and by the player but do not push each other.
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("enemies")


func _ready() -> void:
	_rng.randomize()
	_idle_delay = _rng.randf_range(1.0, 3.0)
	_check_counter = _rng.randi_range(0, 19)

	if variant == "frost":
		max_health = 9
		health = 9
		contact_damage = 3
		xp_reward = 11
		gold_bonus = 2
	if variant == "scorpion":
		max_health = 8
		health = 8
		contact_damage = 3
		xp_reward = 13
		gold_bonus = 3
		windup_time = 0.45
		jump_speed = 200.0
		recover_time = 0.75
		wander_speed = 60.0
		detect_radius = 170.0
	_sprite = Sprite2D.new()
	_sprite.texture = load(_sprite_path())
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0, -14)
	add_child(_sprite)

	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 10)
	_shape.shape = rect
	_shape.position = Vector2(0, -5)
	add_child(_shape)


func _sprite_path() -> String:
	if variant == "frost":
		return FROST_SPRITE_PATH
	if variant == "scorpion":
		return SCORPION_SPRITE_PATH
	return SPRITE_PATH


func _nearest_player() -> Node2D:
	var best: Node2D = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("players"):
		if node.is_dead:
			continue
		var distance: float = global_position.distance_to(node.global_position)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best


## For the network: what the slime is doing right now.
func net_state() -> String:
	return _state


func _set_state(new_state: String) -> void:
	_state = new_state
	_state_time = 0.0
	if new_state == "jump":
		_hit_done = false
	_animate()


func _physics_process(delta: float) -> void:
	_check_counter -= 1
	if _check_counter <= 0:
		_check_counter = 20
		_target = _nearest_player()
		_active = _target != null and global_position.distance_to(_target.global_position) < ACTIVE_RADIUS
	if not _active or _state == "dead":
		velocity = Vector2.ZERO
		return

	_state_time += delta
	var target_distance := INF
	if _target != null and not _target.is_dead:
		target_distance = global_position.distance_to(_target.global_position)

	match _state:
		"idle":
			velocity = _away_from_target(target_distance)
			if target_distance < detect_radius:
				_set_state("windup")
			elif _state_time > _idle_delay:
				_hop_dir = Vector2.from_angle(_rng.randf() * TAU)
				_set_state("wander")
		"wander":
			velocity = _hop_dir * wander_speed
			if target_distance < detect_radius:
				_set_state("windup")
			elif _state_time > 0.3:
				_idle_delay = _rng.randf_range(1.5, 3.5)
				_set_state("idle")
		"windup":
			velocity = Vector2.ZERO
			if _target != null:
				_hop_dir = (_target.global_position - global_position).normalized()
			if _state_time >= windup_time:
				_set_state("jump")
		"jump":
			velocity = _hop_dir * jump_speed
			if not _hit_done and target_distance < 22.0:
				_hit_done = true
				_target.take_damage(contact_damage, _hop_dir)
				# Bounce back off the player after hitting them.
				_knockback = -_hop_dir * 150.0
				_set_state("recoil")
			elif _state_time >= JUMP_TIME:
				_set_state("recover")
		"recoil":
			_knockback = _knockback.move_toward(Vector2.ZERO, 650.0 * delta)
			velocity = _knockback
			if _state_time >= 0.25:
				_set_state("recover")
		"recover":
			velocity = _away_from_target(target_distance)
			if _state_time >= recover_time:
				_set_state("windup" if target_distance < detect_radius * 1.4 else "idle")
		"hurt":
			_knockback = _knockback.move_toward(Vector2.ZERO, 700.0 * delta)
			velocity = _knockback
			if _state_time >= 0.25:
				_set_state("windup" if target_distance < detect_radius * 1.4 else "idle")
	move_and_slide()
	_animate()


## A gentle push away from the player while resting too close to them.
func _away_from_target(target_distance: float) -> Vector2:
	if _target == null or target_distance >= PERSONAL_SPACE:
		return Vector2.ZERO
	return (global_position - _target.global_position).normalized() * PUSH_SPEED


## Squash and stretch, so the warning and the jump are easy to read.
func _animate() -> void:
	if _sprite == null:
		return
	if variant == "scorpion":
		_animate_scorpion()
		return
	var scale_now := Vector2.ONE
	var lift := 0.0
	match _state:
		"windup":
			scale_now = Vector2(1.25, 0.72)
		"jump":
			scale_now = Vector2(0.85, 1.2)
			lift = 6.0 * sin(PI * clampf(_state_time / JUMP_TIME, 0.0, 1.0))
		"wander":
			lift = 3.0 * sin(PI * clampf(_state_time / 0.3, 0.0, 1.0))
		"recover":
			scale_now = Vector2(1.15, 0.85)
		_:
			scale_now = Vector2(1.0, 1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.004))
	_sprite.scale = scale_now
	# Line the picture up with the 2-unit art-pixel grid of the world.
	var snap := (global_position / 2.0).round() * 2.0 - global_position
	_sprite.offset = Vector2(0, -14 - lift) + snap
	_sprite.modulate = Color(1.6, 1.6, 1.6) if _state == "hurt" and _state_time < 0.1 else Color.WHITE


## The scorpion does not squash like a slime: it shakes its tail before a dash and
## turns to face where it is going.
func _animate_scorpion() -> void:
	var shake := 0.0
	var stretch := Vector2.ONE
	if _state == "windup":
		shake = 1.0 if int(_state_time / 0.05) % 2 == 0 else -1.0
	elif _state == "jump":
		stretch = Vector2(1.12, 0.92)
	if absf(_hop_dir.x) > 0.2:
		_sprite.flip_h = _hop_dir.x < 0.0
	_sprite.scale = stretch
	var snap := (global_position / 2.0).round() * 2.0 - global_position
	_sprite.offset = Vector2(shake, -14) + snap
	_sprite.modulate = Color(1.6, 1.6, 1.6) if _state == "hurt" and _state_time < 0.1 else Color.WHITE


func take_damage(amount: int, from_direction: Vector2, knockback_strength: float = 140.0) -> void:
	if _state == "dead":
		return
	health -= amount
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -30), str(amount), Color(1, 1, 1))
	queue_redraw()
	if health <= 0:
		_die()
		return
	_knockback = from_direction * knockback_strength
	_active = true
	_set_state("hurt")


func _die() -> void:
	_state = "dead"
	remove_from_group("enemies")
	_shape.set_deferred("disabled", true)
	velocity = Vector2.ZERO
	died.emit(self)
	_puff()
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", Vector2(1.4, 0.1), 0.2)
	tween.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)


## A few specks fly out when the slime pops.
func _puff() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var color := Color(0.45, 0.85, 0.5)
	if variant == "frost":
		color = Color(0.55, 0.85, 0.95)
	elif variant == "scorpion":
		color = Color(0.85, 0.60, 0.32)
	for i in 8:
		var speck := ColorRect.new()
		speck.color = color
		speck.size = Vector2(2, 2)
		speck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		speck.z_index = 3
		speck.position = position + Vector2(_rng.randf_range(-5.0, 5.0), -8.0 + _rng.randf_range(-4.0, 4.0))
		parent.add_child(speck)
		var tween := speck.create_tween()
		tween.set_parallel(true)
		tween.tween_property(speck, "position", speck.position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(8.0, 20.0), 0.4)
		tween.tween_property(speck, "modulate:a", 0.0, 0.4)
		tween.chain().tween_callback(speck.queue_free)


func _draw() -> void:
	if health < max_health and _state != "dead":
		# Drawn in whole art pixels (2 units), like everything else in the world.
		var filled := floorf(10.0 * float(health) / float(max_health)) * 2.0
		draw_rect(Rect2(-10, -36, 20, 4), Color(0.1, 0.1, 0.1))
		draw_rect(Rect2(-10, -36, filled, 4), Color(0.85, 0.2, 0.2))
