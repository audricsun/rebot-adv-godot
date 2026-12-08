extends Control
## Robot Adventure title screen: start the run or quit.
## Keyboard/gamepad navigate the buttons; Enter/Space confirms, Esc quits.

const LEVEL := "res://scenes/level_01.tscn"
const PLAYGROUND := "res://scenes/fx_playground.tscn"
const DRAGON_ARENA := "res://scenes/boss_arena_dragon.tscn"
const LORD_ARENA := "res://scenes/boss_arena_lord.tscn"

@onready var start_button: Button = $Buttons/StartButton
@onready var playground_button: Button = $Buttons/PlaygroundButton
@onready var dragon_button: Button = $Buttons/DragonButton
@onready var lord_button: Button = $Buttons/LordButton
@onready var quit_button: Button = $Buttons/QuitButton
@onready var title: Label = $Title
@onready var hero: AnimatedSprite2D = $Hero

var _pulse: Tween


func _ready() -> void:
	start_button.pressed.connect(_on_start)
	playground_button.pressed.connect(_on_playground)
	dragon_button.pressed.connect(_on_dragon)
	lord_button.pressed.connect(_on_lord)
	quit_button.pressed.connect(_on_quit)
	start_button.focus_entered.connect(_on_focus)
	playground_button.focus_entered.connect(_on_focus)
	dragon_button.focus_entered.connect(_on_focus)
	lord_button.focus_entered.connect(_on_focus)
	quit_button.focus_entered.connect(_on_focus)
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


func _on_focus() -> void:
	Sfx.play("ui_move", -12.0)


func _on_start() -> void:
	Sfx.play("ui_confirm", -6.0)
	get_tree().change_scene_to_file(LEVEL)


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
