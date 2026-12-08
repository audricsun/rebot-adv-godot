extends Control
## FX playground: browse and replay all 244 pixelfx effects, recolour them and
## flip them. Reached from the main menu; Esc returns there.

const MENU := "res://scenes/main_menu.tscn"
const Registry := preload("res://addons/pixelfx/fx/registry.gd")
const Px := preload("res://addons/pixelfx/core/px.gd")

const SPEEDS := [0.5, 0.75, 1.0, 1.5, 2.0]

@onready var fx: PixelFx2D = $Fx
@onready var title: Label = $Title
@onready var effect_name: Label = $EffectName
@onready var desc_label: Label = $Desc
@onready var category_button: OptionButton = $Panel/Row1/Category
@onready var effect_button: OptionButton = $Panel/Row1/Effect
@onready var palette_button: OptionButton = $Panel/Row1/Palette
@onready var speed_button: OptionButton = $Panel/Row2/Speed
@onready var actor_check: CheckButton = $Panel/Row2/Actor
@onready var flip_check: CheckButton = $Panel/Row2/Flip
@onready var replay_button: Button = $Panel/Row2/Replay
@onready var back_button: Button = $Panel/Row2/Back

var _categories: Array[String] = []
var _effects: Array[String] = []
var _category := "fire"
var _effect_index := 0
var _palette := ""
var _palette_values: Array[String] = [""]
var _speed := 1.0
var _flip := false
var _actor := false
var _replay_token := 0


func _ready() -> void:
	for control in [category_button, effect_button, palette_button, speed_button,
			actor_check, flip_check, replay_button, back_button]:
		control.add_theme_font_size_override("font_size", 7)

	_build_categories()
	_build_palettes()
	_build_speeds()

	category_button.item_selected.connect(_on_category)
	effect_button.item_selected.connect(_on_effect)
	palette_button.item_selected.connect(_on_palette)
	speed_button.item_selected.connect(_on_speed)
	actor_check.toggled.connect(_on_actor)
	flip_check.toggled.connect(_on_flip)
	replay_button.pressed.connect(replay)
	back_button.pressed.connect(_back)
	fx.finished.connect(_on_finished)

	play_effect("fire/fireball")
	category_button.grab_focus()


func _build_categories() -> void:
	_categories.clear()
	for id: String in Registry.ids():
		var cat := id.get_slice("/", 0)
		if not _categories.has(cat):
			_categories.append(cat)
	category_button.clear()
	for i in _categories.size():
		category_button.add_item(_categories[i].capitalize(), i)


func _build_palettes() -> void:
	_palette_values = [""]
	_palette_values.append_array(Px.PAL.keys())
	palette_button.clear()
	palette_button.add_item("EFFECT PALETTE", 0)
	for i in range(1, _palette_values.size()):
		var name: String = _palette_values[i]
		palette_button.add_item(name.capitalize(), i)
	palette_button.select(0)


func _build_speeds() -> void:
	speed_button.clear()
	for i in SPEEDS.size():
		speed_button.add_item("%sx" % str(SPEEDS[i]), i)
	speed_button.select(SPEEDS.find(1.0))


## Public so the headless test (and any future link) can jump straight to one.
func play_effect(id: String) -> void:
	var cat := id.get_slice("/", 0)
	var ci := _categories.find(cat)
	if ci < 0:
		return
	_category = cat
	category_button.select(ci)
	_rebuild_effects()
	var ei := _effects.find(id)
	_effect_index = maxi(ei, 0)
	effect_button.select(_effect_index)
	_apply_effect()


func _rebuild_effects() -> void:
	_effects.clear()
	var prefix := _category + "/"
	for id: String in Registry.ids():
		if id.begins_with(prefix):
			_effects.append(id)
	effect_button.clear()
	for i in _effects.size():
		var name: String = Registry.EFFECTS.get(_effects[i], {}).get("name", _effects[i])
		effect_button.add_item(name, i)


func _apply_effect() -> void:
	if _effects.is_empty():
		return
	var id: String = _effects[_effect_index]
	var info: Dictionary = Registry.EFFECTS.get(id, {})

	fx.effect = id
	fx.palette_preset = _palette
	fx.speed_scale = _speed
	fx.flip = _flip
	fx.show_actor = _actor
	fx.play()
	_replay_token += 1

	var meta: Dictionary = fx._meta if fx._meta != null else {}
	var nice: String = str(meta.get("name", info.get("name", id)))
	var loop := bool(info.get("loop", meta.get("loop", false)))
	var duration := float(info.get("duration", meta.get("duration", 0.0)))
	effect_name.text = nice
	var desc := str(meta.get("desc", ""))
	var kind := "loop" if loop else "once"
	desc_label.text = "%s  ·  %s %.2fs" % [id, kind, duration]
	desc_label.tooltip_text = desc


func _on_category(index: int) -> void:
	_category = _categories[index]
	_rebuild_effects()
	_effect_index = 0
	effect_button.select(0)
	_apply_effect()


func _on_effect(index: int) -> void:
	_effect_index = index
	_apply_effect()


func _on_palette(index: int) -> void:
	_palette = _palette_values[index]
	_apply_effect()


func _on_speed(index: int) -> void:
	_speed = SPEEDS[index]
	_apply_effect()


func _on_actor(pressed: bool) -> void:
	_actor = pressed
	_apply_effect()


func _on_flip(pressed: bool) -> void:
	_flip = pressed
	_apply_effect()


func next_effect() -> void:
	if _effects.is_empty():
		return
	_effect_index = (_effect_index + 1) % _effects.size()
	effect_button.select(_effect_index)
	_apply_effect()


func prev_effect() -> void:
	if _effects.is_empty():
		return
	_effect_index = (_effect_index - 1 + _effects.size()) % _effects.size()
	effect_button.select(_effect_index)
	_apply_effect()


func cycle_palette() -> void:
	var next := 0
	for i in _palette_values.size():
		if _palette_values[i] == _palette:
			next = (i + 1) % _palette_values.size()
			break
	palette_button.select(next)
	_on_palette(next)


func replay() -> void:
	_replay_token += 1
	fx.play()


func _on_finished() -> void:
	_replay_token += 1
	var token := _replay_token
	await get_tree().create_timer(0.6).timeout
	if token == _replay_token and is_inside_tree() and is_instance_valid(fx):
		fx.play()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()
		_back()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_N:
				next_effect()
			KEY_B:
				prev_effect()
			KEY_P:
				cycle_palette()
			KEY_F:
				flip_check.button_pressed = not flip_check.button_pressed
			KEY_R:
				replay()


func _back() -> void:
	get_tree().change_scene_to_file(MENU)
