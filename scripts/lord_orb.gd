class_name LordOrb
extends Node2D
## 血色光球 / Blood Orb. Travels straight, detonates on the first world surface,
## player body or at the end of its lifetime, then damages the `player` group in
## a small radius for `damage`.

signal exploded(at: Vector2)

@export var damage := 100
@export var splash_radius := 30.0
@export var speed := 175.0
@export var lifetime := 2.2
@export var gravity := 0.0

var velocity := Vector2.ZERO

var _life := 0.0
var _done := false
var _spin := 0.0


func _ready() -> void:
	add_to_group(&"lord_orbs")
	z_index = 3
	queue_redraw()


func launch(initial_velocity: Vector2) -> void:
	velocity = initial_velocity


func _physics_process(delta: float) -> void:
	if _done:
		return
	_life += delta
	_spin += delta
	if _life >= lifetime:
		_explode()
		return

	velocity.y += gravity * delta
	var from := global_position
	var to := from + velocity * delta
	# layer 1 = world, layer 2 = player; enemies on layer 4 are ignored.
	var query := PhysicsRayQueryParameters2D.create(from, to, 3)
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		_explode()
		return
	global_position = to
	queue_redraw()


func _explode() -> void:
	if _done:
		return
	_done = true
	var centre := global_position
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(&"player"):
			if not (node is Node2D) or not node.has_method(&"take_damage"):
				continue
			var target := node as Node2D
			var body := target.global_position + Vector2(0.0, -16.0)
			if body.distance_to(centre) > splash_radius:
				continue
			var dir := signf(body.x - centre.x)
			target.call(&"take_damage", damage, 1.0 if dir == 0.0 else dir)
	if get_node_or_null("/root/Combat"):
		Combat.burst(centre, Color("ff3040"), 16, 150.0)
		Combat.shake(0.5)
		Combat.hitstop(0.05)
	exploded.emit(centre)
	queue_free()


func _draw() -> void:
	var wobble := 0.85 + 0.15 * sin(_spin * 12.0)
	draw_circle(Vector2.ZERO, 9.0 * wobble, Color(0.55, 0.02, 0.06, 0.45))
	draw_circle(Vector2.ZERO, 6.0 * wobble, Color(0.9, 0.08, 0.12, 0.9))
	draw_circle(Vector2(-1.0, -1.0), 2.5 * wobble, Color(1.0, 0.7, 0.65, 0.9))
