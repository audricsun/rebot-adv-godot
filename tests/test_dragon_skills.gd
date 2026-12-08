extends SceneTree
## Headless checks for the Corrosive Dragon's designer skills.
##   godot --headless --path . --script res://tests/test_dragon_skills.gd
##
## Covers Claw Swipe (100), Corrosive Breath fire (50) + ground markers that
## erupt into pillars (50), Pounce (100), the sheet's 400 HP / 400 defence, and
## the legacy `breathed` / `dived` / `state_name()` / `current_clip()` API.

class DummyPlayer extends CharacterBody2D:
	var health := 1000
	var max_health := 1000
	var hits: Array[int] = []
	var last_dir := 0.0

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

	func take_damage(amount: int, from_dir: float) -> void:
		health = maxi(0, health - amount)
		hits.append(amount)
		last_dir = from_dir


var failed := 0

var _world: Node2D
var _player: DummyPlayer
var _dragon: Node

var _breathed := 0
var _dived := 0
var _clawed := 0
var _pounced := 0
var _fire_burned := 0
var _fire_pillared := 0
var _last_claw_damage := 0
var _last_pounce_damage := 0
var _last_burn_amount := 0
var _last_pillar_amount := 0


func _initialize() -> void:
	await process_frame
	await _build_world()
	await _spawn_dragon()

	await _check_claw()
	await _check_breath()
	await _check_pounce()
	await _check_stats()

	finish()


func _build_world() -> void:
	_world = Node2D.new()
	_world.name = "DragonTestWorld"
	root.add_child(_world)

	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(2400, 40)
	col.shape = shape
	floor_body.add_child(col)
	floor_body.position = Vector2(400, 340)
	_world.add_child(floor_body)

	_player = DummyPlayer.new()
	_player.position = Vector2(300, 320)
	_world.add_child(_player)
	await physics_frame


func _spawn_dragon() -> void:
	var packed := load("res://scenes/corrosive_dragon.tscn") as PackedScene
	check(packed != null, "corrosive dragon scene loads")
	if packed == null:
		return
	_dragon = packed.instantiate()
	_dragon.ai_enabled = false
	_dragon.position = Vector2(420, 250)
	_world.add_child(_dragon)
	await physics_frame

	_dragon.breathed.connect(_on_breathed)
	_dragon.dived.connect(_on_dived)
	_dragon.clawed.connect(_on_clawed)
	_dragon.pounced.connect(_on_pounced)
	_dragon.fire_burned.connect(_on_fire_burned)
	_dragon.fire_pillared.connect(_on_fire_pillared)


# ---------------------------------------------------------------------------
# 利爪抓击 / Claw Swipe
# ---------------------------------------------------------------------------


func _check_claw() -> void:
	_reset_counters()
	_player.health = 1000
	_player.global_position = Vector2(420, 320)
	_dragon.global_position = Vector2(420, 250)
	_dragon.velocity = Vector2.ZERO
	await physics_frame

	_dragon.force_claw()
	await physics_frame
	check(_dragon.state_name() == "CLAW", "claw state is reachable")
	check(_dragon.current_clip() == &"dive", "claw telegraphs with a pose")
	check(not _dragon.pounce_line_visible(),
		"claw does not paint the pounce lane")

	var before := _player.health
	for i in 90:
		await physics_frame
		if _clawed > 0:
			break
	check(_clawed == 1, "clawed(damage) fires once")
	check(_last_claw_damage == 100, "claw damage is 100")
	check(before - _player.health == 100,
		"claw deals 100 to a player in range")
	check(_player.hits.size() == 1 and _player.hits[0] == 100,
		"claw hits the player exactly once")

	for i in 120:
		await physics_frame
		if _dragon.state_name() == "HOVER":
			break
	check(_dragon.state_name() == "HOVER", "claw returns to hover")
	check(_dragon.current_clip() == &"fly", "hover resumes the fly clip")


# ---------------------------------------------------------------------------
# 腐蚀吐息 / Corrosive Breath
# ---------------------------------------------------------------------------


func _check_breath() -> void:
	_reset_counters()
	_player.health = 1000
	_player.global_position = Vector2(314, 320)
	_dragon.global_position = Vector2(400, 250)
	_dragon.velocity = Vector2.ZERO
	await physics_frame

	_dragon.force_breath()
	await physics_frame
	check(_dragon.state_name() == "BREATH", "breath state is reachable")
	check(_dragon.current_clip() == &"breath", "breath uses the breath clip")

	# 1) fire patches damage on contact for 50
	var burn_frames := 0
	while _fire_burned == 0 and burn_frames < 180:
		await physics_frame
		burn_frames += 1
	check(_breathed == 1, "breathed(origin, directions) still fires")
	check(_fire_burned >= 1, "breath drops damaging fire")
	check(_last_burn_amount == 50, "fire contact deals 50")

	var fires := get_nodes_in_group(&"dragon_fire")
	check(fires.size() > 0, "breath spawns DragonFire hazards")

	# 2) the flames burn down into ground markers
	var marker: Node = null
	for i in 180:
		await physics_frame
		marker = _edge_marker()
		if marker != null:
			break
	check(marker != null, "fire burns down into a ground marker")
	if marker == null:
		return

	# Stand on an edge marker so only one pillar can reach the player.
	_player.global_position = (marker as Node2D).global_position
	await physics_frame
	await physics_frame

	var before := _player.health
	for i in 180:
		await physics_frame
		if _fire_pillared > 0:
			break
	check(_fire_pillared >= 1, "markers erupt after the dragon lands")
	check(_last_pillar_amount == 50, "pillar contact deals 50")
	check(before - _player.health == 50,
		"one pillar deals exactly 50 to the player")

	for i in 120:
		await physics_frame
		if get_nodes_in_group(&"dragon_fire").is_empty():
			break
	check(get_nodes_in_group(&"dragon_fire").is_empty(),
		"fire hazards clean themselves up")


# ---------------------------------------------------------------------------
# 飞扑跳 / Pounce
# ---------------------------------------------------------------------------


func _check_pounce() -> void:
	_reset_counters()
	_player.health = 1000
	_player.global_position = Vector2(450, 320)
	_dragon.global_position = Vector2(360, 250)
	_dragon.velocity = Vector2.ZERO
	await physics_frame

	_dragon.force_pounce()
	await physics_frame
	check(_dragon.state_name() == "DIVE", "pounce state is reachable")
	check(_dragon.pounce_line_visible(), "pounce paints a Line2D lane")

	var before := _player.health
	var launched := false
	for i in 180:
		await physics_frame
		if not launched and _dived > 0:
			launched = true
			check(not _dragon.pounce_line_visible(),
				"pounce lane hides on launch")
		if _pounced > 0:
			break
	check(launched, "dived(from) still fires")
	check(_pounced == 1, "pounced(damage) fires once")
	check(_last_pounce_damage == 100, "pounce damage is 100")
	check(before - _player.health == 100,
		"pounce deals 100 to the player")
	check(_player.hits.size() == 1 and _player.hits[0] == 100,
		"pounce hits the player exactly once")


# ---------------------------------------------------------------------------
# Sheet stats + legacy API
# ---------------------------------------------------------------------------


func _check_stats() -> void:
	_reset_counters()
	var packed := load("res://scenes/corrosive_dragon.tscn") as PackedScene
	var d = packed.instantiate()
	d.ai_enabled = false
	d.position = Vector2(700, 250)
	_world.add_child(d)
	await physics_frame

	check(d.is_in_group(&"bosses"), "dragon joins the bosses group")
	check(d.max_hp == 400, "dragon HP is 400")
	check(d.defense_capacity() == 400, "dragon defence is 400")
	check(d.defense_left() == 400, "dragon starts at full defence")
	check(d.max_defense == 400, "sheet defence reaches the export")
	check(d.damage == 100, "dragon melee contact is 100")
	check(d.breath_damage == 50, "ranged breath/fire damage is 50")
	check(d.claw_damage == 100, "claw damage is 100")
	check(d.pounce_damage == 100, "pounce damage is 100")
	check(d.state_name() == "HOVER", "state_name() reports HOVER")
	check(d.current_clip() == &"fly", "current_clip() reports fly")

	d.take_damage(400, 1.0)
	check(d.defense_left() == 0, "400 damage breaks dragon defence")
	check(d.hp == 400, "defence absorbs the whole hit first")
	d.take_damage(50, 1.0)
	check(d.hp == 350, "overflow reaches HP once defence is gone")
	check(d.defense_left() == 0, "broken defence stays broken")
	d.take_damage(9999, 1.0)
	check(d.dead, "lethal damage kills the dragon")
	await physics_frame
	d.queue_free()


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------


func _edge_marker() -> Node:
	var best: Node = null
	var best_x := INF
	for node in get_nodes_in_group(&"dragon_fire"):
		if String(node.call(&"stage_name")) != "MARKER":
			continue
		var marker := node as Node2D
		if marker == null:
			continue
		if marker.global_position.x < best_x:
			best_x = marker.global_position.x
			best = node
	return best


func _reset_counters() -> void:
	_breathed = 0
	_dived = 0
	_clawed = 0
	_pounced = 0
	_fire_burned = 0
	_fire_pillared = 0
	_last_claw_damage = 0
	_last_pounce_damage = 0
	_last_burn_amount = 0
	_last_pillar_amount = 0
	_player.hits.clear()


func _on_breathed(_origin: Vector2, directions: Array) -> void:
	_breathed += 1
	check(directions is Array, "breathed directions is an Array")


func _on_dived(_from: Vector2) -> void:
	_dived += 1


func _on_clawed(damage: int) -> void:
	_clawed += 1
	_last_claw_damage = damage


func _on_pounced(damage: int) -> void:
	_pounced += 1
	_last_pounce_damage = damage


func _on_fire_burned(amount: int) -> void:
	_fire_burned += 1
	_last_burn_amount = amount


func _on_fire_pillared(amount: int) -> void:
	_fire_pillared += 1
	_last_pillar_amount = amount


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("dragon skill checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
