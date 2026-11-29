extends CharacterBody2D
## A player character. Origin is at the character's feet.
##
## Movement is driven by `move_input` (a "move command"); this script does not
## know where the command comes from (touch, keyboard, or later the network).

const SPEED := 90.0
const SPRITE_DIR := "res://assets/sprites/"

var move_input := Vector2.ZERO


func _init() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func setup(sprite_id: String) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load(SPRITE_DIR + sprite_id + ".png")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(0, -14)
	add_child(sprite)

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
