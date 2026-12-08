extends Control
## Player vitals: a 血量 (health) bar and, beneath it, the depletable 防御
## (defence) bar. Bar widths are proportional because the sheet uses 100 HP /
## 200 defence rather than a handful of pips.

const BACK := Color("#0b1220")
const HEALTH := Color("#5ebef5")
const DEFENSE := Color("#e0a54a")

@export var player_path: NodePath

var _player: Node = null
var _last := Vector2i(-1, -1)
var _last_max := Vector2i(-1, -1)


func _ready() -> void:
	_player = get_node_or_null(player_path)


func _process(_delta: float) -> void:
	if _player == null:
		return
	var health := int(_player.get("health")) if _player.get("health") != null else 0
	var defense := int(_player.get("defense")) if _player.get("defense") != null else 0
	var max_health := int(_player.get("max_health")) \
		if _player.get("max_health") != null else 1
	var max_defense := int(_player.get("max_defense")) \
		if _player.get("max_defense") != null else 0
	var now := Vector2i(health, defense)
	var caps := Vector2i(max_health, max_defense)
	if now != _last or caps != _last_max:
		_last = now
		_last_max = caps
		queue_redraw()


func _draw() -> void:
	var width := maxf(size.x, 40.0)
	var max_health := maxi(_last_max.x, 1)
	var health_ratio := clampf(float(_last.x) / float(max_health), 0.0, 1.0)
	draw_rect(Rect2(0.0, 0.0, width, 4.0), BACK)
	if health_ratio > 0.0:
		draw_rect(Rect2(1.0, 1.0, (width - 2.0) * health_ratio, 2.0), HEALTH)

	if _last_max.y > 0:
		var defense_ratio := clampf(
			float(_last.y) / float(maxi(_last_max.y, 1)), 0.0, 1.0)
		draw_rect(Rect2(0.0, 6.0, width, 3.0), BACK)
		if defense_ratio > 0.0:
			draw_rect(Rect2(1.0, 7.0, (width - 2.0) * defense_ratio, 1.0),
				DEFENSE)
