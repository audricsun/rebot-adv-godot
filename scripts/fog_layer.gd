extends CanvasLayer
## Intermittent, light forest fog. It is a translucent wash rather than a blur,
## so combat telegraphs and the HUD stay readable.

@export var min_alpha := 0.04
@export var max_alpha := 0.16
@export var fade_in := 2.6
@export var hold := 3.0
@export var fade_out := 3.2
@export var gap := 4.5

var _overlay: ColorRect
var _tween: Tween
var fog_alpha := 0.0


func _ready() -> void:
	layer = 0
	_overlay = ColorRect.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.color = Color(0.68, 0.74, 0.72, 0.0)
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_start_cycle()


func _start_cycle() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(gap)
	_tween.tween_method(_set_alpha, 0.0, max_alpha, fade_in)
	_tween.tween_interval(hold)
	_tween.tween_method(_set_alpha, max_alpha, 0.0, fade_out)
	_tween.tween_callback(_start_cycle)


func _set_alpha(value: float) -> void:
	fog_alpha = clampf(value, 0.0, 1.0)
	if _overlay:
		_overlay.color.a = fog_alpha


## Test helper: jump straight to a given fog amount.
func force_alpha(value: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_set_alpha(value)
