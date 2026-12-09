extends Control
## Placeholder for the map beyond 雾隐森林. The real next map is out of scope.

const MENU := "res://scenes/main_menu.tscn"


func _ready() -> void:
	set_process_unhandled_input(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") \
			or event.is_action_pressed(&"interact") \
			or event.is_action_pressed(&"attack"):
		get_tree().change_scene_to_file(MENU)
