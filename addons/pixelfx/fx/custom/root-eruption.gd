# A new boss-area attack: four roots tear up through the floor in a timed
# eruption, throwing soil, leaves and a green ground shock.
extends RefCounted

const Px := preload("../../core/px.gd")
const WHITE := Px.WHITE

static var meta := {
	"name": "Root Eruption",
	"desc": "The floor cracks, then four giant roots burst upward in a wave, shedding soil and leaves before sinking back.",
	"tags": ["nature", "root", "earth", "aoe", "boss", "one-shot"],
	"size": [260, 200],
	"origin": [130, 190],
	"duration": 1.0,
	"loop": false,
	"fps": 30,
	"bg": "ground",
	"options": {
		"palette": ["#160e08", "#32200f", "#5a3818", "#8a5a28", "#b88642", "#e0bc78", "#4a7a30", "#a0d060"],
		"seed": 9,
	},
}

const XS := [-78.0, -26.0, 26.0, 78.0]


static func draw(p: Px.Painter, t: float, o: Dictionary) -> void:
	var C := Px.fit(o.palette, 8)
	var charge := Px.clamp(t / 0.24)
	var burst := Px.Ease.outCubic(Px.clamp((t - 0.18) / 0.2))
	var sink := Px.Ease.inCubic(Px.clamp((t - 0.72) / 0.24))
	var up := burst * (1.0 - sink)
	# cracked floor during the tell
	for i in 9:
		var r := Px.rng(float(o.seed), i)
		var x := r.range(-110.0, 110.0)
		var y := -r.range(0.0, 2.0)
		p.line(x, y, x + r.range(-10.0, 10.0), y + 5.0, C[1],
			charge * 0.8)
	# four roots
	for i in XS.size():
		var x: float = XS[i]
		var h := (60.0 + i * 8.0) * up
		var w := 12.0 + i * 1.5
		var lean := sin(t * 8.0 + i) * 4.0 * up
		if h > 1.0:
			p.poly(PackedVector2Array([
				Vector2(x - w, 0), Vector2(x - w * 0.35, -h),
				Vector2(x + lean, -h - 8.0), Vector2(x + w * 0.55, -h * 0.7),
				Vector2(x + w, 0),
			]), C[2])
			p.line(x - w * 0.3, -2.0, x + lean, -h - 4.0, C[4], 0.9)
			p.line(x + w * 0.2, -6.0, x + lean * 0.7, -h * 0.75, C[3], 0.7)
			p.glow(x + lean, -h - 4.0, 16.0, C[6], 0.25 * up)
			# torn leaves at the tip
			p.tri(x + lean - 4.0, -h, x + lean + 4.0, -h,
				x + lean, -h - 8.0, C[7])
	if up > 0.2:
		Px.band(p, 0.0, 0.5, 112.0, 0.18, 5.0, 0.5 * up,
			[C[3], C[4], C[6], C[7]])
	# soil thrown up
	for i in 18:
		var r := Px.rng(float(o.seed) + 2.0, i)
		var x := r.range(-100.0, 100.0)
		var age := fmod(t + r.range(0.0, 0.2), 1.0)
		var y := -r.range(10.0, 80.0) * age + 90.0 * age * age
		p.dot(x, y, C[3] if i % 3 else C[5], 1.0 - age)
