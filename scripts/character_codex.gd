extends Control
## Character codex: every sheet row, its appearance/stats, and clickable skill
## previews rendered with the pixelfx library.

const MENU := "res://scenes/main_menu.tscn"
const Registry := preload("res://addons/pixelfx/fx/registry.gd")

## Preview art. Most rows reuse the in-game placeholder frames; the creation
## stone draws its own floating rock.
const PREVIEWS := {
	"player": {"frames": "res://resources/player_sprite_frames.tres", "anim": "idle", "scale": 1.35, "offset": Vector2(0, -20)},
	"crawler": {"frames": "res://resources/crawler_sprite_frames.tres", "anim": "walk", "scale": 1.45, "offset": Vector2(0, -10)},
	"flyer": {"frames": "res://resources/flyer_sprite_frames.tres", "anim": "fly", "scale": 1.45},
	"firearm_mutant": {"frames": "res://resources/firearm_mutant_sprite_frames.tres", "anim": "idle", "scale": 1.25},
	"scavenger": {"frames": "res://resources/scavenger_sprite_frames.tres", "anim": "idle", "scale": 1.25},
	"dungeon_worm": {"frames": "res://resources/dungeon_worm_sprite_frames.tres", "anim": "idle", "scale": 1.35},
	"corpse": {"frames": "res://resources/corpse_sprite_frames.tres", "anim": "idle", "scale": 1.3},
	"corrosive_dragon": {"frames": "res://resources/corrosive_dragon_sprite_frames.tres", "anim": "fly", "scale": 1.0},
	"binding_lord": {"frames": "res://resources/binding_lord_sprite_frames.tres", "anim": "idle", "scale": 0.95},
	"skeleton": {"frames": "res://resources/lpc_skeleton_sprite_frames.tres", "anim": "idle", "scale": 1.15, "offset": Vector2(0, -32)},
	"minotaur": {"frames": "res://resources/lpc_minotaur_sprite_frames.tres", "anim": "idle", "scale": 1.3, "offset": Vector2(0, -32)},
	"zeus_guard_spear": {"frames": "res://resources/lpc_zeus_guard_spear_sprite_frames.tres", "anim": "idle", "scale": 1.15, "offset": Vector2(0, -32)},
	"zeus_guard_blade": {"frames": "res://resources/lpc_zeus_guard_blade_sprite_frames.tres", "anim": "idle", "scale": 1.15, "offset": Vector2(0, -32)},
	"mist_treant": {"frames": "res://resources/lpc_mist_treant_sprite_frames.tres", "anim": "idle", "scale": 1.25, "offset": Vector2(0, -32)},
	"cloud_carp": {"frames": "res://resources/flyer_sprite_frames.tres", "anim": "fly", "scale": 1.45, "modulate": Color(0.6, 0.86, 1.0)},
	"mutant_archer": {"frames": "res://resources/lpc_mutant_archer_sprite_frames.tres", "anim": "idle", "scale": 1.15, "offset": Vector2(0, -32)},
	"tree_king": {"frames": "res://resources/lpc_tree_king_sprite_frames.tres", "anim": "idle", "scale": 1.65, "offset": Vector2(0, -32)},
}

## Data-sheet boss skills -> pixelfx id.
const SKILL_CLIPS := {
	"claw_swipe": "dive",
	"corrosive_breath": "breath",
	"pounce": "dive",
	"hammer_strike": "hammer",
	"corpse_summon": "summon",
	"afterimage_charge": "charge",
	"laser_eye": "laser",
	"blood_orb": "orb",
	"light_wave": "bolt",
	"claw_grab": "hammer",
	"bomb_spit": "summon",
	"root_spikes": "summon",
	"black_claw": "bolt",
}

const SKILL_EFFECTS := {
	"claw_swipe": "melee/claw-swipe",
	"corrosive_breath": "fire/fire-breath",
	"pounce": "moves/dash-strike",
	"hammer_strike": "melee/hammer-smash",
	"corpse_summon": "spawn/summon-rise",
	"afterimage_charge": "moves/dash-strike",
	"laser_eye": "projectiles/laser-bolt",
	"blood_orb": "arcane/arcane-orb",
	"light_wave": "arcane/arcane-beam",
	"claw_grab": "melee/claw-swipe",
	"bomb_spit": "explosions/grenade",
	"root_spikes": "nature/earth-spike",
	"black_claw": "shadow/grasping-hands",
}

## Regular-row skills and player abilities. `effects` can hold a sequence.
const SKILLS := {
	"player": [
		{"name": "Melee Strike", "effects": ["melee/sword-slash"], "clip": "attack"},
		{"name": "Shotgun", "effects": ["projectiles/muzzle-shotgun"], "clip": "shotgun"},
		{"name": "Homing Missile", "effects": ["projectiles/homing-missile"], "clip": "missile"},
		{"name": "Double-Tap Dash", "effects": ["moves/dash-strike"]},
		{"name": "Overload", "effects": ["lightning/charge-up", "lightning/thunderclap"], "delay": 0.7},
		{"name": "Grenade", "effects": ["explosions/grenade"]},
		{"name": "Booster", "effects": ["scifi/jetpack"], "loop": true},
	],
	"crawler": [{"name": "Charge", "effects": ["melee/claw-swipe"]}],
	"flyer": [{"name": "Dive", "effects": ["moves/dash-strike"]}],
	"firearm_mutant": [{"name": "Acid Shot", "effects": ["projectiles/muzzle-smg"], "clip": "fire"}],
	"scavenger": [{"name": "Trade", "effects": ["ui/coin-collect"]}],
	"dungeon_worm": [{"name": "Bite", "effects": ["melee/claw-swipe"]}],
	"corpse": [{"name": "Acid Spit", "effects": ["projectiles/plasma-shot"], "clip": "spit"}],
	"skeleton": [{"name": "Rusty Slash", "effects": ["melee/sword-slash"]}],
	"minotaur": [
		{"name": "Heavy Cleave", "effects": ["melee/heavy-cleave"]},
		{"name": "Axe Throw", "effects": ["projectiles/cannonball"]},
	],
	"zeus_guard_spear": [
		{"name": "Shield Up", "effects": ["impacts/shield-block"]},
		{"name": "Spear Throw", "effects": ["melee/thrust"]},
	],
	"zeus_guard_blade": [
		{"name": "Double Slash", "effects": ["melee/double-slash"]},
		{"name": "Sword Wave", "effects": ["projectiles/energy-disc"]},
	],
	"creation_stone": [
		{"name": "Drop Fruit", "effects": ["nature/leaf-storm"]},
		{"name": "Heal Perch", "effects": ["holy/heal"]},
	],
	"mist_treant": [
		{"name": "Reveal", "effects": ["nature/leaf-storm"]},
		{"name": "Vine Lash", "effects": ["nature/vine-whip"]},
	],
	"cloud_carp": [
		{"name": "Ride Splash", "effects": ["water/splash"]},
		{"name": "Water Ripples", "effects": ["water/ripples"], "loop": true},
	],
	"mutant_archer": [{"name": "Aimed Shot", "effects": ["moves/arrow-shot"], "clip": "fire"}],
}

## Optional frame-track warming (off by default; full baking is expensive).
@export var warm_frames := false

var _ids: Array[String] = []
var _selected := ""
var _list_box: VBoxContainer
var _list_scroll: ScrollContainer
var _skill_box: VBoxContainer
var _stats_label: Label
var _desc_label: Label
var _preview_root: Node2D
var _preview_sprite: AnimatedSprite2D
var _title: Label
var _last_effect_id := ""
var _preview_effects: Array[Node] = []
var _preview_token := 0


func _ready() -> void:
	var fxlib := get_node_or_null("/root/FxLib")
	if fxlib:
		fxlib.call(&"preload_all")
	_build_ui()
	_ids = _character_ids()
	_populate_list()
	if warm_frames:
		_warm_skill_effects()
	if not _ids.is_empty():
		select_character("player" if _ids.has("player") else _ids[0])
	call_deferred("_reset_list_scroll")


func _character_ids() -> Array[String]:
	var stats := get_node_or_null("/root/CharacterStats")
	var ids: Array[String] = []
	if stats:
		for id: String in stats.call(&"ids"):
			ids.append(id)
	return ids


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.025, 0.045, 0.065, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_title = _label("CHARACTER CODEX", Vector2(8, 4), Vector2(220, 12), 10,
		Color(0.75, 0.9, 1.0))
	var back := _button("BACK", Vector2(386, 4), Vector2(56, 13))
	back.pressed.connect(_back)

	var list_panel := _panel(Rect2(4, 20, 112, 228))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(4, 3)
	scroll.size = Vector2(104, 222)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)
	_list_scroll = scroll
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 1)
	scroll.add_child(_list_box)

	_panel(Rect2(120, 20, 150, 150))
	var preview_fill := ColorRect.new()
	preview_fill.color = Color(0.06, 0.1, 0.13, 1.0)
	preview_fill.position = Vector2(123, 23)
	preview_fill.size = Vector2(144, 144)
	preview_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview_fill)
	_preview_root = Node2D.new()
	_preview_root.position = Vector2(195, 160)
	add_child(_preview_root)
	var preview_hint := _label("PREVIEW", Vector2(124, 23), Vector2(80, 10), 6,
		Color(0.45, 0.65, 0.78, 0.8))
	preview_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_stats_label = _label("", Vector2(276, 22), Vector2(168, 118), 6,
		Color(0.75, 0.86, 0.95))
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.clip_text = true
	_desc_label = _label("", Vector2(276, 140), Vector2(168, 30), 5,
		Color(0.52, 0.66, 0.76))
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.clip_text = true

	_label("SKILLS", Vector2(120, 174), Vector2(80, 10), 7,
		Color(0.6, 0.78, 0.9))
	var skill_scroll := ScrollContainer.new()
	skill_scroll.position = Vector2(120, 184)
	skill_scroll.size = Vector2(324, 58)
	skill_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(skill_scroll)
	_skill_box = VBoxContainer.new()
	_skill_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_box.add_theme_constant_override("separation", 1)
	skill_scroll.add_child(_skill_box)

	_label("Click a skill to play its effect.  ESC BACK", Vector2(120, 242),
		Vector2(324, 8), 5, Color(0.38, 0.5, 0.6))


func _panel(rect: Rect2) -> ColorRect:
	var panel := ColorRect.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.color = Color(0.055, 0.085, 0.115, 0.9)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	return panel


func _label(text: String, pos: Vector2, size: Vector2, font_size: int,
		color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = size
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _button(text: String, pos: Vector2, size: Vector2) -> Button:
	var button := Button.new()
	button.position = pos
	button.size = size
	button.text = text
	button.add_theme_font_size_override("font_size", 7)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	add_child(button)
	return button


func _populate_list() -> void:
	var stats := get_node_or_null("/root/CharacterStats")
	for id in _ids:
		var name := id
		if stats:
			name = String(stats.call(&"display_name", id))
		var button := Button.new()
		button.text = name
		button.custom_minimum_size = Vector2(0, 14)
		button.add_theme_font_size_override("font_size", 6)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.pressed.connect(_on_character_pressed.bind(id))
		_list_box.add_child(button)


# --- selection -----------------------------------------------------------

func _reset_list_scroll() -> void:
	if _list_scroll:
		_list_scroll.scroll_vertical = 0


func _on_character_pressed(id: String) -> void:
	select_character(id)


func character_count() -> int:
	return _ids.size()


func selected_character() -> String:
	return _selected


func select_character(id: String) -> void:
	if id.is_empty():
		return
	_selected = id
	_clear_preview()
	_build_preview(id)
	_update_stats(id)
	_build_skills(id)


func _clear_preview() -> void:
	_preview_token += 1
	for node in _preview_effects:
		if is_instance_valid(node):
			node.queue_free()
	_preview_effects.clear()
	for child in _preview_root.get_children():
		child.queue_free()
	_preview_sprite = null


func _build_preview(id: String) -> void:
	if id == "creation_stone":
		_build_stone_preview()
		return
	var info: Dictionary = PREVIEWS.get(id, {})
	var frames_path := String(info.get("frames", ""))
	if frames_path.is_empty() or not ResourceLoader.exists(frames_path):
		return
	var frames := load(frames_path) as SpriteFrames
	if frames == null:
		return
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.animation = StringName(info.get("anim", "idle"))
	sprite.offset = info.get("offset", Vector2(0, -20))
	sprite.scale = Vector2.ONE * float(info.get("scale", 1.2))
	sprite.modulate = info.get("modulate", Color.WHITE)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview_root.add_child(sprite)
	if frames.has_animation(sprite.animation):
		sprite.play(sprite.animation)
	_preview_sprite = sprite


func _build_stone_preview() -> void:
	var rock := Polygon2D.new()
	rock.polygon = PackedVector2Array([
		Vector2(-48, 0), Vector2(-45, -46), Vector2(-31, -84),
		Vector2(-9, -106), Vector2(16, -110), Vector2(38, -92),
		Vector2(48, -58), Vector2(50, -20), Vector2(45, 0),
	])
	rock.color = Color(0.42, 0.45, 0.52)
	rock.scale = Vector2(1.05, 1.05)
	_preview_root.add_child(rock)
	var grass := Polygon2D.new()
	grass.polygon = PackedVector2Array([
		Vector2(-34, -98), Vector2(-26, -110), Vector2(-16, -102),
		Vector2(-6, -114), Vector2(4, -104), Vector2(16, -116),
		Vector2(27, -104), Vector2(38, -110), Vector2(40, -96),
		Vector2(-32, -94),
	])
	grass.color = Color(0.32, 0.62, 0.3)
	grass.scale = Vector2(1.05, 1.05)
	_preview_root.add_child(grass)


func _update_stats(id: String) -> void:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats == null:
		_stats_label.text = id
		return
	var row: Dictionary = stats.call(&"entry", id)
	var hp_text := "INF" if bool(stats.call(&"has_infinite_health", id)) \
		else str(int(stats.call(&"health", id)))
	var role := String(stats.call(&"role", id)).replace("_", " ").to_upper()
	var zh := String(row.get("name_zh", ""))
	var font := ThemeDB.fallback_font
	if zh.is_empty() or (font != null and not font.has_char(zh.unicode_at(0))):
		zh = ""
	_stats_label.text = "%s\n%s\nHP %s   DEF %d\nMELEE %d   RANGED %d\nSPEED %d   %s" % [
		String(stats.call(&"display_name", id)).to_upper(),
		zh,
		hp_text,
		int(stats.call(&"defense", id)),
		int(stats.call(&"melee_attack", id)),
		int(stats.call(&"ranged_attack", id)),
		int(stats.call(&"speed_rating", id)),
		role,
	]
	var appearance := String(row.get("appearance_en", ""))
	if appearance.is_empty():
		appearance = String(row.get("notes_en", ""))
	_desc_label.text = appearance


func _build_skills(id: String) -> void:
	for child in _skill_box.get_children():
		child.queue_free()
	var list := _skills_for(id)
	for i in list.size():
		var skill: Dictionary = list[i]
		var button := Button.new()
		button.text = String(skill.get("name", "Skill"))
		button.custom_minimum_size = Vector2(0, 14)
		button.add_theme_font_size_override("font_size", 6)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.tooltip_text = ", ".join(PackedStringArray(skill.get("effects", [])))
		button.pressed.connect(_on_skill_pressed.bind(i))
		_skill_box.add_child(button)


func _skills_for(id: String) -> Array:
	if SKILLS.has(id):
		return SKILLS[id]
	var stats := get_node_or_null("/root/CharacterStats")
	var out: Array = []
	if stats:
		for row: Variant in stats.call(&"skills", id):
			if not (row is Dictionary):
				continue
			var skill := row as Dictionary
			var effect := String(SKILL_EFFECTS.get(
				String(skill.get("id", "")), "impacts/hit-spark"))
			out.append({
				"name": String(skill.get("name_en", skill.get("name_zh", "Skill"))),
				"effects": [effect],
				"clip": String(SKILL_CLIPS.get(String(skill.get("id", "")), "")),
			})
	if out.is_empty():
		out.append({"name": "No skill data", "effects": ["impacts/hit-spark"]})
	return out


# --- skill preview -------------------------------------------------------

func _on_skill_pressed(index: int) -> void:
	preview_skill(index)


func skill_count() -> int:
	return _skill_box.get_child_count()


func last_effect_id() -> String:
	return _last_effect_id


func preview_skill(index: int) -> void:
	var list := _skills_for(_selected)
	if index < 0 or index >= list.size():
		return
	var skill: Dictionary = list[index]
	var effects: Array = skill.get("effects", [])
	if effects.is_empty():
		return
	var token := _preview_token
	_play_effect_sequence(effects, token, float(skill.get("delay", 0.0)))
	_play_preview_clip(String(skill.get("clip", "")))


func _play_effect_sequence(effects: Array, token: int, delay: float) -> void:
	for i in effects.size():
		if i > 0 and delay > 0.0:
			await get_tree().create_timer(delay).timeout
			if token != _preview_token or not is_inside_tree():
				return
		_play_effect(String(effects[i]))


func _play_effect(effect_id: String) -> void:
	_last_effect_id = effect_id
	if effect_id.is_empty():
		return
	var fxlib := get_node_or_null("/root/FxLib")
	if fxlib == null or not bool(fxlib.call(&"has_effect", effect_id)):
		return
	var info: Dictionary = Registry.EFFECTS.get(effect_id, {})
	var is_loop := bool(info.get("loop", false))
	var node: Node
	if is_loop:
		node = fxlib.call(&"loop_effect", effect_id,
			_preview_root.global_position, _preview_root, false, 0.65, {}, 8)
		if node != null:
			_preview_effects.append(node)
			_free_after(node, 2.5)
	else:
		node = fxlib.call(&"play", effect_id,
			_preview_root.global_position, _preview_root, false, 0.65, {}, 8)
		if node != null:
			_preview_effects.append(node)


func _free_after(node: Node, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	if is_instance_valid(node):
		node.queue_free()


func _play_preview_clip(clip: String) -> void:
	if clip.is_empty() or _preview_sprite == null:
		return
	if not _preview_sprite.sprite_frames.has_animation(clip):
		return
	var sprite := _preview_sprite
	sprite.play(clip)
	var token := _preview_token
	await get_tree().create_timer(0.55).timeout
	if token == _preview_token and is_instance_valid(sprite):
		if sprite.sprite_frames.has_animation(&"idle"):
			sprite.play(&"idle")


func _warm_skill_effects() -> void:
	var fxlib := get_node_or_null("/root/FxLib")
	if fxlib == null:
		return
	var ids: Array[String] = []
	for id in SKILLS:
		for skill: Dictionary in SKILLS[id]:
			for effect: Variant in skill.get("effects", []):
				var eid := String(effect)
				if not ids.has(eid) and not bool(
						Registry.EFFECTS.get(eid, {}).get("loop", false)):
					ids.append(eid)
	for skill_id in SKILL_EFFECTS:
		var eid := String(SKILL_EFFECTS[skill_id])
		if not ids.has(eid) and not bool(
				Registry.EFFECTS.get(eid, {}).get("loop", false)):
			ids.append(eid)
	fxlib.call(&"warm_effects", PackedStringArray(ids))


func _back() -> void:
	get_tree().change_scene_to_file(MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		var code := key.physical_keycode if key.physical_keycode != 0 \
			else key.keycode
		if code == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_back()
		elif code == KEY_J or code == KEY_ENTER:
			get_viewport().set_input_as_handled()
			preview_skill(0)
