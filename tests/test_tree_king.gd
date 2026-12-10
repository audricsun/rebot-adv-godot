extends SceneTree
## Headless checks for 树人之王 / Tree King: sheet stats, permanent defence,
## the 50% phase change, all five telegraphed skills and the light-wave
## platform safe spot.
##   godot --headless --path . --script res://tests/test_tree_king.gd

const WAVE_SCRIPT := preload("res://scripts/tree_king_light_wave.gd")
const BOMB_SCRIPT := preload("res://scripts/tree_king_bomb.gd")
const ROOT_SCRIPT := preload("res://scripts/tree_king_root_spike.gd")
const CLAW_SCRIPT := preload("res://scripts/tree_king_black_claw.gd")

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
var _died := 0
var _phase_signals := 0
var _last_phase := 0


func _initialize() -> void:
	await process_frame

	var packed := load("res://scenes/tree_king.tscn") as PackedScene
	check(packed != null, "tree king scene loads")
	if packed == null:
		finish()
		return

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
	player.position = Vector2(420, 320)
	world.add_child(player)

	var boss = packed.instantiate()
	boss.position = Vector2(300, 320)
	world.add_child(boss)
	boss.died.connect(_on_died)
	boss.phase_changed.connect(_on_phase_changed)
	await physics_frame
	boss.set_physics_process(false)

	# --- designer sheet --------------------------------------------------
	check(boss.is_in_group(&"bosses"), "tree king is in the bosses group")
	check(boss.max_hp == 6000, "tree king HP is 6000")
	check(boss.defense_capacity() == 30, "tree king defence is 30")
	check(boss.defense_left() == 30, "tree king starts with 30 defence")
	check(boss.damage == 10, "tree king melee is 10")
	check(String(boss.character_id) == "tree_king",
		"tree king uses the sheet row tree_king")
	check(is_equal_approx(boss.walk_speed, 147.5),
		"tree king speed rating 25 becomes 147.5 px/s")
	check(boss.bomb_count == 4, "Bomb Spit casts 4 bombs")
	check(boss.root_count == 4, "Root Spikes casts 4 roots")
	check(is_equal_approx(boss.root_telegraph, 3.0),
		"Root Spikes telegraph for 3 s")

	check(boss.light_wave_damage == 130, "Light Wave is 130")
	check(boss.claw_damage == 10, "Claw Grab is 10")
	check(boss.bomb_damage == 40, "Bomb Spit is 40")
	check(boss.root_damage == 60, "Root Spikes are 60")
	check(boss.black_claw_damage == 100, "Black Claw is 100")
	check(boss.skill_damage(&"light_wave") == 130
		and boss.skill_damage(&"black_claw") == 100,
		"skill_damage getter mirrors the sheet")

	# --- permanent 30-point defence pool ---------------------------------
	boss.take_damage(30, 1.0)
	check(boss.defense_left() == 0, "30 damage breaks tree king defence")
	check(boss.hp == 6000, "defence soaks the hit before HP")
	boss.take_damage(10, 1.0)
	check(boss.hp == 5990, "the next hit reaches tree king HP")
	boss.take_damage(100, 1.0)
	check(boss.hp == 5890, "further hits keep going straight to HP")
	check(boss.defense_left() == 0, "broken defence does not come back")

	# --- Claw Grab (direct, not contact damage) --------------------------
	player.global_position = boss.global_position + Vector2(40, 0)
	player.health = player.max_health
	check(boss.force_skill(&"claw_grab"), "force Claw Grab")
	check(boss.claw_count == 1, "claw_count counts the swipe")
	check(player.health == 990, "Claw Grab deals 10 directly")

	# --- Light Wave ------------------------------------------------------
	var waves_before := _nodes_of_type(world, WAVE_SCRIPT).size()
	check(boss.force_skill(&"light_wave"), "force Light Wave")
	check(boss.lightwave_count == 1, "lightwave_count counts the wave")
	var waves := _nodes_of_type(world, WAVE_SCRIPT)
	check(waves.size() == waves_before + 1, "Light Wave spawns a wave node")
	if not waves.is_empty():
		var wave = waves[waves.size() - 1]
		check(wave.damage == 130, "spawned wave carries 130 damage")
		check(wave.direction < 0.0,
			"the king on the right fires towards the other end")
		check(is_equal_approx(wave.global_position.y, boss.global_position.y - 26.0),
			"light wave travels low, near the floor")
	_free_of_type(world, WAVE_SCRIPT)

	# --- Bomb Spit -------------------------------------------------------
	check(boss.force_skill(&"bomb_spit"), "force Bomb Spit")
	var bombs := _nodes_of_type(world, BOMB_SCRIPT)
	check(bombs.size() == 4, "Bomb Spit spawns four bombs")
	for bomb: Variant in bombs:
		check(bomb.damage == 40, "each bomb carries 40 damage")
		check(bomb.global_position.x >= boss.arena_left
			and bomb.global_position.x <= boss.arena_right,
			"bombs land inside the arena bounds")
		break
	_free_of_type(world, BOMB_SCRIPT)

	# --- Root Spikes -----------------------------------------------------
	check(boss.force_skill(&"root_spikes"), "force Root Spikes")
	var roots := _nodes_of_type(world, ROOT_SCRIPT)
	check(roots.size() == 4, "Root Spikes spawns four holes")
	for root: Variant in roots:
		check(root.damage == 60, "each root carries 60 damage")
		check(is_equal_approx(root.telegraph_time, 3.0),
			"each root telegraphs for 3 s")
		break
	_free_of_type(world, ROOT_SCRIPT)

	# --- Black Claw is phase 2 only --------------------------------------
	check(not boss.phase2, "tree king starts in phase 1")
	check(not boss.force_skill(&"black_claw"),
		"Black Claw refuses to fire in phase 1")
	check(boss.black_claw_count == 0, "phase 1 Black Claw count stays 0")
	check(_nodes_of_type(world, CLAW_SCRIPT).is_empty(),
		"phase 1 spawns no black claw")

	# --- 50% phase change -------------------------------------------------
	boss.hp = int(boss.max_hp / 2) + 1
	boss.take_damage(1, 1.0)
	check(boss.hp == boss.max_hp / 2, "HP lands exactly on the phase line")
	check(boss.phase2, "tree king enters phase 2 at 50% HP")
	check(boss.phase == 2, "phase property reports 2")
	check(_phase_signals == 1 and _last_phase == 2,
		"phase_changed(2) fires once")
	boss.take_damage(1, 1.0)
	check(_phase_signals == 1, "phase change does not repeat")

	# --- Black Claw in phase 2 -------------------------------------------
	player.global_position = boss.global_position + Vector2(70, 0)
	player.health = player.max_health
	check(boss.force_skill(&"black_claw"), "Black Claw fires in phase 2")
	check(boss.black_claw_count == 1, "black_claw_count counts the claw")
	var claws := _nodes_of_type(world, CLAW_SCRIPT)
	check(claws.size() == 1, "Black Claw spawns one claw node")
	if not claws.is_empty():
		var claw = claws[0]
		check(claw.damage == 100, "the black claw carries 100 damage")
		claw.force_strike()
		check(player.health == 900, "the black claw grabs for 100")
	_free_of_type(world, CLAW_SCRIPT)

	# --- light wave platform safe spot -----------------------------------
	player.health = player.max_health
	var wave_pack := load("res://scenes/tree_king_light_wave.tscn") as PackedScene
	var ground_wave = wave_pack.instantiate()
	ground_wave.speed = 0.0
	ground_wave.damage = 130
	world.add_child(ground_wave)
	ground_wave.global_position = Vector2(200, 300)
	player.global_position = Vector2(200, 320)
	ground_wave.call(&"_apply_damage")
	check(player.health == 870, "a grounded player is hit by the light wave")
	ground_wave.free()

	player.health = player.max_health
	var platform_wave = wave_pack.instantiate()
	platform_wave.speed = 0.0
	platform_wave.damage = 130
	world.add_child(platform_wave)
	platform_wave.global_position = Vector2(200, 300)
	player.global_position = Vector2(200, 270)
	platform_wave.call(&"_apply_damage")
	check(player.health == 1000,
		"a player above the wave on a platform is safe")
	platform_wave.free()

	# --- death -----------------------------------------------------------
	boss.take_damage(999999, 1.0)
	check(boss.dead, "lethal damage kills the tree king")
	check(_died == 1, "died signal fires once")
	await physics_frame
	finish()


func _on_died() -> void:
	_died += 1


func _on_phase_changed(phase: int) -> void:
	_phase_signals += 1
	_last_phase = phase


func _nodes_of_type(parent: Node, type: Variant) -> Array:
	var out: Array = []
	for child in parent.get_children():
		if is_instance_of(child, type):
			out.append(child)
	return out


func _free_of_type(parent: Node, type: Variant) -> void:
	for node: Variant in _nodes_of_type(parent, type):
		node.free()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("tree king checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
