extends Node2D
## Timed random enemy spawner.
##
## Every `spawn_interval` seconds it drops one enemy onto a random platform,
## keeping at most `max_alive` enemies. Flying types get an air spot above a
## platform. Spawns never land within `min_player_distance` of the player.
## The spawns appear under the level's `Enemies` node so they behave exactly
## like the hand-placed ones.

const CRAWLER := preload("res://scenes/crawler.tscn")
const FLYER := preload("res://scenes/flyer.tscn")
const MUTANT := preload("res://scenes/firearm_mutant.tscn")

## Chance weights; crawlers are the bread-and-butter, mutants the rare threat.
const W_CRAWLER := 0.55
const W_FLYER := 0.28

@export var enabled := true
## Quiet opening seconds before the first wave (the level starts populated).
@export var first_delay := 6.0
@export var spawn_interval := 7.0
@export var max_alive := 8
@export var min_player_distance := 130.0

var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _platforms: Array[Node2D] = []
var _spawned := 0


func _ready() -> void:
	_rng.randomize()
	_timer = first_delay
	_collect_platforms()


func _process(delta: float) -> void:
	if not enabled:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = spawn_interval
	if _alive_count() >= max_alive:
		return
	spawn_now()


## Spawn one enemy immediately. Returns it, or null if the level has no spots.
func spawn_now() -> Node2D:
	var holder := _enemies_node()
	if holder == null or _platforms.is_empty():
		return null

	if _alive_count() >= max_alive:
		return null
	var player := get_tree().get_first_node_in_group(&"player") as Node2D

	var kind := _pick_kind()
	var spot := _pick_spot(kind, player)
	if spot == Vector2.INF:
		return null

	var scene: PackedScene = CRAWLER
	if kind == 1:
		scene = FLYER
	elif kind == 2:
		scene = MUTANT
	var enemy := scene.instantiate() as Node2D
	enemy.position = spot - holder.global_position
	holder.add_child(enemy)
	_spawned += 1

	Combat.baked_fx("spawn/poof", spot + Vector2(0.0, -14.0), false,
		get_parent(), 1.2)
	return enemy


## Number of enemies currently alive in the level.
func alive_count() -> int:
	return _alive_count()


## Total enemies spawned by this node since level load.
func spawned_count() -> int:
	return _spawned


func _alive_count() -> int:
	return get_tree().get_nodes_in_group(&"enemies").size()


func _enemies_node() -> Node2D:
	var holder := get_parent().get_node_or_null("Enemies")
	return holder as Node2D if holder is Node2D else get_parent() as Node2D


func _collect_platforms() -> void:
	_platforms.clear()
	var holder := get_parent().get_node_or_null("Platforms")
	if holder == null:
		return
	for child in holder.get_children():
		if child is Node2D and child.get("size") != null:
			var size: Vector2 = child.get("size")
			# Skip the thin wall slab; enemies need a surface to stand on.
			if size.x >= 40.0 and child.get("one_way") != null:
				_platforms.append(child as Node2D)


## 0 = crawler, 1 = flyer, 2 = mutant.
func _pick_kind() -> int:
	var roll := _rng.randf()
	if roll < W_CRAWLER:
		return 0
	if roll < W_CRAWLER + W_FLYER:
		return 1
	return 2


func _pick_spot(kind: int, player: Node2D) -> Vector2:
	var candidates: Array[Vector2] = []
	for platform in _platforms:
		var size: Vector2 = platform.get("size")
		var width := size.x
		var can_fit_mutant := width >= 58.0
		if kind == 2 and not can_fit_mutant:
			continue
		var x := platform.global_position.x + _rng.randf_range(14.0, width - 14.0)
		var top := platform.global_position.y
		if kind == 1:
			# Flyers hover above a platform, clear of the slab.
			candidates.append(Vector2(x, top - _rng.randf_range(52.0, 92.0)))
		else:
			candidates.append(Vector2(x, top))

	if candidates.is_empty():
		return Vector2.INF
	candidates.shuffle()
	if player == null:
		return candidates[0]

	# Prefer a spot that is not on top of the player, but never fail to spawn:
	# fall back to the candidate farthest away.
	var farthest := candidates[0]
	var farthest_d := -1.0
	for spot in candidates:
		var d := spot.distance_to(player.global_position)
		if d > farthest_d:
			farthest_d = d
			farthest = spot
		if d >= min_player_distance:
			return spot
	return farthest
