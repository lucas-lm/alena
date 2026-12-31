class_name TitleScreen
extends Control
## The first screen: the name of the game and a few buttons. Alena stands still while a rift opens around her,
## as in the game, and replaces the landscape with that of the next world.
## It is also the ending: she comes out of the door, and the rift goes through all the worlds once.

signal play_pressed
signal stages_pressed
signal sound_pressed
signal language_pressed
signal home_pressed
signal about_pressed
signal entered(world: int)       ## the ending comes to another world, or the title screen opens in the garden

const NAME := preload("res://art/title/name.png")
const ZOOM := 2.0                ## the size of a dot of the pictures
const EVERY := 4.5               ## seconds between two shifts
const SHIFT := 0.9               ## how long one takes. Slower than in a stage, because here it is only to look at
const ROUND: Array[int] = [2, 3, 4, 3, 2, 1, 0, 1]   ## from the garden down to the cave, up to the sky and back
const START := 2                 ## in Worlds.ALL: the garden
const WALK := Vector2(0.7, 2.3) ## the ending: when she walks from the door to the middle, in seconds
const DOOR := 54.0               ## how far the door is from the middle, in dots of the pictures
const SPARKS: Array[Vector2] = [Vector2(17, 14), Vector2(57, 10), Vector2(88, 33), Vector2(121, 29), Vector2(140, 47), Vector2(40, 40)]

var world: int:                  ## the one she is in, or going to
	get: return ROUND[_turn]

var _wait := EVERY
var _turn := 0
var _time := 0.0
var _opened := 1.0               ## 0 to 1: how far the rift is open
var _horizon := 400.0
var _name_box := Rect2()         ## at the ending, the words are here instead
var _ending := false
var _result := ""                ## the ending: how many steps the last stage took
var _since := 0.0                ## the ending: seconds since it began
var _old := Landscape.new()
var _new := Landscape.new()      ## only seen through the rift
var _air := Air.new()
var _front := Control.new()      ## Alena and the name
var _play := IconButton.new()
var _stages := IconButton.new()
var _sound := IconButton.new()
var _language := IconButton.new()
var _home := IconButton.new()
var _about := IconButton.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	clip_contents = true
	var rift := ShaderMaterial.new()
	rift.shader = preload("res://scripts/rift.gdshader")
	_new.material = rift
	for land: Landscape in [_old, _new]:
		land.scale = Vector2(ZOOM, ZOOM)
		add_child(land)
	for c: Control in [_air, _front]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(c)
	_air.clip_contents = true
	_air.follow(Vector2.ZERO, ZOOM)
	_front.draw.connect(_draw_front)
	_play.strong = true
	_play.raised = true
	_stages.raised = true
	_stages.words = "Stages"
	_about.picture = "about"
	_about.tooltip_text = "Credits"
	_language.picture = "language"
	_language.tooltip_text = "Language"
	_home.strong = true
	_home.raised = true
	_home.words = "Back to title"
	for b: Array in [[_play, play_pressed], [_stages, stages_pressed], [_sound, sound_pressed], [_language, language_pressed], [_home, home_pressed], [_about, about_pressed]]:
		b[0].pressed.connect(b[1].emit)
		add_child(b[0])
	resized.connect(_layout)


## next: what the big button says under "Play" or "Continue".
func open(fresh: bool, next: String) -> void:
	_play.words = "Play" if fresh else "Continue"
	name_next(next)
	_begin(false, EVERY)


func name_next(next: String) -> void:
	_play.small = next


## After the last stage. result: a line about the steps.
func end(result: String) -> void:
	_result = result
	_since = 0.0
	_begin(true, WALK.y + 1.2)


func _begin(ending: bool, wait: float) -> void:
	_ending = ending
	for b: IconButton in [_play, _stages, _sound, _language, _about]:
		b.visible = not ending
	_home.visible = ending
	_wait = wait
	_turn = 0
	_opened = 1.0
	_old.world = START
	_air.enter(START)
	entered.emit(START)
	show()
	_layout()


## any: music or sounds can be heard.
func set_sound(any: bool) -> void:
	_sound.picture = "sound" if any else "quiet"
	_sound.tooltip_text = "Audio"


## Opens the rift to the next world of the round.
func shift() -> void:
	_old.world = world
	_turn = (_turn + 1) % ROUND.size()
	_new.world = world
	_opened = 0.0
	_wait = EVERY
	if _ending:      # once through all the worlds, and then she stays in the garden
		_wait = SHIFT + 1.1 if _turn != 0 else INF
		entered.emit(world)
	_air.enter(world)
	_show_rift()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_since += delta
	_wait -= delta
	if _opened < 1.0:
		_opened = minf(_opened + delta / SHIFT, 1.0)
		if _opened == 1.0:
			_old.world = world
		_show_rift()
	elif _wait <= 0.0:
		shift()
	for land: Landscape in [_old, _new]:
		land.time = _time
		land.queue_redraw()
	_front.queue_redraw()


## The same opening as in a stage.
func _show_rift() -> void:
	_new.visible = _opened < 1.0
	_old.modulate = Color.WHITE.lerp(Color(0.55, 0.5, 0.62), smoothstep(0.0, 0.5, _opened)) if _new.visible else Color.WHITE
	var rift: ShaderMaterial = _new.material
	var center := her_box().get_center() / ZOOM
	Rift.open([rift], _opened, center, center, size / ZOOM)


func _layout() -> void:
	var low := size.y < 500                 # a phone on its side: the buttons beside each other
	var row := minf(size.x - 64, 270)
	var big := 54.0 if low else 66.0
	if low:
		_play.position = Vector2((size.x - row - 140) / 2, size.y - 14 - big).round()
		_stages.position = _play.position + Vector2(row + 10, 0)
		_stages.size = Vector2(130, big)
	else:
		_play.position = Vector2((size.x - row) / 2, size.y * 0.92 - big - 10 - 48).round()
		_stages.position = _play.position + Vector2(0, big + 10)
		_stages.size = Vector2(row, 48)
	_play.size = Vector2(row, big)
	_home.position = Vector2((size.x - row) / 2, _play.position.y).round()
	_home.size = _play.size
	_sound.position = Vector2(size.x - 54, 10)
	_sound.size = Vector2(44, 44)
	_language.position = _sound.position - Vector2(50, 0)
	_language.size = _sound.size
	_about.position = Vector2(10, 10)
	_about.size = Vector2(44, 44)

	_horizon = floorf((_play.position.y - (32.0 if low else 54.0)) / ZOOM) * ZOOM
	for land: Landscape in [_old, _new]:
		land.room = (size / ZOOM).ceil()
		land.horizon = _horizon / ZOOM
	_air.size = Vector2(size.x, _horizon + 8 * ZOOM)      # not under the ground
	_front.size = size
	# the name in the middle of the sky above her, as large as whole dots allow
	var over := her_box().position.y
	var dot := 3.0 if size.x > 560 and over > 330 else 2.0
	var box := Vector2(NAME.get_size()) * dot
	var top := 8.0 if low else maxf((over - box.y) * 0.36, 58.0 if size.x < box.x + 220 else 16.0)
	_name_box = Rect2(Vector2((size.x - box.x) / 2, top).round(), box)
	if _ending:
		box = Vector2(366, 122) * (1.4 if dot == 3.0 else 1.0)
		_name_box = Rect2(Vector2((size.x - box.x) / 2, maxf((over - box.y) * 0.4, 12)).round(), box)
	_show_rift()


## Where she stands.
func her_box() -> Rect2:
	return Rect2(Vector2(roundf(size.x / 2 / ZOOM) * ZOOM - 22 * ZOOM, _horizon - 35 * ZOOM), Worlds.HER * ZOOM)


func _draw_front() -> void:
	var her := her_box()
	var beat := int(_time / 0.45)
	var row := 4 if beat % 9 == 8 else 3 * (beat / 2 % 2)     # her hair moves, and now and then she blinks
	# at the ending she comes out of the door and walks to the middle
	var walked := smoothstep(WALK.x, WALK.y, _since) if _ending else 1.0
	var walks := walked > 0.0 and walked < 1.0
	her.position.x += roundf((1.0 - walked) * DOOR) * ZOOM
	var there := clampf((_since - 0.2) / 0.4, 0.0, 1.0) if _ending else 1.0
	for i in 3:      # her shadow
		_front.draw_rect(Rect2(her.position + Vector2(14 - i * 2, 40 + i) * ZOOM, Vector2(16 + i * 4, 4 - i * 2 + 1) * ZOOM), Color(0.1, 0.05, 0.15, 0.2 * there))
	if walks:        # the picture from the side looks to the right, so it is turned around
		var foot := 1 + int(_since / 0.16) % 2
		_front.draw_texture_rect_region(Worlds.ALENA, Rect2(her.position, her.size * Vector2(-1, 1)), Worlds.her_region("r", foot))
	else:
		_front.draw_texture_rect_region(Worlds.ALENA, her, Worlds.her_region("d", row), Color(1, 1, 1, there))
	if _ending:
		_draw_words()
		return

	var dot := _name_box.size.x / NAME.get_width()
	var at := (_name_box.position + Vector2(0, sin(_time * 1.4) * 3.0)).round()
	_front.draw_texture_rect(NAME, Rect2(at, _name_box.size), false)
	for i in SPARKS.size():      # a glint here and there on the letters
		var p := fposmod(_time * 0.45 + i * 0.37, 2.2)
		if p < 0.5:
			var long := roundf(sin(p * TAU) * 3.0)
			var spot := at + SPARKS[i] * dot
			_front.draw_rect(Rect2(spot - Vector2(long, 0) * dot, Vector2(long * 2 + 1, 1) * dot), Color.WHITE)
			_front.draw_rect(Rect2(spot - Vector2(0, long) * dot, Vector2(1, long * 2 + 1) * dot), Color.WHITE)


## The words of the ending, one line after the other, with a dark edge so that they can be read in every world.
func _draw_words() -> void:
	var lines := [["Out of every maze", "Button", 40, 40.0], ["Thank you for playing!", "Label", 20, 78.0], [_result, "Label", 15, 110.0]]
	var zoom := _name_box.size.x / 366.0
	for i in lines.size():
		var shown := smoothstep(0.0, 0.5, _since - 0.9 - i * 0.7)
		var font := get_theme_font("font", lines[i][1])
		var tall := int(lines[i][2] * zoom)
		var at := _name_box.position + Vector2(0, lines[i][3] * zoom)
		var words := tr(lines[i][0])
		_front.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, _name_box.size.x, tall, 4 + tall / 6, Color(Color("2b2233"), shown))
		_front.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, _name_box.size.x, tall, Color(Color("fff6e0"), shown))
