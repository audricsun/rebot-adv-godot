extends Control
## Robot Adventure title screen: start the run or quit.
## WASD (or arrows/gamepad) navigate the buttons; J/Enter/Space confirms, Esc quits.

const LEVEL := "res://scenes/level_01.tscn"
const WUYIN := "res://scenes/level_wuyin_forest.tscn"
const CODEX := "res://scenes/character_codex.tscn"
const PLAYGROUND := "res://scenes/fx_playground.tscn"
const DRAGON_ARENA := "res://scenes/boss_arena_dragon.tscn"
const LORD_ARENA := "res://scenes/boss_arena_lord.tscn"

@onready var start_button: Button = $Buttons/StartButton
@onready var wuyin_button: Button = $Buttons/WuyinButton
@onready var codex_button: Button = $Buttons/CodexButton
@onready var playground_button: Button = $Buttons/PlaygroundButton
@onready var dragon_button: Button = $Buttons/DragonButton
@onready var lord_button: Button = $Buttons/LordButton
@onready var quit_button: Button = $Buttons/QuitButton
@onready var title: Label = $Title
@onready var hero: AnimatedSprite2D = $Hero

var _pulse: Tween
var _buttons: Array[Button] = []


func _ready() -> void:
	_buttons = [start_button, playground_button, dragon_button, lord_button,
		wuyin_button, codex_button, quit_button]
	for button in _buttons:
		button.focus_entered.connect(_on_focus)
	start_button.pressed.connect(_on_start)
	wuyin_button.pressed.connect(_on_wuyin)
	codex_button.pressed.connect(_on_codex)
	playground_button.pressed.connect(_on_playground)
	dragon_button.pressed.connect(_on_dragon)
	lord_button.pressed.connect(_on_lord)
	quit_button.pressed.connect(_on_quit)
	start_button.grab_focus()
	hero.play(&"idle")

	# slow title pulse so the screen is never completely still
	_pulse = create_tween().set_loops()
	_pulse.tween_property(title, "modulate:a", 0.72, 1.5) \
		.set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(title, "modulate:a", 1.0, 1.5) \
		.set_trans(Tween.TRANS_SINE)


func _exit_tree() -> void:
	if _pulse and _pulse.is_valid():
		_pulse.kill()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_on_quit()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
		if code == KEY_W or code == KEY_A:
			_move_focus(-1)
			get_viewport().set_input_as_handled()
		elif code == KEY_S or code == KEY_D:
			_move_focus(1)
			get_viewport().set_input_as_handled()
		elif code == KEY_J:
			# mark handled first: confirming can change the scene and free this node
			get_viewport().set_input_as_handled()
			_confirm_focused()


func _move_focus(direction: int) -> void:
	var index := _buttons.find(get_viewport().gui_get_focus_owner() as Button)
	if index == -1:
		index = 0 if direction > 0 else _buttons.size() - 1
	else:
		index = wrapi(index + direction, 0, _buttons.size())
	_buttons[index].grab_focus()


func _confirm_focused() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused is Button and not focused.disabled:
		focused.pressed.emit()


func _on_focus() -> void:
	Sfx.play("ui_move", -12.0)


func _on_start() -> void:
	Sfx.play("ui_confirm", -6.0)
	get_tree().change_scene_to_file(LEVEL)


func _on_wuyin() -> void:
	Sfx.play("ui_confirm", -6.0)
	get_tree().change_scene_to_file(WUYIN)


func _on_codex() -> void:
	Sfx.play("ui_confirm", -6.0)
	get_tree().change_scene_to_file(CODEX)


func _on_playground() -> void:
	Sfx.play("ui_confirm", -6.0)
	get_tree().change_scene_to_file(PLAYGROUND)


func _on_dragon() -> void:
	Sfx.play("ui_confirm", -6.0)
	get_tree().change_scene_to_file(DRAGON_ARENA)


func _on_lord() -> void:
	Sfx.play("ui_confirm", -6.0)
	get_tree().change_scene_to_file(LORD_ARENA)


func _on_quit() -> void:
	Sfx.play("ui_confirm", -6.0)
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()
