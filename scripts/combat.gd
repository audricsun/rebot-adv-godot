extends Node
## Global combat feedback: hit-stop, camera trauma, spark bursts, baked FX.

const SPARK := preload("res://assets/fx/spark.png")
const BAKED_SCENE := preload("res://scenes/baked_fx.tscn")
const BakedData := preload("res://scripts/baked_fx_data.gd")

var trauma := 0.0

var _hitstop_token := 0


func _process(delta: float) -> void:
	trauma = maxf(0.0, trauma - delta * 2.2)


## Add camera trauma (0..1). The camera squares it for a punchy falloff.
func shake(amount: float) -> void:
	trauma = minf(1.0, trauma + amount)


## Freeze the action for a few real-time milliseconds. Safe to stack.
func hitstop(duration := 0.05) -> void:
	_hitstop_token += 1
	var token := _hitstop_token
	Engine.time_scale = 0.06
	await get_tree().create_timer(duration, true, false, true).timeout
	if token == _hitstop_token:
		Engine.time_scale = 1.0


## One-shot pixel spark burst at a world position.
func burst(pos: Vector2, color := Color("ff8a28"), amount := 10, speed := 110.0) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var p := CPUParticles2D.new()
	p.texture = SPARK
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 0.95
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector2(0.0, 260.0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	p.z_index = 3
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	await get_tree().create_timer(1.0, true, false, true).timeout
	if is_instance_valid(p):
		p.queue_free()


## Play a pre-baked pixelfx sheet (baked by tools/bake_fx.gd).
## Returns the effect node so callers can follow it or free it early.
func baked_fx(id: String, pos: Vector2, flip := false, parent: Node = null,
		speed := 1.0, fx_scale := 1.0) -> Node2D:
	var info: Dictionary = BakedData.FX.get(id, {})
	if info.is_empty():
		return null
	var host: Node = parent if parent != null else get_tree().current_scene
	if host == null:
		return null
	var fx = BAKED_SCENE.instantiate()
	host.add_child(fx)
	fx.global_position = pos
	fx.setup(info.texture, int(info.frames), float(info.fps), bool(info.loop),
		info.origin, flip, speed, fx_scale)
	return fx
