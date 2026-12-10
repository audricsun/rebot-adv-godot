# A new blade-wave attack: three offset prismatic crescents sweep forward,
# leaving a short trail of gold, cyan and rose sparks.
extends RefCounted

const Px := preload("../../core/px.gd")
const WHITE := Px.WHITE

static var meta := {
	"name": "Prismatic Cleave",
	"desc": "A three-colour crescent cleaves the air, ringed by a bright shock line and glittering prism sparks.",
	"tags": ["melee", "slash", "sword", "wave", "holy", "directional", "one-shot"],
	"size": [300, 160],
	"origin": [60, 130],
	"duration": 0.7,
	"loop": false,
	"fps": 30,
	"bg": "ground",
	"options": {
		"palette": ["#1a1028", "#4a2a78", "#3a7ab8", "#78d8f0", "#ffe08a", "#fff8e0", "#f070c0"],
		"seed": 4,
	},
}


static func draw(p: Px.Painter, t: float, o: Dictionary) -> void:
	var C := Px.fit(o.palette, 7)
	var u := Px.clamp(t / 0.56)
	var head := Px.Ease.outExpo(u)
	var fade := 1.0 - Px.smooth(0.55, 1.0, u)
	var cx := 38.0
	var cy := -42.0
	# main crescents, outer to inner
	for k in 3:
		var r := 54.0 + k * 11.0
		var a0 := -2.35 + k * 0.06
		var a1 := a0 + (2.9 * head)
		var col: int = [C[4], C[3], C[6]][k]
		p.arc(cx, cy, r, 6.0 - k * 0.8, a0, a1, col, fade)
		p.arc(cx, cy, r - 3.0, 2.0, a0, a1, WHITE, fade * 0.9)
	# shock line and trail
	if head > 0.1:
		var ang := -2.35 + 2.9 * head
		var tx := cx + cos(ang) * 76.0
		var ty := cy + sin(ang) * 76.0
		p.glow(tx, ty, 24.0, C[4], 0.45 * fade)
		Px.sparkle(p, tx, ty, 14.0, WHITE, C[6], 0.8)
		p.beam(cx + cos(ang) * 20.0, cy + sin(ang) * 20.0, tx, ty,
			2.0, C[5], 0.5 * fade)
	for i in 18:
		var r := Px.rng(float(o.seed), i)
		var a := r.range(-2.3, -0.1)
		var sp := r.range(60.0, 180.0)
		var age := fmod(t + r.range(0.0, 0.12), 0.7)
		var x := cx + cos(a) * (sp * age + 40.0)
		var y := cy + sin(a) * (sp * age + 40.0)
		var col: int = [C[2], C[3], C[4], C[6]][i % 4]
		p.dot(x, y, col, maxf(0.0, 1.0 - age / 0.7))
