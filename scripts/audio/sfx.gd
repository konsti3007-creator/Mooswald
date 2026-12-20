extends Node
## Self-synthesised sounds (no third-party audio). Short action sounds are
## generated once at startup as 16-bit mono samples and played through a
## small pool of positional players on the "SFX" bus.

const RATE := 22050
var streams: Dictionary = {}
var pool: Array[AudioStreamPlayer2D] = []
var next := 0
var last_played: Dictionary = {}

func _ready() -> void:
	streams.chop = _make(0.22, func(t, n): return (_noise_burst(t, n, 0.035) * 0.7 + sin(TAU * 150.0 * t) * exp(-t * 30.0) * 0.8))
	streams.pick = _make(0.28, func(t, n): return (sin(TAU * 1850.0 * t) * 0.45 + sin(TAU * 2770.0 * t) * 0.3) * exp(-t * 26.0) + _noise_burst(t, n, 0.012) * 0.5)
	streams.fall = _make(0.9, func(t, n): return n.randf_range(-1, 1) * 0.35 * exp(-t * 3.0) * (1.0 - exp(-t * 20.0)) + sin(TAU * 70.0 * t) * exp(-maxf(t - 0.55, 0.0) * 12.0) * (0.7 if t > 0.55 else 0.0))
	streams.swish = _make(0.25, func(t, n): return n.randf_range(-1, 1) * 0.4 * sin(PI * t / 0.25))
	streams.rustle = _make(0.3, func(t, n): return n.randf_range(-1, 1) * 0.22 * sin(PI * t / 0.3) * (0.6 + 0.4 * sin(TAU * 23.0 * t)))
	streams.splash = _make(0.35, func(t, n): return n.randf_range(-1, 1) * 0.25 * exp(-t * 8.0) + sin(TAU * (600.0 + 900.0 * t) * t) * 0.08 * exp(-t * 10.0))
	streams.thunder = _make(2.6, func(t, n): return (sin(TAU * 46.0 * t) * 0.5 + sin(TAU * 61.0 * t + sin(t * 9.0)) * 0.35 + n.randf_range(-1, 1) * 0.16) * (1.0 - exp(-t * 5.0)) * exp(-t * 1.5) * (0.75 + 0.25 * sin(t * 13.0)))
	streams.lift = _make(0.16, func(t, n): return sin(TAU * 220.0 * t) * 0.3 * exp(-t * 18.0))
	streams.drop = _make(0.2, func(t, n): return (sin(TAU * 110.0 * t) * 0.7 + n.randf_range(-1, 1) * 0.2) * exp(-t * 22.0))
	streams.done = _make(0.55, func(t, n): return (sin(TAU * 784.0 * t) * exp(-t * 7.0) + (sin(TAU * 1047.0 * t) * exp(-(t - 0.12) * 7.0) if t > 0.12 else 0.0)) * 0.22)
	streams.work_stroke = _make(0.22, func(t, n): return n.randf_range(-1, 1) * 0.25 * sin(PI * t / 0.22) * (0.5 + 0.5 * sin(TAU * 90.0 * t)))
	streams.work_press = _make(0.14, func(t, n): return sin(TAU * 90.0 * t) * 0.4 * exp(-t * 25.0))
	streams.work_bubble = _make(0.12, func(t, n): return sin(TAU * (500.0 + 900.0 * t) * t) * 0.2 * exp(-t * 20.0))
	streams.work_stir = streams.work_bubble
	streams.mini_hit = _make(0.3, func(t, _n): return (sin(TAU * 880.0 * t) * exp(-t * 14.0) + (sin(TAU * 1175.0 * t) * exp(-(t - 0.07) * 14.0) if t > 0.07 else 0.0)) * 0.25)
	streams.mini_miss = _make(0.25, func(t, _n): return sin(TAU * (190.0 - 160.0 * t) * t) * 0.45 * exp(-t * 14.0))
	streams.mini_done = _make(0.8, func(t, _n): return (sin(TAU * 587.0 * t) * exp(-t * 7.0) + (sin(TAU * 784.0 * t) * exp(-(t - 0.12) * 7.0) if t > 0.12 else 0.0) + (sin(TAU * 1175.0 * t) * exp(-(t - 0.24) * 6.0) if t > 0.24 else 0.0)) * 0.2)
	for i in range(10):
		var player := AudioStreamPlayer2D.new()
		player.bus = "SFX"
		player.max_distance = 1400.0
		player.attenuation = 1.4
		add_child(player)
		pool.append(player)

func _noise_burst(t: float, n: RandomNumberGenerator, length: float) -> float:
	return n.randf_range(-1, 1) * exp(-t / length)

func _make(seconds: float, fn: Callable) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.stereo = false
	var count := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 4711
	for i in range(count):
		var t := float(i) / RATE
		var value: float = fn.call(t, noise)
		# Tiny fade in/out avoids clicks.
		value *= minf(1.0, i / 40.0) * minf(1.0, (count - i) / 80.0)
		bytes.encode_s16(i * 2, int(clampf(value, -1, 1) * 32767))
	wave.data = bytes
	return wave

func play(kind: String, at: Vector2, speed: float) -> void:
	if not streams.has(kind): return
	# Avoid machine-gun repetition at high game speed.
	var now := Time.get_ticks_msec()
	if now - int(last_played.get(kind, 0)) < 70: return
	last_played[kind] = now
	var player := pool[next]
	next = (next + 1) % pool.size()
	player.stream = streams[kind]
	player.global_position = at
	player.pitch_scale = randf_range(0.92, 1.08) * (1.0 if speed <= 1.0 else 1.06)
	player.volume_db = -4.0
	player.play()

## Calm forest ambience: wind noise and a few soft bird chirps (12 s loop).
static func ambience() -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.stereo = false
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = RATE * 12
	var bytes := PackedByteArray()
	bytes.resize(wave.loop_end * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 5319
	var smooth := 0.0
	for i in range(wave.loop_end):
		var t := float(i) / RATE
		smooth = smooth * 0.96 + noise.randf_range(-1, 1) * 0.04
		var value := smooth * 0.16 * (0.8 + 0.2 * sin(TAU * t / 12.0))
		for start in [1.2, 3.7, 6.3, 8.8]:
			var since: float = t - start
			if since >= 0 and since < 0.5:
				var envelope := sin(since * PI / 0.5) * sin(since * 34) * 0.08
				value += sin(TAU * (2200 * since + 500 * since * since)) * envelope
		bytes.encode_s16(i * 2, int(clampf(value, -1, 1) * 32767))
	wave.data = bytes
	return wave

## Steady rain on leaves (4 s loop); the end is blended into the start.
static func rainfall() -> AudioStreamWAV:
	var count := RATE * 4
	var lap := RATE / 4
	var noise := RandomNumberGenerator.new()
	noise.seed = 2207
	var tone := PackedFloat32Array()
	tone.resize(count + lap)
	var low := 0.0
	var drop := 0.0
	for i in range(count + lap):
		var hiss := noise.randf_range(-1, 1)
		low = low * 0.7 + hiss * 0.3
		drop = drop * 0.97 + (noise.randf() if noise.randf() < 0.004 else 0.0)
		tone[i] = low * 0.2 + hiss * drop * 0.2
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var value := tone[i] if i >= lap else lerpf(tone[count + i], tone[i], float(i) / lap)
		bytes.encode_s16(i * 2, int(clampf(value, -1, 1) * 32767))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = count
	wave.data = bytes
	return wave

# ------------------------------------------------------------------ music

const MUSIC_RATE := 16000
const STEP := 0.5  # seconds per eighth note
const BAR := 8  # eighth notes
## Plucked accompaniment, one row per bar: bass and four harp notes (MIDI).
const CHORDS := {
	"G": [43, 55, 62, 67, 71], "Em": [40, 52, 59, 64, 67],
	"C": [48, 55, 60, 64, 67], "D": [38, 57, 62, 64, 69],
}
const BARS := ["G", "Em", "C", "D", "G", "Em", "C", "G", "Em", "C", "G", "D", "G", "Em", "C", "D"]
const HARP := [1, 2, 3, 4, 3, 2]  # chord note per eighth; the bar ends with a rest
## Own pentatonic melody (G A B D E) for the wooden flute:
## start in eighths, MIDI pitch, length in eighths.
const MELODY := [
	[0, 71, 3], [3, 74, 1], [4, 76, 3], [8, 74, 2], [10, 71, 2], [12, 67, 3],
	[16, 67, 2], [18, 69, 2], [20, 76, 3], [24, 74, 3], [27, 71, 1], [28, 69, 3],
	[32, 71, 3], [35, 74, 1], [36, 76, 3], [40, 74, 2], [42, 71, 2], [44, 67, 3],
	[48, 69, 2], [50, 71, 1], [51, 69, 1], [52, 64, 3], [56, 67, 6],
	[64, 76, 2], [66, 79, 2], [68, 76, 3], [72, 74, 1], [73, 76, 1], [74, 79, 4],
	[80, 74, 3], [83, 71, 1], [84, 74, 3], [88, 69, 6],
	[96, 71, 3], [99, 74, 1], [100, 76, 3], [104, 79, 2], [106, 76, 2], [108, 74, 3],
	[112, 71, 2], [114, 69, 2], [116, 67, 3], [120, 69, 5],
]

## Calm background music: harp and wooden flute, 64 s loop. Takes a moment,
## so the game calls it on a worker thread. Notes that ring past the end
## continue at the beginning, which makes the loop seamless.
static func music() -> AudioStreamWAV:
	var step := int(STEP * MUSIC_RATE)
	var mix := PackedFloat32Array()
	mix.resize(BARS.size() * BAR * step)
	var plucked := {}  # MIDI pitch -> samples
	for bar in range(BARS.size()):
		var chord: Array = CHORDS[BARS[bar]]
		for pitch in chord:
			if not plucked.has(pitch): plucked[pitch] = _pluck(pitch)
		_add(mix, plucked[chord[0]], bar * BAR * step, 0.5)
		for i in range(HARP.size()):
			_add(mix, plucked[chord[HARP[i]]], (bar * BAR + i) * step, 0.34 if i % 2 == 0 else 0.24)
	for note in MELODY: _add(mix, _flute(note[1], note[2] * STEP), note[0] * step, 0.3)
	var peak := 0.001
	for value in mix: peak = maxf(peak, absf(value))
	var bytes := PackedByteArray()
	bytes.resize(mix.size() * 2)
	for i in range(mix.size()): bytes.encode_s16(i * 2, int(mix[i] / peak * 0.5 * 32767))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = MUSIC_RATE
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = mix.size()
	wave.data = bytes
	return wave

static func _add(mix: PackedFloat32Array, tone: PackedFloat32Array, start: int, gain: float) -> void:
	var count := mix.size()
	for i in range(tone.size()): mix[(start + i) % count] += tone[i] * gain

static func _pluck(pitch: int) -> PackedFloat32Array:
	var w := TAU * 440.0 * pow(2.0, (pitch - 69) / 12.0)
	var tone := PackedFloat32Array()
	tone.resize(int(2.5 * MUSIC_RATE))
	for i in range(tone.size()):
		var t := float(i) / MUSIC_RATE
		var ring := exp(-t * 2.2)
		tone[i] = (sin(w * t) * ring + sin(2.0 * w * t) * 0.3 * ring * ring + sin(3.0 * w * t) * 0.12 * ring * ring * ring) * minf(1.0, t / 0.006) * minf(1.0, (2.5 - t) / 0.3)
	return tone

static func _flute(pitch: int, seconds: float) -> PackedFloat32Array:
	var w := TAU * 440.0 * pow(2.0, (pitch - 69) / 12.0)
	var tone := PackedFloat32Array()
	tone.resize(int((seconds + 0.15) * MUSIC_RATE))
	for i in range(tone.size()):
		var t := float(i) / MUSIC_RATE
		# Soft breath-like start and end, vibrato grows on long notes.
		var envelope := smoothstep(0.0, 0.09, t) * smoothstep(0.0, 0.25, seconds + 0.15 - t)
		var phase := w * t + 0.35 * minf(t, 1.0) * sin(TAU * 4.6 * t)
		tone[i] = (sin(phase) + 0.14 * sin(2.0 * phase) + 0.06 * sin(3.0 * phase)) * envelope
	return tone
