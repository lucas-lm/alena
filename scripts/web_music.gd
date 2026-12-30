class_name WebMusic
extends Node
## Plays the music on the web, for sound.gd.
##
## The web export has no threads, so music that Godot mixes itself has gaps whenever the game is busy, such as while a map is
## painted. Godot can also give the browser a whole song, but unpacking that stops the game for a moment, in the middle of a shift.
## So here each frame unpacks a small piece, and the browser gets it a few seconds before it is due and keeps the time.

const AHEAD := 2.5         ## seconds that are ready at the browser
const PIECE := 0.2         ## seconds in a piece
const SOON := 0.08         ## how soon a world starts to play, in seconds
const PLAYER := """
window.alenaMusic = (function () {
	const context = new AudioContext({ sampleRate: RATE });
	const worlds = Array.from({ length: COUNT }, function () {
		const gain = context.createGain();
		gain.gain.value = 0;
		gain.connect(context.destination);
		return { gain: gain, pieces: new Set() };
	});
	let wanted = false;
	function wake() {      // a browser allows sound only after a tap or a key, and the page is silent while nobody sees it
		if (wanted && !document.hidden) { context.resume(); } else { context.suspend(); }
	}
	for (const what of ['pointerdown', 'pointerup', 'touchend', 'keydown']) {
		window.addEventListener(what, function () { if (context.state !== 'running') { wake(); } }, true);
	}
	document.addEventListener('visibilitychange', wake);
	return {
		want: function (on) { wanted = on; wake(); },
		now: function () { return context.currentTime; },
		put: function (world, text, at) {      // Godot can hand over text, but not bytes
			const letters = atob(text);
			const bytes = new Uint8Array(letters.length);
			for (let i = 0; i < bytes.length; i++) { bytes[i] = letters.charCodeAt(i); }
			const both = new Float32Array(bytes.buffer);
			const piece = context.createBuffer(2, both.length / 2, RATE);
			for (let side = 0; side < 2; side++) {
				const one = piece.getChannelData(side);
				for (let i = 0; i < one.length; i++) { one[i] = both[i * 2 + side]; }
			}
			const source = context.createBufferSource();
			const pieces = worlds[world].pieces;
			source.buffer = piece;
			source.connect(worlds[world].gain);
			source.onended = function () { pieces.delete(source); };
			pieces.add(source);
			source.start(at);
		},
		fade: function (world, loud, seconds, delay) {
			const volume = worlds[world].gain.gain;
			if (!delay) {
				const is = volume.value;
				volume.cancelScheduledValues(0);
				volume.setValueAtTime(is, context.currentTime);
			}
			volume.setTargetAtTime(loud, context.currentTime + delay, seconds / 3);
		},
		clear: function (world) {
			for (const source of worlds[world].pieces) { source.onended = null; source.stop(); }
			worlds[world].pieces.clear();
			worlds[world].gain.gain.cancelScheduledValues(0);
			worlds[world].gain.gain.value = 0;
		},
	};
})();
"""

var _browser: JavaScriptObject
var _rate := 44100
var _begin := -1                              ## when the song began. This and _ready_to count single samples on the clock of the browser
var _streams := Sound.streams()
var _songs: Array[AudioStreamPlayback] = []
var _ready_to: Array[int] = []                ## how far each world is unpacked, or -1 if it does not play
var _ends: Array[float] = []                  ## seconds until a world that fades is silent, or INF


func _ready() -> void:
	_rate = int(AudioServer.get_mix_rate())
	JavaScriptBridge.eval(PLAYER.replace("RATE", str(_rate)).replace("COUNT", str(_streams.size())), true)
	_browser = JavaScriptBridge.get_interface("alenaMusic")
	for stream in _streams:
		_songs.append(stream.instantiate_playback())
		_ready_to.append(-1)
		_ends.append(INF)


## Fades to this world, or to silence with loud = 0. All others fade out.
func fade(world: int, loud: float, seconds: float) -> void:
	if _browser == null:
		return
	_browser.want(true)
	for w in _songs.size():
		if w == world:
			if _ready_to[w] < 0:
				_ready_to[w] = 0           # _process() finds that this is in the past, and starts it
			_ends[w] = INF
			_browser.fade(w, loud, seconds, 0.0)
		elif _ready_to[w] >= 0 and _ends[w] == INF:
			_ends[w] = seconds * 2.0
			_browser.fade(w, 0.0, seconds * 1.2, 0.0)      # a little slower, or there is a dip in the middle


## Softer for some seconds, then back.
func duck(world: int, soft: float, loud: float, seconds: float) -> void:
	if _browser:
		_browser.fade(world, soft, 0.2, 0.0)
		_browser.fade(world, loud, 1.5, seconds)


func stop() -> void:
	if _browser == null:
		return
	for w in _songs.size():
		_end(w)
	_begin = -1
	_browser.want(false)


## PROTOTYPE: the next song starts from its beginning.
func forget(w: int) -> void:
	if _browser:
		_end(w)
		_begin = -1


func _end(w: int) -> void:
	if _ready_to[w] >= 0:
		_browser.clear(w)
		_songs[w].stop()
	_ready_to[w] = -1
	_ends[w] = INF


func _process(delta: float) -> void:
	if _browser == null or _ready_to.max() < 0:
		return
	var now := int(float(_browser.now()) * _rate)
	for w in _songs.size():
		_ends[w] -= delta
		if _ends[w] <= 0.0:
			_end(w)
		if _ready_to[w] < 0:
			continue
		var pieces := 1
		if _ready_to[w] <= now:             # new, or the game was away for longer than what was ready
			_ready_to[w] = now + int(SOON * _rate)
			if _begin < 0:
				_begin = _ready_to[w]
			_songs[w].start(fmod(float(_ready_to[w] - _begin) / _rate, _streams[w].get_length()))
			pieces = 2
		while pieces > 0 and _ready_to[w] < now + AHEAD * _rate:
			var sound := _songs[w].mix_audio(1.0, int(PIECE * _rate))
			_browser.put(w, Marshalls.raw_to_base64(sound.to_byte_array()), float(_ready_to[w]) / _rate)
			_ready_to[w] += sound.size()
			pieces -= 1
