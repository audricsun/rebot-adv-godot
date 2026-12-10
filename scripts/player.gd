class_name RobotPlayer
extends CharacterBody2D
## SR-7 scout robot: hover platformer controller + melee.
##
## Movement and the animation state machine live here. Combat owns health,
## i-frames and the short-range hand strike. The sprite pivot is the chassis
## underside, so the node origin sits exactly on the ground.

const MISSILE := preload("res://scenes/missile.tscn")
const GRENADE := preload("res://scenes/grenade.tscn")

@export_group("Movement")
@export var run_speed := 118.0
@export var acceleration := 1150.0
@export var friction := 1500.0
@export var gravity := 980.0
@export var max_fall_speed := 560.0

@export_group("Jump")
@export var jump_velocity := -332.0
@export var coyote_time := 0.10
@export var jump_buffer_time := 0.12
## Fraction of upward speed kept when the jump button is released early.
@export var jump_cut := 0.46
@export var land_hold := 0.10
@export var respawn_y := 380.0

@export_group("Booster")
## Second jump turns the booster on; holding jump then burns fuel to keep rising.
@export var max_jumps := 2
@export var booster_jump_velocity := -250.0
@export var booster_fuel_max := 100.0
@export var booster_drain := 48.0
@export var booster_thrust := 1200.0
## Cap on the upward speed the booster can produce (negative = up).
@export var booster_max_rise := 105.0
## Seconds from an empty tank until it is automatically refilled.
@export var booster_refill_time := 3.0

@export_group("Identity")
## Row in data/character_stats.json. The sheet overrides the stats below.
@export var character_id: StringName = &"player"

@export_group("Combat")
@export var max_health := 100
@export var attack_damage := 40
## Depletable defence pool; damage hits this before health.
@export var max_defense := 200
@export var attack_time := 0.30
@export var attack_hit_start := 0.06
@export var attack_hit_end := 0.17
@export var invuln_time := 0.85
@export var hurt_time := 0.22
@export var interact_range := 36.0

@export_group("Skills")
@export var shotgun_damage := 13
@export var shotgun_pellets := 6
@export var shotgun_range := 150.0
@export var shotgun_spread := 15.0
@export var shotgun_cooldown := 0.45
@export var shotgun_ammo_max := 7
@export var shotgun_reload_time := 1.3
@export var missile_pods := 3
@export var missile_cooldown := 3.0
## Missile damage is split out of the sheet's ranged attack.
@export var missile_direct_damage := 40
@export var missile_splash_damage := 20

@export_group("Abilities")
## Fixed-distance double-tap dash.
@export var dash_speed := 520.0
@export var dash_time := 0.16
@export var dash_cooldown := 0.65
## Second tap must land inside this window to count as a double tap.
@export var double_tap_window := 0.28
## I-key overload: charge first, then a radial thunderclap.
@export var overload_radius := 95.0
@export var overload_damage := 80
@export var overload_charge_time := 0.7
@export var overload_cooldown := 6.0
## H-key lobbed grenade.
@export var grenade_damage := 60
@export var grenade_radius := 70.0
@export var grenade_cooldown := 2.5

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/CollisionShape2D

var health := 0
var defense := 0

var _defense := DefensePool.new()

var _coyote := 0.0
var _buffer := 0.0
var _land := 0.0
var _clip := &""
var _spawn := Vector2.ZERO
var _facing := 1
var _attack_left := 0.0
var _hit_ids := {}
var _hurt_left := 0.0
var _invuln := 0.0
var _knockback := 0.0
var _dead := false
var _near_npc: Node2D = null
var _near_mount: Node2D = null
var _mount: Node2D = null
var _riding := false
var _shotgun_cd := 0.0
var _shotgun_ammo := 0
var _shotgun_reload := 0.0
var _missile_pod_cd: Array[float] = []
var _skill_left := 0.0
var _skill_clip := &""

var _dash_left := 0.0
var _dash_cd := 0.0
var _dash_dir := 1
var _dash_count := 0
var _tap_left := 0.0
var _tap_right := 0.0

var _overload_charge := 0.0
var _overload_cd := 0.0
var _overload_count := 0

var _grenade_cd := 0.0
var _grenade_count := 0

var _jetpack_fx: Node2D = null
var _jetpack_flip := false

var _jumps := 0
var _boosting := false
var _fuel := 0.0
var _fuel_cd := 0.0
var _fuel_locked := false


func _ready() -> void:
	add_to_group("player")
	_apply_character_stats()
	_spawn = global_position
	health = max_health
	defense = max_defense
	_defense = DefensePool.new(max_defense)
	_shotgun_ammo = shotgun_ammo_max
	for i in missile_pods:
		_missile_pod_cd.append(0.0)
	_fuel = booster_fuel_max
	attack_shape.set_deferred("disabled", true)
	_play(&"idle", true)
	_play_spawn_beam.call_deferred()


## Pull health/attack/speed/defence from the designer sheet. A missing autoload
## or row leaves the exported defaults in place, which keeps isolated tests sane.
func _apply_character_stats() -> void:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats == null or not stats.has(character_id):
		return
	max_health = int(stats.health(character_id))
	attack_damage = int(stats.melee_attack(character_id))
	max_defense = int(stats.defense(character_id))
	run_speed = float(stats.move_speed(character_id))
	var ranged := float(stats.ranged_attack(character_id))
	var pellets := maxi(shotgun_pellets, 1)
	shotgun_damage = maxi(1, roundi(ranged / pellets))
	missile_direct_damage = maxi(1, roundi(ranged * 0.5))
	missile_splash_damage = maxi(1, roundi(ranged * 0.25))


func _physics_process(delta: float) -> void:
	if _dead:
		return

	_update_booster(delta)
	_update_jetpack_fx()
	_scan_npcs()
	_scan_mounts()
	_shotgun_cd = maxf(_shotgun_cd - delta, 0.0)
	if _shotgun_reload > 0.0:
		_shotgun_reload = maxf(_shotgun_reload - delta, 0.0)
		if _shotgun_reload <= 0.0:
			_shotgun_ammo = shotgun_ammo_max
	for i in _missile_pod_cd.size():
		_missile_pod_cd[i] = maxf(_missile_pod_cd[i] - delta, 0.0)
	_skill_left = maxf(_skill_left - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_knockback = maxf(_knockback - delta, 0.0)
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_dash_left = maxf(_dash_left - delta, 0.0)
	_tap_left = maxf(_tap_left - delta, 0.0)
	_tap_right = maxf(_tap_right - delta, 0.0)
	_overload_cd = maxf(_overload_cd - delta, 0.0)
	_grenade_cd = maxf(_grenade_cd - delta, 0.0)
	_update_overload(delta)

	if _riding:
		_process_riding(delta)
		return

	if _attack_left > 0.0:
		_attack_left = maxf(_attack_left - delta, 0.0)
		if _attack_left <= 0.0:
			_set_attack_area(false)

	sprite.modulate.a = 1.0
	if _invuln > 0.0:
		sprite.modulate.a = 1.0 if int(_invuln * 24.0) % 2 == 0 else 0.3

	# --- input ------------------------------------------------------------
	if Input.is_action_just_pressed(&"attack") and _attack_left <= 0.0 \
			and _hurt_left <= 0.0:
		_start_attack()
	if Input.is_action_just_pressed(&"interact"):
		_try_interact()
	if Input.is_action_just_pressed(&"mount"):
		if _riding or _near_mount != null:
			_toggle_mount()
		else:
			_start_overload()
	if Input.is_action_just_pressed(&"grenade") and _grenade_cd <= 0.0 \
			and _hurt_left <= 0.0:
		_throw_grenade()
	if Input.is_action_just_pressed(&"skill_shotgun") and shotgun_ready() \
			and _skill_left <= 0.0 and _hurt_left <= 0.0 and _attack_left <= 0.0:
		_fire_shotgun()
	if Input.is_action_just_pressed(&"skill_missile") and missile_ready() \
			and _skill_left <= 0.0 and _hurt_left <= 0.0 and _attack_left <= 0.0:
		_fire_missile()
	if Input.is_action_just_pressed(&"jump"):
		_buffer = jump_buffer_time
	if Input.is_action_just_released(&"jump") and velocity.y < 0.0 \
			and _jumps < max_jumps:
		velocity.y *= jump_cut

	var dir := Input.get_axis(&"move_left", &"move_right")
	_handle_dash_taps()

	# --- vertical ---------------------------------------------------------
	if is_on_floor():
		_coyote = coyote_time
		if velocity.y >= 0.0:
			_jumps = 0
			_boosting = false
	else:
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
		_coyote = maxf(_coyote - delta, 0.0)
	_buffer = maxf(_buffer - delta, 0.0)

	# --- horizontal -------------------------------------------------------
	if _dash_left > 0.0:
		velocity.x = _dash_dir * dash_speed
	elif _knockback > 0.0:
		pass  # knockback owns velocity.x for a beat
	elif absf(dir) > 0.01:
		velocity.x = move_toward(velocity.x, dir * run_speed, acceleration * delta)
		_facing = 1 if dir > 0.0 else -1
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	sprite.flip_h = _facing < 0
	attack_area.position.x = 14.0 * _facing

	# --- jump -------------------------------------------------------------
	if _buffer > 0.0:
		if _coyote > 0.0:
			velocity.y = jump_velocity
			_jumps = 1
			_boosting = false
			_buffer = 0.0
			_coyote = 0.0
			_land = 0.0
			Sfx.play("jump", -7.0)
		elif _jumps < max_jumps:
			_air_jump()
			_buffer = 0.0
		elif _fuel > 0.0 and not _fuel_locked:
			# Tapping jump again in the air re-lights the booster.
			_boosting = true
			_buffer = 0.0

	# --- attack hit window ------------------------------------------------
	if _attack_left > 0.0:
		var elapsed := attack_time - _attack_left
		if elapsed >= attack_hit_start and elapsed <= attack_hit_end:
			_apply_attack()

	var fall_speed := velocity.y
	var was_grounded := is_on_floor()
	move_and_slide()

	# --- landing ----------------------------------------------------------
	if not was_grounded and is_on_floor() and fall_speed > 150.0:
		_land = land_hold
	_land = maxf(_land - delta, 0.0)

	_update_clip()

	if global_position.y > respawn_y:
		respawn()


func _air_jump() -> void:
	_jumps += 1
	velocity.y = minf(velocity.y, booster_jump_velocity)
	_land = 0.0
	_play(&"jump", true)
	Sfx.play("jump", -6.0)
	Combat.burst(global_position + Vector2(0.0, -10.0),
		Color("8be2ff"), 6, 80.0)
	# The second jump lights the booster while there is fuel to burn.
	if _jumps >= max_jumps and _fuel > 0.0 and not _fuel_locked:
		_boosting = true


## Burn fuel while jump is held, and refill after the tank empties.
func _update_booster(delta: float) -> void:
	if _fuel_cd > 0.0:
		_fuel_cd = maxf(_fuel_cd - delta, 0.0)
		if _fuel_cd <= 0.0:
			_fuel = booster_fuel_max
			_fuel_locked = false

	if _boosting:
		if not Input.is_action_pressed(&"jump") or _fuel_locked:
			_boosting = false
		else:
			_fuel = maxf(_fuel - booster_drain * delta, 0.0)
			# Accelerate up to the cap without clipping a faster double-jump kick.
			var thrusted := maxf(velocity.y - booster_thrust * delta,
				-booster_max_rise)
			velocity.y = minf(velocity.y, thrusted)
			if _fuel <= 0.0:
				_fuel_locked = true
				_fuel_cd = booster_refill_time
				_boosting = false

	# Touching down tops the tank up unless the empty tank is still cooling.
	if is_on_floor() and not _boosting and not _fuel_locked:
		_fuel = booster_fuel_max


# --- abilities -----------------------------------------------------------

## Left/right double taps arm a dash. A tap that lands inside the previous
## tap's window in the same direction counts; riding is handled before this.
func _handle_dash_taps() -> void:
	if Input.is_action_just_pressed(&"move_left"):
		if _tap_left > 0.0:
			_tap_left = 0.0
			_try_dash(-1)
		else:
			_tap_left = double_tap_window
	if Input.is_action_just_pressed(&"move_right"):
		if _tap_right > 0.0:
			_tap_right = 0.0
			_try_dash(1)
		else:
			_tap_right = double_tap_window


func _try_dash(direction: int) -> void:
	if _hurt_left > 0.0 or _dash_cd > 0.0 or _dash_left > 0.0:
		return
	if direction == 0:
		return
	_dash_dir = direction
	_dash_left = dash_time
	_dash_cd = dash_cooldown
	_dash_count += 1
	_facing = direction
	velocity.x = float(direction) * dash_speed
	_play_fx("moves/dash-strike", global_position + Vector2(0.0, -18.0),
		direction < 0)


## Fixed distance covered by one dash, useful for HUD/tests.
func dash_distance() -> float:
	return dash_speed * dash_time


func is_dashing() -> bool:
	return _dash_left > 0.0


func dash_count() -> int:
	return _dash_count


func dash_cooldown_left() -> float:
	return _dash_cd


## I is the mount key when a mount is near; otherwise it starts the overload.
func _start_overload() -> void:
	if _overload_cd > 0.0 or _overload_charge > 0.0 or _hurt_left > 0.0:
		return
	_overload_charge = overload_charge_time
	_overload_cd = overload_cooldown
	_overload_count += 1
	_play_fx("lightning/charge-up", global_position + Vector2(0.0, -18.0),
		_facing < 0)
	Sfx.play("laser_charge", -5.0)


## Charge-up runs down on the physics clock; no await survives a scene change.
func _update_overload(delta: float) -> void:
	if _overload_charge <= 0.0:
		return
	_overload_charge = maxf(_overload_charge - delta, 0.0)
	if _overload_charge <= 0.0:
		_resolve_overload()


func _resolve_overload() -> void:
	_play_fx("lightning/thunderclap", global_position + Vector2(0.0, -18.0),
		_facing < 0)
	var hits := _damage_enemies_in_radius(global_position, overload_radius,
		overload_damage)
	Sfx.play("explosion", -4.0)
	if hits > 0:
		Combat.hitstop(0.05)
		Combat.shake(0.45)
		Combat.burst(global_position + Vector2(0.0, -18.0),
			Color("b98cff"), 14, 150.0)


func overload_ready() -> bool:
	return _overload_cd <= 0.0 and _overload_charge <= 0.0


func overload_pending() -> bool:
	return _overload_charge > 0.0


func overload_cooldown_left() -> float:
	return _overload_cd


func overload_count() -> int:
	return _overload_count


func _throw_grenade() -> void:
	_grenade_cd = grenade_cooldown
	_grenade_count += 1
	var grenade = GRENADE.instantiate()
	var host := get_parent()
	if host == null:
		host = self
	host.add_child(grenade)
	grenade.global_position = global_position + Vector2(10.0 * _facing, -20.0)
	grenade.set(&"damage", grenade_damage)
	grenade.set(&"radius", grenade_radius)
	if grenade.has_method(&"launch"):
		grenade.call(&"launch", Vector2(float(_facing) * 150.0, -180.0))
	Sfx.play("swing", -7.0)


func grenade_ready() -> bool:
	return _grenade_cd <= 0.0


func grenade_cooldown_left() -> float:
	return _grenade_cd


func grenade_count() -> int:
	return _grenade_count


## Damage every live enemy whose origin sits inside the radius.
func _damage_enemies_in_radius(centre: Vector2, radius: float, amount: int) -> int:
	var hits := 0
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D) \
				or not enemy.has_method(&"take_damage"):
			continue
		var body := enemy as Node2D
		if body.global_position.distance_to(centre) > radius:
			continue
		var dir := signf(body.global_position.x - centre.x)
		enemy.call(&"take_damage", amount, 1.0 if dir == 0.0 else dir)
		hits += 1
	return hits


func _play_spawn_beam() -> void:
	_play_fx("spawn/respawn-beam", global_position + Vector2(0.0, -10.0))


## Spawn a library effect when the autoload is present, silently skip otherwise.
func _play_fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> void:
	var fx := get_node_or_null("/root/FxLib")
	if fx == null:
		return
	fx.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6)


## Keep a single jetpack loop alive for exactly as long as the booster burns.
func _update_jetpack_fx() -> void:
	if not _boosting:
		_stop_jetpack_fx()
		return
	var fx := get_node_or_null("/root/FxLib")
	if fx == null:
		return
	var anchor := global_position + Vector2(-3.0 * _facing, -6.0)
	var want_flip := _facing < 0
	if _jetpack_fx == null or not is_instance_valid(_jetpack_fx) \
			or _jetpack_flip != want_flip:
		_stop_jetpack_fx()
		var host := get_parent()
		if host == null:
			host = self
		var created = fx.call(&"loop_effect", "scifi/jetpack", anchor, host,
			want_flip, 0.75, {}, -1)
		_jetpack_fx = created as Node2D
		if _jetpack_fx == null:
			return
		_jetpack_flip = want_flip
	_jetpack_fx.global_position = anchor


func _stop_jetpack_fx() -> void:
	if _jetpack_fx != null and is_instance_valid(_jetpack_fx):
		_jetpack_fx.queue_free()
	_jetpack_fx = null
	_jetpack_flip = false


## True while the booster loop effect exists (for tests/debug).
func jetpack_fx_active() -> bool:
	return _jetpack_fx != null and is_instance_valid(_jetpack_fx) \
		and not _jetpack_fx.is_queued_for_deletion()


func _exit_tree() -> void:
	_stop_jetpack_fx()


func _update_clip() -> void:
	var next: StringName
	if _hurt_left > 0.0:
		next = &"hurt"
	elif _skill_left > 0.0:
		next = _skill_clip
	elif _attack_left > 0.0:
		next = &"attack"
	elif _land > 0.0:
		next = &"land"
	elif not is_on_floor():
		next = &"jump" if velocity.y < 0.0 else &"fall"
	elif absf(velocity.x) > 10.0:
		next = &"run"
	else:
		next = &"idle"
	_play(next)


func _play(clip: StringName, force := false) -> void:
	if not force and clip == _clip:
		return
	_clip = clip
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(clip):
		sprite.play(clip)


func _start_attack() -> void:
	_attack_left = attack_time
	_hit_ids.clear()
	_set_attack_area(true)
	_play(&"attack", true)
	Sfx.play("swing", -7.0)
	if is_on_floor():
		velocity.x = _facing * 70.0


func _apply_attack() -> void:
	var landed := false
	for body in attack_area.get_overlapping_bodies():
		if not body.is_in_group("enemies"):
			continue
		var id := body.get_instance_id()
		if _hit_ids.has(id):
			continue
		_hit_ids[id] = true
		var from_dir := signf(body.global_position.x - global_position.x)
		body.take_damage(attack_damage, from_dir if from_dir != 0.0 else float(_facing))
		var hit_pos: Vector2 = body.global_position + Vector2(0.0, -18.0)
		if body.has_method(&"hit_point"):
			hit_pos = body.call(&"hit_point")
		Combat.baked_fx("impacts/hit-spark", hit_pos, _facing < 0,
			get_parent(), 1.5)
		Combat.hitstop(0.06)
		Combat.shake(0.35)
		landed = true
	if landed:
		Sfx.play("hit", -5.0)


func _fire_shotgun() -> void:
	_shotgun_cd = shotgun_cooldown
	_shotgun_ammo = maxi(_shotgun_ammo - 1, 0)
	if _shotgun_ammo <= 0:
		_shotgun_reload = shotgun_reload_time
	_skill_left = 0.34
	_skill_clip = &"shotgun"
	_play(&"shotgun", true)

	var origin := global_position + Vector2(5.0 * _facing, -13.0)
	Combat.baked_fx("projectiles/muzzle-shotgun", origin, _facing < 0,
		get_parent(), 2.6, 0.6)
	Sfx.play("shotgun_fire", -2.0)

	var base := Vector2(float(_facing), 0.0)
	var hit_any := false
	for i in shotgun_pellets:
		var ang := deg_to_rad(randf_range(-shotgun_spread, shotgun_spread))
		var dir := base.rotated(ang)
		var to := origin + dir * shotgun_range
		var query := PhysicsRayQueryParameters2D.create(origin, to, 5)
		query.collide_with_areas = false
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var end: Vector2 = hit.position
		var collider = hit.get("collider")
		if collider is Node and collider.is_in_group(&"enemies") \
				and collider.has_method(&"take_damage"):
			collider.take_damage(shotgun_damage, float(_facing))
			hit_any = true
		Combat.burst(end, Color("8be2ff"), 3, 90.0)

	if hit_any:
		Combat.hitstop(0.04)
		Combat.shake(0.3)


func _fire_missile() -> void:
	var pod := _ready_pod()
	if pod < 0:
		return
	_missile_pod_cd[pod] = missile_cooldown
	_skill_left = 0.34
	_skill_clip = &"missile"
	_play(&"missile", true)

	var missile := MISSILE.instantiate()
	get_parent().add_child(missile)
	missile.global_position = global_position + Vector2(-7.0 * _facing, -26.0)
	missile.direct_damage = missile_direct_damage
	missile.splash_damage = missile_splash_damage
	Sfx.play("missile_launch", -3.0)


func _set_attack_area(on: bool) -> void:
	attack_shape.set_deferred("disabled", not on)


func _scan_npcs() -> void:
	_near_npc = null
	var best := interact_range
	for node in get_tree().get_nodes_in_group(&"npcs"):
		if node is Node2D:
			var d := (node as Node2D).global_position.distance_to(global_position)
			if d < best:
				best = d
				_near_npc = node as Node2D


func _try_interact() -> void:
	if _near_npc and _near_npc.has_method(&"interact"):
		_near_npc.call(&"interact", self)


func near_npc() -> bool:
	return _near_npc != null


# --- mounts --------------------------------------------------------------

func _scan_mounts() -> void:
	_near_mount = null
	if _riding:
		return
	var best := interact_range + 18.0
	for node in get_tree().get_nodes_in_group(&"mounts"):
		if node is Node2D and node.has_method(&"mount"):
			var d := (node as Node2D).global_position.distance_to(global_position)
			if d < best:
				best = d
				_near_mount = node as Node2D


func _toggle_mount() -> void:
	if _riding:
		dismount()
	elif _near_mount and _near_mount.has_method(&"mount"):
		mount_on(_near_mount)


## Called by the carp (or a test) to put the hero on a mount.
func mount_on(mount_node: Node2D) -> void:
	if mount_node == null or not is_instance_valid(mount_node):
		return
	if _riding and _mount == mount_node:
		return
	_mount = mount_node
	_riding = true
	_near_mount = null
	velocity = Vector2.ZERO
	_attack_left = 0.0
	_dash_left = 0.0
	_overload_charge = 0.0
	_set_attack_area(false)
	mount_node.call(&"mount", self)
	_play(&"idle", true)


## Leave the current mount. The mount clears its own rider reference.
func dismount() -> void:
	if _mount == null:
		_riding = false
		return
	var old := _mount
	_mount = null
	_riding = false
	if is_instance_valid(old):
		old.call(&"dismount")
		if is_instance_valid(old):
			global_position = old.global_position + Vector2(0.0, -14.0)
	velocity = Vector2.ZERO


func dismount_from(mount_node: Node2D) -> void:
	if _mount == mount_node:
		dismount()


func _process_riding(delta: float) -> void:
	if _mount == null or not is_instance_valid(_mount):
		_riding = false
		_mount = null
		return
	if Input.is_action_just_pressed(&"mount"):
		dismount()
		return

	var dir := Input.get_axis(&"move_left", &"move_right")
	if absf(dir) > 0.01:
		_facing = 1 if dir > 0.0 else -1
	if _mount.has_method(&"move_rider"):
		_mount.call(&"move_rider", dir, delta)
	if Input.is_action_just_pressed(&"jump") and _mount.has_method(&"jump_rider"):
		_mount.call(&"jump_rider")

	global_position = _mount.global_position + Vector2(0.0, -16.0)
	velocity = Vector2.ZERO
	sprite.flip_h = _facing < 0
	_play(&"idle")


func is_riding() -> bool:
	return _riding


func current_mount() -> Node2D:
	return _mount if is_instance_valid(_mount) else null


func near_mount() -> bool:
	return _near_mount != null


## Restore health without touching the defence pool.
func heal(amount: float) -> void:
	if amount <= 0.0:
		return
	health = mini(max_health, health + int(ceil(amount)))


# --- damage --------------------------------------------------------------

func take_damage(amount: int, from_dir: float) -> void:
	if _dead or _invuln > 0.0:
		return
	# 防御 is a depletable pool: it eats damage before 血量.
	var overflow := _defense.absorb(amount)
	defense = _defense.current
	_invuln = invuln_time
	_hurt_left = hurt_time
	_attack_left = 0.0
	_dash_left = 0.0
	_set_attack_area(false)
	_knockback = 0.18
	velocity = Vector2(from_dir * 150.0, -170.0)
	_play(&"hurt", true)
	Combat.hitstop(0.07)
	Combat.shake(0.6)
	if overflow > 0:
		health = maxi(0, health - overflow)
		Sfx.play("hurt", -3.0)
		Combat.burst(global_position + Vector2(0.0, -22.0),
			Color("8be2ff"), 8, 90.0)
	else:
		# The hit was fully soaked by armour: quieter feedback, no health loss.
		Sfx.play("hit", -7.0)
		Combat.burst(global_position + Vector2(0.0, -22.0),
			Color("5ebef5"), 5, 80.0)
	if health <= 0:
		_die()


func _die() -> void:
	_dead = true
	_stop_jetpack_fx()
	Sfx.play("explosion", -7.0)
	sprite.visible = false
	sprite.modulate.a = 1.0
	velocity = Vector2.ZERO
	_set_attack_area(false)
	Combat.shake(0.9)
	Combat.burst(global_position + Vector2(0.0, -22.0), Color("8be2ff"), 18, 140.0)
	await get_tree().create_timer(0.9, true, false, true).timeout
	_respawn_full()


func _respawn_full() -> void:
	global_position = _spawn
	velocity = Vector2.ZERO
	health = max_health
	_defense.reset()
	defense = _defense.current
	_dead = false
	_invuln = 1.2
	_reset_booster()
	sprite.visible = true
	sprite.modulate.a = 1.0
	_play(&"idle", true)
	_play_spawn_beam()


## Drop the robot back on its spawn point (pit death), no health cost.
func respawn() -> void:
	global_position = _spawn
	velocity = Vector2.ZERO
	_land = 0.0
	_reset_booster()
	_play(&"idle", true)


func _reset_booster() -> void:
	_jumps = 0
	_boosting = false
	_stop_jetpack_fx()
	_fuel = booster_fuel_max
	_fuel_cd = 0.0
	_fuel_locked = false


## Booster fuel remaining (0..booster_fuel_max).
func booster_fuel() -> float:
	return _fuel


## Booster tank size.
func booster_fuel_capacity() -> float:
	return booster_fuel_max


## 0..1 fuel remaining, for the HUD.
func booster_fuel_ratio() -> float:
	return _fuel / maxf(booster_fuel_max, 0.001)


## True while the player is burning fuel to rise.
func booster_active() -> bool:
	return _boosting


## True while an empty tank is waiting out its refill cooldown.
func booster_depleted() -> bool:
	return _fuel_locked


## Seconds until an empty tank refills (0 = not waiting).
func booster_refill_left() -> float:
	return _fuel_cd


## Jumps used since leaving the ground (0 on the floor).
func jumps_used() -> int:
	return _jumps


## Remaining defence, for the HUD and tests.
func defense_left() -> int:
	return _defense.current


## Defence capacity, for the HUD and tests.
func defense_capacity() -> int:
	return _defense.maximum


## 0..1 defence remaining.
func defense_ratio() -> float:
	return _defense.ratio()


## Current animation clip, for debug UI and tests.
func current_clip() -> StringName:
	return _clip


## Seconds until the next shotgun shell can be fired (0 = ready).
func shotgun_cooldown_left() -> float:
	return _shotgun_cd


## Shells left in the shotgun magazine.
func shotgun_ammo() -> int:
	return _shotgun_ammo


## Magazine size.
func shotgun_ammo_capacity() -> int:
	return shotgun_ammo_max


## True while the magazine is being refilled.
func shotgun_reloading() -> bool:
	return _shotgun_reload > 0.0


## Seconds left on the reload (0 = not reloading).
func shotgun_reload_left() -> float:
	return _shotgun_reload


## The shotgun can fire now: loaded, off cooldown and not reloading.
func shotgun_ready() -> bool:
	return _shotgun_cd <= 0.0 and _shotgun_ammo > 0 and _shotgun_reload <= 0.0


## Index of a missile pod that has finished recharging, or -1.
func _ready_pod() -> int:
	for i in _missile_pod_cd.size():
		if _missile_pod_cd[i] <= 0.0:
			return i
	return -1


## True while at least one missile pod is loaded.
func missile_ready() -> bool:
	return _ready_pod() >= 0


## Number of missile pods.
func missile_pod_count() -> int:
	return _missile_pod_cd.size()


## Loaded missile pods (0..missile_pods).
func missile_ready_count() -> int:
	var n := 0
	for cd in _missile_pod_cd:
		if cd <= 0.0:
			n += 1
	return n


## Seconds until any missile pod is ready (0 = one is ready now).
func missile_cooldown_left() -> float:
	var best := INF
	for cd in _missile_pod_cd:
		best = minf(best, cd)
	return 0.0 if best == INF or best <= 0.0 else best


## Seconds until the next empty pod comes back (0 = all pods ready).
func missile_next_recharge() -> float:
	var best := INF
	for cd in _missile_pod_cd:
		if cd > 0.0:
			best = minf(best, cd)
	return 0.0 if best == INF else best
