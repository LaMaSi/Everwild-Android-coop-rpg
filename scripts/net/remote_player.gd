extends Node2D
## Another player in the world: a picture of their character that follows the
## position sent over the network. On the host it also stands in for the guest, so
## slimes can chase and hurt them (the damage is passed on to the guest's phone).

const CharacterSprites = preload("res://scripts/character/character_sprites.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const GameData = preload("res://scripts/character/game_data.gd")
const WEAPON_DIR := "res://assets/weapons/"
const HAND := Vector2(9, -7)

var peer_id := 0
var display_name := ""
var is_dead := false
## Called with (peer_id, amount, direction) when something hurts this player.
var damage_sink: Callable

var _sprite: Sprite2D
var _target := Vector2.ZERO
var _moving := false
var _has_target := false
var _time := 0.0
var _face := Vector2.DOWN
var _held: Sprite2D
var _swing_node: Node2D
var _swing_sprite: Sprite2D
var _swinging := false


func setup(character: Dictionary, label_text: String) -> void:
	display_name = label_text
	_sprite = Sprite2D.new()
	_sprite.texture = CharacterSprites.for_character(character)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0, -14)
	add_child(_sprite)
	_held = Sprite2D.new()
	_held.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_held)
	_swing_node = Node2D.new()
	_swing_node.visible = false
	_swing_node.z_index = 5
	_swing_sprite = Sprite2D.new()
	_swing_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_swing_node.add_child(_swing_sprite)
	add_child(_swing_node)
	add_child(UiTheme.world_label(label_text, -52))
	show_weapon(str(character.get("equipped_weapon", "short_sword")))


## The weapon carried in the hand.
func show_weapon(weapon_id: String) -> void:
	var weapon: Dictionary = GameData.weapons().get(weapon_id, {})
	var path := WEAPON_DIR + str(weapon.get("held_sprite", weapon.get("sprite", "short_sword"))) + ".png"
	if _held != null and ResourceLoader.exists(path):
		_held.texture = load(path)
		_held.offset = Vector2(0, -_held.texture.get_height() / 2.0)


## Shows the other player's swing (no damage: the real hit happens on their phone).
func play_swing(weapon_id: String, facing: Vector2) -> void:
	var weapon: Dictionary = GameData.weapons().get(weapon_id, {})
	if weapon.is_empty() or _swing_node == null:
		return
	show_weapon(weapon_id)
	var path := WEAPON_DIR + str(weapon.get("sprite", "short_sword")) + ".png"
	if not ResourceLoader.exists(path):
		return
	_swing_sprite.texture = load(path)
	_swing_sprite.offset = Vector2(0, -_swing_sprite.texture.get_height() / 2.0)
	var arc := deg_to_rad(float(weapon.get("arc_degrees", 110.0)))
	var swing_time := float(weapon.get("swing_time", 0.18))
	var angle := facing.angle()
	_swing_node.position = Vector2(0, -10) + facing * float(weapon.get("pivot_offset", 10.0))
	_swing_node.rotation = angle - arc * 0.5 + PI * 0.5
	_swing_node.visible = true
	_swinging = true
	var tween := create_tween()
	tween.tween_property(_swing_node, "rotation", angle + arc * 0.5 + PI * 0.5, swing_time)
	tween.tween_callback(
		func() -> void:
			_swing_node.visible = false
			_swinging = false
	)


func apply_state(pos: Vector2, moving: bool, dead: bool, face: Vector2 = Vector2.DOWN) -> void:
	_face = face
	_target = pos
	_moving = moving
	is_dead = dead
	if _sprite != null:
		_sprite.modulate = Color(1, 1, 1, 0.35) if dead else Color.WHITE
	if not _has_target:
		_has_target = true
		position = pos


func _process(delta: float) -> void:
	_time += delta
	if _has_target:
		position = position.lerp(_target, minf(1.0, delta * 14.0))
	if _sprite != null:
		var bob := absf(sin(_time * 12.0)) * 2.0 if _moving and not is_dead else 0.0
		_sprite.offset = Vector2(0, -14.0 - roundf(bob / 2.0) * 2.0)
		if absf(_face.x) > 0.1:
			_sprite.flip_h = _face.x < 0.0
		var side := -1.0 if _sprite.flip_h else 1.0
		_held.visible = not _swinging and not is_dead and _held.texture != null
		_held.position = Vector2(side * HAND.x, HAND.y + _sprite.offset.y + 14.0)
		_held.rotation = side * 0.3


func take_damage(amount: int, from_direction: Vector2) -> void:
	if damage_sink.is_valid():
		damage_sink.call(peer_id, amount, from_direction)
