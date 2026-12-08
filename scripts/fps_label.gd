extends Label
## Performance readout: FPS and average frame time, refreshed 4x a second.
## Green/cyan at 55+, amber under 55, red under 30.

var _accum := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh()


func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.25:
		return
	_accum = 0.0
	_refresh()


func _refresh() -> void:
	var fps := Engine.get_frames_per_second()
	var ms := 1000.0 / maxf(float(fps), 1.0)
	text = "%d FPS  %.1f ms" % [fps, ms]
	var c := Color("5ebef5")
	if fps < 30:
		c = Color("ff5a50")
	elif fps < 55:
		c = Color("ffc23d")
	add_theme_color_override("font_color", c)
