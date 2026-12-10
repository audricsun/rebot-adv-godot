extends Area2D
## Water volume. The Cloud Carp is restricted to these bounds, and the level can
## query the group to draw splashes or prevent walking.

@export var size := Vector2(320.0, 100.0)
@export var shallow := false


func _ready() -> void:
	add_to_group(&"water")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size * 0.5
	add_child(shape)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.28, 0.38, 0.55))
	draw_rect(Rect2(0.0, 0.0, size.x, 3.0), Color(0.35, 0.7, 0.85, 0.7))
	var y := 8.0
	while y < size.y:
		draw_line(Vector2(4.0, y), Vector2(size.x - 4.0, y),
			Color(0.3, 0.65, 0.8, 0.16), 1.0)
		y += 12.0


func contains_point(point: Vector2) -> bool:
	return Rect2(global_position, size).has_point(point)
