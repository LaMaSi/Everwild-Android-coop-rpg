extends StaticBody2D
## A solid object placed in an island. Kinds: "tree", "pine" (needle tree),
## "rock", "rock2" (tall boulder), "rock3" (small stones), "log", and "npc" (a
## standing character sprite). Origin is at the object's base so y-sorting works.
## Trees and pines can be chopped down: each hit shakes the tree and knocks off
## needles or leaves, and after enough hits it falls over and leaves a stump.

signal felled(uid: int)

const SPRITE_DIR := "res://assets/sprites/"
const WORLD_DIR := "res://assets/world/"
const HEALTH := {"tree": 10, "pine": 8, "cactus": 7, "cactus_tall": 6}
const COLLISION := {
	"tree": Vector2(12, 8),
	"pine": Vector2(10, 8),
	"cactus": Vector2(10, 8),
	"cactus_tall": Vector2(8, 8),
	"rock": Vector2(20, 12),
	"rock2": Vector2(14, 10),
	"rock3": Vector2(24, 8),
	"log": Vector2(24, 8),
}
const LEAF_COLORS := {
	"tree": {"grass": Color(0.20, 0.46, 0.22), "snow": Color(0.95, 0.97, 1.0)},
	"pine": {"grass": Color(0.12, 0.36, 0.22), "snow": Color(0.90, 0.94, 1.0)},
	"cactus": {"grass": Color(0.36, 0.58, 0.32), "desert": Color(0.40, 0.62, 0.35)},
	"cactus_tall": {"grass": Color(0.36, 0.58, 0.32), "desert": Color(0.40, 0.62, 0.35)},
}

var kind := "tree"
var sprite_id := ""
## The biome decides which picture is used ("grass" or "snow").
var biome_id := "grass"
## A number that stays the same for this object every time the island is built
## (so a chopped tree can be remembered).
var uid := 0
var health := 10

var _sprite: Sprite2D
var _shape: CollisionShape2D
var _destroyed := false
var _base_offset := Vector2.ZERO


func _ready() -> void:
	health = int(HEALTH.get(kind, 10))
	if kind != "stump":
		_shape = CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = COLLISION.get(kind, Vector2(14, 8))
		_shape.shape = rect
		_shape.position = Vector2(0, -rect.size.y * 0.5)
		add_child(_shape)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == "npc":
		_sprite.texture = load(SPRITE_DIR + sprite_id + ".png")
		_sprite.offset = Vector2(0, -14)
	else:
		_sprite.texture = _picture(kind)
		_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	_base_offset = _sprite.offset
	add_child(_sprite)
	if HEALTH.has(kind):
		add_to_group("destructibles")


## The picture for this kind of object in this biome (grass if there is none).
func _picture(picture_kind: String) -> Texture2D:
	var path := WORLD_DIR + "%s_%s.png" % [picture_kind, biome_id]
	if not ResourceLoader.exists(path):
		path = WORLD_DIR + "%s_grass.png" % picture_kind
	return load(path)


## Called by the player's weapon swing.
func take_damage(amount: int, from_direction: Vector2, _knockback: float = 0.0) -> void:
	if _destroyed or not HEALTH.has(kind):
		return
	health -= amount
	_shake()
	_knock_off_leaves()
	if health <= 0:
		_fall(from_direction)


func _shake() -> void:
	var base := _base_offset
	var tween := create_tween()
	tween.tween_property(_sprite, "offset", base + Vector2(3, 0), 0.04)
	tween.tween_property(_sprite, "offset", base + Vector2(-3, 0), 0.06)
	tween.tween_property(_sprite, "offset", base, 0.04)


## A few leaf-coloured specks fly off.
func _knock_off_leaves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var colors: Dictionary = LEAF_COLORS.get(kind, LEAF_COLORS["tree"])
	var color: Color = colors.get(biome_id, colors["grass"])
	for i in 6:
		var speck := ColorRect.new()
		speck.color = color if i % 3 != 0 else Color(0.40, 0.28, 0.16)
		speck.size = Vector2(2, 2)
		speck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		speck.position = Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-34.0, -20.0))
		speck.z_index = 3
		add_child(speck)
		var tween := speck.create_tween()
		tween.set_parallel(true)
		tween.tween_property(speck, "position", speck.position + Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(10.0, 26.0)), 0.5)
		tween.tween_property(speck, "modulate:a", 0.0, 0.5)
		tween.chain().tween_callback(speck.queue_free)


## The tree topples away from the hit, fades, and a stump stays behind.
func _fall(from_direction: Vector2) -> void:
	_destroyed = true
	remove_from_group("destructibles")
	_shape.set_deferred("disabled", true)
	felled.emit(uid)
	var side := 1.0 if from_direction.x >= 0.0 else -1.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_sprite, "rotation", side * 1.3, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_sprite, "modulate:a", 0.0, 0.25).set_delay(0.3)
	tween.chain().tween_callback(_leave_stump)


func _leave_stump() -> void:
	_sprite.queue_free()
	var stump := Sprite2D.new()
	stump.texture = _picture("stump")
	stump.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stump.offset = Vector2(0, -stump.texture.get_height() / 2.0)
	add_child(stump)
