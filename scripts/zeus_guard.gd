extends Enemy
## 宙斯护卫 / Zeus Guard.
##
## One script, two scenes:
##   * `variant = "spear"` — 260 HP, no defence pool. Periodically raises the
##     shield for `shield_time`; while raised it cannot attack and incoming
##     damage is cut by `stats.shield_damage_reduction` (80%). Off shield it
##     throws a returning spear for 20.
##   * `variant = "blade"` — 200 HP, permanent 20% reduction from the sheet.
##     Periodically fires a 30-damage sword wave.
##
## Both keep the shared contact damage (30 / 60 melee) from `Enemy`.

const PROJECTILE := preload("res://scenes/simple_projectile.tscn")

@export_enum("spear", "blade") var variant: String = "spear"

@export var patrol_speed := 40.0
@export var chase_speed := 118.0
@export var detect_range := 190.0
@export var detect_height := 76.0
@export var attack_range := 190.0
@export var attack_cooldown := 2.2
@export var shield_time := 1.5
@export var shield_cooldown := 3.5
@export var projectile_speed := 295.0

## Sword waves fired so far (blade variant), for tests and debug overlays.
var wave_count := 0

var _dir := -1.0
var _facing := -1
var _attack_cd := 0.0
var _shield_left := 0.0
var _shield_cd := 1.5
var _base_reduction := 0.0
var _shield_reduction := 0.8
var _turn_cd := 0.0

@onready var _floor_ahead: RayCast2D = get_node_or_null("FloorAhead") as RayCast2D
@onready var _wall_ahead: RayCast2D = get_node_or_null("WallAhead") as RayCast2D


func _ready() -> void:
	# Keep scene-authored ids, but allow the variant to fill in a missing one.
	if character_id.is_empty():
		character_id = &"zeus_guard_spear" if variant == "spear" \
			else &"zeus_guard_blade"
	if character_id == &"zeus_guard_blade":
		variant = "blade"
	elif character_id == &"zeus_guard_spear":
		variant = "spear"
	super._ready()
	_dir = -1.0
	_base_reduction = damage_reduction
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		chase_speed = float(stats.move_speed(character_id))
		patrol_speed = chase_speed * 0.34
		_shield_reduction = float(stats.shield_damage_reduction(character_id))
	else:
		_shield_reduction = 0.8 if variant == "spear" else 0.0
	damage_reduction = _base_reduction


func _ai(delta: float) -> void:
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_turn_cd = maxf(_turn_cd - delta, 0.0)

	if variant == "spear":
		if _shield_left > 0.0:
			_shield_left = maxf(_shield_left - delta, 0.0)
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			damage_reduction = _shield_reduction
			_play(&"idle")
			if _shield_left <= 0.0:
				_end_shield()
			return

		_shield_cd = maxf(_shield_cd - delta, 0.0)
		if _shield_cd <= 0.0 and player != null:
			begin_shield()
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
			if _attack_cd <= 0.0 and absf(dx) > 42.0 \
					and absf(dx) < attack_range:
				_facing = 1 if dx > 0.0 else -1
				_do_attack()
				return

	_update_probes()
	if _turn_cd <= 0.0 and (is_on_wall()
			or (_floor_ahead and is_on_floor()
				and not _floor_ahead.is_colliding())):
		_dir = -_dir
		_turn_cd = 0.4

	var target := _dir * (chase_speed if chasing else patrol_speed)
	velocity.x = move_toward(velocity.x, target,
		(620.0 if chasing else 260.0) * delta)
	sprite.flip_h = _dir < 0.0
	_play(&"walk" if absf(velocity.x) > 3.0 else &"idle")


# ---------------------------------------------------------------------------
# Public shield API
# ---------------------------------------------------------------------------


## Raise the shield immediately. Tests call this to avoid waiting for the AI.
func begin_shield() -> void:
	if variant != "spear":
		return
	_shield_left = shield_time
	_shield_cd = shield_cooldown
	damage_reduction = _shield_reduction
	velocity.x = 0.0
	_play(&"idle", true)
	_fx("impacts/shield-block", global_position + Vector2(0.0, -26.0),
		false, 1.0)
	# A raised shield means no contact attack either.
	var contact_area := get_node_or_null("ContactArea") as Area2D
	if contact_area:
		contact_area.set_deferred("monitoring", false)


## Lower the shield and restore the guard's normal mitigation.
func end_shield() -> void:
	if variant != "spear":
		return
	_shield_left = 0.0
	_shield_cd = shield_cooldown
	damage_reduction = _base_reduction
	var contact_area := get_node_or_null("ContactArea") as Area2D
	if contact_area:
		contact_area.set_deferred("monitoring", true)


func _end_shield() -> void:
	end_shield()


func is_shielding() -> bool:
	return _shield_left > 0.0


func shield_left() -> float:
	return _shield_left


# ---------------------------------------------------------------------------
# Attacks
# ---------------------------------------------------------------------------


func _do_attack() -> void:
	_attack_cd = attack_cooldown
	velocity.x = 0.0
	sprite.flip_h = _facing < 0
	_play(&"spit", true)
	if variant == "spear":
		_throw_spear()
	else:
		_fire_wave()


func _ranged_damage() -> int:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		return maxi(int(stats.ranged_attack(character_id)), 1)
	return 20 if variant == "spear" else 30


func _spawn_projectile(damage: int, color: Color, speed: float,
		returning: bool) -> Node2D:
	var parent := get_parent()
	if parent == null:
		return null
	var shot = PROJECTILE.instantiate()
	if shot == null:
		return null
	shot.damage = damage
	shot.gravity = 0.0
	shot.max_lifetime = 2.6
	shot.hit_player = true
	shot.hit_enemies = false
	shot.color = color
	if returning:
		shot.return_after = 0.5
		shot.return_speed = speed * 1.08
	parent.add_child(shot)
	shot.global_position = global_position + Vector2(12.0 * _facing, -30.0)
	shot.launch(Vector2(float(_facing) * speed, 0.0))
	return shot as Node2D


func _throw_spear() -> void:
	_fx("melee/thrust", global_position + Vector2(0.0, -26.0),
		_facing < 0, 1.0)
	_spawn_projectile(_ranged_damage(), Color("f2d25c"),
		projectile_speed, true)


func _fire_wave() -> void:
	wave_count += 1
	_fx("melee/double-slash", global_position + Vector2(0.0, -26.0),
		_facing < 0, 1.0)
	_fx_loop("projectiles/energy-disc",
		global_position + Vector2(12.0 * _facing, -30.0),
		0.55, _facing < 0, 0.9)
	_spawn_projectile(_ranged_damage(), Color("ffe08a"),
		projectile_speed * 0.82, false)


func _fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	return lib.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6) as Node2D


## Short-lived loop effect: a Timer child frees it after `duration`, so it can
## never outlive the guard or the scene.
func _fx_loop(id: String, pos: Vector2, duration: float, flip := false,
		fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	var fx := lib.call(&"loop_effect", id, pos, get_parent(), flip,
		fx_scale, {}, 5) as Node2D
	if fx != null and duration > 0.0:
		var timer := Timer.new()
		timer.one_shot = true
		timer.wait_time = duration
		fx.add_child(timer)
		timer.timeout.connect(fx.queue_free)
		timer.start()
	return fx


func _update_probes() -> void:
	if _floor_ahead:
		_floor_ahead.position = Vector2(8.0 * _dir, -1.0)
		_floor_ahead.force_raycast_update()
	if _wall_ahead:
		_wall_ahead.position = Vector2(0.0, -22.0)
		_wall_ahead.target_position = Vector2(12.0 * _dir, 0.0)
		_wall_ahead.force_raycast_update()
