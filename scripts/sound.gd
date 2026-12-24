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


func _tone(hertz: float, seconds: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count := int(RATE * seconds)
	data.resize(count * 2)
	for i in count:
		var wave := absf(fposmod(i * hertz / RATE, 1.0) * 4.0 - 2.0) - 1.0
		data.encode_s16(i * 2, int(wave * 30000.0 * pow(0.01, float(i) / count)))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s
