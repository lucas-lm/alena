class_name Sound
extends Node
## The music and the sounds. tools/sound.py makes the files in audio/.
##
## There is one song, and every world plays it in its own way. All five have the same length and speed, so a shift only
## fades from one to the other, at the same place in the song. Worlds count as in Worlds.ALL: sky, frost, garden, marsh, cave.

const MUSIC: Array[AudioStream] = [preload("res://audio/sky.ogg"), preload("res://audio/frost.ogg"), preload("res://audio/garden.ogg"),
	preload("res://audio/marsh.ogg"), preload("res://audio/cave.ogg")]
const KINDS: Array[String] = ["sky", "frost", "garden", "marsh", "cave"]   ## in the names of the files
const MUSIC_LOUD := 0.7
const FADE := 1.3          ## seconds from one world to another
const LOUD := { "step": -13.0, "bump": -10.0, "blocked": -9.0, "shift": -6.0, "look": -10.0, "tap": -11.0, "undo": -11.0, "done": -3.0, "lost": -5.0 }

const STEPS := 10          ## of a volume; 0 is off, and the last one is as loud as it gets

var music_volume := 0:
	set(value):
		if value == music_volume:
			return
		var silent := music_volume == 0
		music_volume = value
		if music_volume > 0:
			_fade(0.4 if silent else 0.1)
		elif _web:
			_web.stop()
		else:
			for p in _music:
				p.stop()

var sound_volume := 0      ## of the steps, the shifts and everything else that is not music
var song := 0              ## PROTOTYPE: which of Trial.SONGS
var world := -1            ## whose music plays, or would play with the music on
var _web: WebMusic         ## plays the music on the web, instead of _music
var _music: Array[AudioStreamPlayer] = []
var _fades: Array[Tween] = []
var _files := {}
var _last_step := 0


func _ready() -> void:
	_fades.resize(streams().size())
	if OS.has_feature("web"):
		_web = WebMusic.new()
		add_child(_web)
		return
	for stream in streams():
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_linear = 0.0
		add_child(p)
		_music.append(p)


## PROTOTYPE: the music of every song, one after the other. The number of one of them is _now().
static func streams() -> Array[AudioStream]:
	var all := MUSIC.duplicate()
	for name: String in Trial.SONGS.slice(1):
		for kind in KINDS:
			all.append(load("res://audio/%s%s.ogg" % [name, kind]))
	return all


func _now() -> int:
	return song * MUSIC.size() + world


## PROTOTYPE: another song, from its beginning.
func turn_to(to: int) -> void:
	if to == song:
		return
	song = to
	for w in range(song * MUSIC.size(), (song + 1) * MUSIC.size()):
		if _web:
			_web.forget(w)
		else:
			_music[w].stop()
	if music_volume > 0:
		_fade(0.5)


## Goes over to the music of this world.
func music(to: int) -> void:
	if to == world:
		return
	world = to
	if music_volume > 0:
		_fade(FADE)


## Ears hear a small change better when it is quiet, so the steps are smaller there.
static func _part(volume: int) -> float:
	return pow(float(volume) / STEPS, 2.0)


func _loud() -> float:
	return MUSIC_LOUD * _part(music_volume)


func _fade(seconds: float) -> void:
	if world < 0:
		return
	if _web:
		_web.fade(_now(), _loud(), seconds)
		return
	var at := 0.0
	for w in range(song * MUSIC.size(), (song + 1) * MUSIC.size()):           # wherever the song is now, this world goes on from there
		var p := _music[w]
		if p.playing:
			at = p.get_playback_position()
	for w in _music.size():
		var p := _music[w]
		if _fades[w]:
			_fades[w].kill()
		if w == _now():
			if not p.playing:
				p.volume_linear = 0.0
				p.play(at)
			_fades[w] = create_tween()
			_fades[w].tween_property(p, "volume_linear", _loud(), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		elif p.playing:
			_fades[w] = create_tween()
			_fades[w].tween_property(p, "volume_linear", 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_fades[w].tween_callback(p.stop)


## Silent while the player is in another window. On the web, web_music.gd does this when nobody sees the page.
func pause(away: bool) -> void:
	for p in _music:
		p.stream_paused = away


## One foot on the ground of a world, or on the wood of a bridge.
func step(kind: String) -> void:
	_last_step = (_last_step + randi_range(1, 2)) % 3          # never the same one twice
	_play("step", "step_%s_%d" % [kind, _last_step + 1], randf_range(0.95, 1.06))


## She walks against something: the walls of a world, or "water".
func bump(kind: String) -> void:
	_play("bump", "bump_" + kind)


## The rift opens with a breath of air. It rises on the way up and falls on the way down.
func shift(up: bool) -> void:
	_play("shift", "shift_up" if up else "shift_down")


## "blocked", "look", "tap", "undo", or "lost".
func say(what: String) -> void:
	_play(what, what)


## The end of a stage. The music makes room for it.
func done() -> void:
	_play("done", "done")
	if music_volume == 0 or world < 0:
		return
	if _web:
		_web.duck(_now(), _loud() * 0.3, _loud(), 2.0)
		return
	var w := _now()
	if _fades[w]:
		_fades[w].kill()
	_fades[w] = create_tween()
	_fades[w].tween_property(_music[w], "volume_linear", _loud() * 0.3, 0.15)
	_fades[w].tween_property(_music[w], "volume_linear", _loud(), 1.5).set_delay(2.0)


func _play(what: String, file: String, pitch := 1.0) -> void:
	if sound_volume == 0:
		return
	var p := AudioStreamPlayer.new()
	p.stream = _file(file)
	p.volume_db = LOUD[what] + linear_to_db(_part(sound_volume))
	p.pitch_scale = pitch
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func _file(file: String) -> AudioStream:
	if not _files.has(file):
		_files[file] = load("res://audio/%s.wav" % file)
	return _files[file]
