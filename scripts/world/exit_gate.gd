extends Area2D
## A place to leave an island. Walking onto it asks to travel to the paired
## exit on another island. Origin is at the gate's base.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

signal entered(info: Dictionary)

var info: Dictionary = {}


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 40)
	shape.shape = rect
	shape.position = Vector2(0, -14)
	add_child(shape)
	body_entered.connect(_on_body_entered)

	var dock: Texture2D = load("res://assets/world/dock.png")
	var sprite := Sprite2D.new()
	sprite.texture = dock
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(0, -dock.get_height() / 2.0)
	add_child(sprite)

	add_child(UiTheme.world_label("> " + str(info.get("to_name", "?")), -62))


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("players"):
		entered.emit(info)
