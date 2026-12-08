extends Camera2D
## Follows a target with position smoothing, plus trauma-based shake.
## Limits are authored on the node in the level scene.

@export var target_path: NodePath
@export var target_offset := Vector2(0.0, -26.0)
@export var shake_pixels := 5.0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(_delta: float) -> void:
	var target := get_node_or_null(target_path) as Node2D
	if target:
		global_position = target.global_position + target_offset

	var trauma: float = Combat.trauma
	if trauma > 0.0:
		var amount := trauma * trauma * shake_pixels
		offset = Vector2(_rng.randf_range(-1.0, 1.0),
				_rng.randf_range(-1.0, 1.0)) * amount
	else:
		offset = Vector2.ZERO
