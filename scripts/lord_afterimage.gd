class_name LordAfterimage
extends Node2D
## 残影 / Afterimage left behind by the Lord of Binding's charge.
##
## The ghost pulses for `fuse` seconds, then explodes for `damage` in `radius`.
## It only ever hurts nodes in the `player` group and removes itself after the
## short burst flash. Drawn at runtime so no extra texture/sheet is needed.

signal exploded(at: Vector2)

@export var fuse := 3.0
@export var damage := 20
@export var radius := 34.0
@export var flash_time := 0.28
@export var tint := Color(0.85, 0.15, 0.2, 0.5)

var _age := 0.0
var _burst := -1.0
var _done := false


func _ready() -> void:
	add_to_group(&"lord_afterimages")
	z_index = 2
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _burst < 0.0:
		if _age >= fuse:
			_explode()
	else:
		_burst += delta
		if _burst >= flash_time:
			queue_free()
	queue_redraw()


func _explode() -> void:
	if _done:
		return
	_done = true
	_burst = 0.0
	var centre := global_position + Vector2(0.0, -42.0)
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(&"player"):
			if not (node is Node2D) or not node.has_method(&"take_damage"):
				continue
			var target := node as Node2D
			var centre_of_body := target.global_position + Vector2(0.0, -16.0)
			if centre_of_body.distance_to(centre) > radius:
				continue
			var dir := signf(centre_of_body.x - centre.x)
			target.call(&"take_damage", damage, 1.0 if dir == 0.0 else dir)
	if get_node_or_null("/root/Combat"):
		Combat.burst(centre, Color("ff3040"), 10, 120.0)
		Combat.shake(0.3)
	exploded.emit(global_position)


func _draw() -> void:
	var centre := Vector2(0.0, -42.0)
	if _burst < 0.0:
		# The ghost breathes brighter as the fuse runs out.
		var k := clampf(_age / maxf(fuse, 0.01), 0.0, 1.0)
		var pulse := 0.75 + 0.25 * sin(_age * 14.0)
		var alpha: float = tint.a * (0.55 + 0.45 * k) * pulse
		draw_circle(centre, 25.0, Color(tint, alpha))
		draw_arc(centre, 25.0, 0.0, TAU, 24,
			Color(1.0, 0.45, 0.4, 0.35 * k), 1.0)
		draw_circle(centre, 5.0, Color(1.0, 0.75, 0.75, 0.35 * k))
		# trailing chains
		for i in 3:
			var y := -18.0 - float(i) * 22.0
			draw_line(Vector2(-28.0, y), Vector2(-44.0, y + 6.0),
				Color(1.0, 0.35, 0.35, 0.45 * (1.0 - k)))
	else:
		var k := clampf(_burst / flash_time, 0.0, 1.0)
		var r := lerpf(6.0, radius, ease(k, 0.4))
		draw_circle(Vector2(0.0, -42.0), r, Color(0.95, 0.25, 0.2, 0.55 * (1.0 - k)))
		draw_arc(Vector2(0.0, -42.0), r, 0.0, TAU, 20,
			Color(1.0, 0.55, 0.45, 0.9 * (1.0 - k)), 2.0)
