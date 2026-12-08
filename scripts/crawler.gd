extends Enemy
## Ground crawler: patrols its platform, charges the player when close,
## turns at walls and ledges, never walks into a pit.

@export var patrol_speed := 24.0
@export var chase_speed := 58.0
@export var detect_range := 110.0
@export var detect_height := 46.0

var _dir := -1.0

@onready var ledge: RayCast2D = $LedgeRay


func _ready() -> void:
	if character_id.is_empty():
		character_id = &"crawler"
	super._ready()
	_dir = -1.0
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and stats.has(character_id):
		var sheet_speed := float(stats.move_speed(character_id))
		chase_speed = sheet_speed
		patrol_speed = sheet_speed * 0.45


func _ai(delta: float) -> void:
	var chasing := false
	if player:
		var dx: float = player.global_position.x - global_position.x
		var dy: float = player.global_position.y - global_position.y
		if absf(dx) < detect_range and absf(dy) < detect_height:
			chasing = true
			if absf(dx) > 6.0:
				_dir = signf(dx)

	# turn before a drop or a wall
	ledge.position.x = _dir * 11.0
	ledge.force_raycast_update()
	if is_on_wall() or (is_on_floor() and not ledge.is_colliding()):
		_dir = -_dir
		ledge.position.x = _dir * 11.0

	var target := _dir * (chase_speed if chasing else patrol_speed)
	velocity.x = move_toward(velocity.x, target, 420.0 * delta)
	sprite.flip_h = _dir < 0.0
	_play(&"walk")
