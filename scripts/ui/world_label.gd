extends Label
## A name hanging in the world that fades in when the player is close and fades out
## when they walk away, so names do not pile up on top of each other. Made by
## UiTheme.world_label (with a radius).

## Distance (world units) within which the name is shown.
var radius := 100.0

var _timer := 0.0
var _target := 0.0


func _ready() -> void:
	modulate.a = 0.0
	visible = false
	_timer = 0.0


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.15
		_target = _wanted_alpha()
	var alpha := move_toward(modulate.a, _target, delta * 4.0)
	modulate.a = alpha
	visible = alpha > 0.01


func _wanted_alpha() -> float:
	var anchor: Node2D = get_parent() as Node2D
	var here := anchor.global_position if anchor != null else global_position
	var nearest := INF
	for node in get_tree().get_nodes_in_group("players"):
		# Only the player on this phone counts.
		if node.has_method("attack"):
			nearest = minf(nearest, here.distance_to((node as Node2D).global_position))
	if nearest == INF:
		return 1.0
	return 1.0 if nearest <= radius else 0.0
