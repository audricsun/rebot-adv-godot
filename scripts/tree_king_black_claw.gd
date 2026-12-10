class_name TreeKingBlackClaw
extends Node2D
## Phase-two black claw: a short telegraph, then a grab at one spot.

@export var telegraph_time := 0.6
@export var active_time := 0.3
@export var damage := 100
@export var radius := 28.0

var _left := 0.0
var _active_left := 0.0
var _struck := false


func _ready() -> void:
	_left = telegraph_time
	set_process(true)


func _process(delta: float) -> void:
	if _active_left > 0.0:
		_active_left = maxf(_active_left - delta, 0.0)
		queue_redraw()
		if _active_left <= 0.0:
			queue_free()
		return

	_left = maxf(_left - delta, 0.0)
	queue_redraw()
	if _left <= 0.0 and not _struck:
		_struck = true
		_active_left = active_time
		_apply_damage()
		_fx("shadow/grasping-hands", global_position, false, 1.0)


func _apply_damage() -> void:
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node2D) or not node.has_method(&"take_damage"):
			continue
		var centre := (node as Node2D).global_position + Vector2(0.0, -16.0)
		if centre.distance_to(global_position) <= radius:
			var dir := signf(centre.x - global_position.x)
			node.call(&"take_damage", damage, 1.0 if dir == 0.0 else dir)


func force_strike() -> void:
	if _struck:
		return
	_struck = true
	_active_left = active_time
	_apply_damage()
	_fx("shadow/grasping-hands", global_position, false, 1.0)
	queue_redraw()


func _fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	return lib.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6) as Node2D


func _draw() -> void:
	if _struck:
		draw_circle(Vector2.ZERO, radius, Color(0.02, 0.0, 0.03, 0.95))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20,
			Color(0.65, 0.1, 0.7, 0.9), 3.0)
	else:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20,
			Color(0.55, 0.1, 0.65, 0.55), 2.0)
		draw_line(Vector2(0.0, -radius), Vector2(0.0, radius),
			Color(0.55, 0.1, 0.65, 0.4), 1.0)
