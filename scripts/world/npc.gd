extends StaticBody2D
## A person who gives tasks. Stands near the town they live in. Press Interact
## next to them to talk. Origin is at their feet.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SPRITE_DIR := "res://assets/sprites/"

## The name of the town (the key in data/npcs.json).
var town := ""
var display_name := ""
var sprite_id := "adventurer"
## "tasks" (gives tasks), "shop" (sells things) or "inn" (serves meals).
var role := "tasks"
## Which shop (key in data/shops.json) for role "shop".
var data_id := ""


func _ready() -> void:
	add_to_group("npcs")
	var path := SPRITE_DIR + sprite_id + ".png"
	if not ResourceLoader.exists(path):
		path = SPRITE_DIR + "adventurer.png"
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(0, -14)
	add_child(sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 8)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	add_child(shape)
	add_child(UiTheme.world_label(display_name, -50, 90.0, 5))
