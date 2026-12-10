extends Node2D
## Lobbed grenade: bounces off world geometry for a short fuse, then bursts into
## the library's `explosions/grenade` effect and damages nearby enemies.
##
## Player calls `launch()` right after adding the node; tests can call
## `force_explode()` to skip the fuse.

signal exploded(at: Vector2, damage: int)

@export var gravity := 520.0
@export var fuse_time := 1.1
@export var radius := 70.0
@export var damage := 60
## Fraction of speed kept after a bounce.
@export var bounce := 0.34
@export var max_fall_speed := 620.0
@export var spin := 6.0

var velocity := Vector2.ZERO

var _fuse := 0.0
var _done := false


func _ready() -> void:
	add_to_group(&"grenades")
	_fuse = fuse_time


func launch(initial_velocity: Vector2) -> void:
	velocity = initial_velocity
	_fuse = fuse_time
	_done = false


func _physics_process(delta: float) -> void:
	if _done:
		return
	_fuse -= delta
	if _fuse <= 0.0:
		_explode()
		return

	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	rotation += spin * delta

	var from := global_position
	var to := from + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = to
		return

	var normal: Vector2 = hit.get("normal", Vector2.UP)
	global_position = to
	if velocity.dot(normal) < 0.0:
		global_position = Vector2(hit.position) + normal * 2.0
		velocity = velocity.bounce(normal) * bounce
		# Settle instead of jittering forever on the floor.
		if absf(velocity.y) < 55.0:
			velocity.y = 0.0
		velocity.x *= 0.82


## Burst immediately, even mid-flight.
func force_explode() -> void:
	_explode()


func _explode() -> void:
	if _done:
		return
	_done = true

	var fx := get_node_or_null("/root/FxLib")
	if fx != null:
		fx.call(&"play", "explosions/grenade", global_position, get_parent(),
			false, 1.0, {}, 6)

	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D) \
				or not enemy.has_method(&"take_damage"):
			continue
		var body := enemy as Node2D
		if body.global_position.distance_to(global_position) > radius:
			continue
		var dir := signf(body.global_position.x - global_position.x)
		enemy.call(&"take_damage", damage, 1.0 if dir == 0.0 else dir)

	var sfx := get_node_or_null("/root/Sfx")
	if sfx != null:
		sfx.call(&"play", "explosion", -2.0)
	var combat := get_node_or_null("/root/Combat")
	if combat != null:
		combat.call(&"shake", 0.45)
		combat.call(&"hitstop", 0.05)

	exploded.emit(global_position, damage)
	queue_free()
