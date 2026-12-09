extends Node2D
## 穿云鲤 / Cloud Carp mount.
##
## A water-only koi. It bobs and patrols inside `water_bounds`; the hero mounts
## with the `mount` action (I) and then steers it with `move_rider`. The carp is
## deliberately *not* an Enemy and never joins the `enemies` group, so attacks
## pass through it. Its position is clamped to the water rectangle every frame,
## which is what keeps the rider from leaving the lake.

## World-space water rectangle. Leave it at the default empty Rect2 to
## auto-detect the nearest Area2D in the `water` group (level-authored lakes).
@export var water_bounds := Rect2()
@export var ride_speed := 118.0
@export var idle_speed := 16.0
@export var patrol_distance := 46.0
@export var bob_amplitude := 5.0
@export var bob_speed := 2.2
@export var gravity := 720.0
@export var jump_speed := 185.0
@export var edge_margin := 6.0

@export var max_health := 50

var health := 50

var _rider: Node2D
var _home := Vector2.ZERO
var _dir := 1.0
var _time := 0.0
var _vy := 0.0
var _ground_y := 0.0
var _grounded := true
var _ripple: Node2D

@onready var sprite: AnimatedSprite2D = get_node_or_null("Sprite") as AnimatedSprite2D


func _ready() -> void:
	add_to_group(&"mounts")
	health = max_health
	_home = global_position
	if water_bounds.size.x <= 0.0 or water_bounds.size.y <= 0.0:
		water_bounds = _find_water_bounds()
	_ground_y = global_position.y
	_clamp_to_water()
	_play(&"fly", true)
	_start_ripples()


func _process(delta: float) -> void:
	if _rider != null and not is_instance_valid(_rider):
		_rider = null

	if _rider == null:
		_idle(delta)
	else:
		_jump_step(delta)
	_clamp_to_water()


# ---------------------------------------------------------------------------
# Rider API
# ---------------------------------------------------------------------------


func mount(player_node: Node2D) -> void:
	if player_node == null:
		return
	_rider = player_node
	_vy = 0.0
	_grounded = true
	_ground_y = global_position.y
	_play(&"fly", true)
	_fx("water/splash", global_position + Vector2(0.0, 4.0), false, 1.0)


func dismount() -> void:
	_rider = null
	_vy = 0.0
	_grounded = true


func has_rider() -> bool:
	return _rider != null and is_instance_valid(_rider)


func current_rider() -> Node2D:
	return _rider if has_rider() else null


func is_riding() -> bool:
	return has_rider()


## Horizontal steering from the player while mounted.
func move_rider(dir: float, delta: float) -> void:
	if not has_rider():
		return
	var next_x := global_position.x + dir * ride_speed * delta
	global_position.x = _clamp_axis(next_x, water_bounds.position.x,
		water_bounds.end.x)
	if absf(dir) > 0.01:
		_dir = signf(dir)
		if sprite:
			sprite.flip_h = _dir < 0.0


## Small hop inside the water. `move_rider` still works mid-air.
func jump_rider() -> void:
	if not has_rider() or not _grounded:
		return
	_vy = -jump_speed
	_grounded = false


func take_damage(amount: int, _from_dir: float) -> void:
	if amount <= 0:
		return
	health = maxi(0, health - amount)


## Water rectangle in world space, for debug overlays and level wiring.
func bounds() -> Rect2:
	return water_bounds


func contains_point(point: Vector2) -> bool:
	return water_bounds.has_point(point)


# ---------------------------------------------------------------------------
# Motion
# ---------------------------------------------------------------------------


func _idle(delta: float) -> void:
	_time += delta
	var left := _home.x - patrol_distance
	var right := _home.x + patrol_distance
	global_position.x += _dir * idle_speed * delta
	if global_position.x <= left:
		global_position.x = left
		_dir = 1.0
	elif global_position.x >= right:
		global_position.x = right
		_dir = -1.0
	global_position.y = _home.y + sin(_time * bob_speed) * bob_amplitude
	if sprite:
		sprite.flip_h = _dir < 0.0


func _jump_step(delta: float) -> void:
	if _grounded:
		return
	_vy += gravity * delta
	global_position.y += _vy * delta
	var floor_y := clampf(_ground_y, water_bounds.position.y + edge_margin,
		water_bounds.end.y - edge_margin)
	if global_position.y >= floor_y:
		global_position.y = floor_y
		_vy = 0.0
		_grounded = true


func _clamp_to_water() -> void:
	if water_bounds.size.x <= 0.0 or water_bounds.size.y <= 0.0:
		return
	global_position.x = _clamp_axis(global_position.x,
		water_bounds.position.x, water_bounds.end.x)
	global_position.y = _clamp_axis(global_position.y,
		water_bounds.position.y, water_bounds.end.y)


## Nearest level lake wins; a lake is an Area2D in the `water` group with a
## `size` export (see scripts/water_zone.gd). Falls back to a small pool around
## the spawn so isolated scenes still behave sensibly.
func _find_water_bounds() -> Rect2:
	var fallback := Rect2(global_position - Vector2(160.0, 40.0),
		Vector2(320.0, 80.0))
	var best := fallback
	var best_dist := INF
	for node in get_tree().get_nodes_in_group(&"water"):
		if not (node is Node2D):
			continue
		var raw_size: Variant = node.get(&"size")
		if not (raw_size is Vector2):
			continue
		var size := raw_size as Vector2
		if size.x <= 0.0 or size.y <= 0.0:
			continue
		var rect := Rect2((node as Node2D).global_position, size)
		var d := rect.get_center().distance_to(global_position)
		if d < best_dist:
			best_dist = d
			best = rect
	return best


func _clamp_axis(value: float, low: float, high: float) -> float:
	var lo := low + edge_margin
	var hi := high - edge_margin
	if hi < lo:
		return (low + high) * 0.5
	return clampf(value, lo, hi)


func _play(clip: StringName, force := false) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if force or sprite.animation != clip:
		if sprite.sprite_frames.has_animation(clip):
			sprite.play(clip)


func _start_ripples() -> void:
	if not is_inside_tree():
		return
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return
	# Parented to the carp so the trail follows it; it is not an Enemy and is
	# never added to the enemies group.
	_ripple = lib.call(&"loop_effect", "water/ripples", global_position, self,
		false, 1.0, {}, -1) as Node2D
	if _ripple:
		_ripple.position = Vector2(0.0, 7.0)


func _fx(id: String, pos: Vector2, flip := false, fx_scale := 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var lib := get_node_or_null("/root/FxLib")
	if lib == null:
		return null
	return lib.call(&"play", id, pos, get_parent(), flip, fx_scale, {}, 6) as Node2D


func _exit_tree() -> void:
	if _ripple and is_instance_valid(_ripple):
		_ripple.queue_free()
	_ripple = null
