class_name View
## The window onto the world.
##
## The game is designed on a 320x180 grid (DESIGN) and always drawn at a
## whole-number scale, so every game pixel is the same square block on
## screen at any window size. A window of another shape (16:10, 3:2, 4:3,
## a little ultrawide) does not get black bars: the grid grows to fill it,
## showing a few more pixels of world around the same centre, up to MAX
## (past that, the leftover is a thin frame). On a 2560x1600 laptop that is
## 320x200 at 8x; on 1366x768 it is 340x192 at 4x.
##
## Everything else stays laid out on the 320x180 design: the camera centres
## on the same point, and the menus, HUD and dialogue sit on a 320x180 frame
## offset by `margin`, so that frame is always centred. Anything that fills
## the screen (skies, fades, letterboxes, weather) covers `rect()` instead,
## which runs from -margin to DESIGN + margin. Shaders get the margin as a
## uniform and work in the same design pixels (see backdrop.gdshader).
##
## Settings checks the window every frame (refresh() is cheap and
## idempotent) and says Settings.view_changed when the grid changes: the
## root viewport's own size_changed never fires for a window resize, since
## its size is the grid, not the window.

const DESIGN := Vector2(320, 180)
const MAX := Vector2(384, 216)

## The grid in game pixels right now (DESIGN at 16:9).
static var size := DESIGN
## How far the screen reaches past the design frame on each side.
static var margin := Vector2.ZERO
## Window pixels per game pixel.
static var scale := 1


## Fits the grid to the window. True if it changed.
static func refresh(tree: SceneTree) -> bool:
	if tree == null or tree.root == null:
		return false
	var win := Vector2(tree.root.size)
	if win.x < 1.0 or win.y < 1.0:
		return false
	var s := maxi(1, floori(minf(win.x / DESIGN.x, win.y / DESIGN.y)))
	# Even sizes, so the margins are whole pixels and the frame stays centred.
	var w := clampf(floorf(win.x / s / 2.0) * 2.0, DESIGN.x, MAX.x)
	var h := clampf(floorf(win.y / s / 2.0) * 2.0, DESIGN.y, MAX.y)
	var grid := Vector2(w, h)
	scale = s
	if grid == size and Vector2(tree.root.content_scale_size) == grid:
		return false
	size = grid
	margin = (grid - DESIGN) / 2.0
	tree.root.content_scale_size = Vector2i(grid)
	return true


## The whole screen in design coordinates (what a full-screen fill covers).
static func rect() -> Rect2:
	return Rect2(-margin, size)


## The camera's view in the world, around `center`.
static func world_rect(center: Vector2) -> Rect2:
	return Rect2(center - size / 2.0, size)


## Keeps a full-screen ColorRect on a CanvasLayer covering the whole screen,
## now and whenever the window changes. Its layer stays at offset 0; the
## rect's shader gets the margin (as `margin`) to find design pixels.
static func cover(rect: Control) -> void:
	_fit_cover(rect)
	var refit := func() -> void:
		if is_instance_valid(rect):
			_fit_cover(rect)
	rect.tree_entered.connect(func() -> void:
		refit.call()
		if not Settings.view_changed.is_connected(refit):
			Settings.view_changed.connect(refit))
	rect.tree_exiting.connect(func() -> void:
		if Settings.view_changed.is_connected(refit):
			Settings.view_changed.disconnect(refit))
	if rect.is_inside_tree():
		Settings.view_changed.connect(refit)


static func _fit_cover(rect: Control) -> void:
	rect.position = Vector2.ZERO
	rect.size = size
	var mat := rect.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("margin", margin)
