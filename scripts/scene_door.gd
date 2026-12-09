class_name SceneDoor
extends Area2D
## Interactable portal. Boss arenas spawn one after the victory.

@export var target_scene := "res://scenes/level_next_placeholder.tscn"
@export var label_text := "E  ENTER"

var _used := false


func _ready() -> void:
	add_to_group(&"npcs")
	add_to_group(&"doors")
	monitoring = false
	monitorable = false


func interact(_actor: Node) -> void:
	if _used:
		return
	_used = true
	if Sfx:
		Sfx.play("ui_confirm", -4.0)
	get_tree().change_scene_to_file(target_scene)


func _draw() -> void:
	draw_rect(Rect2(-18.0, -44.0, 36.0, 44.0), Color(0.2, 0.6, 0.9, 0.18))
	draw_rect(Rect2(-18.0, -44.0, 36.0, 44.0), Color(0.5, 0.9, 1.0, 0.8), false, 2.0)
	draw_circle(Vector2(0.0, -22.0), 10.0, Color(0.5, 0.9, 1.0, 0.25))
