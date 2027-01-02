extends Node
## Music: a calm loop for the menus and a battle loop, with a tense layer over it in sudden death.
## It keeps quiet when it is switched off, when the app is in the background, and when the player
## already has their own music on.

const LOOPS: Array[String] = ["calm", "battle", "tension"]
const VOLUME_DB: float = -13.0
const SILENT_DB: float = -60.0
const FADE: float = 0.8
## A falling crown pushes the music down by this much, for this long.
const DUCK_DB: float = -8.0
const DUCK_S: float = 1.4

var scene: String = ""
var streams: Dictionary = {}
## Nobody hears a run without a display, and the engine reports a loop still playing at exit as a leak.
var audible: bool = DisplayServer.get_name() != "headless"
var _calm: AudioStreamPlayer
var _battle: AudioStreamPlayer
var _layers: AudioStreamSynchronized
var _away: bool = false
## The player's own music was on when this last looked.
var _yields: bool = false
var _fade: Tween
var _duck: Tween
var _duck_db: float = 0.0
var _tense: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Loaded here, not preloaded, so a fresh checkout can import the files first.
	for id: String in LOOPS:
		var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % id)
		s.loop = true
		streams[id] = s
	_layers = AudioStreamSynchronized.new()
	_layers.stream_count = 2
	_layers.set_sync_stream(0, streams["battle"])
	_layers.set_sync_stream(1, streams["tension"])
	_layers.set_sync_stream_volume(1, SILENT_DB)
	_calm = _player(streams["calm"])
	_battle = _player(_layers)
	_yields = others_playing()


func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = SILENT_DB
	add_child(p)
	return p


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_away = true
		refresh()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_away = false
		_yields = others_playing()
		refresh()


## "calm" or "battle". Asking for the one already on changes nothing.
func play(name: String) -> void:
	if name == scene:
		return
	scene = name
	set_tense(false)
	refresh()


## True when music should be heard now.
func wanted() -> bool:
	return audible and Save.music_on() and not _away and not _yields and scene != ""


## Starts, stops or swaps the loops to fit the settings and the scene.
func refresh() -> void:
	if _calm == null:
		return
	if _fade != null:
		_fade.kill()
	if not wanted():
		for p: AudioStreamPlayer in [_calm, _battle]:
			p.stop()
			p.volume_db = SILENT_DB
		return
	var on: AudioStreamPlayer = _battle if scene == "battle" else _calm
	var off: AudioStreamPlayer = _calm if on == _battle else _battle
	if not on.playing:
		on.play()
	_fade = create_tween().set_parallel()
	_fade.tween_property(on, "volume_db", VOLUME_DB + _duck_db, FADE).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_fade.tween_property(off, "volume_db", SILENT_DB, FADE).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_fade.chain().tween_callback(off.stop)


## Brings in the tense layer for sudden death, or takes it away.
func set_tense(on: bool) -> void:
	if on == _tense or _layers == null:
		return
	_tense = on
	_layers.set_sync_stream_volume(1, 0.0 if on else SILENT_DB)


func is_tense() -> bool:
	return _tense


## Steps back for a big sound, then returns.
func duck() -> void:
	if not wanted():
		return
	if _duck != null:
		_duck.kill()
	_duck = create_tween()
	_duck.tween_method(_set_duck, _duck_db, DUCK_DB, 0.06)
	_duck.tween_interval(DUCK_S)
	_duck.tween_method(_set_duck, DUCK_DB, 0.0, 0.7)


func _set_duck(db: float) -> void:
	_duck_db = db
	if _fade != null and _fade.is_running():
		return
	var on: AudioStreamPlayer = _battle if scene == "battle" else _calm
	on.volume_db = VOLUME_DB + db


## Whether another app is playing music. Only Android can tell.
static func others_playing() -> bool:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return false
	var activity: Variant = Engine.get_singleton("AndroidRuntime").call("getActivity")
	if activity == null:
		return false
	var audio: Variant = activity.getSystemService("audio")
	var busy: bool = audio != null and bool(audio.isMusicActive())
	return busy and JavaClassWrapper.get_exception() == null
