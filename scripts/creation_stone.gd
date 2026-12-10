extends StaticBody2D
## 创世石 / Creation Stone.
##
## A floating scene landmark. It is invulnerable, drops plot fruit when the hero
## is nearby, and has a grass perch on top that heals the hero 1 HP/s.
##
## Fruit is the shared `SimpleProjectile` configured for both sides:
##   hit_player + hit_enemies, instant_kill_enemies, boss_immune,
##   percent_max_health = 0.2 (20% max HP to the hero).
##
## The heal zone accumulates fractional seconds and only calls `heal(1)` when a
## whole point is ready, exactly as specified.

signal fruit_spawned(fruit: Node2D)

const PROJECTILE := preload("res://scenes/simple_projectile.tscn")

@export var invulnerable := true
@export var heal_rate := 1.0
@export var trigger_range := 190.0
@export var fruit_interval := 2.5
@export var fruit_gravity := 620.0
@export var fruit_lift := 120.0
@export var bob_amplitude := 3.0
@export var bob_speed := 1.6

var fruit_count := 0

var _fruit_cd := 0.0
var _heal_acc := 0.0
var _heal_fx_cd := 0.0
var _time := 0.0
var _visual_y := 0.0

@onready var heal_zone: Area2D = get_node_or_null("HealZone") as Area2D
@onready var visual: Node2D = get_node_or_null("Visual") as Node2D


func _ready() -> void:
	add_to_group(&"creation_stones")
	_fruit_cd = fruit_interval
	if visual:
		_visual_y = visual.position.y


func _physics_process(delta: float) -> void:
	_time += delta
	_heal_fx_cd = maxf(_heal_fx_cd - delta, 0.0)
	if visual:
		visual.position.y = _visual_y + sin(_time * bob_speed) * bob_amplitude

	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if hero == null:
		return

	if global_position.distance_to(hero.global_position) <= trigger_range:
		_fruit_cd -= delta
		if _fruit_cd <= 0.0:
			_fruit_cd = fruit_interval
			spawn_fruit()

	if heal_zone and heal_zone.overlaps_body(hero):
		_heal_acc += heal_rate * delta
		while _heal_acc >= 1.0:
			_heal_acc -= 1.0
			if hero.has_method(&"heal"):
				var before: Variant = hero.get(&"health")
				hero.call(&"heal", 1.0)
				var after: Variant = hero.get(&"health")
				if _heal_fx_cd <= 0.0 and _healed(before, after):
					_heal_fx_cd = 1.0
					_fx("holy/heal",
						hero.global_position + Vector2(0.0, -32.0),
						false, 1.0)


## Spawn one plot fruit beside the stone. Public so tests and scripted events
## can trigger a drop without waiting for the proximity timer.
func spawn_fruit() -> Node2D:
	var parent := get_parent()
	if parent == null:
		return null
	var side := 1.0 if randf() < 0.5 else -1.0
	var fruit = PROJECTILE.instantiate()
	if fruit == null:
		return null
	fruit.damage = 1
	fruit.gravity = fruit_gravity
	fruit.max_lifetime = 5.0
	fruit.hit_player = true
	fruit.hit_enemies = true
	fruit.instant_kill_enemies = true
	fruit.boss_immune = true
	fruit.percent_max_health = 0.2
	fruit.color = Color("7ed957")
	parent.add_child(fruit)
	fruit.global_position = global_position + Vector2(side * 62.0, -110.0)
	fruit.add_to_group(&"creation_fruit")
	fruit.launch(Vector2(side * 36.0, -fruit_lift))
	fruit_count += 1
	_fx_loop("nature/leaf-storm", fruit.global_position + Vector2(0.0, -18.0),
		1.2, false, 0.9)
	fruit_spawned.emit(fruit as Node2D)
	return fruit as Node2D


## True only when the heal call actually restored HP (not at full health).
func _healed(before: Variant, after: Variant) -> bool:
	if before == null or after == null:
		return false
	if not (before is int or before is float):
		return false
	if not (after is int or after is float):
		return false
	return float(after) > float(before)


func _fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	return lib.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6) as Node2D


## Leaf storm is a loop; a child Timer gives it a short one-shot lifetime.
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


## The stone may be struck, but it never loses health.
func take_damage(_amount: int, _from_dir: float) -> void:
	pass


func is_invulnerable() -> bool:
	return invulnerable
