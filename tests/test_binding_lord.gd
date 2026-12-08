extends SceneTree
## Headless checks for 禁锢之主 / Lord of Binding: sheet wiring, 1000 defence,
## Hammer Strike (200) and Corpse Summon (6).
##   godot --headless --path . --script res://tests/test_binding_lord.gd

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
var _hammers := 0
var _summons := 0


func _initialize() -> void:
	await process_frame

	# --- sheet ------------------------------------------------------------
	var frames := load("res://resources/binding_lord_sprite_frames.tres") \
		as SpriteFrames
	check(frames != null, "boss SpriteFrames loads")
	if frames:
		var expected := {"idle": 4, "walk": 6, "hammer": 4, "summon": 3,
			"bolt": 3, "hurt": 1, "death": 4}
		for name: String in expected:
			check(frames.has_animation(name), "'%s' clip exists" % name)
			if frames.has_animation(name):
				check(frames.get_frame_count(name) == expected[name],
					"'%s' has %d frames" % [name, expected[name]])
				var tex := frames.get_frame_texture(name, 0)
				check(tex != null and tex.get_width() == 128
					and tex.get_height() == 128,
					"'%s' frame is 128x128" % name)

	var packed := load("res://scenes/binding_lord.tscn") as PackedScene
	check(packed != null, "boss scene loads")
	if packed == null:
		finish()
		return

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
	player.position = Vector2(500, 320)
	world.add_child(player)

	var boss = packed.instantiate()
	boss.position = Vector2(600, 320)
	world.add_child(boss)
	await physics_frame
	boss.set_physics_process(false)

	check(boss.is_in_group(&"bosses"), "lord joins the bosses group")
	check(boss.collision_layer == 4, "lord is on enemy layer 4")
	check(boss.max_hp == 4000, "lord HP is 4000")
	check(boss.defense_capacity() == 1000, "lord defence is 1000")
	check(boss.damage == 180, "lord melee is 180")
	check(boss.hammer_damage == 200, "Hammer Strike is 200")
	check(boss.summon_count == 6, "Corpse Summon is 6")
	check(boss.corpse_scene != null, "corpse scene is wired")

	# --- Hammer Strike ----------------------------------------------------
	player.global_position = boss.global_position + Vector2(30, 0)
	boss.hammered.connect(_on_hammered)
	var before: int = player.health
	boss._apply_hammer()
	check(_hammers == 1, "hammered signal fires")
	check(player.health == before - 200, "Hammer Strike deals 200")

	# --- Corpse Summon ----------------------------------------------------
	boss.summoned.connect(_on_summoned)
	boss._spawn_corpses()
	await physics_frame
	check(_summons == 6, "Corpse Summon raises 6 corpses")
	var corpses := 0
	for child in world.get_children():
		if child is Node and child.has_method(&"is_corpse") \
				and child.call(&"is_corpse"):
			corpses += 1
	check(corpses == 6, "six Corpse nodes exist in the world")

	# --- defence then death ----------------------------------------------
	boss.take_damage(1000, 1.0)
	check(boss.defense_left() == 0, "1000 damage breaks lord defence")
	check(boss.hp == 4000, "defence soaks the hit before HP")
	boss.take_damage(180, 1.0)
	check(boss.hp == 3820, "the next hit reaches lord HP")
	boss.take_damage(9999, 1.0)
	check(boss.dead, "lethal damage kills the lord")

	finish()


func _on_hammered(_damage: int) -> void:
	_hammers += 1


func _on_summoned(_count: int) -> void:
	_summons = _count


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("binding lord checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
