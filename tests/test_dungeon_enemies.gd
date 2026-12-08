extends SceneTree
## Headless checks for the new 深渊地牢 regulars and mini-boss:
## Dungeon Worm, Rotting Corpse, Corrosive Dragon.
##   godot --headless --path . --script res://tests/test_dungeon_enemies.gd

class DummyPlayer extends CharacterBody2D:
	var health := 1000
	var max_health := 1000

	func _ready() -> void:
		add_to_group(&"player")
		collision_layer = 2
		collision_mask = 1
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(16, 39)
		col.shape = shape
		col.position = Vector2(0, -19.5)
		add_child(col)

	func take_damage(amount: int, _from_dir: float) -> void:
		health = maxi(0, health - amount)


var failed := 0
var _dragon_skills := 0


func _initialize() -> void:
	await process_frame

	# --- sheets -----------------------------------------------------------
	_check_sheet("res://resources/dungeon_worm_sprite_frames.tres", 64, 64,
		{"idle": 4, "move": 6, "windup": 2, "lunge": 2, "hurt": 1,
		 "death": 3})
	_check_sheet("res://resources/corpse_sprite_frames.tres", 64, 64,
		{"idle": 4, "walk": 6, "spit": 3, "hurt": 1, "death": 3})
	_check_sheet("res://resources/corrosive_dragon_sprite_frames.tres", 96, 96,
		{"fly": 4, "dive": 2, "breath": 3, "hurt": 1, "death": 3})

	# --- world ------------------------------------------------------------
	var world := Node2D.new()
	root.add_child(world)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	var floor_col := CollisionShape2D.new()
	var floor_shape := RectangleShape2D.new()
	floor_shape.size = Vector2(2000, 40)
	floor_col.shape = floor_shape
	floor_body.add_child(floor_col)
	floor_body.position = Vector2(0, 340)
	world.add_child(floor_body)

	var player := DummyPlayer.new()
	player.position = Vector2(100, 320)
	world.add_child(player)
	await physics_frame

	# --- dungeon worm -----------------------------------------------------
	var worm = (load("res://scenes/dungeon_worm.tscn") as PackedScene) \
		.instantiate()
	worm.position = Vector2(240, 320)
	world.add_child(worm)
	await physics_frame
	check(worm.is_in_group(&"enemies"), "worm joins the enemies group")
	check(worm.collision_layer == 4, "worm is on enemy layer 4")
	check(worm.max_hp == 10, "worm HP is 10")
	check(worm.defense_capacity() == 40, "worm defence is 40")
	check(worm.damage == 20, "worm contact damage is 20")

	player.global_position = worm.global_position + Vector2(-42, 0)
	check(worm.windup_time == 1.0, "worm has a 1-second bite telegraph")
	var windup_seen := false
	var lunged := false
	for i in 150:
		await physics_frame
		if worm.current_clip() == &"windup" or float(worm.get("_windup")) > 0.0:
			windup_seen = true
		if worm.current_clip() == &"lunge" or float(worm.get("_lunge")) > 0.0:
			lunged = true
			break
	check(windup_seen, "worm opens its maw before biting")
	check(lunged, "worm bites after the telegraph")
	worm.set_physics_process(false)

	worm.take_damage(40, 1.0)
	check(worm.defense_left() == 0, "40 damage breaks the worm's defence")
	check(worm.hp == 10, "defence soaks the hit before HP")
	worm.take_damage(10, 1.0)
	check(worm.dead, "10 overflow damage kills the worm")
	worm.queue_free()

	# --- rotting corpse ---------------------------------------------------
	var corpse = (load("res://scenes/corpse.tscn") as PackedScene).instantiate()
	corpse.position = Vector2(430, 320)
	world.add_child(corpse)
	await physics_frame
	check(corpse.is_in_group(&"enemies"), "corpse joins the enemies group")
	check(corpse.max_hp == 30, "corpse HP is 30")
	check(corpse.defense_capacity() == 0, "corpse has no defence")
	check(corpse.damage == 10, "corpse contact damage is 10")
	check(corpse.is_corpse(), "corpse identifies itself for summons")
	corpse.set_physics_process(false)
	corpse.take_damage(10, 1.0)
	check(corpse.hp == 20, "corpse takes full damage with 0 defence")
	corpse.queue_free()

	# --- corrosive dragon -------------------------------------------------
	var dragon = (load("res://scenes/corrosive_dragon.tscn") as PackedScene) \
		.instantiate()
	dragon.position = Vector2(760, 250)
	world.add_child(dragon)
	await physics_frame
	check(dragon.is_in_group(&"bosses"), "dragon joins the bosses group")
	check(dragon.max_hp == 400, "dragon HP is 400")
	check(dragon.defense_capacity() == 400, "dragon defence is 400")
	check(dragon.damage == 100, "dragon contact damage is 100")
	check(dragon.max_defense == 400, "sheet defence reaches the export")

	dragon.breathed.connect(_on_dragon_skill)
	dragon.dived.connect(_on_dragon_skill)
	player.global_position = dragon.global_position + Vector2(90, 30)
	for i in 420:
		await physics_frame
		if _dragon_skills > 0:
			break
	check(_dragon_skills > 0, "dragon picks a breath or dive attack")

	dragon.take_damage(400, 1.0)
	check(dragon.defense_left() == 0, "400 damage breaks dragon defence")
	check(dragon.hp == 400, "broken defence passes no damage through yet")
	dragon.take_damage(50, 1.0)
	check(dragon.hp == 350, "the next hit reaches dragon HP")
	dragon.take_damage(9999, 1.0)
	check(dragon.dead, "lethal damage kills the dragon")
	dragon.queue_free()

	finish()


func _on_dragon_skill(_a = null, _b = null) -> void:
	_dragon_skills += 1


func _check_sheet(path: String, fw: int, fh: int, expected: Dictionary) -> void:
	var frames := load(path) as SpriteFrames
	check(frames != null, "%s loads" % path.get_file())
	if frames == null:
		return
	for name: String in expected:
		check(frames.has_animation(name), "'%s' clip exists" % name)
		if frames.has_animation(name):
			check(frames.get_frame_count(name) == expected[name],
				"'%s' has %d frames" % [name, expected[name]])
			var tex := frames.get_frame_texture(name, 0)
			check(tex != null and tex.get_width() == fw
				and tex.get_height() == fh,
				"'%s' frame is %dx%d" % [name, fw, fh])


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("dungeon enemy checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
