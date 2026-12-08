extends Control
## Boss name + 血量 (health) and 防御 (defence) bars for the arena HUD.

const BACK := Color("#0b1220")
const HP_FILL := Color("#e05a4a")
const DEF_FILL := Color("#e0a54a")
const NAME := Color("#cfe8ff")
const VALUES := Color("#8fb8d8")

var _boss: Node = null
var _last_hp := -1
var _last_max := -1
var _last_def := -1
var _last_def_max := -1


func bind_boss(boss: Node) -> void:
	_boss = boss
	_last_hp = -1
	queue_redraw()


func _process(_delta: float) -> void:
	if _boss == null or not is_instance_valid(_boss):
		_boss = get_tree().get_first_node_in_group(&"bosses")
		if _boss == null:
			return
		_last_hp = -1

	var hp := _value(&"hp", &"health")
	var max_hp := _value(&"max_hp", &"max_health")
	var def := 0
	var def_max := 0
	if _boss.has_method(&"defense_left"):
		def = int(_boss.call(&"defense_left"))
		def_max = int(_boss.call(&"defense_capacity"))

	if hp != _last_hp or max_hp != _last_max \
			or def != _last_def or def_max != _last_def_max:
		_last_hp = hp
		_last_max = max_hp
		_last_def = def
		_last_def_max = def_max
		queue_redraw()


func _value(primary: StringName, fallback: StringName) -> int:
	var value: Variant = _boss.get(primary)
	if value == null:
		value = _boss.get(fallback)
	return int(value) if value != null else 0


func _display_name() -> String:
	var id := ""
	var raw_id: Variant = _boss.get(&"character_id")
	if raw_id != null:
		id = String(raw_id)
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and not id.is_empty() and stats.has(id):
		return String(stats.display_name(id)).to_upper()
	return String(_boss.name).to_upper()


func _draw() -> void:
	var width := maxf(size.x, 180.0)
	var max_hp := maxi(_last_max, 1)
	var hp_ratio := clampf(float(_last_hp) / float(max_hp), 0.0, 1.0)

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0.0, 8.0), _display_name(),
		HORIZONTAL_ALIGNMENT_LEFT, width, 8, NAME)
	draw_string(font, Vector2(0.0, 8.0),
		"%d / %d" % [maxi(_last_hp, 0), _last_max],
		HORIZONTAL_ALIGNMENT_RIGHT, width, 7, VALUES)

	draw_rect(Rect2(0.0, 10.0, width, 6.0), BACK)
	if hp_ratio > 0.0:
		draw_rect(Rect2(1.0, 11.0, (width - 2.0) * hp_ratio, 4.0), HP_FILL)

	if _last_def_max > 0:
		var def_ratio := clampf(
			float(_last_def) / float(_last_def_max), 0.0, 1.0)
		draw_rect(Rect2(0.0, 18.0, width, 4.0), BACK)
		if def_ratio > 0.0:
			draw_rect(Rect2(1.0, 19.0, (width - 2.0) * def_ratio, 2.0),
				DEF_FILL)
