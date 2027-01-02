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
	# Show the full effects, whatever the machine's own reduce motion setting is.
	save.call("set_value", "reduce_motion", false)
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
	c.call("_press", Vector2(950.0, 420.0))
	c.call("_move", Vector2(650.0, 720.0))
	(c.get("_drag") as RefCounted).call("hold", Time.get_ticks_msec() + 1000)
	await _snap(out + "/33-fine-aim.png", 10)
	c.call("_move", Vector2(940.0, 430.0))
	await _snap(out + "/34-cancel-aim.png", 10)
	c.call("_release", Vector2(940.0, 430.0))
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

	# Juice: the moment a block breaks, and the crown falling in slow motion.
	_main.call("start_game", 3)
	v = _view()
	c = v.get("canvas")
	g = v.get("game")
	await _snap(out + "/tmp.png", 20)
	t = g.towers[SiegeGame.RIVAL]
	t.blocks[1].hp = 0.01
	t.push(2, 0.5)
	s = _shot_at(g, SiegeGame.PLAYER, 1)
	c.set("aim_angle", 40.0)
	v.call("play_shot", s)
	await _until(func() -> bool: return int(c.call("chunk_count")) > 0)
	var crew: Array = c.get("crews")
	crew[2].call("speak", "Brace!")
	await _snap_frozen(c, out + "/16-hit.png", 9)

	_main.call("start_game", 5)
	v = _view()
	c = v.get("canvas")
	g = v.get("game")
	await _snap(out + "/tmp.png", 20)
	t = g.towers[SiegeGame.RIVAL]
	t.blocks[-1].hp = 0.01
	s = _shot_at(g, SiegeGame.PLAYER, t.blocks.size() - 1)
	v.call("play_shot", s)
	await _until(func() -> bool: return float(c.call("slow_left")) > 0.0)
	await _snap_frozen(c, out + "/17-crown-down.png", 14)

	# Shot powers: the chips with the Splitter picked, then its pieces fanning out.
	_main.call("start_game", 40)
	v = _view()
	c = v.get("canvas")
	g = v.get("game")
	await _snap(out + "/tmp.png", 20)
	v.call("select_shot", ShotKind.SPLITTER)
	var ai: SiegeAI = SiegeAI.new(g)
	var found: Dictionary = ai.aim_at(SiegeGame.PLAYER, 1, ShotKind.SPLITTER)
	if not found.is_empty():
		c.set("aim_angle", (found["aim"] as Vector2).x)
		c.set("aim_power", (found["aim"] as Vector2).y)
	await _snap(out + "/18-shot-chips.png", 10)
	v.call("fire", c.get("aim_angle"), c.get("aim_power"))
	await _until(func() -> bool: return float(c.get("_flight_t")) > float((c.get("_flight") as PackedVector2Array).size() + 12))
	await _snap_frozen(c, out + "/19-splitter.png", 4)
	DirAccess.remove_absolute(out + "/tmp.png")

	_main.call("show_settings")
	await _snap(out + "/11-settings.png")
	var sv: Node = root.get_node("/root/Save")
	sv.data["gold"] = 260
	sv.data["gear"] = {"ball": 3, "boulder": 2, "keep": 2}
	_main.call("show_armory")
	await _scroll(800)
	await _snap(out + "/20-armory.png")
	for i: int in 63:
		sv.data["stars"][str(i)] = 1
	sv.data["loadout"] = [ShotKind.HOMING, ShotKind.DRILL, ShotKind.REPAIR]
	_main.call("show_armory")
	await _scroll(640)
	await _snap(out + "/21-loadout.png")
	_main.call("start_game", 63)
	await _snap(out + "/22-new-shot-chips.png", 40)
	sv.data["gold"] = 640
	sv.data["tanks"] = [TankKind.FIELD, TankKind.MORTAR, TankKind.RAIL, TankKind.ROCKET]
	sv.data["tank"] = TankKind.ROCKET
	_main.call("show_armory")
	await _snap(out + "/23-tanks.png")
	sv.data["tank"] = TankKind.MORTAR
	_main.call("start_game", 63)
	await _snap(out + "/24-mortar-tank.png", 40)
	sv.data["tank"] = TankKind.FIELD
	sv.data["daily_won"] = -1
	sv.data["task_day"] = -1
	_main.call("show_daily")
	await _snap(out + "/25-daily.png")
	sv.call("finish_daily", SiegeDaily.today(), true, 2, 1, [0, 1, 2, 1, 3])
	_main.call("show_daily")
	await _snap(out + "/29-daily-result.png")
	var dscroll: Node = _main.find_children("*", "ScrollContainer", true, false)[0]
	(dscroll as ScrollContainer).scroll_vertical = 2000
	await _snap(out + "/26-daily-chests.png")
	_main.call("show_title")
	await _snap(out + "/30-title-run.png")
	sv.data["run"] = {"seed": 7, "round": 4, "boons": {"ball": 2, "steady": 1}, "offer": ["calm", "taller", "sapper"]}
	sv.data["run_best"] = 6
	_main.call("show_run")
	await _snap(out + "/31-siege-run.png")
	sv.data["losses"] = {"22": 2}
	_main.call("start_game", 22)
	v = _view()
	(v.get("game") as SiegeGame).state = SiegeGame.State.LOST
	v.call("_check_end")
	await _snap(out + "/32-help.png", 90)
	_main.call("start_game", 19)
	await _snap(out + "/27-boss-wall.png", 40)
	_main.call("start_game", 39)
	await _snap(out + "/28-boss-barge.png", 40)
	quit()


## Scrolls the open menu down.
func _scroll(to: int) -> void:
	await process_frame
	await process_frame
	(_main.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = to


## A shot from `side` that flies straight at block `index` of the other tower.
func _shot_at(g: SiegeGame, side: int, index: int) -> SiegeShot:
	var target: SiegeTower = g.towers[g.other(side)]
	var s: SiegeShot = g.plan_shot(side, 45.0, 0.5)
	s.hit = SiegeShot.Hit.BLOCK
	s.index = index
	s.end = target.block_rect(index).get_center()
	var from: Vector2 = g.towers[side].cannon_pos()
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 61:
		var k: float = float(i) / 60.0
		pts.append(from.lerp(s.end, k) + Vector2(0.0, 4.0 * k * (1.0 - k)))
	s.points = pts
	return s


func _until(done: Callable, frames: int = 600) -> void:
	for i: int in frames:
		if done.call():
			return
		await process_frame


## Waits a few frames, stops the field's animation and saves a screenshot.
func _snap_frozen(c: Node, path: String, frames: int) -> void:
	for i: int in frames:
		await process_frame
	c.set("freeze", true)
	await _snap(path, 2)
	c.set("freeze", false)
