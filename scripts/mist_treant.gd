extends Enemy
## 雾影树人 / Mist Treant.
##
## Stands disguised as an ordinary tree (dark tint, no movement). It reveals
## when the hero comes within `reveal_range` or when it is hit, then chases and
## melee-contacts for 20 while lobbing a 10-damage fruit in an arc.
##
## Sheet: 100 HP, 0 defence, 20 melee, 10 ranged, speed 20.

const PROJECTILE := preload("res://scenes/simple_projectile.tscn")

@export var chase_speed := 118.0
@export var patrol_speed := 34.0
@export var reveal_range := 92.0
@export var fruit_range := 205.0
@export var fruit_cooldown := 2.1
@export var fruit_windup := 0.36
@export var fruit_gravity := 560.0
@export var fruit_speed := 170.0

## Exposed for tests and debug overlays.
var revealed := false

var _dir := -1.0
var _facing := -1
var _cooldown := 0.0
var _throw_left := 0.0
var _turn_cd := 0.0
var _base_modulate := Color.WHITE

@onready var _floor_ahead: RayCast2D = get_node_or_null("FloorAhead") as RayCast2D
@onready var _wall_ahead: RayCast2D = get_node_or_null("WallAhead") as RayCast2D


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"mist_treant"
	_base_modulate = sprite.modulate
	super._ready()
	_dir = -1.0
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		chase_speed = float(stats.move_speed(character_id))
		patrol_speed = chase_speed * 0.3
	_apply_camouflage()


## Show the real treant: brighten the tint, drop the disguise.
func reveal() -> void:
	if revealed:
		return
	revealed = true
	sprite.modulate = _base_modulate
	_play(&"idle", true)
	_fx_loop("nature/leaf-storm", global_position + Vector2(0.0, -40.0),
		1.6, false, 1.0)


## Hit by the player or a projectile: a treant cannot stay hidden.
func take_damage(amount: int, from_dir: float) -> void:
	reveal()
	super.take_damage(amount, from_dir)


func _ai(delta: float) -> void:
	if not revealed:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_play(&"idle")
		if player and global_position.distance_to(player.global_position) \
				<= reveal_range:
			reveal()
		return

	_cooldown = maxf(_cooldown - delta, 0.0)
	_turn_cd = maxf(_turn_cd - delta, 0.0)

	if _throw_left > 0.0:
		_throw_left = maxf(_throw_left - delta, 0.0)
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
		sprite.flip_h = _facing < 0
		_play(&"spit")
		if _throw_left <= 0.0:
			_throw_fruit()
		return

	var chasing := false
	var dx := 0.0
	if player:
		dx = player.global_position.x - global_position.x
		var dy: float = player.global_position.y - global_position.y
		if absf(dx) < fruit_range and absf(dy) < 90.0:
			chasing = true
			if absf(dx) > 6.0:
				_dir = signf(dx)
			if _cooldown <= 0.0 and absf(dx) > 38.0:
				_facing = 1 if dx > 0.0 else -1
				_cooldown = fruit_cooldown
				_throw_left = fruit_windup
				velocity.x = 0.0
				sprite.flip_h = _facing < 0
				_play(&"spit", true)
				_fx("custom/thorn-lash", global_position + Vector2(0.0, -28.0),
					_facing < 0, 1.0)
				return

	_update_probes()
	if _turn_cd <= 0.0 and (is_on_wall()
			or (_floor_ahead and is_on_floor()
				and not _floor_ahead.is_colliding())):
		_dir = -_dir
		_turn_cd = 0.4

	var target := _dir * (chase_speed if chasing else patrol_speed)
	velocity.x = move_toward(velocity.x, target, 500.0 * delta)
	sprite.flip_h = _dir < 0.0
	_play(&"walk" if absf(velocity.x) > 3.0 else &"idle")


func _apply_camouflage() -> void:
	sprite.modulate = _base_modulate.darkened(0.55)


func _ranged_damage() -> int:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		return maxi(int(stats.ranged_attack(character_id)), 1)
	return 10


func _throw_fruit() -> void:
	if player == null:
		return
	var parent := get_parent()
	if parent == null:
		return
	var origin := global_position + Vector2(10.0 * _facing, -30.0)
	var goal := player.global_position + Vector2(0.0, -16.0)
	var dx := goal.x - origin.x
	var flight := clampf(absf(dx) / fruit_speed, 0.28, 0.9)
	var vx := dx / flight
	var vy := (goal.y - origin.y
		- 0.5 * fruit_gravity * flight * flight) / flight

	var fruit = PROJECTILE.instantiate()
	if fruit == null:
		return
	fruit.damage = _ranged_damage()
	fruit.gravity = fruit_gravity
	fruit.max_lifetime = 4.0
	fruit.hit_player = true
	fruit.hit_enemies = false
	fruit.color = Color("b7d94c")
	parent.add_child(fruit)
	fruit.global_position = origin
	fruit.launch(Vector2(vx, vy))
	_fx_loop("nature/leaf-storm", origin, 1.2, false, 0.9)


func _fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	return lib.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6) as Node2D


## Leaf storm is a loop, so give it a short lifetime with a child Timer.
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
		_wall_ahead.position = Vector2(0.0, -24.0)
		_wall_ahead.target_position = Vector2(13.0 * _dir, 0.0)
		_wall_ahead.force_raycast_update()
