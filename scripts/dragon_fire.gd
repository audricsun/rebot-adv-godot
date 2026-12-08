class_name DragonFire
extends Node2D
## A patch of ground fire left by the Corrosive Dragon's breath.
##
## Lifecycle: BURN (a hot patch that damages for a moment) -> MARKER (a
## smouldering scorch that waits for the dragon to land) -> PILLAR (a brief
## eruption that damages once) -> freed.
##
## Only nodes in the `player` group ever take damage, and each target is hit at
## most once per stage, so a single patch can never multi-hit.

signal burned(amount: int)
signal pillar_started()
signal pillar_hit(amount: int)
signal finished()

enum Stage { BURN, MARKER, PILLAR }

@export var damage := 50
@export var burn_time := 0.5
@export var pillar_time := 0.4
## Safety net: an abandoned marker cleans itself up after this long.
@export var marker_lifetime := 4.0
@export var burn_radius := 12.0
@export var pillar_width := 20.0
@export var pillar_height := 64.0

var _stage := Stage.BURN
var _stage_time := 0.0
var _pending_erupt := false
var _hit_ids := {}

var _area: Area2D
var _shape: CollisionShape2D
var _flicker := 0.0


func _ready() -> void:
	add_to_group(&"dragon_hazards")
	add_to_group(&"dragon_fire")
	z_index = 3

	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2
	_area.monitorable = false
	add_child(_area)

	_shape = CollisionShape2D.new()
	_area.add_child(_shape)
	_set_burn_shape()
	queue_redraw()


func _physics_process(delta: float) -> void:
	_stage_time += delta

	match _stage:
		Stage.BURN:
			_damage_overlaps()
			if _stage_time >= burn_time:
				if _pending_erupt:
					_start_pillar()
				else:
					_enter_marker()
		Stage.MARKER:
			if _stage_time >= marker_lifetime:
				_finish()
		Stage.PILLAR:
			_damage_overlaps()
			if _stage_time >= pillar_time:
				_finish()


func _process(delta: float) -> void:
	_flicker += delta
	queue_redraw()


## Ask this patch to erupt. A still-burning flame finishes its burn first and
## then becomes a pillar; a marker erupts immediately.
func erupt() -> void:
	if _stage == Stage.BURN:
		_pending_erupt = true
	elif _stage == Stage.MARKER:
		_start_pillar()


func stage_name() -> String:
	return String(Stage.keys()[_stage])


func _enter_marker() -> void:
	_stage = Stage.MARKER
	_stage_time = 0.0
	_pending_erupt = false
	_hit_ids.clear()
	_area.monitoring = false
	queue_redraw()


func _start_pillar() -> void:
	if _stage == Stage.PILLAR:
		return
	_stage = Stage.PILLAR
	_stage_time = 0.0
	_pending_erupt = false
	_hit_ids.clear()

	var shape := RectangleShape2D.new()
	shape.size = Vector2(pillar_width, pillar_height)
	_shape.shape = shape
	_shape.position = Vector2(0.0, -pillar_height * 0.5)
	_area.monitoring = true

	pillar_started.emit()
	Combat.baked_fx("spawn/poof", global_position + Vector2(0.0, -10.0),
		false, get_parent(), 1.3, 0.7)
	Combat.shake(0.12)
	Sfx.play("explosion", -12.0)
	queue_redraw()


func _finish() -> void:
	finished.emit()
	queue_free()


func _set_burn_shape() -> void:
	var shape := CircleShape2D.new()
	shape.radius = burn_radius
	_shape.shape = shape
	_shape.position = Vector2(0.0, -8.0)


func _damage_overlaps() -> void:
	if _area == null:
		return
	for body in _area.get_overlapping_bodies():
		if not body.is_in_group(&"player"):
			continue
		if not body.has_method(&"take_damage"):
			continue
		var id := body.get_instance_id()
		if _hit_ids.has(id):
			continue
		_hit_ids[id] = true

		var node := body as Node2D
		if node == null:
			continue
		var dir := signf(node.global_position.x - global_position.x)
		if dir == 0.0:
			dir = 1.0
		body.call(&"take_damage", damage, dir)

		if _stage == Stage.BURN:
			burned.emit(damage)
		elif _stage == Stage.PILLAR:
			pillar_hit.emit(damage)


func _draw() -> void:
	match _stage:
		Stage.BURN:
			var flick := 0.85 + 0.15 * sin(_flicker * 26.0)
			draw_circle(Vector2(0.0, -6.0), burn_radius,
				Color(1.0, 0.52, 0.12, 0.22))
			draw_rect(Rect2(-9.0, -18.0 * flick, 18.0, 18.0 * flick),
				Color(0.94, 0.40, 0.10, 0.88))
			draw_rect(Rect2(-5.0, -30.0 * flick, 10.0, 16.0 * flick),
				Color(1.0, 0.74, 0.24, 0.94))
			draw_rect(Rect2(-2.0, -36.0 * flick, 4.0, 10.0 * flick),
				Color(1.0, 0.94, 0.56, 0.9))
		Stage.MARKER:
			draw_circle(Vector2(0.0, -4.0), burn_radius,
				Color(0.12, 0.20, 0.10, 0.55))
			draw_rect(Rect2(-11.0, -5.0, 22.0, 5.0),
				Color(0.22, 0.28, 0.14, 0.95))
			draw_rect(Rect2(-7.0, -8.0, 14.0, 3.0),
				Color(0.48, 0.78, 0.28, 0.8))
			draw_rect(Rect2(-2.0, -10.0, 4.0, 3.0),
				Color(0.78, 1.0, 0.42, 0.7))
		Stage.PILLAR:
			var t := clampf(_stage_time / maxf(pillar_time, 0.001), 0.0, 1.0)
			var fade := 1.0 if t < 0.65 else 1.0 - (t - 0.65) / 0.35
			draw_rect(Rect2(-pillar_width * 0.5, -pillar_height,
				pillar_width, pillar_height),
				Color(1.0, 0.42, 0.10, 0.42 * fade))
			draw_rect(Rect2(-pillar_width * 0.28, -pillar_height,
				pillar_width * 0.56, pillar_height),
				Color(1.0, 0.72, 0.22, 0.75 * fade))
			draw_rect(Rect2(-3.0, -pillar_height, 6.0, pillar_height),
				Color(1.0, 0.96, 0.62, 0.95 * fade))
