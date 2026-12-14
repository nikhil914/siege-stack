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
}
const HAPTIC_MS: int = 25
const TICK_MS: int = 12
## Haptic patterns as on, off, on... milliseconds.
const PATTERNS: Dictionary = {
	"tick": [12],
	"invalid": [14, 70, 14],
	"hit": [35],
	"win": [30, 80, 30, 80, 70],
	"lose": [90],
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	for key: String in TONES:
		var t: Array = TONES[key]
		_streams[key] = _make_tone(float(t[0]), float(t[1]), float(t[2]), float(t[3]), float(t[4]))
	for i: int in PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)


func play(name: String) -> void:
	if not Save.sound_on() or not _streams.has(name):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = randf_range(0.96, 1.04) if name in ["fire", "place", "crack"] else 1.0
	p.play()


func buzz(ms: int = HAPTIC_MS) -> void:
	if Save.haptics_on():
		Input.vibrate_handheld(ms)


func pattern(name: String) -> void:
	if not Save.haptics_on() or not PATTERNS.has(name):
		return
	var steps: Array = PATTERNS[name]
	for i: int in steps.size():
		var ms: int = int(steps[i])
		if i % 2 == 0:
			Input.vibrate_handheld(ms)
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
