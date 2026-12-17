extends SceneTree
## Screenshots of every screen for the store listing and PR reviews. Needs a display (or xvfb-run):
## godot --path . --resolution 1920x1080 -s res://tools/shot.gd -- out_dir
## Overwrites the local save with sample progress.

const WAIT: int = 40

## Untyped on purpose: this script compiles before the Save and Sfx autoloads exist,
## so it must not name classes that use them.
var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _snap(path: String, frames: int = WAIT) -> void:
	for i: int in frames:
		await process_frame
	var err: Error = root.get_texture().get_image().save_png(path)
	if err == OK:
		print("saved ", path)


func _view() -> Node:
	return _main.call("game")


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var save: Node = root.get_node("Save")
	save.set("data", save.call("defaults"))
	_main = load("res://main.tscn").instantiate()
	root.add_child(_main)
	await _snap(out + "/01-title.png")

	_main.call("start_game", 0)
	await _snap(out + "/02-tutorial.png", 70)

	save.call("set_stars", 0, 3)
	save.call("set_stars", 1, 2)
	save.call("set_stars", 2, 1)
	save.call("set_value", "tutorial_done", true)
	_main.call("show_title")
	await _snap(out + "/03-title-continue.png")
	_main.call("show_levels")
	await _snap(out + "/04-levels.png")

	_main.call("start_game", 3)
	await _snap(out + "/05-game.png")
	var v: Node = _view()
	var c: Node = v.get("canvas")
	c.set("aim_angle", 52.0)
	c.set("aim_power", 0.72)
	c.set("_key_aim", true)
	await _snap(out + "/06-aim.png", 10)
	c.set("_key_aim", false)
	var g0: SiegeGame = v.get("game")
	v.call("select_kind", 2)
	c.call("set_ghost", g0.towers[SiegeGame.PLAYER].support_x() + 0.35)
	await _snap(out + "/07-place.png", 10)
	v.call("cancel_place")

	_main.call("show_pause")
	await _snap(out + "/08-pause.png")
	_main.call("go_back")

	var g: SiegeGame = v.get("game")
	var t: SiegeTower = g.towers[SiegeGame.RIVAL]
	t.blocks[-1].hp = 0.01
	var s: SiegeShot = g.plan_shot(SiegeGame.PLAYER, 45.0, 0.5)
	s.hit = SiegeShot.Hit.BLOCK
	s.index = t.blocks.size() - 1
	s.end = t.block_rect(s.index).get_center()
	s.points = PackedVector2Array([g.towers[SiegeGame.PLAYER].cannon_pos(), s.end])
	v.call("play_shot", s)
	await _snap(out + "/09-win.png", 150)

	_main.call("start_game", 4)
	v = _view()
	g = v.get("game")
	g.turn = SiegeGame.RIVAL
	t = g.towers[SiegeGame.PLAYER]
	t.blocks[-1].hp = 0.01
	s = SiegeShot.new()
	s.shooter = SiegeGame.RIVAL
	s.hit = SiegeShot.Hit.BLOCK
	s.index = t.blocks.size() - 1
	s.end = t.block_rect(s.index).get_center()
	s.points = PackedVector2Array([g.towers[SiegeGame.RIVAL].cannon_pos(), s.end])
	v.call("play_shot", s)
	await _snap(out + "/10-lose.png", 150)

	# A player part way through the campaign: chapter 3 on the map, then two later levels.
	for i: int in 22:
		save.call("set_stars", i, 1 + (i * 7) % 3)
	_main.call("show_levels")
	await _snap(out + "/12-levels-chapter.png")
	for m: Node in _main.find_children("*", "", true, false):
		if m.has_method("turn_page"):
			m.call("show_chapter", 6)
	await _snap(out + "/13-levels-locked-chapter.png")
	_main.call("start_game", 22)
	await _snap(out + "/14-fortified.png")
	_main.call("start_game", 40)
	await _snap(out + "/15-new-block.png")

	_main.call("show_settings")
	await _snap(out + "/11-settings.png")
	quit()
