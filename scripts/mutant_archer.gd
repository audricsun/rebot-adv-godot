extends Enemy
## 变异弓手 / Mutant Archer.
##
## Patrols until the hero steps into `aim_range`, then plants its feet and aims
## for exactly `aim_duration` (3.0 s) while a red `AimLine` marks the locked
## trajectory. The arrow flies down that locked line, so stepping off the line
## dodges the shot. Close range is handled by the shared 10-damage contact.
##
## Sheet: 100 HP, 0 defence, 10 melee, 30 ranged, speed 30.

const PROJECTILE := preload("res://scenes/simple_projectile.tscn")

@export var patrol_speed := 50.0
@export var chase_speed := 177.0
@export var aim_range := 340.0
@export var aim_height := 150.0
@export var aim_duration := 3.0
@export var fire_cooldown := 1.8
@export var arrow_speed := 360.0

## Arrows released so far, for tests and debug overlays.
var shots_fired := 0

var _aim_left := 0.0
var _cooldown := 0.0
var _locked := Vector2.ZERO
var _dir := -1.0
var _facing := -1
var _home_x := 0.0
var _turn_cd := 0.0
var _fire_anim := 0.0

@onready var aim_line: Line2D = _resolve_aim_line()
@onready var muzzle: Marker2D = get_node_or_null("Muzzle") as Marker2D
@onready var _floor_ahead: RayCast2D = get_node_or_null("FloorAhead") as RayCast2D
@onready var _wall_ahead: RayCast2D = get_node_or_null("WallAhead") as RayCast2D


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"mutant_archer"
	super._ready()
	_dir = -1.0
	_home_x = global_position.x
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		chase_speed = float(stats.move_speed(character_id))
		patrol_speed = chase_speed * 0.3
	if aim_line:
		aim_line.width = 1.0
		aim_line.default_color = Color(1.0, 0.16, 0.16, 0.9)
		aim_line.visible = false


func _ai(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_turn_cd = maxf(_turn_cd - delta, 0.0)
	_fire_anim = maxf(_fire_anim - delta, 0.0)

	if _aim_left > 0.0:
		_aim_left = maxf(_aim_left - delta, 0.0)
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_face_towards(_locked.x)
		_update_aim_line()
		_play(&"aim")
		if _aim_left <= 0.0:
			_fire_arrow()
			_cooldown = fire_cooldown
			_fire_anim = 0.24
			_play(&"fire", true)
		return

	if _fire_anim > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
		_play(&"fire")
		return

	if player and _cooldown <= 0.0:
		var dx: float = player.global_position.x - global_position.x
		var dy: float = player.global_position.y - global_position.y
		if absf(dx) <= aim_range and absf(dy) <= aim_height:
			begin_aim()
			return

	# Patrol: walk, turn at walls/ledges and stay near the spawn beat.
	_update_probes()
	if _turn_cd <= 0.0 and (is_on_wall()
			or (_floor_ahead and is_on_floor()
				and not _floor_ahead.is_colliding())
			or global_position.x > _home_x + 90.0
			or global_position.x < _home_x - 90.0):
		_dir = -_dir
		_turn_cd = 0.45

	velocity.x = move_toward(velocity.x, _dir * patrol_speed, 260.0 * delta)
	sprite.flip_h = _dir < 0.0
	_play(&"walk" if absf(velocity.x) > 3.0 else &"idle")


# ---------------------------------------------------------------------------
# Aiming API
# ---------------------------------------------------------------------------


## True while the 3-second telegraph is running.
func aiming() -> bool:
	return _aim_left > 0.0


## Seconds left on the current telegraph (0 when not aiming).
func aim_left() -> float:
	return _aim_left


func aim_line_visible() -> bool:
	return aim_line != null and aim_line.visible


## Start a telegraph at the hero's current position. Public for scripted tests;
## the AI calls it when the hero enters `aim_range`.
func begin_aim() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group(&"player")
	if player == null:
		return
	_locked = player.global_position + Vector2(0.0, -16.0)
	_aim_left = aim_duration
	_cooldown = 0.0
	_fire_anim = 0.0
	velocity.x = 0.0
	_face_towards(_locked.x)
	if aim_line:
		aim_line.visible = true
	_update_aim_line()
	_play(&"aim", true)


func _fire_arrow() -> void:
	shots_fired += 1
	if aim_line:
		aim_line.visible = false
	var parent := get_parent()
	if parent == null:
		return
	var origin := _muzzle_global()
	var to := _locked - origin
	if to.length() < 1.0:
		to = Vector2(float(_facing), 0.0)
	var arrow = PROJECTILE.instantiate()
	if arrow == null:
		return
	arrow.damage = _ranged_damage()
	arrow.gravity = 0.0
	arrow.max_lifetime = 3.0
	arrow.hit_player = true
	arrow.hit_enemies = false
	arrow.color = Color("ff6a5a")
	parent.add_child(arrow)
	arrow.global_position = origin
	arrow.launch(to.normalized() * arrow_speed)
	_fx("moves/arrow-shot", global_position + Vector2(0.0, -28.0),
		_facing < 0, 1.0)


func _ranged_damage() -> int:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		return maxi(int(stats.ranged_attack(character_id)), 1)
	return 30


# ---------------------------------------------------------------------------
# Line and motion helpers
# ---------------------------------------------------------------------------


func _resolve_aim_line() -> Line2D:
	var line := get_node_or_null("AimLine") as Line2D
	if line == null:
		line = Line2D.new()
		line.name = "AimLine"
		add_child(line)
	return line


func _update_aim_line() -> void:
	if aim_line == null:
		return
	if muzzle:
		muzzle.position.x = absf(muzzle.position.x) * float(_facing)
	if sprite:
		sprite.flip_h = _facing < 0
	var origin := _muzzle_global()
	aim_line.points = PackedVector2Array([
		aim_line.to_local(origin),
		aim_line.to_local(_locked),
	])


func _muzzle_global() -> Vector2:
	if muzzle:
		return muzzle.global_position
	return global_position + Vector2(15.0 * _facing, -30.0)


func _face_towards(x: float) -> void:
	if absf(x - global_position.x) < 2.0:
		return
	_facing = 1 if x > global_position.x else -1


func _fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	return lib.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6) as Node2D


func _update_probes() -> void:
	if _floor_ahead:
		_floor_ahead.position = Vector2(7.0 * _dir, -1.0)
		_floor_ahead.force_raycast_update()
	if _wall_ahead:
		_wall_ahead.position = Vector2(0.0, -22.0)
		_wall_ahead.target_position = Vector2(12.0 * _dir, 0.0)
		_wall_ahead.force_raycast_update()
