class_name Sound
extends Node
## Small synthesised blips, so the project needs no sound files yet.

const RATE := 22050

var on := false
var _cache := {}


func beep(hertz: float, seconds: float) -> void:
	if not on:
		return
	var key := "%s/%s" % [hertz, seconds]
	if not _cache.has(key):
		_cache[key] = _tone(hertz, seconds)
	var p := AudioStreamPlayer.new()
	p.stream = _cache[key]
	p.volume_db = -12.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


## A rush of air as the rift opens, then three notes that belong to the world she lands in.
## world counts as in Worlds.ALL: sky, frost, garden, marsh, cave.
func shift(world: int) -> void:
	if not on:
		return
	var p := AudioStreamPlayer.new()
	p.stream = _shift_sound(world)
	p.volume_db = -8.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


## Makes the five shift sounds ahead of time, one per frame, so the first shift does not stutter.
func warm_up() -> void:
	for world in SHIFTS.size():
		_shift_sound(world)
		await get_tree().process_frame


## notes in hertz; ring: how long they last in seconds; over: a second tone at this many times the pitch, and how loud;
## wobble: how far the pitch swings; low: how dull the rush of air is, from 0 (dull) to 1 (hissing)
const SHIFTS: Array[Dictionary] = [
	{ notes = [659.3, 880.0, 1318.5], ring = 0.45, over = 2.0,  loud = 0.25, wobble = 0.0,  low = 0.35 },   # airy bells
	{ notes = [1174.7, 1568.0, 987.8], ring = 0.35, over = 2.76, loud = 0.45, wobble = 0.0, low = 0.6 },    # glass
	{ notes = [392.0, 493.9, 587.3],  ring = 0.28, over = 3.0,  loud = 0.3,  wobble = 0.0,  low = 0.2 },    # warm wood
	{ notes = [220.0, 261.6, 207.7],  ring = 0.4,  over = 1.5,  loud = 0.35, wobble = 0.05, low = 0.1 },    # a bubbling bog
	{ notes = [130.8, 98.0, 65.4],    ring = 0.6,  over = 2.0,  loud = 0.5,  wobble = 0.0,  low = 0.05 },   # deep stone
]

func _shift_sound(world: int) -> AudioStreamWAV:
	var key := "shift%d" % world
	if _cache.has(key):
		return _cache[key]
	var how := SHIFTS[world]
	var count := int(RATE * 0.95)
	var data := PackedByteArray()
	data.resize(count * 2)
	var chance := RandomNumberGenerator.new()
	chance.seed = world
	var air := 0.0
	for i in count:
		var t := float(i) / RATE
		var v := 0.0
		if t < 0.4:   # swells as the rift opens, then dies away
			air = lerpf(air, chance.randf_range(-1, 1), how.low)
			v = air * (0.9 / sqrt(how.low)) * (0.4 * t / 0.05 if t < 0.05 else 0.4 * pow(1.0 - (t - 0.05) / 0.35, 2))
		for n in 3:
			var s := t - 0.03 - n * 0.075
			if s > 0.0:
				var turn: float = s * how.notes[n] + how.wobble * how.notes[n] / 60.0 * sin(s * 56.0)
				v += 0.3 * minf(s * 250.0, 1.0) * exp(-s * 4.6 / how.ring) * (sin(turn * TAU) + how.loud * sin(turn * how.over * TAU))
		v *= minf((0.95 - t) * 20.0, 1.0)
		data.encode_s16(i * 2, int(tanh(v) * 30000.0))
	_cache[key] = _wave(data)
	return _cache[key]


func _tone(hertz: float, seconds: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count := int(RATE * seconds)
	data.resize(count * 2)
	for i in count:
		var wave := absf(fposmod(i * hertz / RATE, 1.0) * 4.0 - 2.0) - 1.0
		data.encode_s16(i * 2, int(wave * 30000.0 * pow(0.01, float(i) / count)))
	return _wave(data)


func _wave(data: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s
