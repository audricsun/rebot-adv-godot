extends Enemy
## 地牢蠕虫 / Dungeon Worm.
##
## Slow armoured burrower that patrols a ledge, then snaps forward in a short
## lunge when the player gets close. Sheet stats: 20 melee, 40 defence, 10 HP.

@export var patrol_speed := 36.0
@export var lunge_speed := 118.0
@export var detect_range := 96.0
@export var detect_height := 40.0
## The designer's tell: stop in front, open the maw for one second, then bite.
@export var windup_time := 1.0
@export var lunge_time := 0.28
@export var lunge_recover := 0.85

var _dir := -1.0
var _windup := 0.0
var _lunge := 0.0
var _cooldown := 0.0

@onready var ledge: RayCast2D = $LedgeRay


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"dungeon_worm"
	super._ready()
	_dir = -1.0
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		var sheet_speed := float(stats.move_speed(character_id))
		patrol_speed = sheet_speed * 0.62
		lunge_speed = sheet_speed * 2.0


func _ai(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)

	# Wind-up: rear up, show the open maw and hold still so the bite is fair.
	if _windup > 0.0:
		_windup = maxf(_windup - delta, 0.0)
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		sprite.flip_h = _dir < 0.0
		_play(&"windup")
		if _windup <= 0.0:
			_lunge = lunge_time
			velocity.x = _dir * lunge_speed
			_play(&"lunge", true)
		return

	if _lunge > 0.0:
		_lunge = maxf(_lunge - delta, 0.0)
		velocity.x = _dir * lunge_speed
		_play(&"lunge")
		if _lunge <= 0.0:
			_cooldown = lunge_recover
		return

	if player:
		var dx: float = player.global_position.x - global_position.x
		var dy: float = player.global_position.y - global_position.y
		if absf(dx) < detect_range and absf(dy) < detect_height:
			if absf(dx) > 6.0:
				_dir = signf(dx)
			if _cooldown <= 0.0:
				_windup = windup_time
				velocity.x = 0.0
				sprite.flip_h = _dir < 0.0
				_play(&"windup", true)
				return

	# turn before a drop or a wall
	ledge.position.x = _dir * 10.0
	ledge.force_raycast_update()
	if is_on_wall() or (is_on_floor() and not ledge.is_colliding()):
		_dir = -_dir
		ledge.position.x = _dir * 10.0

	velocity.x = move_toward(velocity.x, _dir * patrol_speed, 360.0 * delta)
	sprite.flip_h = _dir < 0.0
	_play(&"move" if absf(velocity.x) > 3.0 else &"idle")
