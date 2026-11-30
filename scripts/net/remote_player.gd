extends Node2D
## Another player in the world: a picture of their character that follows the
## position sent over the network. On the host it also stands in for the guest, so
## slimes can chase and hurt them (the damage is passed on to the guest's phone).

const CharacterSprites = preload("res://scripts/character/character_sprites.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")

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


func setup(character: Dictionary, label_text: String) -> void:
	display_name = label_text
	_sprite = Sprite2D.new()
	_sprite.texture = CharacterSprites.for_character(character)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0, -14)
	add_child(_sprite)
	add_child(UiTheme.world_label(label_text, -52))


func apply_state(pos: Vector2, moving: bool, dead: bool) -> void:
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


func take_damage(amount: int, from_direction: Vector2) -> void:
	if damage_sink.is_valid():
		damage_sink.call(peer_id, amount, from_direction)
