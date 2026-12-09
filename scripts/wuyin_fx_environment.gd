extends Node2D
## Loads the whole pixelfx library when a 雾隐森林 scene starts and spawns the
## ambient loops (fog, fireflies, leaves, water, fire) from that library.
##
## The frame-warming list only contains short combat effects. Long weather loops
## are left on their normal lazy-bake path: baking every frame of a 12-second
## full-screen loop at load would cost far more than it saves.

@export var arena := false
## Optional frame-track warming. It is off by default: fully baking every short
## combat effect costs tens of seconds, while loading all 244 scripts is the
## actual resource-load cost the scene needs to avoid.
@export var warm_frames := false

const WARM_FX := [
	"melee/sword-slash",
	"melee/heavy-cleave",
	"melee/thrust",
	"melee/double-slash",
	"melee/claw-swipe",
	"melee/spear-sweep",
	"impacts/shield-block",
	"projectiles/energy-disc",
	"projectiles/cannonball",
	"moves/arrow-shot",
	"nature/vine-whip",
	"nature/earth-spike",
	"shadow/grasping-hands",
	"spawn/respawn-beam",
	"lightning/charge-up",
	"lightning/thunderclap",
	"explosions/grenade",
	"holy/heal",
]

var _ambient: Array[Node] = []
var _cull_radius := 620.0


func _ready() -> void:
	var fx := get_node_or_null("/root/FxLib")
	if fx == null:
		return
	fx.call(&"preload_all")
	if warm_frames:
		fx.call(&"warm_effects", PackedStringArray(WARM_FX))
	if arena:
		_spawn_arena()
	else:
		_spawn_forest()
	call_deferred("_update_culling")


func _process(_delta: float) -> void:
	_update_culling()


## Only keep the ambient loops near the camera running. Without this, a dozen
## 10–12 second loops all bake their first frames at once when the map opens.
func _update_culling() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		var owner := get_parent()
		if owner:
			cam = owner.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	for node in _ambient:
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var n := node as Node2D
		var near := absf(n.global_position.x - cam.global_position.x) <= _cull_radius
		if near:
			if not n.is_processing():
				n.visible = true
				n.set_process(true)
				if n.has_method(&"play"):
					n.call(&"play")
		else:
			n.visible = false
			n.set_process(false)


func _spawn_forest() -> void:
	# Full-screen weather is expensive to bake, so the 2400 px level gets three
	# fog banks rather than a dense wall of overlapping copies.
	_loop("weather/fog", Vector2(420, 180), 2.0)
	_loop("weather/fog", Vector2(1200, 180), 2.0)
	_loop("weather/fog", Vector2(2000, 180), 2.0)
	_loop("weather/fireflies", Vector2(620, 250), 1.6)
	_loop("weather/fireflies", Vector2(2040, 240), 1.6)
	_loop("weather/falling-leaves", Vector2(900, 180), 1.4)
	_loop("weather/falling-leaves", Vector2(2120, 180), 1.4)
	# Water and fire dressing around the crossing and the two rest spots.
	_loop("water/ripples", Vector2(1330, 300), 1.6)
	_loop("nature/leaf-storm", Vector2(1360, 286), 1.0)
	_loop("fire/campfire", Vector2(610, 320), 1.0)
	_loop("fire/torch", Vector2(1000, 320), 1.0)
	_loop("fire/torch", Vector2(1730, 320), 1.0)


func _spawn_arena() -> void:
	_loop("weather/fog", Vector2(224, 150), 2.0)
	_loop("weather/fireflies", Vector2(110, 120), 1.2)
	_loop("weather/fireflies", Vector2(340, 120), 1.2)
	_loop("weather/falling-leaves", Vector2(224, 120), 1.4)
	_loop("nature/leaf-storm", Vector2(224, 200), 1.2)


func _loop(id: String, pos: Vector2, fx_scale: float) -> void:
	var fx := get_node_or_null("/root/FxLib")
	if fx == null:
		return
	var node = fx.call(&"loop_effect", id, pos, self, false, fx_scale, {}, -2)
	if node != null:
		_ambient.append(node)


func _exit_tree() -> void:
	for node in _ambient:
		if is_instance_valid(node):
			node.queue_free()
	_ambient.clear()
