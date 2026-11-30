extends StaticBody2D
## A solid object placed in an island: "tree", "rock", or "npc" (a standing
## character sprite). Origin is at the object's base so y-sorting works.
## Trees and rocks are pixel art at the same pixel size as the characters.
## Trees can be chopped down: each hit shakes the tree and knocks off leaves, and
## after enough hits it falls over and leaves a stump.

const SPRITE_DIR := "res://assets/sprites/"
const WORLD_DIR := "res://assets/world/"
const TREE_HEALTH := 10
const LEAF_COLORS := {"grass": Color(0.20, 0.46, 0.22), "snow": Color(0.86, 0.91, 0.96)}

var kind := "tree"
var sprite_id := ""
## The biome decides which picture is used ("grass" or "snow").
var biome_id := "grass"
var health := TREE_HEALTH

var _sprite: Sprite2D
var _shape: CollisionShape2D
var _destroyed := false
var _base_offset := Vector2.ZERO


func _ready() -> void:
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	match kind:
		"tree":
			rect.size = Vector2(12, 8)
		"rock":
			rect.size = Vector2(20, 12)
		_:
			rect.size = Vector2(14, 8)
	_shape.shape = rect
	_shape.position = Vector2(0, -4)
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
	if kind == "tree":
		add_to_group("destructibles")


## The picture for this kind of object in this biome (grass if there is none).
func _picture(picture_kind: String) -> Texture2D:
	var path := WORLD_DIR + "%s_%s.png" % [picture_kind, biome_id]
	if not ResourceLoader.exists(path):
		path = WORLD_DIR + "%s_grass.png" % picture_kind
	return load(path)


## Called by the player's weapon swing.
func take_damage(amount: int, from_direction: Vector2, _knockback: float = 0.0) -> void:
	if _destroyed or kind != "tree":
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
	var color: Color = LEAF_COLORS.get(biome_id, LEAF_COLORS["grass"])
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
