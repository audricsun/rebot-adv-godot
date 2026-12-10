extends Enemy
## 牛头人 / Minotaur.
##
## Heavy melee regular that closes the gap with its 50-damage axe, then stops to
## telegraph a 10-damage axe throw. The thrown axe uses the shared
## `SimpleProjectile`: it arcs under gravity, reverses after `return_after` and
## flies back across the arena.
##
## Sheet: 200 HP, 100 defence, 50 melee, 10 ranged, speed 20.

const PROJECTILE := preload("res://scenes/simple_projectile.tscn")

@export var patrol_speed := 40.0
@export var chase_speed := 118.0
@export var detect_range := 176.0
@export var detect_height := 72.0
@export var throw_range := 200.0
@export var throw_windup := 0.6
@export var throw_cooldown := 2.4
@export var axe_speed := 285.0
@export var axe_lift := 175.0
@export var axe_gravity := 520.0

## Number of axes thrown so far, for tests and debug overlays.
var throw_count := 0

var _dir := -1.0
var _facing := -1
var _windup := 0.0
var _cooldown := 0.0
var _turn_cd := 0.0

@onready var _floor_ahead: RayCast2D = get_node_or_null("FloorAhead") as RayCast2D
@onready var _wall_ahead: RayCast2D = get_node_or_null("WallAhead") as RayCast2D


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"minotaur"
	super._ready()
	_dir = -1.0
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		chase_speed = float(stats.move_speed(character_id))
		patrol_speed = chase_speed * 0.36


func _ai(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_turn_cd = maxf(_turn_cd - delta, 0.0)

	# Telegraphed throw: plant the feet, lift the axe, then release.
	if _windup > 0.0:
		_windup = maxf(_windup - delta, 0.0)
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		sprite.flip_h = _facing < 0
		_play(&"spit")
		if _windup <= 0.0:
			_throw_axe()
			_cooldown = throw_cooldown
		return

	var chasing := false
	var dx := 0.0
	if player:
		dx = player.global_position.x - global_position.x
		var dy: float = player.global_position.y - global_position.y
		if absf(dx) < detect_range and absf(dy) < detect_height:
			chasing = true
			if absf(dx) > 6.0:
				_dir = signf(dx)
			if _cooldown <= 0.0 and absf(dx) > 44.0 \
					and absf(dx) < throw_range:
				_facing = 1 if dx > 0.0 else -1
				_windup = throw_windup
				velocity.x = 0.0
				sprite.flip_h = _facing < 0
				_play(&"spit", true)
				return

	_update_probes()
	if _turn_cd <= 0.0 and (is_on_wall()
			or (_floor_ahead and is_on_floor()
				and not _floor_ahead.is_colliding())):
		_dir = -_dir
		_turn_cd = 0.4

	var target := _dir * (chase_speed if chasing else patrol_speed)
	velocity.x = move_toward(velocity.x, target,
		(640.0 if chasing else 280.0) * delta)
	sprite.flip_h = _dir < 0.0
	_play(&"walk" if absf(velocity.x) > 3.0 else &"idle")


## True while the axe throw is being telegraphed.
func is_winding_up() -> bool:
	return _windup > 0.0


func _ranged_damage() -> int:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		return maxi(int(stats.ranged_attack(character_id)), 1)
	return 10


func _throw_axe() -> void:
	throw_count += 1
	_fx("melee/heavy-cleave", global_position + Vector2(0.0, -28.0),
		_facing < 0, 1.0)
	var parent := get_parent()
	if parent == null:
		return
	var axe = PROJECTILE.instantiate()
	if axe == null:
		return
	axe.damage = _ranged_damage()
	axe.gravity = axe_gravity
	axe.max_lifetime = 4.0
	axe.hit_player = true
	axe.hit_enemies = false
	axe.return_after = 0.55
	axe.return_speed = axe_speed * 1.1
	axe.spin = 13.0
	axe.color = Color("c9c9c9")
	parent.add_child(axe)
	axe.global_position = global_position + Vector2(11.0 * _facing, -32.0)
	axe.launch(Vector2(float(_facing) * axe_speed, -axe_lift))


func _fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	return lib.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6) as Node2D


func _update_probes() -> void:
	if _floor_ahead:
		_floor_ahead.position = Vector2(9.0 * _dir, -1.0)
		_floor_ahead.force_raycast_update()
	if _wall_ahead:
		_wall_ahead.position = Vector2(0.0, -24.0)
		_wall_ahead.target_position = Vector2(14.0 * _dir, 0.0)
		_wall_ahead.force_raycast_update()
