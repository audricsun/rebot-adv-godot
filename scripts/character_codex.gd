extends Control
## Character codex: every sheet row, its appearance/stats, and clickable skill
## previews rendered with the pixelfx library.

const MENU := "res://scenes/main_menu.tscn"
const Registry := preload("res://addons/pixelfx/fx/registry.gd")
const SKELETON_RIG := preload("res://scenes/rig/skeleton_rig.tscn")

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
	"mist_treant": {"frames": "res://resources/mist_treant_sprite_frames.tres", "anim": "idle", "scale": 1.35, "offset": Vector2(0, -32)},
	"cloud_carp": {"frames": "res://resources/cloud_carp_sprite_frames.tres", "anim": "fly", "scale": 1.4, "offset": Vector2(0, -32)},
	"mutant_archer": {"frames": "res://resources/lpc_mutant_archer_sprite_frames.tres", "anim": "idle", "scale": 1.15, "offset": Vector2(0, -32)},
	"tree_king": {"frames": "res://resources/tree_king_video_sprite_frames.tres", "anim": "idle", "scale": 0.7, "offset": Vector2(0, -100)},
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
	"root_spikes": "custom/root-eruption",
	"black_claw": "shadow/grasping-hands",
}

## Regular-row skills and player abilities. `effects` can hold a sequence.
const SKILLS := {
	"player": [
		{"name": "近战攻击", "effects": ["melee/sword-slash"], "clip": "attack"},
		{"name": "霰弹枪", "effects": ["projectiles/muzzle-shotgun"], "clip": "shotgun"},
		{"name": "追踪导弹", "effects": ["projectiles/homing-missile"], "clip": "missile"},
		{"name": "双击冲锋", "effects": ["moves/dash-strike"]},
		{"name": "超载爆炸", "effects": ["lightning/charge-up", "lightning/thunderclap"], "delay": 0.7},
		{"name": "手雷", "effects": ["explosions/grenade"]},
		{"name": "喷射背包", "effects": ["scifi/jetpack"], "loop": true},
	],
	"crawler": [{"name": "冲撞", "effects": ["melee/claw-swipe"]}],
	"flyer": [{"name": "俯冲", "effects": ["moves/dash-strike"]}],
	"firearm_mutant": [{"name": "酸液射击", "effects": ["projectiles/muzzle-smg"], "clip": "fire"}],
	"scavenger": [{"name": "交易", "effects": ["ui/coin-collect"]}],
	"dungeon_worm": [{"name": "撕咬", "effects": ["melee/claw-swipe"]}],
	"corpse": [{"name": "酸液喷吐", "effects": ["projectiles/plasma-shot"], "clip": "spit"}],
	"skeleton": [{"name": "锈刀斩", "effects": ["melee/sword-slash"]}],
	"minotaur": [
		{"name": "重斧劈砍", "effects": ["melee/heavy-cleave"]},
		{"name": "投掷战斧", "effects": ["projectiles/cannonball"]},
	],
	"zeus_guard_spear": [
		{"name": "举盾", "effects": ["impacts/shield-block"]},
		{"name": "投掷长枪", "effects": ["melee/thrust"]},
	],
	"zeus_guard_blade": [
		{"name": "双刀斩", "effects": ["melee/double-slash"]},
		{"name": "剑气波", "effects": ["custom/prismatic-cleave"]},
	],
	"creation_stone": [
		{"name": "掉落果实", "effects": ["nature/leaf-storm"]},
		{"name": "草丛回血", "effects": ["holy/heal"]},
	],
	"mist_treant": [
		{"name": "现形", "effects": ["nature/leaf-storm"]},
		{"name": "藤蔓抽击", "effects": ["custom/thorn-lash"]},
	],
	"cloud_carp": [
		{"name": "骑乘水花", "effects": ["water/splash"]},
		{"name": "水面波纹", "effects": ["water/ripples"], "loop": true},
	],
	"mutant_archer": [{"name": "瞄准射击", "effects": ["moves/arrow-shot"], "clip": "fire"}],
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
var _preview_label: Label
var _rig_player: AnimationPlayer
var _rig_token := 0
var _effect_anchor := Vector2(175, 160)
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

	_title = _label("角色图鉴", Vector2(8, 4), Vector2(220, 12), 10,
		Color(0.75, 0.9, 1.0))
	var back := _button("返回", Vector2(386, 4), Vector2(56, 13))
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
	var preview_clip := Control.new()
	preview_clip.position = Vector2(120, 20)
	preview_clip.size = Vector2(150, 150)
	preview_clip.clip_contents = true
	preview_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview_clip)
	_preview_root = Node2D.new()
	_preview_root.position = Vector2(75, 140)
	preview_clip.add_child(_preview_root)
	_preview_label = _label("预览", Vector2(124, 23), Vector2(80, 10), 6,
		Color(0.45, 0.65, 0.78, 0.8))
	_preview_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_stats_label = _label("", Vector2(276, 22), Vector2(168, 118), 6,
		Color(0.75, 0.86, 0.95))
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.clip_text = true
	_desc_label = _label("", Vector2(276, 140), Vector2(168, 34), 6,
		Color(0.52, 0.66, 0.76))
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.clip_text = true

	_label("技能", Vector2(120, 174), Vector2(80, 10), 7,
		Color(0.6, 0.78, 0.9))
	var skill_scroll := ScrollContainer.new()
	skill_scroll.position = Vector2(120, 184)
	skill_scroll.size = Vector2(324, 50)
	skill_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(skill_scroll)
	_skill_box = VBoxContainer.new()
	_skill_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_box.add_theme_constant_override("separation", 1)
	skill_scroll.add_child(_skill_box)

	_label("点击技能播放效果。  ESC 返回", Vector2(120, 238),
		Vector2(324, 10), 6, Color(0.38, 0.5, 0.6))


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
			name = String(stats.call(&"display_name_zh", id))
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
	_rig_token += 1
	if _rig_player and is_instance_valid(_rig_player):
		_rig_player.stop()
	_rig_player = null
	for node in _preview_effects:
		if is_instance_valid(node):
			node.queue_free()
	_preview_effects.clear()
	for child in _preview_root.get_children():
		child.queue_free()
	_preview_sprite = null


func _build_preview(id: String) -> void:
	if _preview_label:
		_preview_label.text = "骨骼预览" if id == "skeleton" else "预览"
	if id == "skeleton":
		_build_skeleton_rig()
		return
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
	_add_preview_equipment(id, sprite)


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


func _build_skeleton_rig() -> void:
	var rig := SKELETON_RIG.instantiate() as Node2D
	if rig == null:
		return
	rig.scale = Vector2(0.09, 0.09)
	rig.position = Vector2(-47, -68)
	_preview_root.add_child(rig)
	_rig_player = rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if _rig_player == null:
		return
	_rig_player.play(&"idle")
	_cycle_rig(_rig_token)


func _cycle_rig(token: int) -> void:
	while token == _rig_token and is_instance_valid(_rig_player):
		_rig_player.play(&"idle")
		await get_tree().create_timer(1.6).timeout
		if token != _rig_token or not is_instance_valid(_rig_player):
			return
		_rig_player.play(&"run")
		await get_tree().create_timer(1.1).timeout
		if token != _rig_token or not is_instance_valid(_rig_player):
			return
		_rig_player.play(&"attack")
		await get_tree().create_timer(0.9).timeout
		if token != _rig_token or not is_instance_valid(_rig_player):
			return
		_rig_player.play(&"death")
		await get_tree().create_timer(1.7).timeout




func _add_preview_equipment(id: String, sprite: AnimatedSprite2D) -> void:
	# The LPC concept sheets hide some signature gear (oversize weapons, the
	# archer's bow) in animation rows. These small overlays keep the codex
	# silhouette faithful to the change request.
	match id:
		"skeleton":
			_add_blade(sprite, Vector2(13, -7), 0.8, Color("8a5a32"))
		"minotaur":
			_add_axe(sprite)
		"zeus_guard_blade":
			_add_blade(sprite, Vector2(12, -9), 0.95, Color("d8aa42"), 0.7, 2)
		"mutant_archer":
			_add_tunic(sprite)
			_add_bow(sprite)


func _add_blade(parent: Node2D, at: Vector2, length: float, color: Color,
		angle := 0.0, z := 2) -> void:
	var blade := Polygon2D.new()
	blade.polygon = PackedVector2Array([
		Vector2(-2, 4), Vector2(2, 4), Vector2(2, -10),
		Vector2(0, -15), Vector2(-2, -10),
	])
	blade.position = at
	blade.scale = Vector2(length, length)
	blade.rotation = angle
	blade.color = color
	blade.z_index = z
	parent.add_child(blade)


func _add_axe(parent: Node2D) -> void:
	var handle := Polygon2D.new()
	handle.polygon = PackedVector2Array([
		Vector2(-1, 12), Vector2(1, 12), Vector2(2, -18), Vector2(-2, -18),
	])
	handle.position = Vector2(15, -9)
	handle.color = Color("5b3a20")
	handle.z_index = 2
	parent.add_child(handle)
	var head := Polygon2D.new()
	head.polygon = PackedVector2Array([
		Vector2(-10, -18), Vector2(8, -22), Vector2(14, -14),
		Vector2(6, -8), Vector2(-8, -12),
	])
	head.position = Vector2(15, -9)
	head.color = Color("87909a")
	head.z_index = 2
	parent.add_child(head)
	var edge := Line2D.new()
	edge.points = PackedVector2Array([Vector2(-10, -18), Vector2(8, -22),
		Vector2(14, -14)])
	edge.position = Vector2(15, -9)
	edge.width = 1.5
	edge.default_color = Color("d7dde5")
	edge.z_index = 3
	parent.add_child(edge)
	var blood := Line2D.new()
	blood.points = PackedVector2Array([Vector2(-4, -17), Vector2(5, -19),
		Vector2(9, -15)])
	blood.position = Vector2(15, -9)
	blood.width = 2.0
	blood.default_color = Color("9e2e2e")
	blood.z_index = 3
	parent.add_child(blood)


func _add_tunic(parent: Node2D) -> void:
	var tunic := Polygon2D.new()
	tunic.polygon = PackedVector2Array([
		Vector2(-8, -21), Vector2(8, -21), Vector2(7, -5),
		Vector2(2, -2), Vector2(-4, -3), Vector2(-7, -6),
	])
	tunic.position = Vector2(0, -2)
	tunic.color = Color("252b33")
	tunic.z_index = 1
	parent.add_child(tunic)


func _add_bow(parent: Node2D) -> void:
	var bow := Line2D.new()
	bow.points = PackedVector2Array([
		Vector2(13, -20), Vector2(17, -16), Vector2(19, -9),
		Vector2(17, -1), Vector2(13, 3),
	])
	bow.width = 2.0
	bow.default_color = Color("6a4324")
	bow.z_index = 2
	parent.add_child(bow)
	var string := Line2D.new()
	string.points = PackedVector2Array([Vector2(13, -20), Vector2(13, 3)])
	string.width = 1.0
	string.default_color = Color("d8d0b0")
	string.z_index = 2
	parent.add_child(string)


func _update_stats(id: String) -> void:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats == null:
		_stats_label.text = id
		return
	var row: Dictionary = stats.call(&"entry", id)
	var hp_text := "无限" if bool(stats.call(&"has_infinite_health", id)) \
		else str(int(stats.call(&"health", id)))
	var role_names := {
		"player": "主角", "enemy": "敌人", "boss": "Boss",
		"mini_boss": "小 Boss", "npc": "NPC", "mount": "坐骑",
		"scene": "场景",
	}
	var role_key := String(stats.call(&"role", id))
	var role := String(role_names.get(role_key, role_key))
	var zh := String(stats.call(&"display_name_zh", id))
	var en := String(stats.call(&"display_name", id))
	_stats_label.text = "%s  /  %s\n生命 %s   防御 %d\n近战 %d   远程 %d\n速度 %d   %s" % [
		zh,
		en,
		hp_text,
		int(stats.call(&"defense", id)),
		int(stats.call(&"melee_attack", id)),
		int(stats.call(&"ranged_attack", id)),
		int(stats.call(&"speed_rating", id)),
		role,
	]
	var appearance := String(row.get("appearance_zh", ""))
	if appearance.is_empty():
		appearance = String(row.get("notes_zh", ""))
	if appearance.is_empty():
		appearance = String(row.get("appearance_en", ""))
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
		button.text = String(skill.get("name", "技能"))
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
				"name": String(skill.get("name_zh", skill.get("name_en", "技能"))),
				"effects": [effect],
				"clip": String(SKILL_CLIPS.get(String(skill.get("id", "")), "")),
			})
	if out.is_empty():
		out.append({"name": "暂无技能数据", "effects": ["impacts/hit-spark"]})
	return out


# --- skill preview -------------------------------------------------------

func _on_skill_pressed(index: int) -> void:
	preview_skill(index)


func skill_count() -> int:
	return _skill_box.get_child_count()


func rig_preview_active() -> bool:
	return _rig_player != null and is_instance_valid(_rig_player)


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
			_effect_anchor, _preview_root, false, 0.4, {}, 8)
		if node != null:
			_preview_effects.append(node)
			_free_after(node, 2.5)
	else:
		node = fxlib.call(&"play", effect_id,
			_effect_anchor, _preview_root, false, 0.4, {}, 8)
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
