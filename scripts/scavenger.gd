class_name ScavengerNPC
extends CharacterBody2D
## Hooded scavenger/vendor NPC.
##
## Wanders a short beat around its spawn, waves when the player comes close,
## and exposes `interact(actor)` so a dialogue/UI system can put it into the
## talking pose. It is deliberately not damageable: layer 8 keeps it out of the
## player's attack mask (4) and out of enemy projectile masks (3).

signal waved(actor: Node2D)
signal talked_to(actor: Node2D)

enum State { IDLE, WALK, WAVE, TALK }

@export_group("Wander")
@export var walk_speed := 18.0
@export var patrol_distance := 48.0
@export var idle_time := 1.7
@export var walk_time_min := 1.2
@export var walk_time_max := 2.4
@export var gravity := 980.0
@export_range(-1, 1) var start_facing := 1
## Shopkeepers stand still; wandering scavengers leave this false.
@export var stay_put := false

@export_group("Social")
@export var greet_range := 44.0
@export var wave_time := 0.9
@export var talk_time := 3.2

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/Sprite
@onready var lantern: Marker2D = $Visual/Lantern
@onready var _floor_ahead: RayCast2D = $FloorAhead
@onready var _wall_ahead: RayCast2D = $WallAhead

var state := State.IDLE
var facing := 1
var target: Node2D

var _home_x := 0.0
var _timer := 0.0
var _greeted := false
var _clip := &""


func _ready() -> void:
	add_to_group(&"npcs")
	facing = -1 if start_facing < 0 else 1
	visual.scale.x = float(facing)
	_home_x = global_position.x
	target = _resolve_player()
	_enter_idle()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 620.0)
	else:
		velocity.y = 0.0

	if target != null and not is_instance_valid(target):
		target = null
	if target == null:
		target = _resolve_player()

	_update_social()

	match state:
		State.IDLE:
			_do_idle(delta)
		State.WALK:
			_do_walk(delta)
		State.WAVE:
			_do_wave(delta)
		State.TALK:
			_do_talk(delta)

	_update_probes()
	move_and_slide()

	if state == State.WALK:
		if is_on_wall():
			_turn()
		elif not _floor_ahead.is_colliding():
			_turn()
		elif facing > 0 and global_position.x > _home_x + patrol_distance:
			_turn()
		elif facing < 0 and global_position.x < _home_x - patrol_distance:
			_turn()


# ---------------------------------------------------------------------------
# States
# ---------------------------------------------------------------------------


func _do_idle(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 260.0 * delta)
	_play(&"idle")
	_timer -= delta
	if _timer <= 0.0:
		_pick_walk()


func _do_walk(delta: float) -> void:
	velocity.x = float(facing) * walk_speed
	_play(&"walk")
	_timer -= delta
	if _timer <= 0.0:
		_enter_idle()


func _do_wave(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 320.0 * delta)
	_play(&"wave")
	if target:
		_face_towards(target.global_position.x)
	_timer -= delta
	if _timer <= 0.0:
		if target:
			waved.emit(target)
		_enter_idle()


func _do_talk(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 320.0 * delta)
	_play(&"talk")
	if target:
		_face_towards(target.global_position.x)
	_timer -= delta
	if _timer <= 0.0:
		_enter_idle()


func _enter_idle() -> void:
	state = State.IDLE
	_timer = idle_time
	velocity.x = 0.0
	_play(&"idle", true)


func _pick_walk() -> void:
	if stay_put or patrol_distance <= 0.0:
		_enter_idle()
		return

	var dir := 1
	if global_position.x > _home_x + patrol_distance * 0.55:
		dir = -1
	elif global_position.x < _home_x - patrol_distance * 0.55:
		dir = 1
	else:
		dir = 1 if randf() < 0.5 else -1

	_facing_to(dir)
	state = State.WALK
	_timer = randf_range(walk_time_min, walk_time_max)
	_play(&"walk", true)


func _update_social() -> void:
	if target == null or state == State.TALK:
		return

	var dist := target.global_position.distance_to(global_position)
	if dist <= greet_range and not _greeted and state != State.WAVE:
		_greeted = true
		_enter_wave()
	elif dist > greet_range * 1.8:
		_greeted = false


func _enter_wave() -> void:
	state = State.WAVE
	_timer = wave_time
	velocity.x = 0.0
	if target:
		_face_towards(target.global_position.x)
	_play(&"wave", true)


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------


## Put the scavenger into the talking pose. A dialogue system calls this when
## the player confirms the interaction, then calls it again for each line.
func interact(actor: Node2D = null) -> void:
	if actor:
		target = actor
		_face_towards(actor.global_position.x)
	state = State.TALK
	_timer = talk_time
	velocity.x = 0.0
	_play(&"talk", true)
	talked_to.emit(target)


## World position of the lantern, for future light / audio emitters.
func lantern_position() -> Vector2:
	return lantern.global_position


func current_clip() -> StringName:
	return _clip


func state_name() -> String:
	return String(State.keys()[state])


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------


func _resolve_player() -> Node2D:
	var grouped := get_tree().get_first_node_in_group(&"player")
	if grouped is Node2D:
		return grouped as Node2D

	var root_node: Node = get_tree().current_scene
	if root_node == null:
		root_node = get_tree().root
	for node in root_node.find_children("*", "CharacterBody2D", true, false):
		if node.is_in_group(&"npcs") or node.is_in_group(&"enemies"):
			continue
		if node.has_method(&"take_damage"):
			return node as Node2D
	return null


func _face_towards(x: float) -> void:
	if absf(x - global_position.x) < 2.0:
		return
	_facing_to(1 if x > global_position.x else -1)


func _facing_to(dir: int) -> void:
	if dir == 0 or dir == facing:
		return
	facing = dir
	visual.scale.x = float(facing)


func _turn() -> void:
	_facing_to(-facing)
	velocity.x = 0.0


func _update_probes() -> void:
	_floor_ahead.position = Vector2(6.0 * float(facing), -1.0)
	_floor_ahead.target_position = Vector2(0.0, 12.0)
	_wall_ahead.position = Vector2(0.0, -18.0)
	_wall_ahead.target_position = Vector2(10.0 * float(facing), 0.0)
	_floor_ahead.force_raycast_update()
	_wall_ahead.force_raycast_update()


func _play(clip: StringName, force := false) -> void:
	if not force and clip == _clip:
		return
	_clip = clip
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(clip):
		sprite.play(clip)
