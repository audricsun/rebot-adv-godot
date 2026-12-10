class_name TreeKingLightWave
extends Node2D
## Low horizontal cannon wave. Players standing on floating platforms are safe.

@export var speed := 210.0
@export var damage := 130
@export var direction := -1.0
@export var max_lifetime := 4.0
@export var half_width := 10.0
@export var height := 18.0

var _life := 0.0
var _done := false


func _ready() -> void:
	_attach_beam()


## Arcane beam rides along with the wave (child node) and is freed with it.
func _attach_beam() -> void:
	if not is_inside_tree():
		return
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return
	var beam := lib.call(&"loop_effect", "arcane/arcane-beam", global_position,
		self, direction < 0.0, 1.0, {}, 5) as Node2D
	if beam:
		beam.position = Vector2.ZERO


func _process(delta: float) -> void:
	if _done:
		return
	_life += delta
	global_position.x += direction * speed * delta
	_apply_damage()
	if _life >= max_lifetime:
		queue_free()
	queue_redraw()


func _apply_damage() -> void:
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node2D) or not node.has_method(&"take_damage"):
			continue
		var body := node as Node2D
		if absf(body.global_position.x - global_position.x) > half_width + 8.0:
			continue
		# The wave travels under the platforms; standing on one is a safe spot.
		if body.global_position.y < global_position.y - 8.0:
			continue
		var dir := signf(body.global_position.x - global_position.x)
		node.call(&"take_damage", damage, 1.0 if dir == 0.0 else dir)
		_done = true
		queue_free()
		return


func _draw() -> void:
	var rect := Rect2(-half_width, -height * 0.5, half_width * 2.0, height)
	draw_rect(rect, Color(0.45, 0.9, 1.0, 0.75))
	draw_rect(Rect2(-half_width, -3.0, half_width * 2.0, 6.0),
		Color(0.9, 1.0, 1.0, 0.95))
