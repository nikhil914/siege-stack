extends Node
## Short synthesised sounds and haptic patterns. Both respect the saved settings.

const MIX_RATE: int = 22050
const VOLUME_DB: float = -10.0
const PLAYERS: int = 8
## name: [start Hz, end Hz, seconds, noise 0..1, second note Hz or 0]
const TONES: Dictionary = {
	"tap": [760.0, 680.0, 0.04, 0.0, 0.0],
	"good": [520.0, 880.0, 0.12, 0.0, 0.0],
	"bad": [220.0, 140.0, 0.18, 0.1, 0.0],
	"invalid": [300.0, 240.0, 0.09, 0.15, 260.0],
	"fire": [180.0, 60.0, 0.32, 0.65, 0.0],
	"place": [150.0, 90.0, 0.14, 0.35, 0.0],
	"crack": [900.0, 300.0, 0.16, 0.8, 0.0],
	"topple": [240.0, 50.0, 0.6, 0.55, 0.0],
	"turn": [660.0, 660.0, 0.09, 0.0, 990.0],
	"win": [440.0, 1320.0, 0.55, 0.0, 0.0],
	"lose": [330.0, 110.0, 0.55, 0.05, 0.0],
	"coin": [990.0, 1480.0, 0.08, 0.0, 0.0],
	"fire_boulder": [120.0, 40.0, 0.4, 0.7, 0.0],
	"fire_kite": [520.0, 900.0, 0.3, 0.75, 0.0],
	"blip": [430.0, 470.0, 0.05, 0.0, 0.0],
}
## Struck sounds: name: [[partial Hz, ...], ring seconds, thud Hz, noise 0..1, noise seconds, length].
## Partials ring out together, the thud is a falling low sine, the noise is a short gritty burst.
const STRIKES: Dictionary = {
	"hit_wood": [[210.0, 470.0, 980.0], 0.07, 120.0, 0.35, 0.05, 0.22],
	"hit_stone": [[160.0, 330.0], 0.05, 90.0, 0.6, 0.09, 0.28],
	"hit_iron": [[520.0, 1243.0, 1871.0, 2690.0], 0.35, 140.0, 0.15, 0.03, 0.6],
	"hit_lead": [[260.0, 610.0, 990.0], 0.22, 70.0, 0.2, 0.04, 0.5],
	"hit_crown": [[1320.0, 1980.0, 2640.0, 3960.0], 0.5, 0.0, 0.05, 0.02, 0.8],
	"hit_keep": [[140.0, 300.0], 0.05, 70.0, 0.55, 0.1, 0.3],
	"ground": [[90.0], 0.04, 60.0, 0.5, 0.12, 0.3],
	"break_wood": [[300.0, 720.0], 0.04, 110.0, 0.85, 0.25, 0.45],
	"break_stone": [[120.0], 0.06, 60.0, 0.9, 0.4, 0.6],
	"break_metal": [[700.0, 1650.0, 2300.0], 0.2, 120.0, 0.5, 0.15, 0.5],
	"boom": [[55.0, 80.0], 0.3, 45.0, 0.95, 0.5, 0.9],
	"split": [[880.0, 1320.0], 0.06, 0.0, 0.4, 0.04, 0.16],
	"crown_down": [[1046.0, 1568.0, 2093.0, 784.0], 0.9, 0.0, 0.0, 0.0, 1.2],
}
## Shot launches by ShotKind, falling back to "fire".
const FIRE_SOUNDS: Array[String] = ["fire", "fire_boulder", "fire", "fire_kite", "fire"]
## Impact sound per block kind (SiegeBalance.blocks index): wood, stone, iron, beam, lead.
const BLOCK_HITS: Array[String] = ["hit_wood", "hit_stone", "hit_iron", "hit_wood", "hit_lead"]
const BLOCK_BREAKS: Array[String] = ["break_wood", "break_stone", "break_metal", "break_wood", "break_metal"]
## Gap between the blips of one line of crew chatter, and how many blips at most.
const BLIP_GAP: float = 0.075
const MAX_BLIPS: int = 5
const TICK_MS: int = 12
const PATTERN_STRENGTH: float = 0.8
## Fallen weight at which a collapse sounds its biggest.
const FALL_FULL: float = 12.0
## Single touches: [milliseconds, strength 0..1]. A tick for a place or a detent, a thud for a hit
## dealt or taken, a heavy one for a falling tower. Phones without strength control use the time.
const TOUCHES: Dictionary = {
	"tick": [TICK_MS, 0.35],
	"thud": [32, 0.7],
	"heavy": [70, 1.0],
}
## Shortest time from one vibration to the next, in milliseconds.
const TOUCH_GAP: int = 80
## Haptic patterns as on, off, on... milliseconds.
const PATTERNS: Dictionary = {
	"invalid": [14, 70, 14],
	"win": [30, 80, 30, 80, 70],
	"lose": [90],
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _touch_at: int = -TOUCH_GAP
var _touch_strength: float = 0.0
## A stronger touch waiting for the gap to pass: [milliseconds, strength], or empty.
var _waiting: Array = []
## Vibrations asked of the phone so far, for tests.
var touches_sent: int = 0


func _ready() -> void:
	for key: String in TONES:
		var t: Array = TONES[key]
		_streams[key] = _make_tone(float(t[0]), float(t[1]), float(t[2]), float(t[3]), float(t[4]))
	for key: String in STRIKES:
		var st: Array = STRIKES[key]
		_streams[key] = make_strike(st[0], float(st[1]), float(st[2]), float(st[3]), float(st[4]), float(st[5]))
	for i: int in PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)


## Plays a sound. `louder` adds decibels for the big moments; `pitch` overrides the pitch.
func play(name: String, louder: float = 0.0, pitch: float = 0.0) -> void:
	if not Save.sound_on() or not _streams.has(name):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.volume_db = VOLUME_DB + louder
	if pitch > 0.0:
		p.pitch_scale = pitch
	elif name.begins_with("hit_") or name.begins_with("break_") or name in ["fire", "place", "crack", "fire_boulder", "fire_kite"]:
		p.pitch_scale = randf_range(0.94, 1.06)
	else:
		p.pitch_scale = 1.0
	p.play()


## The impact sound for a block of this kind, by its index in SiegeBalance.blocks; -1 for the crown.
static func block_hit(kind: int) -> String:
	if kind < 0:
		return "hit_crown"
	return BLOCK_HITS[clampi(kind, 0, BLOCK_HITS.size() - 1)]


static func block_break(kind: int) -> String:
	if kind < 0:
		return "hit_crown"
	return BLOCK_BREAKS[clampi(kind, 0, BLOCK_BREAKS.size() - 1)]


static func fire_sound(shot: int) -> String:
	return FIRE_SOUNDS[clampi(shot, 0, FIRE_SOUNDS.size() - 1)]


## A line of crew chatter: a few short blips around a voice pitch, one per word or so.
func chatter(voice: float, line: String) -> void:
	if not Save.sound_on():
		return
	var count: int = clampi(line.split(" ", false).size() + 1, 2, MAX_BLIPS)
	for i: int in count:
		play("blip", -4.0, voice * randf_range(0.88, 1.14))
		await get_tree().create_timer(BLIP_GAP + randf() * 0.03).timeout


## How a falling tower sounds by the weight that fell: [louder in decibels, pitch].
static func fall(weight: float) -> Vector2:
	var k: float = clampf(weight / FALL_FULL, 0.0, 1.0)
	return Vector2(lerpf(-2.0, 5.0, k), lerpf(1.2, 0.75, k))


## One touch from TOUCHES.
func touch(name: String) -> void:
	if Save.haptics_on() and TOUCHES.has(name):
		_vibrate(int(TOUCHES[name][0]), float(TOUCHES[name][1]))


## Keeps vibrations TOUCH_GAP apart. Inside the gap a weaker one is dropped and a stronger one waits.
func _vibrate(ms: int, strength: float) -> void:
	var since: int = Time.get_ticks_msec() - _touch_at
	if since >= TOUCH_GAP:
		_touch_at = Time.get_ticks_msec()
		_touch_strength = strength
		touches_sent += 1
		Input.vibrate_handheld(ms, strength)
		return
	if strength <= _touch_strength or (not _waiting.is_empty() and strength <= float(_waiting[1])):
		return
	var idle: bool = _waiting.is_empty()
	_waiting = [ms, strength]
	if idle:
		await get_tree().create_timer(float(TOUCH_GAP - since + 5) / 1000.0).timeout
		var w: Array = _waiting
		_waiting = []
		if Save.haptics_on():
			_vibrate(int(w[0]), float(w[1]))


func pattern(name: String) -> void:
	if not Save.haptics_on() or not PATTERNS.has(name):
		return
	var steps: Array = PATTERNS[name]
	for i: int in steps.size():
		var ms: int = int(steps[i])
		if i % 2 == 0:
			_vibrate(ms, PATTERN_STRENGTH)
		if i + 1 < steps.size():
			await get_tree().create_timer(float(ms) / 1000.0).timeout


func has_sound(name: String) -> bool:
	return _streams.has(name)


func _make_tone(from_hz: float, to_hz: float, seconds: float, noise: float, second_hz: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * seconds)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	var phase2: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(from_hz * 13.0 + seconds * 1000.0)
	var low: float = 0.0
	for i: int in count:
		var k: float = float(i) / float(count)
		var hz: float = lerpf(from_hz, to_hz, k)
		phase += TAU * hz / MIX_RATE
		var env: float = minf(1.0, k * 60.0) * pow(1.0 - k, 1.6)
		var tone: float = sin(phase) * 0.7 + signf(sin(phase)) * 0.12
		if second_hz > 0.0 and k > 0.45:
			phase2 += TAU * second_hz / MIX_RATE
			tone = sin(phase2) * 0.7
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.25)
		var s: float = (tone * (1.0 - noise) + low * noise * 1.6) * env
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = bytes
	return wav


## Additive struck sound: partials that ring out over `ring` seconds, a falling thud at `thud_hz`
## (0 for none) and a noise burst that dies away over `noise_s`.
static func make_strike(partials: Array, ring: float, thud_hz: float, noise: float, noise_s: float, seconds: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * seconds)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(seconds * 1000.0 + ring * 7919.0 + float(partials.size()) * 31.0)
	var low: float = 0.0
	var thud_phase: float = 0.0
	var tone_share: float = 1.0 - noise
	for i: int in count:
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = minf(1.0, t * 800.0)
		var tail: float = 1.0 - float(i) / float(count)
		var tone: float = 0.0
		for n: int in partials.size():
			# Higher partials die away faster, as on a struck bar.
			var decay: float = ring / (1.0 + 0.6 * float(n))
			tone += sin(TAU * float(partials[n]) * t) * exp(-t / maxf(decay, 0.001)) / (1.0 + 0.5 * float(n))
		tone /= maxf(1.0, float(partials.size()) * 0.6)
		var thud: float = 0.0
		if thud_hz > 0.0:
			thud_phase += TAU * thud_hz * (1.0 - 0.5 * minf(t / 0.15, 1.0)) / MIX_RATE
			thud = sin(thud_phase) * exp(-t / 0.08)
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.35)
		var grit: float = low * exp(-t / maxf(noise_s, 0.001)) * 1.6
		var s: float = (tone * tone_share + thud * 0.8 + grit * noise) * attack * minf(1.0, tail * 8.0)
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = bytes
	return wav
