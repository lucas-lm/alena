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
const LOUD := { "step": -13.0, "bump": -10.0, "blocked": -9.0, "shift": -6.0, "look": -10.0, "tap": -11.0, "undo": -11.0, "done": -3.0, "lost": -5.0, "exit": -7.0 }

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
var world := -1            ## whose music plays, or would play with the music on
var _web: WebMusic         ## plays the music on the web, instead of _music
var _music: Array[AudioStreamPlayer] = []
var _fades: Array[Tween] = [null, null, null, null, null]
var _files := {}
var _last_step := 0


func _ready() -> void:
	if OS.has_feature("web"):
		_web = WebMusic.new()
		add_child(_web)
		return
	for stream in MUSIC:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_linear = 0.0
		add_child(p)
		_music.append(p)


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
		_web.fade(world, _loud(), seconds)
		return
	var at := 0.0
	for p in _music:           # wherever the song is now, this world goes on from there
		if p.playing:
			at = p.get_playback_position()
	for w in _music.size():
		var p := _music[w]
		if _fades[w]:
			_fades[w].kill()
		if w == world:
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


## The rift opens, and the world she lands in answers with three notes: rising on the way up, falling on the way down.
func shift(to: int, up: bool) -> void:
	var way := "up" if up else "down"
	if Trial.pick.sound > 0:      # PROTOTYPE
		_play("shift", "try_%s_%s" % [Trial.SOUNDS[Trial.pick.sound], way])
		return
	_play("shift", "shift_%s_%s" % [KINDS[to], way])


## PROTOTYPE: what is heard while she goes through the door, besides the music for the end of a stage.
func leave() -> void:
	match Trial.pick.exit:
		1: _play("exit", "try_door")
		2: _play("exit", "try_joy")
		3: _play("exit", "try_sparks")


## "blocked", "look", "tap", "undo", or "lost".
func say(what: String) -> void:
	_play(what, what)


## The end of a stage. The music makes room for it.
func done() -> void:
	_play("done", "done")
	if music_volume == 0 or world < 0:
		return
	if _web:
		_web.duck(world, _loud() * 0.3, _loud(), 2.0)
		return
	if _fades[world]:
		_fades[world].kill()
	_fades[world] = create_tween()
	_fades[world].tween_property(_music[world], "volume_linear", _loud() * 0.3, 0.15)
	_fades[world].tween_property(_music[world], "volume_linear", _loud(), 1.5).set_delay(2.0)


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
