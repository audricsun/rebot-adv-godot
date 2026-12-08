extends CanvasLayer
## Tiny debug readout: current clip + velocity. Keep it until the real HUD lands.

@export var player_path: NodePath

const DIM := Color(0.5, 0.6, 0.7, 1)

@onready var _label: Label = $Label
@onready var _shotgun: Label = get_node_or_null("Shotgun")
@onready var _missile: Label = get_node_or_null("Missile")


func _process(_delta: float) -> void:
	var player := get_node_or_null(player_path)
	if player == null:
		return
	var hint := ""
	if player.has_method(&"near_npc") and player.near_npc():
		hint = "  [E] talk"
	_label.text = "%s  %+d %+d%s" % [
		player.current_clip(),
		roundi(player.velocity.x),
		roundi(player.velocity.y),
		hint,
	]

	_update_shotgun(player)
	_update_missile(player)


func _update_shotgun(player: Node) -> void:
	if _shotgun == null or not player.has_method(&"shotgun_ammo"):
		return
	if player.shotgun_reloading():
		_shotgun.text = "K SHOTGUN  RELOAD %.1fs" % player.shotgun_reload_left()
		_shotgun.modulate = DIM
		return
	var ammo: int = player.shotgun_ammo()
	_shotgun.text = "K SHOTGUN  %d/%d" % [ammo, player.shotgun_ammo_capacity()]
	_shotgun.modulate = Color.WHITE if ammo > 0 else DIM


func _update_missile(player: Node) -> void:
	if _missile == null or not player.has_method(&"missile_ready_count"):
		return
	var ready: int = player.missile_ready_count()
	var pods: int = player.missile_pod_count()
	if ready >= pods:
		_missile.text = "U MISSILE  %d/%d" % [ready, pods]
		_missile.modulate = Color.WHITE
	else:
		_missile.text = "U MISSILE  %d/%d  +%.1fs" % [ready, pods,
			player.missile_next_recharge()]
		_missile.modulate = DIM if ready == 0 else Color.WHITE
