extends Enemy
## 骨头人 / Skeleton.
##
## Basic melee regular: patrols a ledge, chases the hero when spotted and lets
## the shared contact area deal the 20 melee damage. Its 160-point defence pool
## is handled by `Enemy.take_damage` / `DefensePool`.
##
## Sheet: 20 HP, 160 defence, 20 melee, 0 ranged, speed 20.

@export var patrol_speed := 36.0
@export var chase_speed := 118.0
@export var detect_range := 132.0
@export var detect_height := 58.0

var _dir := -1.0
var _turn_cd := 0.0
var _attack_cd := 0.0

@onready var _floor_ahead: RayCast2D = get_node_or_null("FloorAhead") as RayCast2D
@onready var _wall_ahead: RayCast2D = get_node_or_null("WallAhead") as RayCast2D


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"skeleton"
	super._ready()
	_dir = -1.0
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		chase_speed = float(stats.move_speed(character_id))
		patrol_speed = chase_speed * 0.34


func _ai(delta: float) -> void:
	_turn_cd = maxf(_turn_cd - delta, 0.0)
	_attack_cd = maxf(_attack_cd - delta, 0.0)

	var chasing := false
	if player:
		var dx: float = player.global_position.x - global_position.x
		var dy: float = player.global_position.y - global_position.y
		if absf(dx) < detect_range and absf(dy) < detect_height:
			chasing = true
			if absf(dx) > 6.0:
				_dir = signf(dx)

	# Close-range swing: purely cosmetic, the shared contact area keeps the
	# 20 contact damage unchanged.
	if chasing and _attack_cd <= 0.0 \
			and absf(player.global_position.x - global_position.x) <= 30.0 \
			and absf(player.global_position.y - global_position.y) <= 30.0:
		_attack_cd = 1.1
		_fx("melee/sword-slash", global_position + Vector2(0.0, -24.0),
			_dir < 0.0, 1.0)

	_update_probes()
	if _turn_cd <= 0.0 and (is_on_wall()
			or (_floor_ahead and is_on_floor()
				and not _floor_ahead.is_colliding())):
		_dir = -_dir
		_turn_cd = 0.35

	var target := _dir * (chase_speed if chasing else patrol_speed)
	var accel := 720.0 if chasing else 300.0
	velocity.x = move_toward(velocity.x, target, accel * delta)
	sprite.flip_h = _dir < 0.0
	_play(&"walk" if absf(velocity.x) > 3.0 else &"idle")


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
		_wall_ahead.position = Vector2(0.0, -20.0)
		_wall_ahead.target_position = Vector2(11.0 * _dir, 0.0)
		_wall_ahead.force_raycast_update()
