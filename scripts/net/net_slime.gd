extends CharacterBody2D
## A slime as seen by a guest: only a picture that follows what the host's real
## slime does. Hitting it sends the hit to the host, which owns the real slime.

const FloatingText = preload("res://scripts/world/floating_text.gd")
const SPRITE_PATH := "res://assets/sprites/slime.png"
const FROST_SPRITE_PATH := "res://assets/sprites/slime_frost.png"
const SCORPION_SPRITE_PATH := "res://assets/sprites/scorpion.png"

var uid := 0
var variant := "green"
var health := 6
var max_health := 6
## Called with (uid, amount, direction, knockback) when the guest hits it.
var hit_sink: Callable

var _sprite: Sprite2D
var _state := "idle"
var _state_time := 0.0
var _target := Vector2.ZERO
var _has_target := false
var _flash := 0.0
var _dying := false


func _init() -> void:
	# Layer 2 like the real slime, so swings and spell bolts find it. It never moves
	# by itself (no collision mask), it is only placed.
	collision_layer = 2
	collision_mask = 0
	add_to_group("enemies")


func _ready() -> void:
	_sprite = Sprite2D.new()
	var path := SPRITE_PATH
	if variant == "frost":
		path = FROST_SPRITE_PATH
	elif variant == "scorpion":
		path = SCORPION_SPRITE_PATH
	_sprite.texture = load(path)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0, -14)
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 10)
	shape.shape = rect
	shape.position = Vector2(0, -5)
	add_child(shape)


func apply_state(pos: Vector2, state: String, hp: int, max_hp: int) -> void:
	if state != _state:
		_state = state
		_state_time = 0.0
	if hp < health:
		_flash = 0.1
	health = hp
	max_health = max_hp
	_target = pos
	if not _has_target:
		_has_target = true
		position = pos
	queue_redraw()


func _process(delta: float) -> void:
	if _sprite == null or _dying:
		return
	_state_time += delta
	if _has_target:
		position = position.lerp(_target, minf(1.0, delta * 14.0))
	_flash = maxf(0.0, _flash - delta)
	var scale_now := Vector2.ONE
	var lift := 0.0
	match _state:
		"windup":
			scale_now = Vector2(1.25, 0.72)
		"jump":
			scale_now = Vector2(0.85, 1.2)
			lift = 6.0 * sin(PI * clampf(_state_time / 0.35, 0.0, 1.0))
		"wander":
			lift = 3.0 * sin(PI * clampf(_state_time / 0.3, 0.0, 1.0))
		"recover":
			scale_now = Vector2(1.15, 0.85)
		_:
			scale_now = Vector2(1.0, 1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.004))
	if variant == "scorpion":
		scale_now = Vector2(1.12, 0.92) if _state == "jump" else Vector2.ONE
		lift = 0.0
	_sprite.scale = scale_now
	var snap := (global_position / 2.0).round() * 2.0 - global_position
	_sprite.offset = Vector2(0, -14 - lift) + snap
	_sprite.modulate = Color(1.6, 1.6, 1.6) if _flash > 0.0 else Color.WHITE


func take_damage(amount: int, from_direction: Vector2, knockback_strength: float = 140.0) -> void:
	if _dying:
		return
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -30), str(amount), Color(1, 1, 1))
	_flash = 0.1
	if hit_sink.is_valid():
		hit_sink.call(uid, amount, from_direction, knockback_strength)


## The host's slime is gone (killed): fade out like the real one does.
func pop() -> void:
	if _dying:
		return
	_dying = true
	remove_from_group("enemies")
	set_deferred("collision_layer", 0)
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", Vector2(1.4, 0.1), 0.2)
	tween.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)


func _draw() -> void:
	if health < max_health and not _dying:
		var filled := floorf(10.0 * float(health) / float(max_health)) * 2.0
		draw_rect(Rect2(-10, -36, 20, 4), Color(0.1, 0.1, 0.1))
		draw_rect(Rect2(-10, -36, filled, 4), Color(0.85, 0.2, 0.2))
