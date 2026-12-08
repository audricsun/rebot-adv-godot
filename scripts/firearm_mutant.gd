class_name FirearmMutant
extends CharacterBody2D
## Hooded mutant with a blue-liquid rifle.
##
## States: PATROL -> SPOT -> AIM -> FIRE -> RECOVER, with HURT and DEAD as
## interrupts. The `!` marker pops on SPOT and fades when the mutant gives up.
## The rifle is aimed with a small ballistic solve so the glob still lands when
## the player is above or below the muzzle.

signal spotted(target: Node2D)
signal fired(from: Vector2, direction: Vector2)
signal died

enum State { PATROL, SPOT, AIM, FIRE, RECOVER, HURT, DEAD }

@export_group("Identity")
## Row in data/character_stats.json.
@export var character_id: StringName = &"firearm_mutant"

@export_group("Patrol")
@export var patrol_speed := 26.0
@export var patrol_pause := 0.9
@export var gravity := 980.0
@export_range(-1, 1) var start_facing := -1

@export_group("Senses")
@export var sight_range := 138.0
@export var sight_height := 70.0
@export var lose_sight_time := 2.4
## Optional explicit target. Leave empty to find the node in group `player`.
@export var target_path: NodePath

@export_group("Attack")
@export var projectile_scene: PackedScene
@export var aim_time := 0.32
@export var fire_cooldown := 1.35
@export var projectile_speed := 165.0
@export var projectile_gravity := 620.0
@export var splash_radius := 20.0
@export var damage := 1

@export_group("Health")
@export var max_health := 100
## Depletable defence pool; damage hits this before health.
@export var max_defense := 100

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/Sprite
@onready var muzzle: Marker2D = $Visual/Muzzle
@onready var alert_marker: AlertMarker = $AlertMarker
@onready var _floor_ahead: RayCast2D = $FloorAhead
@onready var _wall_ahead: RayCast2D = $WallAhead

var state := State.PATROL
var facing := -1
var health := 100
var defense := 0
var target: Node2D

var _defense := DefensePool.new()
var _state_time := 0.0
var _lost_time := 0.0
var _patrol_pause_left := 0.0
var _clip := &""
var _shot_done := false
var _last_known := Vector2.ZERO
var _fire_clip_len := 0.22


func _ready() -> void:
	add_to_group(&"enemies")
	_apply_character_stats()
	health = max_health
	defense = max_defense
	_defense = DefensePool.new(max_defense)
	facing = -1 if start_facing < 0 else 1
	visual.scale.x = float(facing)
	target = _resolve_target()
	_fire_clip_len = _clip_length(&"fire", 0.22)
	_play(&"idle", true)


## Pull HP / ranged damage / defence / speed from the designer sheet.
func _apply_character_stats() -> void:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats == null or not stats.has(character_id):
		return
	max_health = int(stats.health(character_id))
	max_defense = int(stats.defense(character_id))
	damage = int(stats.ranged_attack(character_id))
	patrol_speed = float(stats.move_speed(character_id)) * 0.5


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	if target != null and not is_instance_valid(target):
		target = null
	if target == null:
		target = _resolve_target()

	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 620.0)
	else:
		velocity.y = 0.0

	_state_time += delta

	match state:
		State.PATROL:
			_do_patrol(delta)
		State.SPOT:
			_do_spot(delta)
		State.AIM:
			_do_aim(delta)
		State.FIRE:
			_do_fire(delta)
		State.RECOVER:
			_do_recover(delta)
		State.HURT:
			_do_hurt(delta)

	_update_probes()
	move_and_slide()

	if state == State.PATROL:
		if is_on_wall():
			_turn()
		elif _patrol_pause_left <= 0.0 and is_on_floor() \
				and not _floor_ahead.is_colliding():
			_turn()


# ---------------------------------------------------------------------------
# States
# ---------------------------------------------------------------------------


func _do_patrol(delta: float) -> void:
	if _patrol_pause_left > 0.0:
		_patrol_pause_left = maxf(_patrol_pause_left - delta, 0.0)
		velocity.x = move_toward(velocity.x, 0.0, 260.0 * delta)
		_play(&"idle")
	else:
		velocity.x = float(facing) * patrol_speed
		_play(&"walk")

	if _can_see_target():
		_enter_spot()


func _do_spot(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
	if target:
		_face_towards(target.global_position.x)
	if _state_time >= 0.4:
		_enter_aim()


func _do_aim(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
	_update_track(delta)
	if target:
		_last_known = target.global_position
	if _lost_time > lose_sight_time:
		_lose_alert()
		return
	if _state_time >= aim_time:
		_enter_fire()


func _do_fire(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
	if not _shot_done and _state_time >= 0.06:
		_shoot()
	if _state_time >= _fire_clip_len:
		_enter_recover()


func _do_recover(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
	_update_track(delta)
	if _lost_time > lose_sight_time:
		_lose_alert()
		return
	if _state_time >= fire_cooldown:
		_enter_aim()


func _do_hurt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 240.0 * delta)
	if _state_time >= 0.34:
		if target and _can_see_target():
			_enter_aim()
		else:
			_enter_patrol()


func _enter_spot() -> void:
	state = State.SPOT
	_state_time = 0.0
	_lost_time = 0.0
	velocity.x = 0.0
	if target:
		_last_known = target.global_position
		_face_towards(target.global_position.x)
	alert_marker.show_marker()
	_play(&"spot", true)
	spotted.emit(target)


func _enter_aim() -> void:
	state = State.AIM
	_state_time = 0.0
	_shot_done = false
	velocity.x = 0.0
	if target:
		_face_towards(target.global_position.x)
	# pop once on the first sighting; do not restart it every shot
	if not alert_marker.visible:
		alert_marker.show_marker()
	_play(&"aim", true)


func _enter_fire() -> void:
	state = State.FIRE
	_state_time = 0.0
	_shot_done = false
	velocity.x = 0.0
	_play(&"fire", true)


func _enter_recover() -> void:
	state = State.RECOVER
	_state_time = 0.0
	_play(&"aim", true)


func _enter_patrol() -> void:
	state = State.PATROL
	_state_time = 0.0
	_lost_time = 0.0
	_patrol_pause_left = 0.25
	velocity.x = 0.0
	alert_marker.hide_marker()
	_play(&"idle", true)


func _lose_alert() -> void:
	_enter_patrol()


# ---------------------------------------------------------------------------
# Senses and motion helpers
# ---------------------------------------------------------------------------


func _resolve_target() -> Node2D:
	if not target_path.is_empty() and has_node(target_path):
		var explicit := get_node_or_null(target_path)
		if explicit is Node2D:
			return explicit as Node2D

	var grouped := get_tree().get_first_node_in_group(&"player")
	if grouped is Node2D:
		return grouped as Node2D

	var root_node: Node = get_tree().current_scene
	if root_node == null:
		root_node = get_tree().root
	# Generic fallback: any body that can take damage, except fellow enemies.
	for node in root_node.find_children("*", "CharacterBody2D", true, false):
		if node.is_in_group(&"enemies"):
			continue
		if node.has_method(&"take_damage"):
			return node as Node2D
	return null


func _can_see_target() -> bool:
	if target == null or not is_instance_valid(target):
		return false

	var eye := global_position + Vector2(0.0, -38.0)
	var point := target.global_position + Vector2(0.0, -18.0)
	var to := point - eye
	if to.length() > sight_range:
		return false
	if absf(to.y) > sight_height:
		return false
	# facing cone: can notice something just behind, but not across the room
	if to.x * float(facing) < -6.0 and to.length() > 28.0:
		return false

	# layer 1 = world, layer 2 = player
	var query := PhysicsRayQueryParameters2D.create(eye, point, 3)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	return hit.collider == target


func _update_track(delta: float) -> void:
	if target:
		_face_towards(target.global_position.x)
	if _can_see_target():
		_lost_time = 0.0
	else:
		_lost_time += delta


func _face_towards(x: float) -> void:
	if absf(x - global_position.x) < 2.0:
		return
	var next := 1 if x > global_position.x else -1
	if next != facing:
		facing = next
		visual.scale.x = float(facing)


func _turn() -> void:
	facing = -facing
	visual.scale.x = float(facing)
	_patrol_pause_left = patrol_pause
	velocity.x = 0.0


func _update_probes() -> void:
	_floor_ahead.position = Vector2(7.0 * float(facing), -1.0)
	_floor_ahead.target_position = Vector2(0.0, 12.0)
	_wall_ahead.position = Vector2(0.0, -20.0)
	_wall_ahead.target_position = Vector2(11.0 * float(facing), 0.0)
	_floor_ahead.force_raycast_update()
	_wall_ahead.force_raycast_update()


# ---------------------------------------------------------------------------
# Combat
# ---------------------------------------------------------------------------


func _shoot() -> void:
	_shot_done = true
	if projectile_scene == null:
		return
	_play_sfx("glob_fire", -6.0)

	var origin := muzzle.global_position
	var goal := _last_known + Vector2(0.0, -16.0)
	var dx := goal.x - origin.x
	var flight := clampf(absf(dx) / projectile_speed, 0.22, 0.85)
	var vx := dx / flight
	var vy := (goal.y - origin.y - 0.5 * projectile_gravity * flight * flight) \
			/ flight
	var direction := Vector2(vx, vy).rotated(deg_to_rad(randf_range(-1.6, 1.6)))

	var glob := projectile_scene.instantiate() as AcidGlob
	if glob == null:
		return
	glob.gravity = projectile_gravity
	glob.splash_radius = splash_radius
	glob.damage = damage
	var parent := get_parent()
	if parent == null:
		glob.free()
		return
	parent.add_child(glob)
	glob.global_position = origin
	glob.launch(direction)
	fired.emit(origin, direction)


## Mirrors Enemy.take_damage so the player's melee can hit this mutant.
## `from_dir` is the horizontal direction of the hit (-1 left, +1 right).
func take_damage(amount: int, from_dir: float) -> void:
	if state == State.DEAD:
		return
	# 防御 is a depletable pool: soak damage first, then the overflow hits HP.
	var overflow := _defense.absorb(amount)
	defense = _defense.current
	velocity = Vector2(from_dir * 120.0, -80.0)
	if overflow > 0:
		health -= overflow
		if health <= 0:
			_die()
			return

	state = State.HURT
	_state_time = 0.0
	if not alert_marker.visible:
		alert_marker.show_marker()
	_play(&"hurt", true)
	_play_sfx("enemy_hurt", -6.0)
	var combat := _combat()
	if combat:
		combat.call(&"hitstop", 0.05)
		combat.call(&"shake", 0.28)
		var spark := Color("8be2ff") if overflow > 0 else Color("e0a54a")
		combat.call(&"burst", global_position + Vector2(0.0, -24.0),
				spark, 10, 105.0)


func defense_left() -> int:
	return _defense.current


func defense_capacity() -> int:
	return _defense.maximum


func defense_ratio() -> float:
	return _defense.ratio()


func _die() -> void:
	state = State.DEAD
	alert_marker.hide_marker()
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	_play(&"hurt", true)
	_play_sfx("enemy_death", -4.0)
	died.emit()
	var combat := _combat()
	if combat:
		combat.call(&"shake", 0.4)
		combat.call(&"burst", global_position + Vector2(0.0, -24.0),
				Color("5ebef5"), 16, 130.0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(visual, "modulate:a", 0.0, 0.4)
	tween.tween_property(visual, "position:y", 6.0, 0.4) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	queue_free()


# ---------------------------------------------------------------------------
# Animation
# ---------------------------------------------------------------------------


func _clip_length(clip: StringName, fallback: float) -> float:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(clip):
		return fallback
	var frames := sprite.sprite_frames.get_frame_count(clip)
	var speed := sprite.sprite_frames.get_animation_speed(clip)
	if frames <= 0 or speed <= 0.0:
		return fallback
	return float(frames) / speed


func _play(clip: StringName, force := false) -> void:
	if not force and clip == _clip:
		return
	_clip = clip
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(clip):
		sprite.play(clip)


func _combat() -> Node:
	return get_node_or_null("/root/Combat")


func _play_sfx(sound: String, volume := 0.0, pitch := 1.0) -> void:
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call(&"play", sound, volume, pitch)


## Current clip, for tests and debug overlays.
func current_clip() -> StringName:
	return _clip


## Is the reaction marker currently showing?
func alert_visible() -> bool:
	return alert_marker.visible
