extends Node2D
## A harvestable plant lying on the ground (herb, mushroom, berries, and the
## frost versions). Walk up and press Interact to pick it. Origin is at its base.

signal harvested(plant: Node2D)

const WORLD_DIR := "res://assets/world/"

var plant_id := "herb"
## Stays the same every time the island is built, so a picked plant is remembered.
var uid := 0

var _sprite: Sprite2D
var _taken := false


func _ready() -> void:
	add_to_group("plants")
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var path := WORLD_DIR + "plant_%s.png" % plant_id
	if ResourceLoader.exists(path):
		_sprite.texture = load(path)
		_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	add_child(_sprite)


## Picks the plant. Returns the item it gives (the same id as the plant), or ""
## if it was already taken.
func harvest() -> String:
	if _taken:
		return ""
	_taken = true
	remove_from_group("plants")
	harvested.emit(self)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_sprite, "scale", Vector2(1.3, 1.3), 0.18)
	tween.tween_property(_sprite, "modulate:a", 0.0, 0.18)
	tween.chain().tween_callback(queue_free)
	return plant_id
