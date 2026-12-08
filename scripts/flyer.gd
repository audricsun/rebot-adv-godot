extends Enemy
## Flying drone: hovers around its spawn, swoops at the player when close,
## then drifts home. Ignores gravity; body sits ~30 px above the node origin.

@export var speed := 54.0
@export var detect_range := 150.0
## Where the drone aims relative to the player (node space).
@export var aim_offset := Vector2(0.0, -4.0)

var _home := Vector2.ZERO


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"flyer"
	super._ready()
	gravity = 0.0
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_home = global_position
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		speed = float(stats.move_speed(character_id))


func _ai(delta: float) -> void:
	var target := _home
	if player:
		var side := signf(global_position.x - player.global_position.x)
		if side == 0.0:
			side = 1.0
		var swoop := player.global_position + aim_offset \
			+ Vector2(12.0 * side, 0.0)
		if global_position.distance_to(swoop) < detect_range:
			target = swoop

	var to := target - global_position
	var desired := Vector2.ZERO
	if to.length() > 4.0:
		desired = to.normalized() * speed
	velocity = velocity.move_toward(desired, 320.0 * delta)

	if absf(velocity.x) > 2.0:
		sprite.flip_h = velocity.x < 0.0
	_play(&"fly")
