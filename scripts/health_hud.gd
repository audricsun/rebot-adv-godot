extends Control
## Three health pips, drawn from the player's health. Cheap and pixel-sized.

@export var player_path: NodePath

var _player: Node = null
var _last := -1


func _ready() -> void:
	_player = get_node_or_null(player_path)


func _process(_delta: float) -> void:
	var h: int = _player.health if _player else 0
	if h != _last:
		_last = h
		queue_redraw()


func _draw() -> void:
	var max_hp: int = _player.max_health if _player else 3
	for i in max_hp:
		var r := Rect2(i * 10.0, 0.0, 7.0, 7.0)
		draw_rect(r, Color("#0b1220"))
		var fill := Color("#5ebef5") if i < _last else Color("#1b2a40")
		draw_rect(r.grow(-1.0), fill)
