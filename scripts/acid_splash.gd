class_name AcidSplash
extends Node2D
## Short-lived blue-liquid splash: an expanding puddle ring plus droplet
## particles. Drawn at runtime so it stays crisp at any splash radius and does
## not add another texture sheet.

const DURATION := 0.32
const BLUE := Color("2e80cd")
const BLUE_LIGHT := Color("5ebef5")
const CYAN := Color("8be2ff")

@export var radius := 20.0

var _t := 0.0


func _ready() -> void:
	add_to_group(&"acid_splash")
	z_index = 3
	var particles := get_node_or_null("Particles") as CPUParticles2D
	if particles:
		particles.emitting = true
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= DURATION:
		queue_free()


func _draw() -> void:
	var k := clampf(_t / DURATION, 0.0, 1.0)
	var r := lerpf(2.5, radius, ease(k, 0.35))
	var fade := 1.0 - k

	var puddle := PackedVector2Array()
	for i in 14:
		var ang := TAU * float(i) / 14.0
		var wobble := 0.82 + 0.18 * sin(float(i) * 2.3 + 0.7)
		puddle.append(Vector2(cos(ang) * r * wobble,
				sin(ang) * r * 0.52 * wobble + 1.0))
	draw_colored_polygon(puddle, Color(BLUE, 0.42 * fade))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 18,
			Color(BLUE_LIGHT, 0.85 * fade), 1.4)
	draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 14,
			Color(CYAN, 0.55 * fade), 1.0)

	# a few droplets that outrun the puddle
	for i in 6:
		var ang := TAU * float(i) / 6.0 + 0.4
		var d := r * 0.7
		var p := Vector2(cos(ang) * d, sin(ang) * d * 0.55 - (1.0 - fade) * 6.0)
		draw_rect(Rect2(p, Vector2(1, 1)),
				Color(CYAN, 0.9 * fade))
