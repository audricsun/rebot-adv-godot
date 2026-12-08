class_name AcidGlob
extends Node2D
## Blue-liquid glob fired by the Firearm Mutant.
##
## Arcs under gravity, sweeps each step with a ray so fast projectiles cannot
## tunnel through the floor or the player, then hands the impact point to the
## splash scene. Damage is applied to nodes in the `player` group that expose
## `take_damage(amount, from)`.

signal splashed(at: Vector2, radius: float)

@export var gravity := 620.0
@export var splash_radius := 20.0
@export var damage := 1
@export var max_lifetime := 3.0

var velocity := Vector2.ZERO

var _life := 0.0
var _done := false
var _splash_scene: PackedScene = preload("res://scenes/acid_splash.tscn")


func launch(initial_velocity: Vector2) -> void:
	velocity = initial_velocity
	rotation = initial_velocity.angle()


func _physics_process(delta: float) -> void:
	if _done:
		return

	_life += delta
	if _life >= max_lifetime:
		_splash(global_position)
		return

	var from := global_position
	velocity.y += gravity * delta
	var to := from + velocity * delta

	# layer 1 = world, layer 2 = player; enemies on layer 4 are ignored
	var query := PhysicsRayQueryParameters2D.create(from, to, 3)
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		_splash(hit.position)
		return

	global_position = to
	rotation = velocity.angle()


func _splash(at: Vector2) -> void:
	if _done:
		return
	_done = true
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call(&"play", "splash", -6.0)

	var splash := _splash_scene.instantiate()
	if splash is AcidSplash:
		splash.radius = splash_radius
	var parent := get_parent()
	if parent:
		parent.add_child(splash)
		if splash is Node2D:
			splash.global_position = at

	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(&"player"):
			if node is Node2D and node.has_method(&"take_damage"):
				var centre := (node as Node2D).global_position + Vector2(0, -16)
				if centre.distance_to(at) <= splash_radius:
					var dir := signf(centre.x - at.x)
					node.call(&"take_damage", damage,
							1.0 if dir == 0.0 else dir)

	splashed.emit(at, splash_radius)
	queue_free()


## Test helper: stops the glob where it is and splashes.
func force_splash() -> void:
	_splash(global_position)
