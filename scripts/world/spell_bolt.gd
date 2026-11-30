extends Area2D
## A spell projectile (the "Spark"): flies in a straight line and hurts the first
## enemy it touches. It stops at walls and trees. Origin is the bolt's centre.

var direction := Vector2.RIGHT
var speed := 240.0
var max_distance := 230.0
var damage := 3
var knockback := 160.0

var _travelled := 0.0
var _done := false


func _init() -> void:
	# It looks for the world (layer 1) and enemies (layer 2), and has no body of
	# its own, so nothing collides with it.
	collision_layer = 0
	collision_mask = 3
	z_index = 4


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _done:
		return
	var step := speed * delta
	position += direction * step
	_travelled += step
	queue_redraw()
	if _travelled >= max_distance:
		_finish()


func _on_body_entered(body: Node2D) -> void:
	if _done or body.is_in_group("players"):
		return
	if body.is_in_group("enemies"):
		body.take_damage(damage, direction, knockback)
	_finish()


func _finish() -> void:
	_done = true
	set_deferred("monitoring", false)
	# A small burst of sparks where it ended.
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 7:
		var spark := ColorRect.new()
		spark.color = Color(0.7, 0.95, 1.0) if i % 2 == 0 else Color(1, 1, 1)
		spark.size = Vector2(2, 2)
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.position = Vector2(-1, -1)
		add_child(spark)
		var tween := spark.create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "position", Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0)), 0.3)
		tween.tween_property(spark, "modulate:a", 0.0, 0.3)
	get_tree().create_timer(0.32).timeout.connect(queue_free)
	queue_redraw()


func _draw() -> void:
	if _done:
		return
	# A glowing pixel orb with a short fading tail (all in 2-unit art pixels).
	for i in range(1, 5):
		var tail := -direction * float(i) * 4.0
		draw_rect(Rect2((tail - Vector2(1, 1)).round(), Vector2(2, 2)), Color(0.45, 0.8, 1.0, 0.55 - i * 0.1))
	draw_rect(Rect2(-3, -3, 6, 6), Color(0.35, 0.7, 1.0))
	draw_rect(Rect2(-1, -1, 2, 2), Color(1, 1, 1))
