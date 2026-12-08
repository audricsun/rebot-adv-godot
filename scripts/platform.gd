@tool
class_name LevelPlatform
extends StaticBody2D
## Greybox platform slab.
##
## The node origin is the top-left corner; `size` drives both the collision flat
## box and the drawn block, so a level is editable straight from the inspector.
## Swap this for a TileMapLayer once the real tileset exists.

const BODY := Color("#151c28")
const TOP := Color("#2a374b")
const EDGE := Color("#1d2736")
const ACCENT := Color(0.369, 0.761, 0.961, 0.30)
const LIP := Color("#0b0f16")
const SEAM := Color(0.0, 0.0, 0.0, 0.35)

@export var size := Vector2(64.0, 16.0):
	set(value):
		size = value.max(Vector2(4.0, 4.0))
		if is_node_ready():
			_apply()

## Ledge-style platforms: stand on top, pass through from below and the sides.
@export var one_way := false:
	set(value):
		one_way = value
		if is_node_ready():
			_apply()

@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_apply()


func _apply() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape
	_collision.position = size * 0.5
	_collision.one_way_collision = one_way
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BODY)
	draw_rect(Rect2(0.0, 0.0, size.x, 2.0), TOP)
	draw_rect(Rect2(0.0, 2.0, size.x, 2.0), EDGE)
	draw_rect(Rect2(0.0, 0.0, size.x, 1.0), ACCENT)
	draw_rect(Rect2(0.0, size.y - 2.0, size.x, 2.0), LIP)

	var x := 18.0
	while x < size.x - 4.0:
		draw_rect(Rect2(x, 4.0, 1.0, size.y - 4.0), SEAM)
		x += 22.0
