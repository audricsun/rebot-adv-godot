extends Node2D
## Computed homing missile. It launches straight up, then steers toward the
## nearest enemy with a turn rate (no fixed track), leaving a smoke trail and
## exploding on the first enemy or solid surface. Everything is preloaded.

@export var launch_speed := 175.0
@export var speed := 215.0
@export var turn_rate := 5.0
@export var retarget_time := 0.12
@export var seek_radius := 280.0
@export var direct_damage := 2
@export var splash_damage := 1
@export var splash_radius := 30.0
@export var max_life := 3.0

var velocity := Vector2(0.0, -175.0)

var _launch := 0.22
var _life := 0.0
var _retarget := 0.0
var _target: Node2D
var _done := false
var _anim := 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group(&"missiles")
	rotation = velocity.angle() + PI * 0.5


func _physics_process(delta: float) -> void:
	if _done:
		return
	_life += delta
	if _life >= max_life:
		_explode()
		return

	_anim += delta
	if sprite:
		sprite.frame = int(_anim * 14.0) % 2

	if _launch > 0.0:
		_launch -= delta
	else:
		_retarget -= delta
		if _retarget <= 0.0:
			_retarget = retarget_time
			_target = _nearest()
		if _target:
			var aim := _target.global_position + Vector2(0.0, -20.0)
			var desired := aim - global_position
			if desired.length() > 1.0:
				var turn := velocity.angle_to(desired)
				velocity = velocity.rotated(clampf(turn, -turn_rate * delta,
					turn_rate * delta))
		var sp := move_toward(velocity.length(), speed, 420.0 * delta)
		velocity = velocity.normalized() * sp

	var from := global_position
	var to := from + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(from, to, 5)
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		var collider = hit.get("collider")
		if collider is Node and collider.is_in_group(&"enemies") \
				and collider.has_method(&"take_damage"):
			var dir := signf(velocity.x)
			collider.take_damage(direct_damage, 1.0 if dir == 0.0 else dir)
		_explode()
		return

	global_position = to
	rotation = velocity.angle() + PI * 0.5


func _nearest() -> Node2D:
	var best: Node2D = null
	var best_d := seek_radius
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D) \
				or not enemy.has_method(&"take_damage"):
			continue
		var d: float = (enemy as Node2D).global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = enemy as Node2D
	return best


func _explode() -> void:
	if _done:
		return
	_done = true
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D) \
				or not enemy.has_method(&"take_damage"):
			continue
		var centre: Vector2 = (enemy as Node2D).global_position + Vector2(0.0, -20.0)
		if centre.distance_to(global_position) <= splash_radius:
			var dir := signf(centre.x - global_position.x)
			enemy.take_damage(splash_damage, 1.0 if dir == 0.0 else dir)
	Combat.baked_fx("spawn/poof", global_position, false, get_parent(), 1.8)
	Combat.burst(global_position, Color("ffb060"), 14, 140.0)
	Combat.shake(0.45)
	Combat.hitstop(0.05)
	Sfx.play("explosion", -2.0)
	queue_free()
