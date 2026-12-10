extends SceneTree
## Focused headless checks for the 宙斯护卫 spear/blade variants.
##   godot --headless --path . --script res://tests/test_zeus_guard.gd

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


func _initialize() -> void:
	await process_frame

	var world := Node2D.new()
	root.add_child(world)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	var floor_col := CollisionShape2D.new()
	var floor_shape := RectangleShape2D.new()
	floor_shape.size = Vector2(2400, 40)
	floor_col.shape = floor_shape
	floor_body.add_child(floor_col)
	floor_body.position = Vector2(0, 340)
	world.add_child(floor_body)

	var player := DummyPlayer.new()
	player.position = Vector2(560, 320)
	world.add_child(player)
	await physics_frame

	# --- spear guard ------------------------------------------------------
	var spear = (load("res://scenes/zeus_guard_spear.tscn") as PackedScene) \
		.instantiate()
	check(spear != null, "spear scene loads")
	if spear == null:
		finish()
		return
	spear.position = Vector2(700, 320)
	world.add_child(spear)
	await physics_frame

	check(spear.character_id == &"zeus_guard_spear", "spear character_id")
	check(spear.variant == "spear", "spear variant")
	check(spear.max_hp == 260, "spear HP is 260")
	check(spear.damage == 30, "spear melee is 30")
	check(spear.defense_capacity() == 0, "spear has no defence pool")
	check(is_zero_approx(spear.damage_reduction), "spear base reduction is 0")
	check(is_equal_approx(spear.shield_time, 1.5), "shield lasts 1.5 s")

	var spear_shot_damage := -1
	for child in world.get_children():
		if child.has_method(&"launch") and child.get(&"return_after") != null \
				and float(child.get(&"return_after")) > 0.0:
			spear_shot_damage = int(child.get(&"damage"))
			break
	check(spear_shot_damage == 20, "spear throw deals 20")
	_clear_projectiles(world)

	spear.begin_shield()
	check(spear.is_shielding(), "begin_shield raises the shield")
	check(absf(spear.shield_left() - 1.5) < 0.05, "shield_left is 1.5")
	check(is_equal_approx(spear.damage_reduction, 0.8),
		"shield grants 80% reduction")
	var hp: int = spear.hp
	spear.take_damage(100, 1.0)
	check(spear.hp == hp - 20, "shielded hit is reduced to 20")
	spear.end_shield()
	check(not spear.is_shielding(), "end_shield lowers the shield")
	check(is_zero_approx(spear.damage_reduction),
		"base reduction returns to 0")
	hp = spear.hp
	spear.take_damage(100, 1.0)
	check(spear.hp == hp - 100, "unshielded hit is full damage")
	spear.set_physics_process(false)
	spear.queue_free()

	# --- blade guard ------------------------------------------------------
	var blade = (load("res://scenes/zeus_guard_blade.tscn") as PackedScene) \
		.instantiate()
	check(blade != null, "blade scene loads")
	if blade == null:
		finish()
		return
	blade.position = Vector2(900, 320)
	world.add_child(blade)
	player.position = Vector2(760, 320)
	await physics_frame

	check(blade.character_id == &"zeus_guard_blade", "blade character_id")
	check(blade.variant == "blade", "blade variant")
	check(blade.max_hp == 200, "blade HP is 200")
	check(blade.damage == 60, "blade melee is 60")
	check(blade.defense_capacity() == 0, "blade has no defence pool")
	check(is_equal_approx(blade.damage_reduction, 0.2),
		"blade keeps 20% reduction")
	var blade_hp: int = blade.hp
	blade.take_damage(100, 1.0)
	check(blade.hp == blade_hp - 80, "blade takes 80 from 100")

	for i in 30:
		await physics_frame
		if blade.wave_count > 0:
			break
	check(blade.wave_count > 0, "blade fires a sword wave")

	var wave_damage := -1
	for child in world.get_children():
		if child.has_method(&"launch") and child.get(&"gravity") != null \
				and int(child.get(&"damage")) == 30:
			wave_damage = 30
			break
	check(wave_damage == 30, "sword wave deals 30")

	blade.set_physics_process(false)
	blade.queue_free()
	world.queue_free()
	await process_frame
	finish()


func _clear_projectiles(world: Node2D) -> void:
	for child in world.get_children():
		if child.has_method(&"launch") and child.has_method(&"force_hit"):
			child.queue_free()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("zeus guard checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
