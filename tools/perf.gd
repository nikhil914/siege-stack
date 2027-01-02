extends SceneTree
## Cost of drawing the battle: draw calls and primitives per frame, and script time per frame.
## Draw calls need a display; run it headless to read the script time without the renderer in it:
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://tools/perf.gd
## godot --headless --path . -s res://tools/perf.gd
## Overwrites the local save with sample progress.

const WARM: int = 12
const FRAMES: int = 24


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save: Node = root.get_node("Save")
	save.set("data", save.call("defaults"))
	save.call("set_value", "tutorial_done", true)
	Engine.max_fps = 0
	OS.low_processor_usage_mode_sleep_usec = 1
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _measure("title")
	for reduce: bool in [false, true]:
		save.call("set_value", "reduce_motion", reduce)
		var tag: String = ", reduce motion" if reduce else ""
		main.call("start_game", 3)
		await _measure("battle, early level" + tag)
		main.call("start_game", 99)
		var g: SiegeGame = main.call("game").get("game")
		var bal: SiegeBalance = g.bal
		for side: int in 2:
			for i: int in 8:
				g.towers[side].insert_block(bal.blocks[i % bal.blocks.size()], g.towers[side].support_x())
		await _measure("battle, tall towers" + tag)
		var c: Node = main.call("game").get("canvas")
		c.set("aim_power", 0.8)
		c.set("_key_aim", true)
		await _measure("battle, aiming" + tag)
		c.set("_key_aim", false)
		await _measure("battle, full effects" + tag, _fill.bind(c, g))
	quit()


## Keeps every effect at its cap, which is the worst frame a hit can draw.
func _fill(c: Node, g: SiegeGame) -> void:
	var at: Vector2 = g.towers[SiegeGame.RIVAL].block_rect(1).get_center()
	c.call("_burst", at, Color.ORANGE, 40, 4.0)
	c.call("_chips", at, Color.BROWN, 40, 4.0)
	for i: int in 24:
		c.call("_puff", at, Vector2(0.2, 0.3), 0.4)


func _measure(title: String, each: Callable = Callable()) -> void:
	for i: int in WARM:
		await process_frame
	var calls: int = 0
	var prims: int = 0
	var start: int = Time.get_ticks_usec()
	for i: int in FRAMES:
		if each.is_valid():
			each.call()
		await process_frame
		calls = maxi(calls, RenderingServer.viewport_get_render_info(root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		prims = maxi(prims, RenderingServer.viewport_get_render_info(root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	var ms: float = float(Time.get_ticks_usec() - start) / 1000.0 / float(FRAMES)
	print("%-44s calls %5d  primitives %6d  frame %6.2f ms" % [title, calls, prims, ms])
