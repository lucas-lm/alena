class_name TitleScreen
extends Control
## The first screen: the name of the game and a few buttons, over a real maze in which the world shifts around Alena.

signal play_pressed
signal stages_pressed
signal sound_pressed
signal shift_due(dir: String)    ## time to show the next world

## Her name, drawn by hand: at this size the A and the e of the font are hard to read.
const NAME := [
	"..####....##...........................",
	".######...##...........................",
	"##....##..##...........................",
	"##....##..##...#####...######....#####.",
	"########..##..##...##..#######.......##",
	"########..##..##...##..##...##...######",
	"##....##..##..#######..##...##..##...##",
	"##....##..##..##.......##...##..##...##",
	"##....##..##..##...##..##...##..##...##",
	"##....##..##...#####...##...##...######",
]
const EVERY := 3.2               ## seconds between two shifts
const ROUND := "DDUUUUDD"        ## from the garden down to the cave, up to the sky and back
const MAP := "@ sky frost garden marsh cave
###########
###########
###########
###...#####
##......###
##.......##
###.....###
####...####
###########
###########
###########

###########
###########
###########
#####..####
###...**###
###...**.##
##..*...###
###..######
###########
###########
###########

###########
###########
###########
####..#####
##......###
##+..S..E##
###......##
#####..####
###########
###########
###########

###########
###########
###########
###..~#####
###....~###
##~.....###
###...~.###
####..#####
###########
###########
###########

###########
###########
###########
#####..####
###....x###
##x......##
##xx...####
####..#####
###########
###########
###########"

const INKED := Rect2(-0.8, -0.8, 2.6, 3.0)   ## the dark edge around each dot of the name, a little thicker below

var _wait := EVERY
var _turn := 0
var _play := IconButton.new()
var _stages := IconButton.new()
var _sound := IconButton.new()


func _ready() -> void:
	_play.strong = true
	_stages.words = "Stages"
	for b: Array in [[_play, play_pressed], [_stages, stages_pressed], [_sound, sound_pressed]]:
		b[0].pressed.connect(b[1].emit)
		add_child(b[0])
	resized.connect(_layout)


## next: what the big button says under "Play" or "Continue".
func open(fresh: bool, next: String, sound_on: bool) -> void:
	_play.words = "Play" if fresh else "Continue"
	_play.small = next
	set_sound(sound_on)
	_wait = EVERY
	_turn = 0
	show()
	_layout()


func set_sound(on: bool) -> void:
	_sound.picture = "sound" if on else "quiet"
	_sound.tooltip_text = "Sound is on" if on else "Sound is off"


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		shift_due.emit(ROUND[_turn])
		_turn = (_turn + 1) % ROUND.length()


func _layout() -> void:
	var low := size.y < 500                 # a phone on its side
	var row := minf(size.x - 64, 270)
	var big := 54.0 if low else 66.0
	var y := size.y - (12.0 if low else size.y * 0.09) - big - 10 - 46
	_play.position = Vector2((size.x - row) / 2, y).round()
	_play.size = Vector2(row, big)
	_stages.position = _play.position + Vector2(0, big + 10)
	_stages.size = Vector2(row, 46)
	_sound.position = Vector2(size.x - 54, 10)
	_sound.size = Vector2(44, 44)
	queue_redraw()


func _draw() -> void:
	var across: int = NAME[0].length()
	var dot := maxf(floorf(minf(size.x * 0.74 / across, size.y * 0.17 / NAME.size())), 2.0)
	var at := Vector2((size.x - across * dot) / 2, size.y * (0.11 if size.y > size.x else 0.045)).round()
	for part: Array in [[INKED, IconButton.INK], [Rect2(0, 0, 1, 1), IconButton.CREAM]]:   # the dark edge first, then the letters
		for y in NAME.size():
			for x in across:
				if NAME[y][x] == "#":
					var box: Rect2 = part[0]
					var color: Color = part[1]
					if color == IconButton.CREAM and y > 6:
						color = Color("ffd9a0")
					draw_rect(Rect2(at + (Vector2(x, y) + box.position) * dot, box.size * dot), color)
