class_name LordLaser
extends Node2D
## 激光眼 beam. A thin warning line is drawn from the Lord's eye to a point,
## then a bright beam activates. Only nodes in the `player` group are hurt, and
## each beam hits a given player at most once.

signal fired(at: Vector2)

@export var damage := 50
@export var telegraph := 0.55
@export var active_time := 0.2
@export var thickness := 6.0
@export var aim := Vector2.ZERO

var _age := 0.0
var _fired := false
var _hit: Dictionary = {}


func _ready() -> void:
	add_to_group(&"lord_laser")
	z_index = 3
	queue_redraw()


## Start point is the node's global position; `to` is the beam end.
func setup(to: Vector2) -> void:
	aim = to
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if not _fired and _age >= telegraph:
		_fired = true
		fired.emit(global_position)
	if _fired and _age < telegraph + active_time:
		_damage_players()
	if _age >= telegraph + active_time:
		queue_free()
		return
	queue_redraw()


func _damage_players() -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node2D) or not node.has_method(&"take_damage"):
			continue
		var id := node.get_instance_id()
		if _hit.has(id):
			continue
		var target := node as Node2D
		var centre := target.global_position + Vector2(0.0, -16.0)
		var closest := Geometry2D.get_closest_point_to_segment(centre,
			global_position, aim)
		if closest.distance_to(centre) > thickness + 8.0:
			continue
		_hit[id] = true
		var dir := signf(centre.x - global_position.x)
		target.call(&"take_damage", damage, 1.0 if dir == 0.0 else dir)


func _draw() -> void:
	var end := to_local(aim)
	var dir := end
	if dir.length() < 0.5:
		return
	var body_dir := dir.normalized()
	var normal := Vector2(-body_dir.y, body_dir.x)

	if not _fired:
		var k := clampf(_age / maxf(telegraph, 0.01), 0.0, 1.0)
		var pulse := 0.45 + 0.55 * absf(sin(_age * 16.0))
		var warn := Color(1.0, 0.35, 0.25, (0.25 + 0.45 * k) * pulse)
		draw_line(Vector2.ZERO, end, warn, 1.0)
		# little dashed ticks so the lane reads before the flash
		var steps := maxi(int(end.length() / 14.0), 1)
		for i in steps:
			var p := end * (float(i) / float(steps))
			draw_line(p - normal * 2.0, p + normal * 2.0, warn, 1.0)
		draw_circle(end, 4.0 + 3.0 * k, Color(warn, warn.a * 0.6))
		return

	var hot := clampf(1.0 - (_age - telegraph) / maxf(active_time, 0.01), 0.0, 1.0)
	draw_line(Vector2.ZERO, end, Color(0.95, 0.1, 0.08, 0.75 * hot),
		thickness * 2.0)
	draw_line(Vector2.ZERO, end, Color(1.0, 0.35, 0.25, 0.95 * hot),
		thickness)
	draw_line(Vector2.ZERO, end, Color(1.0, 0.92, 0.8, hot), 1.5)
	draw_circle(end, 7.0 * hot, Color(1.0, 0.35, 0.2, 0.7 * hot))
