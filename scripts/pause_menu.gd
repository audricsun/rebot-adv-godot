extends CanvasLayer
## In-game pause menu: resume, main menu, quit, and Music/SFX level sliders.
## Esc toggles it. The node is PROCESS_MODE_ALWAYS so it works while the tree is
## paused.

const MENU := "res://scenes/main_menu.tscn"

@onready var resume_button: Button = $Root/Buttons/ResumeButton
@onready var menu_button: Button = $Root/Buttons/MenuButton
@onready var quit_button: Button = $Root/Buttons/QuitButton
@onready var music_slider: HSlider = $Root/MusicSlider
@onready var sfx_slider: HSlider = $Root/SfxSlider
@onready var music_label: Label = $Root/MusicLabel
@onready var sfx_label: Label = $Root/SfxLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	resume_button.pressed.connect(resume)
	menu_button.pressed.connect(_to_menu)
	quit_button.pressed.connect(_quit)
	music_slider.value_changed.connect(_on_music)
	sfx_slider.value_changed.connect(_on_sfx)
	for button in [resume_button, menu_button, quit_button]:
		button.focus_entered.connect(_focus_sound)

	_sync()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		if visible:
			resume()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	_sync()
	visible = true
	get_tree().paused = true
	resume_button.grab_focus()


func resume() -> void:
	visible = false
	get_tree().paused = false


func _to_menu() -> void:
	get_tree().paused = false
	Sfx.play("ui_confirm", -6.0)
	get_tree().change_scene_to_file(MENU)


func _quit() -> void:
	get_tree().paused = false
	Sfx.play("ui_confirm", -6.0)
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()


func _focus_sound() -> void:
	Sfx.play("ui_move", -12.0)


func _on_music(value: float) -> void:
	AudioSettings.set_music_db(value)
	_update_labels()


func _on_sfx(value: float) -> void:
	AudioSettings.set_sfx_db(value)
	_update_labels()
	Sfx.play("ui_move", -12.0)


func _sync() -> void:
	music_slider.set_value_no_signal(AudioSettings.music_db)
	sfx_slider.set_value_no_signal(AudioSettings.sfx_db)
	_update_labels()


func _update_labels() -> void:
	music_label.text = "MUSIC  %d" % roundi(AudioSettings.music_db)
	sfx_label.text = "SFX  %d" % roundi(AudioSettings.sfx_db)
