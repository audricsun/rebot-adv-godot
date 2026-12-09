extends Node
## Central access to the 244-effect pixelfx library.
##
## `preload_all()` loads every effect script once at scene load so the first
## combat frame never pays for a resource lookup. `play()`/`loop()` create a
## PixelFx2D (baked mode, cached by the library) and free one-shots themselves.
## `warm_effects()` additionally bakes the frame tracks for a curated list of
## short effects used by a level, avoiding the first-play bake hitch.

const Registry := preload("res://addons/pixelfx/fx/registry.gd")
const PixelFx2DNode := preload("res://addons/pixelfx/nodes/pixel_fx_2d.gd")
const Baker := preload("res://addons/pixelfx/bake/baker.gd")

var _scripts: Dictionary = {}
var _loaded_all := false
var _warmed: Dictionary = {}


func preload_all() -> int:
	if _loaded_all:
		return _scripts.size()
	for id: String in Registry.ids():
		var info: Dictionary = Registry.EFFECTS.get(id, {})
		var path := String(info.get("path", ""))
		if path.is_empty() or _scripts.has(id):
			continue
		var script: Script = load(path) as Script
		if script != null:
			_scripts[id] = script
	_loaded_all = _scripts.size() >= Registry.ids().size()
	return _scripts.size()


func loaded_count() -> int:
	return _scripts.size()


func effect_count() -> int:
	return Registry.ids().size()


func has_effect(id: String) -> bool:
	return _scripts.has(id)


## Create a one-shot effect. Returns the PixelFx2D node, or null on bad input.
func play(id: String, pos: Vector2, parent: Node = null, flip := false,
		fx_scale := 1.0, options: Dictionary = {}, z := 6) -> Node2D:
	return _spawn(id, pos, parent, flip, fx_scale, options, true, z)


## Create a continuous/loop effect. The caller owns the returned node.
func loop_effect(id: String, pos: Vector2, parent: Node = null, flip := false,
		fx_scale := 1.0, options: Dictionary = {}, z := -1) -> Node2D:
	return _spawn(id, pos, parent, flip, fx_scale, options, false, z)


func _spawn(id: String, pos: Vector2, parent: Node, flip: bool,
		fx_scale: float, options: Dictionary, free_when_done: bool,
		z: int) -> Node2D:
	if id.is_empty():
		return null
	var fx = PixelFx2DNode.new()
	fx.effect = id
	fx.flip = flip
	fx.scale = Vector2(fx_scale, fx_scale)
	fx.options = options
	fx.free_when_done = free_when_done
	fx.z_index = z
	var host: Node = parent
	if host == null:
		host = get_tree().current_scene
	if host == null:
		host = self
	host.add_child(fx)
	fx.global_position = pos
	return fx


## Bake every frame of a short one-shot effect and store it in PixelFx2D's
## shared cache. Long loops are skipped by the caller's curated list.
func warm_effect(id: String, flip := false, options: Dictionary = {}) -> bool:
	if not _scripts.has(id):
		preload_all()
	var script: Script = _scripts.get(id) as Script
	if script == null:
		return false
	var opts := options.duplicate()
	if flip:
		opts["flip"] = true
	var path := script.resource_path
	var key := "%s|%s|%s" % [path, JSON.stringify(opts), ""]
	if PixelFx2DNode._cache.has(key):
		_warmed[key] = true
		return true
	var track = Baker.track(script, opts, "")
	for i in track.n:
		track.get_textures(i)
	PixelFx2DNode._cache[key] = track
	_warmed[key] = true
	return true


func warm_effects(ids: PackedStringArray) -> int:
	var count := 0
	for id in ids:
		if warm_effect(String(id), false):
			count += 1
		if warm_effect(String(id), true):
			count += 1
	return count


func warmed_count() -> int:
	return _warmed.size()
