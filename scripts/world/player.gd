extends CharacterBody2D
## A player character. Origin is at the character's feet.
##
## Movement is driven by `move_input` and attacks by `attack()` (commands); this
## script does not know where they come from (touch, keyboard, or later the
## network). Life, damage taken, knockback and the weapon swing live here.

signal health_changed(current: int, maximum: int)
signal died

const FloatingText = preload("res://scripts/world/floating_text.gd")
const SPEED := 140.0
const WEAPON_DIR := "res://assets/weapons/"
const BASE_OFFSET_Y := -14.0
const HIT_INVULNERABLE_TIME := 0.8
## Enemies closer than this are always hit by a swing, in any direction.
const CLOSE_HIT_DISTANCE := 30.0
## Where the weapon is held, per character sprite (the right hand), in pixels
## from the feet. Sprites not listed use DEFAULT_HAND.
const DEFAULT_HAND := Vector2(9, -7)
const HANDS := {"werewolf": Vector2(12, -5)}

var move_input := Vector2.ZERO
var facing := Vector2.DOWN
var health := 20
var max_health := 20
var is_dead := false
## The equipped weapon (an entry of data/weapons.json) and the damage of one hit.
var weapon: Dictionary = {}
var attack_damage := 3

var _sprite: Sprite2D
var _weapon_node: Node2D
var _weapon_sprite: Sprite2D
var _held_sprite: Sprite2D
var _hand := DEFAULT_HAND
var _trail_timer := 0.0
var _anim_time := 0.0
var _was_moving := false
var _attack_cooldown := 0.0
var _swinging := 0.0
var _invulnerable := 0.0
var _flash := 0.0
var _knockback := Vector2.ZERO
var _knockback_time := 0.0


func _init() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("players")


func setup(sprite_id: String, texture: Texture2D) -> void:
	_hand = HANDS.get(sprite_id, DEFAULT_HAND)
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0, BASE_OFFSET_Y)
	add_child(_sprite)

	_weapon_node = Node2D.new()
	_weapon_node.position = Vector2(0, -10)
	_weapon_node.visible = false
	_weapon_node.z_index = 5
	_weapon_sprite = Sprite2D.new()
	_weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon_sprite.offset = Vector2(0, -16)
	_weapon_node.add_child(_weapon_sprite)
	add_child(_weapon_node)

	# The equipped weapon as it is carried in the hand when not swinging.
	_held_sprite = Sprite2D.new()
	_held_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held_sprite.offset = Vector2(0, -16)
	add_child(_held_sprite)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 8)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	add_child(shape)


## Equips a weapon (an entry of data/weapons.json) and sets the damage of a hit.
func set_weapon(new_weapon: Dictionary, damage: int) -> void:
	weapon = new_weapon
	attack_damage = damage
	var path := WEAPON_DIR + str(new_weapon.get("sprite", "short_sword")) + ".png"
	if _weapon_sprite != null and ResourceLoader.exists(path):
		_weapon_sprite.texture = load(path)
	# The carried weapon is a smaller picture at the same pixel size as the swing.
	var held_path := WEAPON_DIR + str(new_weapon.get("held_sprite", new_weapon.get("sprite", "short_sword"))) + ".png"
	if _held_sprite != null and ResourceLoader.exists(held_path):
		_held_sprite.texture = load(held_path)


func set_health_values(maximum: int, current: int = -1) -> void:
	max_health = maximum
	health = maximum if current < 0 else clampi(current, 0, maximum)
	health_changed.emit(health, max_health)


## Brings the player back after dying, with full life and a moment of safety.
func respawn() -> void:
	is_dead = false
	health = max_health
	_invulnerable = 1.5
	_knockback = Vector2.ZERO
	health_changed.emit(health, max_health)


func take_damage(amount: int, from_direction: Vector2) -> void:
	if is_dead or _invulnerable > 0.0:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -34), "-%d" % amount, Color(1.0, 0.4, 0.4))
	_flash = 0.15
	_invulnerable = HIT_INVULNERABLE_TIME
	_knockback = from_direction.normalized() * 180.0
	_knockback_time = 0.15
	if health <= 0:
		is_dead = true
		_weapon_node.visible = false
		died.emit()


## Swings the equipped weapon in the direction the player faces.
func attack() -> void:
	if is_dead or _attack_cooldown > 0.0 or weapon.is_empty():
		return
	var swing_time := float(weapon.get("swing_time", 0.18))
	_attack_cooldown = float(weapon.get("cooldown", 0.45))
	_swinging = swing_time
	var arc := deg_to_rad(float(weapon.get("arc_degrees", 110.0)))
	var angle := facing.angle()
	# The swing pivots a little in front of the character, not on their body.
	_weapon_node.position = Vector2(0, -10) + facing * float(weapon.get("pivot_offset", 10.0))
	_weapon_node.rotation = angle - arc * 0.5 + PI * 0.5
	_weapon_node.visible = true
	_trail_timer = 0.0
	var tween := create_tween()
	tween.tween_property(_weapon_node, "rotation", angle + arc * 0.5 + PI * 0.5, swing_time)
	tween.tween_callback(func(): _weapon_node.visible = false)
	get_tree().create_timer(swing_time * 0.5).timeout.connect(_apply_hits.bind(angle, arc))


## Damages every enemy inside the swing's arc and reach.
func _apply_hits(angle: float, arc: float) -> void:
	if is_dead:
		return
	var reach := float(weapon.get("reach", 34.0))
	var origin := _weapon_node.global_position
	var body_center := global_position + Vector2(0, -10)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var to_enemy: Vector2 = enemy.global_position + Vector2(0, -8) - origin
		if to_enemy.length() > reach + 10.0:
			continue
		# An enemy right up against the player is hit whichever way they face.
		var point_blank := body_center.distance_to(enemy.global_position + Vector2(0, -8)) < CLOSE_HIT_DISTANCE
		if point_blank or absf(angle_difference(angle, to_enemy.angle())) <= arc * 0.5 + 0.2:
			enemy.take_damage(attack_damage, to_enemy.normalized(), float(weapon.get("knockback", 140.0)))
	# Trees (and later other things) can be hacked at too.
	for prop in get_tree().get_nodes_in_group("destructibles"):
		var to_prop: Vector2 = prop.global_position + Vector2(0, -8) - origin
		if to_prop.length() > reach + 12.0:
			continue
		if absf(angle_difference(angle, to_prop.angle())) <= arc * 0.5 + 0.25:
			prop.take_damage(attack_damage, to_prop.normalized())


func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_swinging = maxf(0.0, _swinging - delta)
	_invulnerable = maxf(0.0, _invulnerable - delta)
	_flash = maxf(0.0, _flash - delta)
	if is_dead:
		velocity = Vector2.ZERO
		return
	var direction := move_input + _keyboard_direction()
	if direction.length() > 0.1:
		facing = direction.normalized()
	if _knockback_time > 0.0:
		_knockback_time -= delta
		velocity = _knockback
	else:
		var speed := SPEED * (0.6 if _swinging > 0.0 else 1.0)
		velocity = direction.limit_length(1.0) * speed
	move_and_slide()


@warning_ignore("integer_division")
func _process(delta: float) -> void:
	if _sprite == null:
		return
	var moving := velocity.length() > 1.0 and _knockback_time <= 0.0
	if moving != _was_moving:
		_was_moving = moving
		_anim_time = 0.0
	_anim_time += delta

	# Pixel-shift animation: a quick hop and sway while walking, a slow
	# one-pixel "breathing" bob while standing still.
	var offset := Vector2(0, BASE_OFFSET_Y)
	if moving:
		var step := int(_anim_time / 0.12) % 2
		offset.y -= 2.0 * step
		offset.x = 1.0 if step == 0 else -1.0
	else:
		var breath := int(_anim_time / 0.6) % 2
		offset.y += 1.0 * breath
	# Line the picture up with the 2-unit art-pixel grid of the world.
	var snap := (global_position / 2.0).round() * 2.0 - global_position
	offset += snap
	_sprite.offset = offset

	if absf(velocity.x) > 1.0 and _knockback_time <= 0.0:
		_sprite.flip_h = velocity.x < 0.0

	var tint := Color.WHITE
	if _flash > 0.0:
		tint = Color(1.0, 0.45, 0.45)
	if _invulnerable > 0.0 and (Time.get_ticks_msec() / 80) % 2 == 0:
		tint.a = 0.45
	_sprite.modulate = tint

	# The weapon in the hand, on the side the character faces.
	var side := -1.0 if _sprite.flip_h else 1.0
	_held_sprite.visible = _swinging <= 0.0 and not is_dead and _held_sprite.texture != null
	_held_sprite.position = Vector2(side * _hand.x + offset.x, _hand.y + (offset.y - BASE_OFFSET_Y))
	_held_sprite.rotation = side * 0.3
	_held_sprite.modulate = Color(tint.r, tint.g, tint.b, tint.a)

	# A short trail behind the blade during a swing.
	if _swinging > 0.0:
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer = 0.02
			_spawn_trail()


func _keyboard_direction() -> Vector2:
	# Convenience for testing on a computer.
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1.0
	if Input.is_physical_key_pressed(KEY_SPACE):
		attack()
	return v


## One fading copy of the blade at its current angle; a few in a row make a trail.
func _spawn_trail() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = _weapon_sprite.texture
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.offset = _weapon_sprite.offset
	ghost.position = _weapon_node.position
	ghost.rotation = _weapon_node.rotation
	ghost.modulate = Color(0.85, 0.92, 1.0, 0.5)
	ghost.z_index = 4
	add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.17)
	tween.tween_callback(ghost.queue_free)
