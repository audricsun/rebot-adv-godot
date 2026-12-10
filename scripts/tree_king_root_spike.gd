class_name TreeKingRootSpike
extends Node2D
## A hole that telegraphs for 3 seconds, then a giant root thrusts upward.

@export var telegraph_time := 3.0
@export var active_time := 0.45
@export var damage := 60
@export var radius := 20.0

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
		_fx("custom/root-eruption", global_position, false, 1.0)


func _apply_damage() -> void:
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node2D) or not node.has_method(&"take_damage"):
			continue
		var centre := (node as Node2D).global_position + Vector2(0.0, -16.0)
		if absf(centre.x - global_position.x) <= radius \
				and centre.y > global_position.y - 90.0:
			var dir := signf(centre.x - global_position.x)
			node.call(&"take_damage", damage, 1.0 if dir == 0.0 else dir)


## Test helper: skip the telegraph and strike now.
func force_strike() -> void:
	if _struck:
		return
	_struck = true
	_active_left = active_time
	_apply_damage()
	_fx("custom/root-eruption", global_position, false, 1.0)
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
		draw_rect(Rect2(-7.0, -72.0, 14.0, 72.0), Color("4a3318"))
		draw_rect(Rect2(-5.0, -72.0, 4.0, 72.0), Color("7d5a2c"))
		draw_circle(Vector2(0.0, -72.0), 5.0, Color("a87a3a"))
	else:
		draw_circle(Vector2.ZERO, radius, Color(0.1, 0.07, 0.04, 0.75))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24,
			Color("a87a3a"), 2.0)
		var ratio := 1.0 - clampf(_left / maxf(telegraph_time, 0.001), 0.0, 1.0)
		draw_arc(Vector2.ZERO, radius + 4.0, -PI / 2.0,
			-PI / 2.0 + TAU * ratio, 24, Color("e0a54a"), 1.5)
