extends SceneTree
## Headless checks for the pixelfx wiring on the 雾隐森林 regulars and the
## Tree King. Verifies the mapped catalog ids exist, that every scene still
## instantiates cleanly, and that the key combat moments spawn a PixelFx2D.
##   godot --headless --path . --script res://tests/test_fx_effects.gd

const FX_IDS := [
	"melee/sword-slash",
	"melee/heavy-cleave",
	"impacts/shield-block",
	"melee/thrust",
	"melee/double-slash",
	"projectiles/energy-disc",
	"custom/prismatic-cleave",
	"nature/leaf-storm",
	"nature/vine-whip",
	"custom/thorn-lash",
	"moves/arrow-shot",
	"water/ripples",
	"water/splash",
	"holy/heal",
	"shadow/dark-explosion",
	"arcane/arcane-beam",
	"melee/claw-swipe",
	"explosions/grenade",
	"nature/earth-spike",
	"custom/root-eruption",
	"shadow/grasping-hands",
	"spawn/shatter-death",
]

const SCENES := [
	"res://scenes/skeleton.tscn",
	"res://scenes/minotaur.tscn",
	"res://scenes/zeus_guard_spear.tscn",
	"res://scenes/zeus_guard_blade.tscn",
	"res://scenes/mist_treant.tscn",
	"res://scenes/mutant_archer.tscn",
	"res://scenes/cloud_carp.tscn",
	"res://scenes/creation_stone.tscn",
	"res://scenes/tree_king.tscn",
	"res://scenes/tree_king_bomb.tscn",
	"res://scenes/tree_king_root_spike.tscn",
	"res://scenes/tree_king_light_wave.tscn",
	"res://scenes/tree_king_black_claw.tscn",
]

var failed := 0


func _initialize() -> void:
	await process_frame
	var fx := root.get_node_or_null("FxLib")
	check(fx != null, "FxLib autoload exists")
	if fx == null:
		finish()
		return

	var loaded: int = fx.call(&"preload_all")
	check(loaded == int(fx.call(&"effect_count")),
		"all %d effects preload" % int(fx.call(&"effect_count")))
	for id: String in FX_IDS:
		check(bool(fx.call(&"has_effect", id)), "catalog has %s" % id)

	var world := Node2D.new()
	root.add_child(world)

	# Every scene still instantiates and stays in the tree without errors.
	for path: String in SCENES:
		var packed := load(path) as PackedScene
		check(packed != null, "%s loads" % path.get_file())
		if packed == null:
			continue
		var node := packed.instantiate()
		world.add_child(node)
		await process_frame
		check(node.is_inside_tree(), "%s instantiates" % path.get_file())
		node.queue_free()
		await process_frame

	await _check_zeus_fx(world)
	await _check_treant_fx(world)
	await _check_carp_fx(world)
	await _check_boss_fx(world)
	await _check_skill_fx(world)

	world.queue_free()
	await process_frame
	finish()


func _check_zeus_fx(world: Node2D) -> void:
	var spear = (load("res://scenes/zeus_guard_spear.tscn") as PackedScene) \
		.instantiate()
	world.add_child(spear)
	await process_frame
	spear.set_physics_process(false)
	spear.begin_shield()
	await process_frame
	check(_has_fx(world, "impacts/shield-block"),
		"shield raise spawns shield-block FX")
	spear.queue_free()
	await process_frame

	var blade = (load("res://scenes/zeus_guard_blade.tscn") as PackedScene) \
		.instantiate()
	world.add_child(blade)
	await process_frame
	blade.set_physics_process(false)
	blade.call(&"_fire_wave")
	await process_frame
	check(_has_fx(world, "melee/double-slash"),
		"sword wave spawns melee/projectile FX")
	blade.queue_free()
	await process_frame


func _check_treant_fx(world: Node2D) -> void:
	var treant = (load("res://scenes/mist_treant.tscn") as PackedScene) \
		.instantiate()
	world.add_child(treant)
	await process_frame
	treant.set_physics_process(false)
	treant.reveal()
	await process_frame
	check(_has_fx(world, "nature/leaf-storm"),
		"treant reveal spawns leaf-storm FX")
	treant.queue_free()
	await process_frame


func _check_carp_fx(world: Node2D) -> void:
	var carp = (load("res://scenes/cloud_carp.tscn") as PackedScene) \
		.instantiate()
	world.add_child(carp)
	await process_frame
	check(_has_fx(carp, "water/ripples"),
		"carp carries its looping ripples")
	var ripple := _first_fx(carp)
	if ripple != null:
		check(not ripple.is_in_group(&"enemies"),
			"carp ripple is not an enemy")
	var rider := Node2D.new()
	world.add_child(rider)
	carp.mount(rider)
	await process_frame
	check(_has_fx(world, "water/splash"),
		"mounting the carp spawns splash FX")
	carp.queue_free()
	rider.queue_free()
	await process_frame


func _check_boss_fx(world: Node2D) -> void:
	var boss = (load("res://scenes/tree_king.tscn") as PackedScene) \
		.instantiate()
	world.add_child(boss)
	await process_frame
	boss.set_physics_process(false)

	boss.take_damage(30, 1.0)
	boss.hp = int(boss.max_hp / 2) + 1
	boss.take_damage(1, 1.0)
	await process_frame
	check(bool(boss.phase2), "boss reaches phase 2 for the FX check")
	check(_has_fx(world, "shadow/dark-explosion"),
		"phase change spawns dark-explosion FX")

	check(boss.force_skill(&"light_wave"), "force Light Wave")
	await process_frame
	var waves := get_nodes_in_group(&"tree_king_light_waves")
	check(not waves.is_empty(), "light wave node exists")
	var found_beam := false
	for wave: Node in waves:
		if _has_fx(wave, "arcane/arcane-beam"):
			found_beam = true
		wave.free()
	check(found_beam, "light wave carries the arcane beam loop")

	check(boss.force_skill(&"claw_grab"), "force Claw Grab")
	await process_frame
	check(_has_fx(world, "melee/claw-swipe"),
		"Claw Grab spawns claw-swipe FX")

	boss.take_damage(999999, 1.0)
	await process_frame
	check(bool(boss.dead), "boss dies")
	check(_has_fx(world, "spawn/shatter-death"),
		"boss death spawns shatter FX")
	await process_frame


func _check_skill_fx(world: Node2D) -> void:
	var bomb = (load("res://scenes/tree_king_bomb.tscn") as PackedScene) \
		.instantiate()
	bomb.fuse = 99.0
	bomb.position = Vector2(80, 300)
	world.add_child(bomb)
	await process_frame
	bomb.explode()
	await process_frame
	check(_has_fx(world, "explosions/grenade"),
		"bomb explosion spawns grenade FX")

	var root_spike = (load("res://scenes/tree_king_root_spike.tscn") \
		as PackedScene).instantiate()
	root_spike.position = Vector2(120, 300)
	world.add_child(root_spike)
	await process_frame
	root_spike.force_strike()
	await process_frame
	check(_has_fx(world, "custom/root-eruption"),
		"root strike spawns root-eruption FX")
	root_spike.queue_free()

	var claw = (load("res://scenes/tree_king_black_claw.tscn") as PackedScene) \
		.instantiate()
	claw.position = Vector2(160, 300)
	world.add_child(claw)
	await process_frame
	claw.force_strike()
	await process_frame
	check(_has_fx(world, "shadow/grasping-hands"),
		"black claw spawns grasping-hands FX")
	claw.queue_free()
	await process_frame


func _has_fx(node: Node, id: String) -> bool:
	if node.has_meta(&"fx_id") and String(node.get_meta(&"fx_id")) == id:
		return true
	if node is PixelFx2D and String(node.get(&"effect")) == id:
		return true
	for child in node.get_children():
		if _has_fx(child, id):
			return true
	return false


func _first_fx(node: Node) -> Node:
	if node.has_meta(&"fx_id"):
		return node
	if node is PixelFx2D:
		return node
	for child in node.get_children():
		var found := _first_fx(child)
		if found != null:
			return found
	return null


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("fx effect checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
