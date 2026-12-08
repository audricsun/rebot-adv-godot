extends Node2D
## Plays a pre-baked pixelfx sheet (one row) with zero runtime simulation.
## setup() is called right after add_child(), before the first process tick.

var _frames := 1
var _fps := 30.0
var _loop := false
var _t := 0.0

@onready var sprite: Sprite2D = $Sprite


func setup(tex: Texture2D, frames: int, fps: float, loop: bool,
		origin: Vector2, flip: bool, speed := 1.0, fx_scale := 1.0) -> void:
	sprite.texture = tex
	sprite.hframes = maxi(frames, 1)
	sprite.offset = -origin
	_frames = maxi(frames, 1)
	_fps = fps * speed
	_loop = loop
	scale = Vector2(-fx_scale if flip else fx_scale, fx_scale)


func _process(delta: float) -> void:
	_t += delta
	var i := int(_t * _fps)
	if i >= _frames:
		if _loop:
			i %= _frames
		else:
			queue_free()
			return
	sprite.frame = i
