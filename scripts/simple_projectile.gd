class_name SimpleProjectile
extends Node2D
## Shared, data-driven projectile used by the new 雾隐森林 enemies and hazards.
##
## It sweeps a ray each physics step (so fast shots cannot tunnel), ignores
## areas, and can hit the player, enemies, or both. Creation-stone fruit uses
## `instant_kill_enemies` plus `percent_max_health` to keep the designer rules.

signal hit(target: Node)

@export var damage := 10
@export var gravity := 0.0
@export var max_lifetime := 3.0
@export var hit_player := true
@export var hit_enemies := false
@export var instant_kill_enemies := false
@export var boss_immune := true
## 0 = use flat damage; e.g. 0.2 = 20% of the target's max health.
@export var percent_max_health := 0.0
## Spears/axes can fly out and return to the thrower.
@export var return_after := 0.0
@export var return_speed := 0.0
@export var spin := 0.0
@export var color := Color("e0a54a")

var velocity := Vector2.ZERO
var _life := 0.0
var _returning := false
var _done := false

@onready var visual: Polygon2D = get_node_or_null("Visual") as Polygon2D


func _ready() -> void:
	if visual:
		visual.color = color


func launch(initial_velocity: Vector2) -> void:
	velocity = initial_velocity
	rotation = initial_velocity.angle()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_life += delta
	if _life >= max_lifetime:
		_finish()
		return

	if return_after > 0.0 and not _returning and _life >= return_after:
		_returning = true
		var back := velocity.normalized() * -1.0
		velocity = back * maxf(return_speed, velocity.length())

	velocity.y += gravity * delta
	var from := global_position
	var to := from + velocity * delta

	var mask := 1  # world
	if hit_player:
		mask |= 2
	if hit_enemies:
		mask |= 4
	var query := PhysicsRayQueryParameters2D.create(from, to, mask)
	query.collide_with_areas = false
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		global_position = result.position
		var collider: Variant = result.get("collider")
		if collider is Node and _try_damage(collider as Node):
			return
		_finish()
		return

	global_position = to
	rotation += spin * delta


func _try_damage(target: Node) -> bool:
	if hit_player and target.is_in_group(&"player") \
			and target.has_method(&"take_damage"):
		var amount := damage
		if percent_max_health > 0.0:
			var max_hp := int(target.get(&"max_health"))
			if max_hp > 0:
				amount = maxi(1, int(ceil(float(max_hp) * percent_max_health)))
		var dir := signf(target.global_position.x - global_position.x)
		target.call(&"take_damage", amount, 1.0 if dir == 0.0 else dir)
		hit.emit(target)
		_finish()
		return true

	if hit_enemies and target.is_in_group(&"enemies") \
			and target.has_method(&"take_damage"):
		var amount := damage
		if instant_kill_enemies and not (boss_immune
				and target.is_in_group(&"bosses")):
			amount = 999999
		var dir := signf(target.global_position.x - global_position.x)
		target.call(&"take_damage", amount, 1.0 if dir == 0.0 else dir)
		hit.emit(target)
		_finish()
		return true

	return false


func _finish() -> void:
	if _done:
		return
	_done = true
	queue_free()


## Test helper: apply the projectile's damage to a target immediately.
func force_hit(target: Node) -> bool:
	return _try_damage(target)
