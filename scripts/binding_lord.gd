extends Enemy
## 禁锢之主 / Lord of Binding (boss).
##
## Sheet stats: 180 melee, 1000 defence, 100 ranged, 25 speed, 4000 HP.
## Skills:
##   重锤轰击 Hammer Strike  — 200 damage in a short arc in front.
##   腐尸召唤 Corpse Summon  — raises six Rotting Corpses.
##   残影冲撞 Afterimage Charge — charges forward, leaving four afterimages
##      that detonate 3 s later (20 each). The body itself is the 180 contact hit.
##   激光眼 Laser Eye        — telegraphs and fires several 50-damage beams.
##   血色光球 Blood Orb      — the eye swells, then launches a 100-damage orb
##      that explodes on impact or after its lifetime.
## Defence is permanent once the 1000-point pool is broken.

const ACID_GLOB := preload("res://scenes/acid_glob.tscn")
const LORD_AFTERIMAGE := preload("res://scripts/lord_afterimage.gd")
const LORD_LASER := preload("res://scripts/lord_laser.gd")
const LORD_ORB := preload("res://scripts/lord_orb.gd")

enum State {
	APPROACH, HAMMER_WINDUP, HAMMER, SUMMON, BOLT, RECOVER,
	CHARGE_WINDUP, CHARGE, LASER_WINDUP, LASER, ORB_WINDUP, ORB,
}

signal hammered(damage: int)
signal summoned(count: int)
signal bolted(origin: Vector2, direction: Vector2)
signal charged(from: Vector2, to: Vector2)
signal afterimages_exploded(count: int)
signal lasered(count: int)
signal orbed(origin: Vector2, direction: Vector2)

@export var walk_speed := 147.0
@export var corpse_scene: PackedScene
@export var hammer_range := 78.0
@export var hammer_windup := 0.55
@export var hammer_recover := 0.9
@export var summon_count := 6
@export var summon_cooldown := 8.0
@export var bolt_cooldown := 4.5
@export var projectile_speed := 190.0

@export_group("Afterimage Charge")
@export var charge_damage := 180
@export var charge_distance := 200.0
@export var charge_speed := 430.0
@export var charge_windup := 0.55
@export var afterimage_count := 4
@export var afterimage_damage := 20
@export var afterimage_fuse := 3.0
@export var charge_cooldown := 6.5

@export_group("Laser Eye")
@export var laser_damage := 50
@export var laser_count := 4
@export var laser_range := 220.0
@export var laser_telegraph := 0.55
@export var laser_active := 0.2
@export var laser_windup := 0.45
@export var laser_cooldown := 5.5

@export_group("Blood Orb")
@export var orb_damage := 100
@export var orb_speed := 175.0
@export var orb_radius := 30.0
@export var orb_windup := 0.55
@export var orb_cooldown := 5.0

var state := State.APPROACH
var facing := -1
var hammer_damage := 200

var _state_time := 0.0
var _hammer_cd := 1.0
var _summon_cd := 3.0
var _bolt_cd := 2.0
var _charge_cd := 4.5
var _laser_cd := 3.5
var _orb_cd := 2.8
var _acted := false
var _clip := &""

var _charge_from := Vector2.ZERO
var _charge_to := Vector2.ZERO
var _charge_spawned := 0
var _charge_next := 0.0
var _charge_duration := 0.5
var _charge_hit_done := false
var _charge_active := false

var _afterimages_pending := 0
var _afterimages_wave := 0

var _eye_glow := 0.0


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"binding_lord"
	super._ready()
	add_to_group(&"bosses")
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		walk_speed = float(stats.move_speed(character_id))
		hammer_damage = int(stats.skill_damage(character_id, &"hammer_strike")) \
			if stats.skill_damage(character_id, &"hammer_strike") > 0 else \
			int(stats.melee_attack(character_id))
		summon_count = int(stats.skill_summon_count(
			character_id, &"corpse_summon")) if stats.skill_summon_count(
			character_id, &"corpse_summon") > 0 else 6
		charge_damage = _sheet_damage(stats,
			[&"afterimage_charge", &"afterimage", &"charge"], charge_damage)
		laser_damage = _sheet_damage(stats,
			[&"laser_eye", &"laser"], laser_damage)
		orb_damage = _sheet_damage(stats,
			[&"blood_orb", &"orb"], orb_damage)
		var charge: Dictionary = stats.call(&"skill", character_id,
			&"afterimage_charge")
		if not charge.is_empty():
			var direct := int(charge.get("direct_damage", 0))
			if direct > 0:
				charge_damage = direct
			var ghost_damage := int(charge.get("afterimage_damage", 0))
			if ghost_damage > 0:
				afterimage_damage = ghost_damage
			var chains := int(charge.get("chain_count", 0))
			if chains > 0:
				afterimage_count = chains
			var delay := float(charge.get("explosion_delay_s", 0.0))
			if delay > 0.0:
				afterimage_fuse = delay
	_play(&"idle", true)


## First non-zero skill damage from the designer sheet, else the default.
func _sheet_damage(stats: Node, ids: Array, fallback: int) -> int:
	for id: Variant in ids:
		var value := int(stats.call(&"skill_damage", character_id,
			StringName(id)))
		if value > 0:
			return value
	return fallback


func _ai(delta: float) -> void:
	_hammer_cd = maxf(_hammer_cd - delta, 0.0)
	_summon_cd = maxf(_summon_cd - delta, 0.0)
	_bolt_cd = maxf(_bolt_cd - delta, 0.0)
	_charge_cd = maxf(_charge_cd - delta, 0.0)
	_laser_cd = maxf(_laser_cd - delta, 0.0)
	_orb_cd = maxf(_orb_cd - delta, 0.0)
	_state_time += delta

	match state:
		State.APPROACH:
			_do_approach(delta)
		State.HAMMER_WINDUP:
			_do_hammer_windup()
		State.HAMMER:
			_do_hammer()
		State.SUMMON:
			_do_summon()
		State.BOLT:
			_do_bolt()
		State.RECOVER:
			_do_recover(delta)
		State.CHARGE_WINDUP:
			_do_charge_windup()
		State.CHARGE:
			_do_charge(delta)
		State.LASER_WINDUP:
			_do_laser_windup()
		State.LASER:
			_do_laser(delta)
		State.ORB_WINDUP:
			_do_orb_windup()
		State.ORB:
			_do_orb(delta)


func _do_approach(delta: float) -> void:
	if player:
		_face_towards(player.global_position.x)
	var dx := 0.0
	var dy := 0.0
	if player:
		dx = player.global_position.x - global_position.x
		dy = player.global_position.y - global_position.y
	velocity.x = move_toward(velocity.x, signf(dx) * walk_speed,
		220.0 * delta)
	_play(&"walk" if absf(velocity.x) > 3.0 else &"idle")

	if _hammer_cd <= 0.0 and absf(dx) < hammer_range and absf(dy) < 46.0:
		_enter_hammer_windup()
	elif _summon_cd <= 0.0 and _living_corpses() < 6:
		_enter_summon()
	elif _charge_cd <= 0.0 and absf(dx) > 56.0:
		_enter_charge()
	elif _orb_cd <= 0.0 and absf(dx) > 64.0:
		_enter_orb()
	elif _laser_cd <= 0.0 and absf(dx) > 36.0:
		_enter_laser()
	elif _bolt_cd <= 0.0 and absf(dx) > 90.0:
		_enter_bolt()


func _do_hammer_windup() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0)
	_play(&"hammer")
	if player:
		_face_towards(player.global_position.x)
	if _state_time >= hammer_windup:
		_enter_hammer()


func _do_hammer() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0)
	_play(&"hammer")
	if not _acted and _state_time >= 0.12:
		_acted = true
		_apply_hammer()
	if _state_time >= 0.42:
		_enter_recover(hammer_recover)


func _do_summon() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0)
	_play(&"summon")
	if not _acted and _state_time >= 0.4:
		_acted = true
		_spawn_corpses()
	if _state_time >= 1.05:
		_enter_recover(0.8)


func _do_bolt() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0)
	_play(&"bolt")
	if player:
		_face_towards(player.global_position.x)
	if not _acted and _state_time >= 0.34:
		_acted = true
		_fire_bolt()
	if _state_time >= 0.75:
		_enter_recover(0.7)


func _do_recover(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	_play(&"idle")
	if _state_time >= 0.9:
		state = State.APPROACH
		_state_time = 0.0
		_acted = false


# ---------------------------------------------------------------------------
# 残影冲撞 / Afterimage Charge
# ---------------------------------------------------------------------------


func _enter_charge() -> void:
	state = State.CHARGE_WINDUP
	_state_time = 0.0
	_acted = false
	_charge_cd = charge_cooldown
	_charge_from = global_position
	_charge_to = _charge_target()
	_charge_active = true
	_eye_glow = 0.0
	_play(&"walk", true)
	queue_redraw()


func _do_charge_windup() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0)
	_play(&"walk")
	if player:
		_face_towards(player.global_position.x)
	_charge_to = _charge_target()
	queue_redraw()
	if _state_time >= charge_windup:
		_begin_charge()


func _begin_charge() -> void:
	state = State.CHARGE
	_state_time = 0.0
	_acted = false
	_charge_from = global_position
	_charge_to = _charge_target()
	_charge_duration = maxf(_charge_from.distance_to(_charge_to)
		/ maxf(charge_speed, 1.0), 0.18)
	_charge_spawned = 0
	_charge_next = 0.0
	_charge_hit_done = false
	_charge_active = true
	velocity = Vector2(float(facing) * charge_speed, 0.0)
	charged.emit(_charge_from, _charge_to)
	queue_redraw()


func _do_charge(delta: float) -> void:
	_play(&"walk")
	velocity.x = float(facing) * charge_speed
	if not _charge_hit_done:
		_charge_hit_done = apply_charge_contact()
	var interval := _charge_duration / float(maxi(afterimage_count, 1))
	if _charge_spawned < afterimage_count and _state_time >= _charge_next:
		_spawn_afterimage(global_position)
		_charge_spawned += 1
		_charge_next += interval
	if _state_time >= _charge_duration or is_on_wall():
		_finish_charge()
	queue_redraw()


func _finish_charge() -> void:
	# Make sure the chain of four ghosts is complete even on an early wall hit.
	while _charge_spawned < afterimage_count:
		_spawn_afterimage(global_position)
		_charge_spawned += 1
	_charge_active = false
	_enter_recover(0.75)


## Test / gameplay helper: perform the whole charge instantly. Returns the
## end point. Does not touch the state machine, so it is safe to call directly.
func perform_afterimage_charge() -> Vector2:
	if player:
		_face_towards(player.global_position.x)
	var from := global_position
	var to := _charge_target()
	_spawn_afterimage_wave(from, to, afterimage_count)
	global_position = to
	charged.emit(from, to)
	queue_redraw()
	return to


func _charge_target() -> Vector2:
	var target := global_position + Vector2(float(facing) * charge_distance, 0.0)
	return _clamp_to_arena(target)


func _spawn_afterimage(at: Vector2) -> void:
	var ghost := LORD_AFTERIMAGE.new() as LordAfterimage
	if ghost == null:
		return
	ghost.fuse = afterimage_fuse
	ghost.damage = afterimage_damage
	ghost.exploded.connect(_on_afterimage_exploded)
	var parent := get_parent()
	if parent == null:
		ghost.free()
		return
	parent.add_child(ghost)
	ghost.global_position = at
	_afterimages_pending += 1
	_afterimages_wave += 1


func _spawn_afterimage_wave(from: Vector2, to: Vector2, count: int) -> void:
	var n := maxi(count, 1)
	for i in n:
		var t := 0.0 if n == 1 else float(i) / float(n - 1)
		_spawn_afterimage(from.lerp(to, t))


func _on_afterimage_exploded(_at: Vector2) -> void:
	_afterimages_pending = maxi(_afterimages_pending - 1, 0)
	if _afterimages_pending == 0:
		var count := _afterimages_wave
		_afterimages_wave = 0
		afterimages_exploded.emit(count)


## Damages a player overlapping the body once. Returns true when it connected.
func apply_charge_contact() -> bool:
	if player == null:
		return false
	var dx: float = player.global_position.x - global_position.x
	var dy: float = player.global_position.y - global_position.y
	if absf(dx) > 60.0 or absf(dy) > 66.0:
		return false
	player.take_damage(charge_damage, signf(dx) if dx != 0.0 else 1.0)
	return true


func _clamp_to_arena(point: Vector2) -> Vector2:
	# Keep the skill local to the boss (works in the showcase as well as the
	# one-screen arena), then clamp to the camera room when the boss is on screen.
	var local := global_position + (point - global_position).limit_length(200.0)
	var camera := get_viewport().get_camera_2d()
	if camera:
		var size := camera.get_viewport_rect().size
		var centre := camera.get_screen_center_position()
		var rect := Rect2(centre - size * 0.5, size).grow(-18.0)
		if rect.has_point(global_position):
			local.x = clampf(local.x, rect.position.x, rect.end.x)
			local.y = clampf(local.y, rect.position.y, rect.end.y)
	return local


# ---------------------------------------------------------------------------
# 激光眼 / Laser Eye
# ---------------------------------------------------------------------------


func _enter_laser() -> void:
	state = State.LASER_WINDUP
	_state_time = 0.0
	_acted = false
	_laser_cd = laser_cooldown
	_eye_glow = 0.0
	_play(&"bolt", true)
	queue_redraw()


func _do_laser_windup() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0)
	_play(&"bolt")
	if player:
		_face_towards(player.global_position.x)
	_eye_glow = clampf(_state_time / maxf(laser_windup, 0.01), 0.0, 1.0)
	queue_redraw()
	if _state_time >= laser_windup:
		_fire_lasers()
		state = State.LASER
		_state_time = 0.0


func _do_laser(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	_play(&"bolt")
	_eye_glow = maxf(_eye_glow - delta * 2.0, 0.0)
	queue_redraw()
	if _state_time >= laser_telegraph + laser_active + 0.25:
		_enter_recover(0.6)


## Fires beams at `targets` (world points). Empty = random points around the
## boss, clamped to the arena.
func _fire_lasers(targets: Array = []) -> int:
	var origin := _eye_position()
	var points: Array[Vector2] = []
	if targets.is_empty():
		var count := maxi(laser_count, 1)
		for i in count:
			var angle := randf() * TAU
			var dist := randf_range(70.0, laser_range)
			var raw := global_position + Vector2(cos(angle) * dist,
				sin(angle) * dist * 0.7 + randf_range(-24.0, 16.0))
			points.append(_clamp_to_arena(raw))
	else:
		for target: Variant in targets:
			points.append(Vector2(target))
	var parent := get_parent()
	if parent == null:
		return 0
	for point in points:
		var beam := LORD_LASER.new() as LordLaser
		if beam == null:
			continue
		beam.damage = laser_damage
		beam.telegraph = laser_telegraph
		beam.active_time = laser_active
		parent.add_child(beam)
		beam.global_position = origin
		beam.setup(point)
	lasered.emit(points.size())
	return points.size()


# ---------------------------------------------------------------------------
# 血色光球 / Blood Orb
# ---------------------------------------------------------------------------


func _enter_orb() -> void:
	state = State.ORB_WINDUP
	_state_time = 0.0
	_acted = false
	_orb_cd = orb_cooldown
	_eye_glow = 0.0
	_play(&"bolt", true)
	queue_redraw()


func _do_orb_windup() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0)
	_play(&"bolt")
	if player:
		_face_towards(player.global_position.x)
	_eye_glow = clampf(_state_time / maxf(orb_windup, 0.01), 0.0, 1.0)
	queue_redraw()
	if _state_time >= orb_windup:
		_fire_orb()
		state = State.ORB
		_state_time = 0.0


func _do_orb(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	_play(&"bolt")
	_eye_glow = maxf(_eye_glow - delta * 2.5, 0.0)
	queue_redraw()
	if _state_time >= 0.4:
		_enter_recover(0.6)


func _fire_orb() -> void:
	if player == null:
		return
	var origin := _eye_position()
	var direction := player.global_position + Vector2(0.0, -18.0) - origin
	if direction.length() < 1.0:
		return
	direction = direction.normalized()
	var orb := LORD_ORB.new() as LordOrb
	if orb == null:
		return
	orb.damage = orb_damage
	orb.splash_radius = orb_radius
	orb.speed = orb_speed
	var parent := get_parent()
	if parent == null:
		orb.free()
		return
	parent.add_child(orb)
	orb.global_position = origin
	orb.launch(direction * orb_speed)
	# A recoloured fireball gives the orb a tail; rotate it so the head leads.
	var fx := Combat.baked_fx("fire/fireball", orb.global_position,
		false, orb)
	if fx != null:
		fx.rotation = direction.angle()
	orbed.emit(origin, direction)


# ---------------------------------------------------------------------------
# Shared skills / helpers
# ---------------------------------------------------------------------------


func _enter_hammer_windup() -> void:
	state = State.HAMMER_WINDUP
	_state_time = 0.0
	_acted = false
	_hammer_cd = 2.4
	_play(&"hammer", true)


func _enter_hammer() -> void:
	state = State.HAMMER
	_state_time = 0.0
	_acted = false
	_play(&"hammer", true)


func _enter_summon() -> void:
	state = State.SUMMON
	_state_time = 0.0
	_acted = false
	_summon_cd = summon_cooldown
	_play(&"summon", true)


func _enter_bolt() -> void:
	state = State.BOLT
	_state_time = 0.0
	_acted = false
	_bolt_cd = bolt_cooldown
	_play(&"bolt", true)


func _enter_recover(seconds: float) -> void:
	state = State.RECOVER
	_state_time = 0.0
	_acted = false
	_charge_active = false
	_eye_glow = 0.0
	_hammer_cd = maxf(_hammer_cd, seconds)
	queue_redraw()


func _apply_hammer() -> void:
	if player == null:
		return
	var dx: float = player.global_position.x - global_position.x
	var dy: float = player.global_position.y - global_position.y
	if absf(dx) <= hammer_range and absf(dy) <= 60.0:
		player.take_damage(hammer_damage, signf(dx) if dx != 0.0 else 1.0)
	hammered.emit(hammer_damage)
	Combat.baked_fx("melee/hammer-smash",
		global_position + Vector2(float(facing) * 30.0, 0.0),
		facing < 0, get_parent(), 1.15)
	Combat.shake(0.8)


func _spawn_corpses() -> void:
	if corpse_scene == null:
		return
	var parent := get_parent()
	if parent == null:
		return
	Combat.baked_fx("shadow/grasping-hands", global_position, false,
		parent, 1.1, 1.5)
	var offsets := [-96.0, -64.0, -32.0, 32.0, 64.0, 96.0]
	var spawned := 0
	for i in summon_count:
		var offset: float = offsets[i % offsets.size()] \
			if i < offsets.size() else float(i - offsets.size()) * 22.0 - 44.0
		var corpse := corpse_scene.instantiate() as Node2D
		if corpse == null:
			continue
		parent.add_child(corpse)
		corpse.global_position = global_position + Vector2(offset, -10.0)
		spawned += 1
	summoned.emit(spawned)
	Combat.shake(0.5)


func _fire_bolt() -> void:
	if player == null:
		return
	var origin := global_position + Vector2(float(facing) * 30.0, -54.0)
	var direction := (player.global_position + Vector2(0.0, -18.0) - origin)
	if direction.length() < 1.0:
		return
	direction = direction.normalized()
	var glob := ACID_GLOB.instantiate() as AcidGlob
	if glob == null:
		return
	glob.gravity = 0.0
	glob.splash_radius = 20.0
	var stats := get_node_or_null("/root/CharacterStats")
	glob.damage = int(stats.ranged_attack(character_id)) \
		if stats and stats.has(character_id) else 100
	var parent := get_parent()
	if parent == null:
		glob.free()
		return
	parent.add_child(glob)
	glob.global_position = origin
	glob.launch(direction * projectile_speed)
	bolted.emit(origin, direction)


func _eye_position() -> Vector2:
	# The redesigned boss is a central seaweed orb; the eye is on the centre line.
	return global_position + Vector2(0.0, -50.0)


func _living_corpses() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is Node and node.has_method(&"is_corpse") and node.call(&"is_corpse"):
			count += 1
	return count


func _face_towards(x: float) -> void:
	if absf(x - global_position.x) < 2.0:
		return
	facing = 1 if x > global_position.x else -1
	sprite.flip_h = facing < 0


func _play(clip: StringName, force := false) -> void:
	if not force and clip == _clip:
		return
	_clip = clip
	_anim = clip
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(clip):
		sprite.play(clip)


func state_name() -> String:
	return String(State.keys()[state])


func _draw() -> void:
	var eye := Vector2(0.0, -50.0)
	if _eye_glow > 0.0:
		draw_circle(eye, 5.0 + 9.0 * _eye_glow,
			Color(1.0, 0.12, 0.1, 0.32 * _eye_glow))
		draw_circle(eye, 2.5 + 3.5 * _eye_glow,
			Color(1.0, 0.45, 0.35, 0.8 * _eye_glow))
	if _charge_active:
		var target := to_local(_charge_to)
		var k := clampf(_state_time / maxf(_charge_duration, 0.01), 0.0, 1.0)
		draw_line(eye, target, Color(1.0, 0.45, 0.1, 0.45 + 0.3 * k), 2.0)
		draw_circle(target, 6.0, Color(1.0, 0.5, 0.15, 0.5))
