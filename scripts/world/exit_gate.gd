extends Area2D
## A place to leave an island. Walking onto it asks to travel to the paired
## exit on another island. Origin is at the gate's base.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

signal entered(info: Dictionary)

var info: Dictionary = {}
## Which way the pier reaches into the water: "s", "n", "e" or "w".
var facing := "s"


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 40)
	shape.shape = rect
	shape.position = Vector2(0, -14)
	add_child(shape)
	body_entered.connect(_on_body_entered)

	var dock: Texture2D = load("res://assets/world/dock_%s.png" % facing)
	var width := float(dock.get_width())
	var height := float(dock.get_height())
	# Where the pier meets the land, in the picture (see tools/make_dock_art.py).
	var anchor := Vector2(14.0, 0.0)
	match facing:
		"n":
			anchor = Vector2(width - 14.0, height)
		"e":
			anchor = Vector2(0.0, height - 14.0)
		"w":
			anchor = Vector2(width, 14.0)
	var sprite := Sprite2D.new()
	sprite.texture = dock
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.offset = -anchor
	add_child(sprite)

	add_child(UiTheme.world_label("Dock", -62, 150.0))


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("players"):
		entered.emit(info)
