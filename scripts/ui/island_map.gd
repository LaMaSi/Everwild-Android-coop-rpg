extends Control
## A small map of the current island. Only the parts the player has seen are
## drawn (everything else stays dark), with markers for places, exits and the
## merchant once they have been seen, and for the player.

const COLORS := {
	"exit": Color(0.62, 0.42, 0.20),
	"town": Color(0.85, 0.30, 0.25),
	"village": Color(0.85, 0.30, 0.25),
	"bandit": Color(0.70, 0.15, 0.55),
	"dungeon": Color(0.25, 0.25, 0.35),
	"merchant": Color(0.30, 0.55, 0.95),
}

var _texture: ImageTexture
var _cols := 1
var _rows := 1
var _pixel := 2
var _markers: Array = []
var _player_tile := Vector2i.ZERO
var _blink := 0.0


## Fills the map from an island. `player_tile` is where the player stands.
func show_island(island: Node2D, player_tile: Vector2i) -> void:
	_cols = island.cols
	_rows = island.rows
	_pixel = clampi(int(300.0 / float(_cols)), 2, 6)
	_texture = ImageTexture.create_from_image(island.map_image())
	_markers = island.map_markers()
	_player_tile = player_tile
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(_cols * _pixel, _rows * _pixel)
	queue_redraw()


func _process(delta: float) -> void:
	_blink += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if _texture == null:
		return
	draw_texture_rect(_texture, Rect2(Vector2.ZERO, Vector2(_cols * _pixel, _rows * _pixel)), false)
	draw_rect(Rect2(Vector2.ZERO, Vector2(_cols * _pixel, _rows * _pixel)), Color(0.5, 0.4, 0.22), false, 2.0)
	for marker in _markers:
		if not bool(marker["seen"]):
			continue
		var tile: Vector2i = marker["tile"]
		var color: Color = COLORS.get(str(marker["kind"]), Color(0.9, 0.9, 0.9))
		var center := Vector2((tile.x + 0.5) * _pixel, (tile.y + 0.5) * _pixel)
		draw_rect(Rect2(center - Vector2(4, 4), Vector2(8, 8)), Color(0.08, 0.06, 0.05))
		draw_rect(Rect2(center - Vector2(3, 3), Vector2(6, 6)), color)
	# The player: a gold square that blinks.
	var here := Vector2((_player_tile.x + 0.5) * _pixel, (_player_tile.y + 0.5) * _pixel)
	var glow := 0.6 + 0.4 * sin(_blink * 6.0)
	draw_rect(Rect2(here - Vector2(5, 5), Vector2(10, 10)), Color(0.08, 0.06, 0.05))
	draw_rect(Rect2(here - Vector2(4, 4), Vector2(8, 8)), Color(1.0, 0.9, 0.3, glow))
