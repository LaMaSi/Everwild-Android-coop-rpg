extends CharacterBody2D
## A player character. Origin is at the character's feet.
##
## Movement is driven by `move_input` (a "move command"); this script does not
## know where the command comes from (touch, keyboard, or later the network).

const SPEED := 140.0
const SPRITE_DIR := "res://assets/sprites/"
const BASE_OFFSET_Y := -14.0

var move_input := Vector2.ZERO

var _sprite: Sprite2D
var _anim_time := 0.0
var _was_moving := false


func _init() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("players")


func setup(sprite_id: String) -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = load(SPRITE_DIR + sprite_id + ".png")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0, BASE_OFFSET_Y)
	add_child(_sprite)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 8)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	add_child(shape)


func _physics_process(_delta: float) -> void:
	var direction := move_input + _keyboard_direction()
	velocity = direction.limit_length(1.0) * SPEED
	move_and_slide()


func _process(delta: float) -> void:
	if _sprite == null:
		return
	var moving := velocity.length() > 1.0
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
	_sprite.offset = offset

	if absf(velocity.x) > 1.0:
		_sprite.flip_h = velocity.x < 0.0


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
	return v
