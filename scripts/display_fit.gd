extends Node
## Integer-scales the game window to fit the current display and centres it.
##
## The game canvas is 448x252 (a ~70% world scale versus the original 320x180),
## so the window is always an exact multiple of that. No fractional scaling, no
## shimmering pixel art.

const BASE := Vector2i(448, 252)
## Room for the title bar and dock/menu bar.
const VERTICAL_MARGIN := 36


func _ready() -> void:
	fit_to_screen()


func fit_to_screen() -> void:
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	if usable.size.x <= 0 or usable.size.y <= 0:
		return

	var avail_h: int = usable.size.y - VERTICAL_MARGIN
	if avail_h <= 0:
		return
	var scale_x: int = int(floor(float(usable.size.x) / float(BASE.x)))
	var scale_y: int = int(floor(float(avail_h) / float(BASE.y)))
	var scale: int = maxi(1, mini(scale_x, scale_y))

	var win_size := BASE * scale
	var pos := usable.position + (usable.size - win_size) / 2
	DisplayServer.window_set_min_size(BASE)
	DisplayServer.window_set_size(win_size)
	DisplayServer.window_set_position(pos)
