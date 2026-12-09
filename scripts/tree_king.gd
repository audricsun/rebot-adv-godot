extends Enemy
## 树人之王 / Tree King (boss).
##
## Sheet stats: 10 melee, 30 defence (permanent break), 130 ranged, 25 speed,
## 6000 HP, phase 2 at 50%.
## Skills:
##   光波 Light Wave      — crouches, then fires a low wave across the arena.
##   爪击 Claw Grab       — short-range wooden claw strike (10).
##   炸弹 Bomb Spit       — spits four bombs at random ground spots (40 each).
##   树根突刺 Root Spikes — four telegraphed root holes (60 each).
##   黑爪 Black Claw      — phase 2 only: a black claw grabs at the player (100).
##
## The wave travels under the floating platforms, so jumping onto a ledge is the
## intended counter-play. Defence is a depletable pool and stays broken.

signal phase_changed(phase: int)
signal light_wave_fired(damage: int)
signal claw_grabbed(damage: int)
signal bombs_spat(count: int)
signal roots_spawned(count: int)
signal black_claw_cast(count: int)

enum State {
	APPROACH,
	LIGHT_WAVE_WINDUP,
	CLAW_WINDUP,
	BOMB_WINDUP,
	ROOT_WINDUP,
	ROOT,
	BLACK_CLAW_WINDUP,
	RECOVER,
}

const LIGHT_WAVE_SCENE := preload("res://scenes/tree_king_light_wave.tscn")
const BOMB_SCENE := preload("res://scenes/tree_king_bomb.tscn")
const ROOT_SCENE := preload("res://scenes/tree_king_root_spike.tscn")
const BLACK_CLAW_SCENE := preload("res://scenes/tree_king_black_claw.tscn")

## Deterministic skill order used by the normal AI.
const SKILL_CYCLE := [
	&"light_wave", &"bomb_spit", &"claw_grab", &"root_spikes", &"black_claw",
]

@export var walk_speed := 147.0

@export_group("Arena")
## Bombs and root holes pick a random x inside these world bounds.
@export var arena_left := 20.0
@export var arena_right := 428.0

@export_group("Light Wave")
@export var light_wave_damage := 130
@export var light_wave_windup := 0.8
@export var light_wave_cooldown := 6.0
@export var wave_y_offset := -26.0
## Number of waves fired so far (test/debug counter).
@export var lightwave_count := 0

@export_group("Claw Grab")
@export var claw_damage := 10
@export var claw_range := 85.0
@export var claw_windup := 0.35
@export var claw_cooldown := 2.4
## Number of claw swipes performed so far (test/debug counter).
@export var claw_count := 0

@export_group("Bomb Spit")
@export var bomb_damage := 40
@export var bomb_count := 4
@export var bomb_windup := 0.5
@export var bomb_cooldown := 7.0
@export var bomb_fuse := 1.0

@export_group("Root Spikes")
@export var root_damage := 60
@export var root_count := 4
@export var root_windup := 0.55
@export var root_hold := 3.2
@export var root_cooldown := 9.0
@export var root_telegraph := 3.0

@export_group("Black Claw")
@export var black_claw_damage := 100
@export var black_claw_windup := 0.6
@export var black_claw_cooldown := 6.0
## Number of black claws summoned so far (test/debug counter).
@export var black_claw_count := 0

var phase := 1
var phase2 := false
var ai_enabled := true
var state := State.APPROACH
var facing := -1

var _state_time := 0.0
var _recover_time := 0.8
var _acted := false
var _cycle_index := 0
var _phase_threshold := 0.5

var _light_wave_cd := 1.8
var _claw_cd := 0.9
var _bomb_cd := 3.2
var _root_cd := 5.0
var _black_claw_cd := 2.5

var _clip := &""


func _ready() -> void:
	character_id = &"tree_king"
	super._ready()
	add_to_group(&"bosses")
	died.connect(_play_death_fx)

	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		walk_speed = float(stats.move_speed(character_id))
		_phase_threshold = float(stats.phase_threshold(character_id))
		light_wave_damage = _sheet_damage(stats, &"light_wave",
			light_wave_damage)
		claw_damage = _sheet_damage(stats, &"claw_grab", claw_damage)
		bomb_damage = _sheet_damage(stats, &"bomb_spit", bomb_damage)
		root_damage = _sheet_damage(stats, &"root_spikes", root_damage)
		black_claw_damage = _sheet_damage(stats, &"black_claw",
			black_claw_damage)
		bomb_count = maxi(int(stats.skill_int(character_id, &"bomb_spit",
			&"count", bomb_count)), 1)
		root_count = maxi(int(stats.skill_int(character_id, &"root_spikes",
			&"count", root_count)), 1)
		var telegraph := float(stats.skill_float(character_id, &"root_spikes",
			&"telegraph_s", root_telegraph))
		if telegraph > 0.0:
			root_telegraph = telegraph

	if _phase_threshold <= 0.0:
		_phase_threshold = 0.5

	phase = 1
	phase2 = false
	ai_enabled = true
	_play(&"idle", true)
	queue_redraw()


## First non-zero skill damage from the designer sheet, else the default.
func _sheet_damage(stats: Node, skill_id: StringName, fallback: int) -> int:
	var value := int(stats.call(&"skill_damage", character_id, skill_id))
	return value if value > 0 else fallback


# ---------------------------------------------------------------------------
# Damage / phases
# ---------------------------------------------------------------------------


func take_damage(amount: int, from_dir: float) -> void:
	super.take_damage(amount, from_dir)
	if not dead:
		_check_phase()


func _check_phase() -> void:
	if phase2 or dead:
		return
	if float(hp) <= float(max_hp) * _phase_threshold:
		phase2 = true
		phase = 2
		_black_claw_cd = minf(_black_claw_cd, 1.0)
		Combat.shake(0.6)
		Combat.burst(hit_point(), Color(0.55, 0.1, 0.65), 12, 90.0)
		_fx("shadow/dark-explosion", global_position + Vector2(0.0, -40.0),
			false, 1.1)
		phase_changed.emit(phase)
		queue_redraw()


## Damage for a skill id, handy for tests and debug overlays.
func skill_damage(id: StringName) -> int:
	match id:
		&"light_wave":
			return light_wave_damage
		&"claw_grab":
			return claw_damage
		&"bomb_spit":
			return bomb_damage
		&"root_spikes":
			return root_damage
		&"black_claw":
			return black_claw_damage
		_:
			return 0


# ---------------------------------------------------------------------------
# AI
# ---------------------------------------------------------------------------


func _ai(delta: float) -> void:
	if not ai_enabled:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		return

	_light_wave_cd = maxf(_light_wave_cd - delta, 0.0)
	_claw_cd = maxf(_claw_cd - delta, 0.0)
	_bomb_cd = maxf(_bomb_cd - delta, 0.0)
	_root_cd = maxf(_root_cd - delta, 0.0)
	_black_claw_cd = maxf(_black_claw_cd - delta, 0.0)
	_state_time += delta

	match state:
		State.APPROACH:
			_do_approach(delta)
		State.LIGHT_WAVE_WINDUP:
			_do_light_wave_windup()
		State.CLAW_WINDUP:
			_do_claw_windup()
		State.BOMB_WINDUP:
			_do_bomb_windup()
		State.ROOT_WINDUP:
			_do_root_windup()
		State.ROOT:
			_do_root_hold()
		State.BLACK_CLAW_WINDUP:
			_do_black_claw_windup()
		State.RECOVER:
			_do_recover(delta)


func _do_approach(delta: float) -> void:
	var dx := 0.0
	if player:
		_face_towards(player.global_position.x)
		dx = player.global_position.x - global_position.x
		if absf(dx) > 76.0:
			velocity.x = move_toward(velocity.x, signf(dx) * walk_speed,
				220.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
	_play(&"walk" if absf(velocity.x) > 3.0 else &"idle")
	_try_next_skill()


## Deterministic cycle: walk the list, fire the first ready/valid skill.
func _try_next_skill() -> void:
	for i in SKILL_CYCLE.size():
		var index := (_cycle_index + i) % SKILL_CYCLE.size()
		var id: StringName = SKILL_CYCLE[index]
		if not _skill_ready(id):
			continue
		if id == &"claw_grab" and player:
			if absf(player.global_position.x - global_position.x) > claw_range:
				continue
		_cycle_index = (index + 1) % SKILL_CYCLE.size()
		_begin_skill(id)
		return


func _skill_ready(id: StringName) -> bool:
	match id:
		&"light_wave":
			return _light_wave_cd <= 0.0
		&"claw_grab":
			return _claw_cd <= 0.0
		&"bomb_spit":
			return _bomb_cd <= 0.0
		&"root_spikes":
			return _root_cd <= 0.0
		&"black_claw":
			return phase2 and _black_claw_cd <= 0.0
		_:
			return false


func _begin_skill(id: StringName) -> void:
	_state_time = 0.0
	_acted = false
	match id:
		&"light_wave":
			state = State.LIGHT_WAVE_WINDUP
			_light_wave_cd = light_wave_cooldown
			_play(&"bolt", true)
		&"claw_grab":
			state = State.CLAW_WINDUP
			_claw_cd = claw_cooldown
			_play(&"hammer", true)
		&"bomb_spit":
			state = State.BOMB_WINDUP
			_bomb_cd = bomb_cooldown
			_play(&"summon", true)
		&"root_spikes":
			state = State.ROOT_WINDUP
			_root_cd = root_cooldown
			_play(&"summon", true)
		&"black_claw":
			state = State.BLACK_CLAW_WINDUP
			_black_claw_cd = black_claw_cooldown
			_play(&"bolt", true)


func _do_light_wave_windup() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0)
	if player:
		_face_towards(player.global_position.x)
	_play(&"bolt")
	if _state_time >= light_wave_windup:
		_fire_light_wave()
		_enter_recover(0.55)


func _do_claw_windup() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0)
	if player:
		_face_towards(player.global_position.x)
	_play(&"hammer")
	if _state_time >= claw_windup:
		_apply_claw()
		_enter_recover(0.5)


func _do_bomb_windup() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0)
	_play(&"summon")
	if _state_time >= bomb_windup:
		_spawn_bombs()
		_enter_recover(0.7)


func _do_root_windup() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0)
	_play(&"summon")
	if _state_time >= root_windup:
		_spawn_roots()
		state = State.ROOT
		_state_time = 0.0


func _do_root_hold() -> void:
	# The king keeps its hand in the ground while the roots telegraph.
	velocity.x = move_toward(velocity.x, 0.0, 900.0)
	_play(&"summon")
	if _state_time >= root_hold:
		_enter_recover(0.5)


func _do_black_claw_windup() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0)
	if player:
		_face_towards(player.global_position.x)
	_play(&"bolt")
	if _state_time >= black_claw_windup:
		_spawn_black_claw()
		_enter_recover(0.65)


func _do_recover(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	_play(&"idle")
	if _state_time >= _recover_time:
		state = State.APPROACH
		_state_time = 0.0
		_acted = false


func _enter_recover(seconds: float) -> void:
	state = State.RECOVER
	_state_time = 0.0
	_acted = false
	_recover_time = maxf(seconds, 0.05)
	_play(&"idle")
	queue_redraw()


# ---------------------------------------------------------------------------
# Skills
# ---------------------------------------------------------------------------


func _fire_light_wave() -> void:
	var wave = LIGHT_WAVE_SCENE.instantiate()
	if wave == null:
		return
	wave.damage = light_wave_damage
	wave.direction = _wave_direction()
	wave.add_to_group(&"tree_king_light_waves")
	var parent := get_parent()
	if parent == null:
		wave.free()
		return
	parent.add_child(wave)
	wave.global_position = global_position + Vector2(0.0, wave_y_offset)
	lightwave_count += 1
	light_wave_fired.emit(light_wave_damage)
	Combat.shake(0.45)


func _wave_direction() -> float:
	# Fire from the current end towards the opposite end of the room.
	var centre := (arena_left + arena_right) * 0.5
	return -1.0 if global_position.x >= centre else 1.0


func _apply_claw() -> void:
	claw_count += 1
	_fx("melee/claw-swipe", global_position + Vector2(0.0, -36.0),
		facing < 0, 1.0)
	if player:
		var dx: float = player.global_position.x - global_position.x
		var dy: float = player.global_position.y - global_position.y
		if absf(dx) <= claw_range and absf(dy) <= 70.0:
			player.take_damage(claw_damage,
				signf(dx) if absf(dx) > 0.01 else 1.0)
			Combat.shake(0.35)
	claw_grabbed.emit(claw_damage)


func _spawn_bombs() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ground_y := global_position.y
	for i in maxi(bomb_count, 1):
		var bomb = BOMB_SCENE.instantiate()
		if bomb == null:
			continue
		bomb.damage = bomb_damage
		bomb.fuse = bomb_fuse
		bomb.add_to_group(&"tree_king_bombs")
		parent.add_child(bomb)
		bomb.global_position = Vector2(
			randf_range(arena_left, arena_right), ground_y)
	bombs_spat.emit(bomb_count)
	Combat.shake(0.3)


func _spawn_roots() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ground_y := global_position.y
	for i in maxi(root_count, 1):
		var root = ROOT_SCENE.instantiate()
		if root == null:
			continue
		root.damage = root_damage
		root.telegraph_time = root_telegraph
		root.add_to_group(&"tree_king_roots")
		parent.add_child(root)
		root.global_position = Vector2(
			randf_range(arena_left, arena_right), ground_y)
	roots_spawned.emit(root_count)
	Combat.shake(0.4)


func _spawn_black_claw() -> void:
	if not phase2:
		return
	var target_x := global_position.x
	if player:
		target_x = player.global_position.x
	else:
		target_x = randf_range(arena_left, arena_right)
	target_x = clampf(target_x, arena_left, arena_right)
	var claw = BLACK_CLAW_SCENE.instantiate()
	if claw == null:
		return
	claw.damage = black_claw_damage
	claw.add_to_group(&"tree_king_black_claws")
	var parent := get_parent()
	if parent == null:
		claw.free()
		return
	parent.add_child(claw)
	claw.global_position = Vector2(target_x, global_position.y)
	black_claw_count += 1
	black_claw_cast.emit(black_claw_count)
	Combat.shake(0.4)


## Test helper: perform one skill immediately, without its telegraph windup.
## Returns false when the skill is unknown or gated behind phase 2.
func force_skill(id: StringName) -> bool:
	match id:
		&"light_wave":
			_light_wave_cd = light_wave_cooldown
			_fire_light_wave()
			return true
		&"claw_grab":
			_claw_cd = claw_cooldown
			_apply_claw()
			return true
		&"bomb_spit":
			_bomb_cd = bomb_cooldown
			_spawn_bombs()
			return true
		&"root_spikes":
			_root_cd = root_cooldown
			_spawn_roots()
			return true
		&"black_claw":
			if not phase2:
				return false
			_black_claw_cd = black_claw_cooldown
			_spawn_black_claw()
			return true
		_:
			return false


func state_name() -> String:
	return String(State.keys()[state])


func _face_towards(x: float) -> void:
	if absf(x - global_position.x) < 2.0:
		return
	facing = 1 if x > global_position.x else -1
	sprite.flip_h = facing < 0


func _play_death_fx() -> void:
	_fx("spawn/shatter-death", global_position + Vector2(0.0, -36.0),
		false, 1.1)


func _fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	return lib.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6) as Node2D


func _draw() -> void:
	# Chest vortex in phase 2, matching the tree-root swirl in the design.
	if phase2:
		var centre := Vector2(0.0, -118.0)
		draw_circle(centre, 18.0, Color(0.12, 0.02, 0.16, 0.7))
		draw_arc(centre, 14.0, 0.0, TAU, 20,
			Color(0.55, 0.1, 0.65, 0.75), 2.0)
		draw_arc(centre, 7.0, 0.0, TAU, 14,
			Color(0.8, 0.3, 0.9, 0.55), 1.5)
