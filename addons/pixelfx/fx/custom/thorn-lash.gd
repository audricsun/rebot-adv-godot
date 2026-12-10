# A new nature attack built on the pixelfx pure-effect recipe: a thorned vine
# whips out from the caster's side, splits the air, then snaps back.
extends RefCounted

const Px := preload("../../core/px.gd")
const WHITE := Px.WHITE

static var meta := {
	"name": "Thorn Lash",
	"desc": "A barbed vine bursts from the ground, whips forward in a green arc, sprays leaves and thorns, then snaps back.",
	"tags": ["nature", "vine", "thorn", "whip", "melee", "directional", "one-shot"],
	"size": [220, 120],
	"origin": [30, 100],
	"duration": 0.8,
	"loop": false,
	"fps": 30,
	"bg": "ground",
	"options": {
		"palette": ["#101a0c", "#203814", "#376020", "#57902c", "#86c044", "#c8ec78", "#f4ffd0"],
		"thorn": ["#2a140c", "#6a2e18", "#b85c2e", "#ffa060"],
		"seed": 7,
	},
}


static func draw(p: Px.Painter, t: float, o: Dictionary) -> void:
	var C := Px.fit(o.palette, 7)
	var T := Px.ramp(o.thorn)
	var grow := Px.Ease.outCubic(Px.clamp(t / 0.18))
	var retract := Px.Ease.inCubic(Px.clamp((t - 0.58) / 0.22))
	var reach := grow * (1.0 - retract)
	var whip := sin(Px.clamp(t / 0.5) * PI) * 8.0
	var seed := float(o.seed)
	var n := 18
	var prev := Vector2(0, 0)
	for i in range(1, n + 1):
		var u := float(i) / n
		var x := 8.0 + u * 190.0 * reach
		var y := -u * 22.0 - sin(u * 4.0 + t * 10.0) * (3.0 + whip * u)
		var pt := Vector2(x, y)
		var w := 1.2 + 3.8 * pow(1.0 - u, 0.65)
		p.beam(prev.x, prev.y, pt.x, pt.y, w + 1.2, C[0], 0.9)
		p.beam(prev.x, prev.y - 0.6, pt.x, pt.y - 0.6, w, C[3], 1.0)
		p.line(prev.x, prev.y - w * 0.4, pt.x, pt.y - w * 0.4, C[5], 0.6)
		# thorns every other segment
		if i % 2 == 0 and i < n - 1:
			var nx := -(pt.y - prev.y)
			var ny := pt.x - prev.x
			var l := maxf(Px.hypot(nx, ny), 0.001)
			nx /= l
			ny /= l
			var side := 1.0 if (i % 4 == 0) else -1.0
			var tipx := pt.x + nx * 7.0 * side
			var tipy := pt.y + ny * 7.0 * side
			p.tri(pt.x - nx * 2.0 * side, pt.y - ny * 2.0 * side,
				pt.x + nx * 2.0 * side, pt.y + ny * 2.0 * side,
				tipx, tipy, T[2 if i % 3 else 3])
		prev = pt
	# tip flash and flying leaves
	var tip := Vector2(8.0 + 190.0 * reach, -22.0 * reach)
	if reach > 0.1:
		p.glow(tip.x, tip.y, 18.0, C[4], 0.35 * (1.0 - retract))
		Px.sparkle(p, tip.x, tip.y, 10.0 * reach, WHITE, C[4], 0.7)
	for i in 8:
		var r := Px.rng(seed, i)
		var ang := r.range(-2.8, -0.3)
		var sp := r.range(30.0, 120.0)
		var age := fmod(t + r.range(0.0, 0.2), 0.8)
		var x := tip.x + cos(ang) * sp * age
		var y := tip.y + sin(ang) * sp * age + 80.0 * age * age
		p.dot(x, y, C[4 if i % 2 else 2], maxf(0.0, 1.0 - age / 0.8))
