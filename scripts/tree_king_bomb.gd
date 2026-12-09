class_name TreeKingBomb
extends Node2D
## Bomb spat by the Tree King. Telegraphs on the ground, then explodes.

signal exploded(at: Vector2, damage: int)

@export var fuse := 1.0
@export var damage := 40
@export var radius := 28.0

var _left := 0.0
var _done := false


func _ready() -> void:
	_left = fuse
	set_process(true)


func _process(delta: float) -> void:
	if _done:
		return
	_left -= delta
	queue_redraw()
	if _left <= 0.0:
		explode()


func explode() -> void:
	if _done:
		return
	_done = true
	_apply_damage()
	_fx("explosions/grenade", global_position, false, 1.0)
	exploded.emit(global_position, damage)
	queue_free()


func _apply_damage() -> void:
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node2D) or not node.has_method(&"take_damage"):
			continue
		var centre := (node as Node2D).global_position + Vector2(0.0, -16.0)
		if centre.distance_to(global_position) <= radius:
			var dir := signf(centre.x - global_position.x)
			node.call(&"take_damage", damage, 1.0 if dir == 0.0 else dir)


func _fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	return lib.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6) as Node2D


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
	draw_circle(Vector2.ZERO, 7.0, Color(0.15, 0.12, 0.1, 0.95))
	draw_circle(Vector2.ZERO, 4.0, Color("e0a54a"))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24,
		Color(1.0, 0.45, 0.2, 0.25 + 0.35 * pulse), 1.5)
