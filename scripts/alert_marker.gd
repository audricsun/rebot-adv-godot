class_name AlertMarker
extends Node2D
## Floating "!" that pops when a mutant spots the player.
##
## The marker is a separate node so the reaction reads above the hood without
## baking the glyph into every combat frame. `show_marker()` is idempotent and
## restarts the pop; `hide_marker()` fades instead of snapping.

@onready var sprite: AnimatedSprite2D = $Sprite

var _tween: Tween


func _ready() -> void:
	visible = false
	modulate.a = 1.0
	scale = Vector2.ONE


func show_marker() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	visible = true
	modulate.a = 1.0
	scale = Vector2(0.35, 0.35)
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(&"pop"):
		sprite.play(&"pop")
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.18)


func hide_marker() -> void:
	if not visible:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.12)
	_tween.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0
		scale = Vector2.ONE
	)
