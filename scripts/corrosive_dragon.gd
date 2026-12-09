extends Enemy
## 腐蚀之龙 / Corrosive Dragon (mini-boss).
##
## A hovering wyvern with the designer's three skills:
##   利爪抓击 Claw Swipe       — telegraphed close melee, 100 damage.
##   腐蚀吐息 Corrosive Breath — sweeps 220 px across the room dropping fire
##                               (50 contact). Each patch burns, leaves a
##                               marker, then erupts into a fire pillar (50).
##   飞扑跳 Pounce             — leaps up, paints a Line2D lane, waits ~0.5 s,
##                               then flies down it for 100 contact damage.
##
## Sheet stats: 100 melee, 400 defence, 50 ranged, 40 speed, 400 HP. Defence is
## permanent once broken. The legacy `breathed` / `dived` signals and
## `state_name()` / `current_clip()` API are preserved.

const DRAGON_FIRE := preload("res://scripts/dragon_fire.gd")

enum State { HOVER, BREATH, CLAW, DIVE, RECOVER }

@export var hover_speed := 94.0
@export var dive_speed := 236.0
@export var detect_range := 260.0
@export var attack_interval := 2.4
@export var breath_windup := 0.5
@export var breath_count := 3
@export var breath_damage := 50
@export var dive_time := 0.65

@export_group("Claw Swipe")
@export var claw_damage := 100
@export var claw_windup := 0.38
@export var claw_range := 78.0
@export var claw_height := 96.0

@export_group("Corrosive Breath")
## Horizontal length of the breath sweep. 220 px fits the 448-wide arena.
@export var breath_sweep_distance := 220.0
@export var breath_sweep_time := 0.85
@export var fire_drop_interval := 0.11
@export var fire_burn_time := 0.5
@export var fire_erupt_delay := 0.3

@export_group("Pounce")
@export var pounce_damage := 100
@export var pounce_windup := 0.5
@export var pounce_range := 150.0
@export var pounce_hit_radius := 44.0

## Tests can switch this off so forced skill states are deterministic.
@export var ai_enabled := true

signal breathed(origin: Vector2, directions: Array)
signal dived(from: Vector2)
signal clawed(damage: int)
signal pounced(damage: int)
## Relayed from the spawned DragonFire hazards, for HUD/tests.
signal fire_burned(amount: int)
signal fire_pillared(amount: int)

var state := State.HOVER
var facing := -1

var _home := Vector2.ZERO
var _state_time := 0.0
var _attack_cd := 1.8
var _breath_done := false
var _dive_dir := Vector2.ZERO
var _clip := &""

var _claw_done := false
var _claw_streak := 0

var _sweep_start := Vector2.ZERO
var _sweep_end := Vector2.ZERO
var _fire_timer := 0.0

var _erupt_pending := false
var _erupt_timer := 0.0

var _pounce_launched := false
var _pounced := false
var _pounce_dir := Vector2.ZERO

var _hazards: Array[Node] = []
var _pounce_line: Line2D
var _pounce_glow: Line2D
var _claw_arc: Line2D
var _breath_fx: Node2D


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"corrosive_dragon"
	super._ready()
	gravity = 0.0
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_home = global_position
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		var sheet_speed := float(stats.move_speed(character_id))
		hover_speed = sheet_speed * 0.4
		dive_speed = sheet_speed
		breath_damage = int(stats.ranged_attack(character_id))
		claw_damage = maxi(int(stats.melee_attack(character_id)), 1)
		pounce_damage = claw_damage
	add_to_group(&"bosses")
	_build_attack_visuals()
	_play(&"fly", true)


func _ai(delta: float) -> void:
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_state_time += delta

	match state:
		State.HOVER:
			_do_hover(delta)
		State.BREATH:
			_do_breath(delta)
		State.CLAW:
			_do_claw(delta)
		State.DIVE:
			_do_dive(delta)
		State.RECOVER:
			_do_recover(delta)


# ---------------------------------------------------------------------------
# Hover / attack selection
# ---------------------------------------------------------------------------


func _do_hover(delta: float) -> void:
	var target := _home
	if player:
		var side := signf(global_position.x - player.global_position.x)
		if side == 0.0:
			side = 1.0
		target = player.global_position + Vector2(52.0 * side, -78.0)
		_face_towards(player.global_position.x)
	var to := target - global_position
	velocity = velocity.move_toward(to.limit_length(hover_speed),
		320.0 * delta)
	_play(&"fly")
	if not ai_enabled or player == null or _attack_cd > 0.0:
		return
	if global_position.distance_to(player.global_position) >= detect_range:
		return

	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	# Claw only at point-blank range, and never twice in a row: the next pick is
	# always a ranged skill so the player gets breathing room.
	if dx < 72.0 and dy < 96.0 and _claw_streak < 1:
		_enter_claw()
	elif dx < 210.0 and randf() < 0.5:
		_enter_breath()
	else:
		_enter_dive()


# ---------------------------------------------------------------------------
# 利爪抓击 / Claw Swipe
# ---------------------------------------------------------------------------


func _do_claw(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	if player and not _claw_done:
		_face_towards(player.global_position.x)
	_play(&"dive")
	if _claw_arc and not _claw_done:
		_claw_arc.visible = true
		_claw_arc.scale.x = float(facing)
		_claw_arc.modulate.a = 0.55 + 0.45 * absf(sin(_state_time * 14.0))
	if not _claw_done and _state_time >= claw_windup:
		_claw_done = true
		_apply_claw()
	if _state_time >= claw_windup + 0.26:
		_enter_recover(0.8)


func _apply_claw() -> void:
	var hit := false
	if player:
		var dx: float = player.global_position.x - global_position.x
		var dy: float = player.global_position.y - global_position.y
		if absf(dx) <= claw_range and absf(dy) <= claw_height:
			var dir := signf(dx) if absf(dx) > 0.01 else float(facing)
			player.take_damage(claw_damage, dir)
			hit = true
	clawed.emit(claw_damage)
	_hide_attack_visuals()
	Combat.baked_fx("melee/claw-swipe", global_position, facing < 0,
		get_parent(), 1.0, 0.9)
	Combat.shake(0.45)
	Sfx.play("swing", -5.0)
	if hit:
		Sfx.play("hit", -6.0)


# ---------------------------------------------------------------------------
# 腐蚀吐息 / Corrosive Breath
# ---------------------------------------------------------------------------


func _do_breath(delta: float) -> void:
	if not _breath_done:
		velocity = velocity.move_toward(Vector2.ZERO, 360.0 * delta)
		if player:
			_face_towards(player.global_position.x)
		_play(&"breath")
		if _state_time >= breath_windup:
			_breath_done = true
			_emit_breath()
			_begin_sweep()
		return

	# Fly from one end of the lane to the other at a steady pace.
	_play(&"breath")
	var remaining := _sweep_end - global_position
	var left := maxf(breath_windup + breath_sweep_time - _state_time, 0.0)
	if left > 0.001:
		var desired := remaining / left
		if desired.length() > 420.0:
			desired = desired.normalized() * 420.0
		velocity = desired
	else:
		velocity = Vector2.ZERO

	_fire_timer -= delta
	if _state_time <= breath_windup + breath_sweep_time:
		if _fire_timer <= 0.0:
			_fire_timer += fire_drop_interval
			_drop_fire(global_position.x)

	if _state_time >= breath_windup + breath_sweep_time + 0.12:
		velocity = Vector2.ZERO
		_enter_recover(1.2, true)


func _begin_sweep() -> void:
	_sweep_start = global_position
	var end_x := _sweep_start.x + float(facing) * breath_sweep_distance
	_sweep_end = Vector2(_clamp_sweep_x(end_x), _sweep_start.y)
	_drop_fire(global_position.x)
	_fire_timer = fire_drop_interval


func _clamp_sweep_x(x: float) -> float:
	var cam := get_viewport().get_camera_2d()
	if cam and cam.limit_right > cam.limit_left:
		return clampf(x, float(cam.limit_left) + 36.0,
			float(cam.limit_right) - 36.0)
	return x


func _drop_fire(x: float) -> void:
	_prune_hazards()
	var parent := get_parent()
	if parent == null:
		return
	var fire = DRAGON_FIRE.new()
	fire.damage = breath_damage
	fire.burn_time = fire_burn_time
	parent.add_child(fire)
	fire.global_position = Vector2(x, _ground_y(x))
	fire.burned.connect(_on_fire_burned)
	fire.pillar_hit.connect(_on_fire_pillared)
	_hazards.append(fire)


func _ground_y(x: float) -> float:
	var from := Vector2(x, global_position.y - 8.0)
	var to := Vector2(x, global_position.y + 420.0)
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return (hit.position as Vector2).y
	return global_position.y + 78.0


func _on_fire_burned(amount: int) -> void:
	fire_burned.emit(amount)


func _on_fire_pillared(amount: int) -> void:
	fire_pillared.emit(amount)


func _erupt_fires() -> void:
	_prune_hazards()
	for node in _hazards:
		if is_instance_valid(node) and node.has_method(&"erupt"):
			node.call(&"erupt")


func _emit_breath() -> void:
	_clear_breath_fx()
	var origin := global_position + Vector2(26.0 * facing, -28.0)
	var base := Vector2(float(facing), 0.0)
	var dirs: Array = []
	for i in breath_count:
		var offset := (float(i) - float(breath_count - 1) * 0.5) * 10.0
		dirs.append(base.rotated(deg_to_rad(offset)))
	# One loop of the breath lasts about as long as the sweep; the node is a
	# child of the dragon so the cone follows the moving mouth.
	_breath_fx = Combat.baked_fx("fire/fire-breath", origin, facing < 0, self, 1.7)
	breathed.emit(origin, dirs)


func _clear_breath_fx() -> void:
	if _breath_fx != null and is_instance_valid(_breath_fx):
		_breath_fx.queue_free()
	_breath_fx = null


# ---------------------------------------------------------------------------
# 飞扑跳 / Pounce
# ---------------------------------------------------------------------------


func _do_dive(delta: float) -> void:
	if not _pounce_launched:
		# Leaping wind-up: rise a little and paint the lane.
		velocity = velocity.move_toward(Vector2(0.0, -90.0), 420.0 * delta)
		if player:
			_face_towards(player.global_position.x)
		_pounce_dir = _pounce_target_dir()
		_update_pounce_line()
		_play(&"fly")
		if _state_time >= pounce_windup:
			_pounce_launched = true
			_dive_dir = _pounce_dir
			_hide_attack_visuals()
			_play(&"dive", true)
			dived.emit(global_position)
		return

	velocity = _dive_dir * dive_speed
	_play(&"dive")
	_check_pounce_hit()
	if _state_time >= pounce_windup + dive_time:
		_enter_recover(1.1)


func _pounce_target_dir() -> Vector2:
	var start := global_position + Vector2(0.0, -26.0)
	var goal := start + Vector2(float(facing) * pounce_range, 0.0)
	if player:
		goal = player.global_position + Vector2(0.0, -18.0)
	var d := goal - start
	if d.length() < 1.0:
		d = Vector2(float(facing), 0.0)
	d = d.normalized()
	# Keep the pounce reading as a forward leap even when the player is
	# directly above or below the dragon.
	if absf(d.x) < 0.35:
		d.x = 0.35 * (signf(d.x) if absf(d.x) > 0.01 else float(facing))
		d = d.normalized()
	return d


func _check_pounce_hit() -> void:
	if _pounced or player == null:
		return
	var centre := global_position + Vector2(0.0, -24.0)
	var hurt := player.global_position + Vector2(0.0, -16.0)
	if centre.distance_to(hurt) > pounce_hit_radius:
		return
	_pounced = true
	var dx: float = player.global_position.x - global_position.x
	var dir := signf(dx) if absf(dx) > 0.01 else float(facing)
	player.take_damage(pounce_damage, dir)
	pounced.emit(pounce_damage)
	Combat.baked_fx("impacts/crit-hit", centre, facing < 0, get_parent(), 1.25)
	Combat.hitstop(0.05)
	Combat.shake(0.55)
	Sfx.play("hit", -4.0)


# ---------------------------------------------------------------------------
# Recovery / entry points
# ---------------------------------------------------------------------------


func _do_recover(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
	_play(&"fly")
	if _erupt_pending:
		_erupt_timer -= delta
		if _erupt_timer <= 0.0:
			_erupt_pending = false
			_erupt_fires()
	if _state_time >= 1.0:
		_enter_hover()


func _enter_hover() -> void:
	state = State.HOVER
	_state_time = 0.0
	_dive_dir = Vector2.ZERO
	_attack_cd = attack_interval
	_pounce_launched = false
	_erupt_pending = false
	_clear_breath_fx()
	_hide_attack_visuals()
	_set_contact(true)


func _enter_breath() -> void:
	state = State.BREATH
	_state_time = 0.0
	_breath_done = false
	_attack_cd = attack_interval
	_claw_streak = 0
	_set_contact(false)
	_hide_attack_visuals()
	_play(&"breath", true)


func _enter_claw() -> void:
	state = State.CLAW
	_state_time = 0.0
	_claw_done = false
	_claw_streak += 1
	_attack_cd = attack_interval
	_set_contact(false)
	_hide_attack_visuals()
	_play(&"dive", true)


func _enter_dive() -> void:
	state = State.DIVE
	_state_time = 0.0
	_dive_dir = Vector2.ZERO
	_pounce_launched = false
	_pounced = false
	_attack_cd = attack_interval
	_claw_streak = 0
	_set_contact(false)
	_hide_attack_visuals()
	_play(&"fly", true)


func _enter_recover(seconds: float, erupt := false) -> void:
	state = State.RECOVER
	_state_time = 0.0
	_attack_cd = maxf(_attack_cd, seconds)
	_erupt_pending = erupt
	_erupt_timer = fire_erupt_delay
	_clear_breath_fx()
	_hide_attack_visuals()
	_play(&"fly", true)
	if erupt:
		Combat.shake(0.35)


# ---------------------------------------------------------------------------
# Helpers + public test hooks
# ---------------------------------------------------------------------------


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


func _set_contact(enabled: bool) -> void:
	if contact == null:
		return
	contact.set_deferred(&"monitoring", enabled)


func _build_attack_visuals() -> void:
	_pounce_glow = Line2D.new()
	_pounce_glow.width = 7.0
	_pounce_glow.default_color = Color(0.86, 1.0, 0.55, 0.22)
	_pounce_glow.z_index = 4
	_pounce_glow.visible = false
	add_child(_pounce_glow)

	_pounce_line = Line2D.new()
	_pounce_line.width = 2.0
	_pounce_line.default_color = Color(0.9, 1.0, 0.6, 0.95)
	_pounce_line.z_index = 5
	_pounce_line.visible = false
	add_child(_pounce_line)

	_claw_arc = Line2D.new()
	_claw_arc.width = 3.0
	_claw_arc.default_color = Color(1.0, 0.82, 0.4, 0.95)
	_claw_arc.z_index = 5
	_claw_arc.visible = false
	var pts := PackedVector2Array()
	for i in 11:
		var a := deg_to_rad(lerpf(-55.0, 95.0, float(i) / 10.0))
		pts.append(Vector2(26.0, -8.0) + Vector2(cos(a), sin(a)) * 46.0)
	_claw_arc.points = pts
	add_child(_claw_arc)


func _update_pounce_line() -> void:
	if _pounce_line == null:
		return
	var start := Vector2(0.0, -28.0)
	var tip := start + _pounce_dir * pounce_range
	var left := tip - _pounce_dir.rotated(0.5) * 10.0
	var right := tip - _pounce_dir.rotated(-0.5) * 10.0
	var pts := PackedVector2Array([start, tip, left, tip, right])
	_pounce_line.points = pts
	_pounce_glow.points = pts
	var pulse := 0.55 + 0.45 * absf(sin(_state_time * 9.0))
	_pounce_line.modulate.a = pulse
	_pounce_glow.modulate.a = pulse
	_pounce_line.visible = true
	_pounce_glow.visible = true


func _hide_attack_visuals() -> void:
	if _pounce_line:
		_pounce_line.visible = false
	if _pounce_glow:
		_pounce_glow.visible = false
	if _claw_arc:
		_claw_arc.visible = false


func _prune_hazards() -> void:
	for i in range(_hazards.size() - 1, -1, -1):
		if not is_instance_valid(_hazards[i]):
			_hazards.remove_at(i)


func _clear_hazards() -> void:
	for node in _hazards:
		if is_instance_valid(node):
			node.queue_free()
	_hazards.clear()


func _die() -> void:
	_clear_breath_fx()
	_clear_hazards()
	await super._die()


func state_name() -> String:
	return String(State.keys()[state])


## True while the pounce lane indicator is painted.
func pounce_line_visible() -> bool:
	return _pounce_line != null and _pounce_line.visible


## Live DragonFire hazards spawned by the breath.
func active_fires() -> Array:
	_prune_hazards()
	return _hazards.duplicate()


## Test/debug: force one of the designer skills, turning off auto-selection.
func force_claw() -> void:
	if dead:
		return
	ai_enabled = false
	_enter_claw()


func force_breath() -> void:
	if dead:
		return
	ai_enabled = false
	_enter_breath()


func force_pounce() -> void:
	if dead:
		return
	ai_enabled = false
	_enter_dive()


func force_dive() -> void:
	force_pounce()
