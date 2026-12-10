extends Node2D
## One-screen boss arena: sealed room, fixed camera, boss HP/defence bar.
##
## Use the inherited scenes `boss_arena_dragon.tscn` / `boss_arena_lord.tscn`,
## or set `boss_scene` on this scene directly. When the boss emits `died` (the
## shared Enemy signal), the arena shows BOSS DEFEATED and returns to the menu.

@export var boss_scene: PackedScene
@export var return_scene := "res://scenes/main_menu.tscn"
## When true, a cleared arena spawns `door_scene` instead of returning to the
## menu, and the victory banner stays up so the player can walk through it.
@export var spawn_door := false
@export var door_scene: PackedScene
@export var door_position := Vector2(224, 200)

@onready var boss_slot: Node2D = $BossSlot
@onready var boss_hud: Control = $HUD/BossHP
@onready var victory: Label = $HUD/Victory
@onready var hint: Label = $HUD/Hint

var boss: Node = null
var _defeated := false


func _ready() -> void:
	if boss_scene == null:
		boss_scene = load("res://scenes/binding_lord.tscn")
	boss = boss_scene.instantiate()
	boss_slot.add_child(boss)
	boss.position = Vector2.ZERO
	if boss.has_signal(&"died"):
		boss.died.connect(_on_boss_died)
	boss_hud.call(&"bind_boss", boss)
	victory.visible = false
	hint.text = "%s  —  J STRIKE   K SHOTGUN   U MISSILE   ESC PAUSE" \
		% _boss_name().to_upper()


func _process(_delta: float) -> void:
	if _defeated or boss == null or not is_instance_valid(boss):
		return
	# Safety net in case a boss dies without using Enemy._die().
	if bool(boss.get(&"dead")):
		_on_boss_died()


func _boss_name() -> String:
	var id := ""
	var raw_id: Variant = boss.get(&"character_id")
	if raw_id != null:
		id = String(raw_id)
	var stats := get_node_or_null("/root/CharacterStats")
	if stats and not id.is_empty() and stats.has(id):
		return String(stats.display_name(id))
	return String(boss.name)


func _on_boss_died() -> void:
	if _defeated:
		return
	_defeated = true
	victory.text = "BOSS DEFEATED"
	victory.visible = true
	Sfx.play("explosion", -4.0)
	if spawn_door and door_scene != null:
		_spawn_victory_door()
		return
	await get_tree().create_timer(2.5).timeout
	get_tree().change_scene_to_file(return_scene)


func _spawn_victory_door() -> void:
	var door := door_scene.instantiate() as Node2D
	if door == null:
		return
	add_child(door)
	door.position = door_position
