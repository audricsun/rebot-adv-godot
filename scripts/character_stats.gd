extends Node
## Canonical, data-driven character stats.
##
## Reads `data/character_stats.json` (the designer's 深渊地牢 怪物属性参数表) and
## exposes both the raw sheet values and the conversions the game uses.
##
## Sheet scale -> game scale
##   health / defence / attack : used directly (player 100 HP, boss 4000 HP)
##   speed                     : relative rating; 20 == the hero's 118 px/s,
##                               so 1 rating point == 5.9 px/s
##   defence                   : a depletable pool, not flat mitigation
##
## Crawler and Flyer are the two rows with `health: 0`. That is treated as a
## missing value, not "dies instantly"; they keep their previous HP and the
## warning stays visible in the data file for the designer to fix.

const DATA_PATH := "res://data/character_stats.json"
const SPEED_PX_PER_POINT := 5.9

## Used only when the sheet gives a non-positive/absent HP value.
const HEALTH_FALLBACK := {
	"crawler": 2,
	"flyer": 1,
}

var _characters: Dictionary = {}
var _order: Array[String] = []
var _loaded := false


func _ready() -> void:
	reload()


## Re-read the JSON sheet. Returns true when it parsed successfully.
func reload() -> bool:
	_characters.clear()
	_order.clear()
	_loaded = false

	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("CharacterStats: cannot open %s" % DATA_PATH)
		return false
	var text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_error("CharacterStats: %s is not a JSON object" % DATA_PATH)
		return false

	var rows: Variant = (parsed as Dictionary).get("characters", [])
	if not (rows is Array):
		push_error("CharacterStats: 'characters' must be an array")
		return false

	for row: Variant in rows:
		if not (row is Dictionary):
			continue
		var row_dict := row as Dictionary
		var id := String(row_dict.get("id", ""))
		if id.is_empty():
			continue
		_characters[id] = row_dict
		_order.append(id)

	_loaded = not _characters.is_empty()
	return _loaded


func _ensure_loaded() -> void:
	if not _loaded:
		reload()


## All character ids in sheet order.
func ids() -> Array[String]:
	_ensure_loaded()
	return _order.duplicate()


func has(id: StringName) -> bool:
	_ensure_loaded()
	return _characters.has(String(id))


## Raw row from the sheet. Returns an empty dictionary when the id is unknown.
func entry(id: StringName) -> Dictionary:
	_ensure_loaded()
	return _characters.get(String(id), {})


func display_name(id: StringName, prefer_zh := false) -> String:
	var row := entry(id)
	if prefer_zh:
		return String(row.get("name_zh", row.get("name_en", String(id))))
	return String(row.get("name_en", row.get("name_zh", String(id))))


func display_name_zh(id: StringName) -> String:
	return display_name(id, true)


# ---------------------------------------------------------------------------
# Raw sheet stats
# ---------------------------------------------------------------------------


func health(id: StringName) -> int:
	var row := entry(id)
	if row.has("health") and row["health"] != null:
		var value := int(row["health"])
		if value > 0:
			return value
	return int(HEALTH_FALLBACK.get(String(id), 1))


func has_infinite_health(id: StringName) -> bool:
	var row := entry(id)
	return row.has("health") and row["health"] == null


func health_warning(id: StringName) -> String:
	return String(entry(id).get("health_warning", ""))


func defense(id: StringName) -> int:
	return maxi(int(entry(id).get("defense", 0)), 0)


## Fraction of incoming damage ignored (0..1), for enemies without a pool.
func damage_reduction(id: StringName) -> float:
	return clampf(float(entry(id).get("damage_reduction", 0.0)), 0.0, 1.0)


## Extra reduction while a shield is raised (0..1).
func shield_damage_reduction(id: StringName) -> float:
	return clampf(float(entry(id).get("shield_damage_reduction", 0.0)),
		0.0, 1.0)


## Scene units that can be hit but never lose health.
func invulnerable(id: StringName) -> bool:
	return bool(entry(id).get("invulnerable", false))


## Boss phase-two threshold as a fraction of max HP (0 means no phases).
func phase_threshold(id: StringName) -> float:
	return clampf(float(entry(id).get("phase_threshold", 0.0)), 0.0, 1.0)


func melee_attack(id: StringName) -> int:
	return maxi(int(entry(id).get("melee_attack", 0)), 0)


func ranged_attack(id: StringName) -> int:
	return maxi(int(entry(id).get("ranged_attack", 0)), 0)


func speed_rating(id: StringName) -> int:
	return maxi(int(entry(id).get("speed", 0)), 0)


## Speed rating converted to the engine's pixels/second.
func move_speed(id: StringName) -> float:
	return float(speed_rating(id)) * SPEED_PX_PER_POINT


func role(id: StringName) -> String:
	return String(entry(id).get("role", "enemy"))


func is_boss(id: StringName) -> bool:
	var r := role(id)
	return r == "boss" or r == "mini_boss"


func notes_zh(id: StringName) -> String:
	return String(entry(id).get("notes_zh", ""))


func notes_en(id: StringName) -> String:
	return String(entry(id).get("notes_en", ""))


# ---------------------------------------------------------------------------
# Boss skills
# ---------------------------------------------------------------------------


func skills(id: StringName) -> Array:
	var list: Variant = entry(id).get("skills", [])
	return list if list is Array else []


func skill(id: StringName, skill_id: StringName) -> Dictionary:
	for item: Variant in skills(id):
		if item is Dictionary and String((item as Dictionary).get("id", "")) \
				== String(skill_id):
			return item as Dictionary
	return {}


## Read any field from a skill row, e.g. fire_damage, afterimage_damage,
## chain_count, explosion_delay_s.
func skill_value(id: StringName, skill_id: StringName, key: StringName,
		default: Variant = null) -> Variant:
	return skill(id, skill_id).get(key, default)


func skill_int(id: StringName, skill_id: StringName, key: StringName,
		default := 0) -> int:
	return int(skill_value(id, skill_id, key, default))


func skill_float(id: StringName, skill_id: StringName, key: StringName,
		default := 0.0) -> float:
	return float(skill_value(id, skill_id, key, default))


func skill_damage(id: StringName, skill_id: StringName) -> int:
	return maxi(skill_int(id, skill_id, &"damage"), 0)


func skill_summon_count(id: StringName, skill_id: StringName) -> int:
	return maxi(skill_int(id, skill_id, &"summon_count"), 0)


func skill_summon_id(id: StringName, skill_id: StringName) -> String:
	return String(skill_value(id, skill_id, &"summon_id", ""))
