extends Control
## Player skill HUD: booster fuel gauge plus shotgun / missile ammo icons.
##
## The gauge sits at the bottom centre. Shotgun shells and missile pods are
## drawn as small pixel icons, with dim slots for spent ammo and a thin progress
## bar while the shotgun reloads.

@export var player_path: NodePath

const PANEL_BACK := Color(0.03, 0.05, 0.09, 0.82)
const FRAME := Color(0.24, 0.34, 0.44, 0.9)
const FUEL := Color("#5ebef5")
const FUEL_LOW := Color("#f2701f")
const FUEL_LOCKED := Color("#d42a30")
const LABEL := Color(0.62, 0.78, 0.9, 0.9)
const EMPTY := Color(0.2, 0.27, 0.35, 0.9)
const BRASS := Color("#e0a54a")
const SHELL_RED := Color("#d42a30")
const METAL := Color("#9aa6ba")
const MISSILE_TIP := Color("#ff5a50")
const READY_TINT := Color(0.9, 0.96, 1.0, 1.0)

var _player: Node = null
var _snap: Array = []
var _font: Font = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_player = get_node_or_null(player_path)


func _process(_delta: float) -> void:
	if _player == null:
		return
	var s := _snapshot()
	if s != _snap:
		_snap = s
		queue_redraw()


func _snapshot() -> Array:
	if _player == null or not _player.has_method(&"booster_fuel_ratio"):
		return []
	return [
		snappedf(float(_player.call(&"booster_fuel_ratio")), 0.02),
		_player.call(&"booster_depleted"),
		snappedf(float(_player.call(&"booster_refill_left")), 0.1),
		int(_player.call(&"shotgun_ammo")),
		bool(_player.call(&"shotgun_reloading")),
		snappedf(float(_player.call(&"shotgun_reload_left")), 0.1),
		int(_player.call(&"missile_ready_count")),
		int(_player.call(&"missile_pod_count")),
		snappedf(float(_player.call(&"missile_next_recharge")), 0.1),
	]


func _draw() -> void:
	if _player == null or not _player.has_method(&"booster_fuel_ratio"):
		return
	_draw_fuel()
	_draw_shotgun()
	_draw_missiles()


# --- booster gauge -------------------------------------------------------

func _draw_fuel() -> void:
	var w := 110.0
	var h := 6.0
	var x := (size.x - w) * 0.5
	var y := size.y - 10.0
	var ratio: float = float(_player.call(&"booster_fuel_ratio"))
	var locked: bool = bool(_player.call(&"booster_depleted"))

	draw_rect(Rect2(x - 1.0, y - 1.0, w + 2.0, h + 2.0), FRAME)
	draw_rect(Rect2(x, y, w, h), PANEL_BACK)
	if ratio > 0.0:
		var tint := FUEL
		if locked:
			tint = FUEL_LOCKED
		elif ratio < 0.28:
			tint = FUEL_LOW
		draw_rect(Rect2(x + 1.0, y + 1.0, (w - 2.0) * ratio, h - 2.0), tint)
	# Quarter ticks so the tank reads at a glance.
	for i in range(1, 4):
		var tx := x + w * float(i) / 4.0
		draw_line(Vector2(tx, y + 1.0), Vector2(tx, y + h - 1.0),
			Color(0.03, 0.05, 0.09, 0.45), 1.0)

	if _font != null:
		draw_string(_font, Vector2(x - 30.0, y + 6.0), "FUEL",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 6, LABEL)
		if locked:
			var left: float = float(_player.call(&"booster_refill_left"))
			draw_string(_font, Vector2(x + w + 4.0, y + 6.0),
				"%.1fs" % left, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 6, FUEL_LOCKED)


# --- shotgun -------------------------------------------------------------

func _draw_shotgun() -> void:
	var cap: int = int(_player.call(&"shotgun_ammo_capacity"))
	var ammo: int = int(_player.call(&"shotgun_ammo"))
	var sx := 16.0
	var sy := size.y - 24.0
	for i in cap:
		_shell(Rect2(sx + float(i) * 6.0, sy, 4.0, 9.0), i < ammo)

	if _font != null:
		draw_string(_font, Vector2(6.0, sy + 8.0), "K",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 6, LABEL)

	if bool(_player.call(&"shotgun_reloading")):
		var total: float = float(_player.get(&"shotgun_reload_time"))
		var left: float = float(_player.call(&"shotgun_reload_left"))
		var k := 1.0 - clampf(left / maxf(total, 0.001), 0.0, 1.0)
		var bw := float(cap) * 6.0 - 2.0
		draw_rect(Rect2(sx, sy + 10.0, bw, 1.0), PANEL_BACK)
		draw_rect(Rect2(sx, sy + 10.0, bw * k, 1.0), BRASS)


func _shell(r: Rect2, full: bool) -> void:
	if full:
		draw_rect(Rect2(r.position.x, r.position.y + 2.0, r.size.x,
			r.size.y - 2.0), BRASS)
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), SHELL_RED)
		draw_rect(Rect2(r.position.x, r.position.y + 3.0, 1.0,
			r.size.y - 4.0), Color(1.0, 1.0, 1.0, 0.35))
	else:
		draw_rect(Rect2(r.position.x + 0.5, r.position.y + 0.5,
			r.size.x - 1.0, r.size.y - 1.0), EMPTY, false, 1.0)


# --- missiles ------------------------------------------------------------

func _draw_missiles() -> void:
	var pods: int = int(_player.call(&"missile_pod_count"))
	var ready: int = int(_player.call(&"missile_ready_count"))
	var sx := 16.0
	var sy := size.y - 11.0
	for i in pods:
		_missile(Rect2(sx + float(i) * 8.0, sy, 5.0, 9.0), i < ready)

	if _font != null:
		draw_string(_font, Vector2(6.0, sy + 8.0), "U",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 6, LABEL)
		if ready < pods:
			draw_string(_font, Vector2(sx + float(pods) * 8.0 + 3.0,
				sy + 8.0), "+%.1fs" % float(_player.call(&"missile_next_recharge")),
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 6, LABEL)


func _missile(r: Rect2, ready: bool) -> void:
	if not ready:
		draw_rect(Rect2(r.position.x + 0.5, r.position.y + 0.5,
			r.size.x - 1.0, r.size.y - 1.0), EMPTY, false, 1.0)
		return
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	# Fins, body, nose cone: a 5x9 rocket.
	draw_colored_polygon(PackedVector2Array([
		Vector2(x, y + h - 3.0), Vector2(x - 1.0, y + h),
		Vector2(x + 1.0, y + h)]), METAL)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + w, y + h - 3.0), Vector2(x + w + 1.0, y + h),
		Vector2(x + w - 1.0, y + h)]), METAL)
	draw_rect(Rect2(x + 1.0, y + 3.0, w - 2.0, h - 3.0), METAL)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + w * 0.5, y), Vector2(x + w - 1.0, y + 4.0),
		Vector2(x + 1.0, y + 4.0)]), MISSILE_TIP)
	draw_rect(Rect2(x + 2.0, y + 5.0, 1.0, h - 6.0), READY_TINT)
