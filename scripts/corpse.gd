extends Enemy
## 腐尸 / Rotting Corpse.
##
## Slow shambler that closes in for a weak claw, then stops to spit a short
## acid glob. Sheet stats: 10 melee, 0 defence, 10 ranged, 10 speed, 30 HP.

const ACID_GLOB := preload("res://scenes/acid_glob.tscn")

@export var walk_speed := 59.0
@export var detect_range := 132.0
@export var spit_range := 112.0
@export var spit_cooldown := 2.2
@export var spit_windup := 0.32
@export var projectile_gravity := 540.0
@export var projectile_speed := 125.0
@export var splash_radius := 12.0

var _dir := -1.0
var _cooldown := 0.0
var _spit_left := 0.0
var _spit_done := false
var _home_x := 0.0
var _facing := -1

@onready var _floor_ahead: RayCast2D = $FloorAhead
@onready var _wall_ahead: RayCast2D = $WallAhead


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"corpse"
	super._ready()
	_home_x = global_position.x
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		walk_speed = float(stats.move_speed(character_id))
		# The corpse's sheet ranged value is low; keep it a nuisance, not a
		# second firearm mutant.
		damage = maxi(int(stats.melee_attack(character_id)), 1)


func _ai(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)

	if _spit_left > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_spit_left = maxf(_spit_left - delta, 0.0)
		_play(&"spit")
		if _spit_left <= 0.0:
			_spit_done = false
			_cooldown = spit_cooldown
		elif not _spit_done and _spit_left <= spit_windup * 0.5:
			_spit_done = true
			_spit()
		return

	var dx := 0.0
	if player:
		dx = player.global_position.x - global_position.x
		if absf(dx) > 8.0:
			_dir = signf(dx)
		if absf(dx) < spit_range and absf(player.global_position.y
				- global_position.y) < 60.0 and _cooldown <= 0.0:
			_facing = 1 if dx > 0.0 else -1
			sprite.flip_h = _facing < 0
			_spit_left = spit_windup * 2.0
			_spit_done = false
			velocity.x = 0.0
			_play(&"spit", true)
			return

	# Shuffle toward the player, but stay near home if it loses them.
	var chasing := player != null and absf(dx) < detect_range
	var target := _dir * walk_speed if chasing else 0.0
	if not chasing:
		if global_position.x > _home_x + 48.0:
			_dir = -1.0
			target = _dir * walk_speed * 0.5
		elif global_position.x < _home_x - 48.0:
			_dir = 1.0
			target = _dir * walk_speed * 0.5

	# Do not shamble into a pit or a wall.
	_update_probes()
	if is_on_wall() or _wall_ahead.is_colliding() \
			or (is_on_floor() and not _floor_ahead.is_colliding()):
		_dir = -_dir
		target = _dir * walk_speed * (1.0 if chasing else 0.5)

	velocity.x = move_toward(velocity.x, target, 220.0 * delta)
	sprite.flip_h = _dir < 0.0
	_play(&"walk" if absf(velocity.x) > 3.0 else &"idle")


func _update_probes() -> void:
	_floor_ahead.position = Vector2(6.0 * _dir, -1.0)
	_floor_ahead.force_raycast_update()
	_wall_ahead.position = Vector2(0.0, -18.0)
	_wall_ahead.target_position = Vector2(10.0 * _dir, 0.0)
	_wall_ahead.force_raycast_update()


## Used by the Lord of Binding to cap its corpse army.
func is_corpse() -> bool:
	return true


func _ranged_damage() -> int:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		return maxi(int(stats.ranged_attack(character_id)), 1)
	return 1


func _spit() -> void:
	if player == null:
		return
	var origin := global_position + Vector2(8.0 * _facing, -24.0)
	var goal := player.global_position + Vector2(0.0, -16.0)
	var dx := goal.x - origin.x
	var flight := clampf(absf(dx) / projectile_speed, 0.24, 0.8)
	var vx := dx / flight
	var vy := (goal.y - origin.y - 0.5 * projectile_gravity * flight * flight) \
		/ flight
	var glob := ACID_GLOB.instantiate() as AcidGlob
	if glob == null:
		return
	glob.gravity = projectile_gravity
	glob.splash_radius = splash_radius
	glob.damage = _ranged_damage()
	var parent := get_parent()
	if parent == null:
		glob.free()
		return
	parent.add_child(glob)
	glob.global_position = origin
	glob.launch(Vector2(vx, vy))
