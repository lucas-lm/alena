extends Control
## Everything that floats over the world: buttons, map pictures, controls and texts, and the menu.
## To add a stage: right-click stages/ > New Resource > StageData, then drag it into "Stages" in the inspector.

@export var stages: Array[StageData] = []

static var records := "user://records.cfg"
const INK := Color("2b2233")

var touch := DisplayServer.is_touchscreen_available()
var stage := 0             ## -1 is the stage from the builder
var _best := ConfigFile.new()
var _shortest := 0

@onready var _play: Play = %Play
@onready var _board: Board = %Board
@onready var _builder: Builder = %Builder
@onready var _sound: Sound = %Sound


func _ready() -> void:
	_best.load(records)
	_forget_numbers()
	_board.setup(_play)
	%Tips.setup(_play, %DPad, %ShiftPad)      # before _refresh is connected, so that it finds the tip that fits
	_play.changed.connect(_refresh)
	%Tips.changed.connect(_show_words)
	_play.animate.connect(_on_move)
	_play.ended.connect(_on_ended)
	_play.spotted.connect(func() -> void:
		for b: MapButton in %Maps.get_children():
			b.queue_redraw())
	_board.tapped.connect(_play.walk_to)
	_board.swiped.connect(_play.press)
	_board.lifted.connect(func() -> void:
		_play.release()
		_builder.end_stroke())
	_board.painted.connect(_builder.paint)
	_builder.changed.connect(_on_built)
	_builder.play_pressed.connect(open_stage.bind(-1))
	%DPad.pressed.connect(_play.press)
	%DPad.released.connect(_play.release)
	%ShiftPad.setup(_play)
	%ShiftPad.fired.connect(_play.press)
	%ShiftPad.peeked.connect(_play.peek)
	%ShiftPad.peeked.connect(func(z: int) -> void:
		if z >= 0:
			_sound.say("look"))
	%Undo.pressed.connect(_undo)
	%Restart.pressed.connect(_ask_restart)
	%AskNo.pressed.connect(%Help.hide)
	%AskYes.pressed.connect(func() -> void:
		%Help.hide()
		_play.restart())
	%SoundButton.pressed.connect(_set_sound.bind(true))
	%Title.sound_pressed.connect(_set_sound.bind(true))
	%Title.play_pressed.connect(func() -> void: open_stage(_next_stage()))
	%Title.stages_pressed.connect(show_stages)
	%Title.home_pressed.connect(show_title)
	%Title.about_pressed.connect(show_credits)
	%Credits.closed.connect(show_title)
	%Album.chosen.connect(open_stage)
	%Album.build_pressed.connect(build)
	%Album.closed.connect(show_title)
	_on_paper(%ElementsBack, true)
	%ToElements.pressed.connect(_show_elements)
	%ElementsBack.pressed.connect(_show_help)
	%ToTitle.pressed.connect(show_title)
	%Menu.pressed.connect(_show_help)
	%CloseHelp.pressed.connect(%Help.hide)
	%Help.gui_input.connect(func(event: InputEvent) -> void:     # a tap beside the sheet closes it too
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			%Help.hide())
	%BarPlay.pressed.connect(func() -> void: open_stage(maxi(stage, 0)))
	%Say.resized.connect(_place_say)
	%Toast.draw.connect(_draw_toast)
	%Maps.draw.connect(_draw_cord)
	resized.connect(_arrange)
	_arrange()
	for b: BaseButton in find_children("*", "BaseButton", true, false):
		if b != %Undo:
			b.pressed.connect(_sound.say.bind("tap"))
	%Title.entered.connect(_sound.music)
	_set_sound(false)
	if _first_stage() < 0:
		show_title()
	else:
		open_stage(_first_stage())
	if OS.has_feature("web"):
		_end_loading()


## The web page shows a picture of the title screen while the game loads: addons/loading_screen/loading.html.
## It fades once the game is on the screen, so the first curtain is not needed.
func _end_loading() -> void:
	%Curtain.hide()
	for i in 2:
		await RenderingServer.frame_post_draw
	var page := JavaScriptBridge.get_interface("loading")
	if page:
		page.done()


## -1 for the title screen, or a stage with "-- --stage=5" on the command line or in the args of a web page.
func _first_stage() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stage="):
			return clampi(int(arg.trim_prefix("--stage=")) - 1, 0, stages.size() - 1)
	return -1


# ---- Screens: the title, the album of the stages, a stage and the builder ----

var _titled := false       ## the title screen shows
var _ended := false        ## it shows the ending
var _leaving := false      ## the last stage is finished, and the curtain falls before the ending
var _fall: Tween           ## the curtain

## Hides the other screens and lifts a dark curtain, so nothing changes with a jump.
func _change_screen(title: bool, album: bool, ending := false) -> void:
	var stays: bool = title == _titled and album == %Album.visible and ending == _ended and not _leaving and not %Credits.visible
	%Help.hide()
	%Credits.hide()
	_titled = title
	_ended = ending
	_leaving = false
	%Title.visible = title
	%Album.visible = album
	%Hud.visible = not title and not album
	_board.visible = not title and not album
	if not stays:
		_lift_curtain()


func _lift_curtain() -> void:
	_draw_curtain(1.0)
	_fall.tween_property(%Curtain, "modulate:a", 0.0, 0.3)
	_fall.tween_callback(%Curtain.hide)


func _draw_curtain(dark: float) -> void:
	if _fall:
		_fall.kill()
	_fall = create_tween()
	%Curtain.show()
	%Curtain.modulate.a = dark
	%Curtain.mouse_filter = MOUSE_FILTER_STOP if _leaving else MOUSE_FILTER_IGNORE


## The last stage is finished and so are all the others: she has a moment in the door, and then comes the ending.
func _leave() -> void:
	_leaving = true
	_draw_curtain(0.0)
	_fall.tween_property(%Curtain, "modulate:a", 1.0, 0.5).set_delay(0.4)
	_fall.tween_callback(show_ending)


func show_ending() -> void:
	_play.calm()
	_change_screen(true, false, true)
	%Title.end(_result())


func show_title() -> void:
	_change_screen(true, false)
	_board.edited = null
	stage = _next_stage()
	%Tips.open("")
	_play.open(Maze.parse(stages[stage].map))      # out of sight, but the layout needs one
	_make_maps()
	_layout()
	_refresh()
	%Title.open(not _best.has_section("steps") and not _best.has_section_key("game", "last"), "%d  %s" % [stage + 1, stages[stage].title], _sound.on)


## Opened from the title screen only: in a stage, the way on is the next stage.
func show_stages() -> void:
	_play.calm()
	var done: Array[bool] = []
	for i in stages.size():
		done.append(_best.has_section_key("steps", _key(i)))
	_change_screen(false, true)
	%Album.open(stages, done, maxi(stage, 0))


## They belong to the title screen, and lead back to it.
func show_credits() -> void:
	%Credits.open()
	%Title.hide()
	_lift_curtain()


func _all_done() -> bool:
	return range(stages.size()).all(func(i: int) -> bool: return _best.has_section_key("steps", _key(i)))


## The stage she played last if it is not finished yet, otherwise the first one that is not.
## With everything finished it stays the last one, so the title does not look as if the game started over.
func _next_stage() -> int:
	var last := -1
	for i in stages.size():
		if _key(i) == _best.get_value("game", "last", ""):
			last = i
	if last >= 0 and not _best.has_section_key("steps", _key(last)):
		return last
	for i in stages.size():
		if not _best.has_section_key("steps", _key(i)):
			return i
	return maxi(last, 0)


## Remembers the choice. It is for the music and the sounds, and they are on until the player turns them off.
func _set_sound(turn: bool) -> void:
	_sound.on = _best.get_value("game", "sound", true) != turn
	%SoundButton.text = "Sound: on" if _sound.on else "Sound: off"
	%Title.set_sound(_sound.on)
	if turn:
		_best.set_value("game", "sound", _sound.on)
		_best.save(records)


func open_stage(n: int) -> void:
	_change_screen(false, false)
	stage = n
	_board.edited = null
	if n >= 0 and _best.get_value("game", "last", "") != _key(n):
		_best.set_value("game", "last", _key(n))
		_best.save(records)
	var maze := _builder.maze if n < 0 else Maze.parse(stages[n].map)
	_shortest = Rules.solve(maze).length() if n < 0 else stages[n].shortest
	_play.open(Maze.parse(maze.to_text()))
	%Tips.open("" if n < 0 else _key(n))
	_make_maps()
	_layout()
	_refresh()


func build() -> void:
	_change_screen(false, false)
	_play.calm()
	_play.busy = false
	_builder.open(stages[2].map)


## The file name without its number, so that a finished stage stays finished when another one is put before it.
func _key(n: int) -> String:
	return _without_number(stages[n].resource_path.get_file().get_basename())


func _without_number(file: String) -> String:
	return file.substr(3) if file.left(2).is_valid_int() and file.substr(2, 1) == "_" else file


## Records from before 2026-12-28 still have the numbers.
func _forget_numbers() -> void:
	if _best.has_section("steps"):
		for old in _best.get_section_keys("steps"):
			var key := _without_number(old)
			if key != old:
				_best.set_value("steps", key, _best.get_value("steps", old))
				_best.erase_section_key("steps", old)
	if _best.has_section_key("game", "last"):
		_best.set_value("game", "last", _without_number(_best.get_value("game", "last")))


# ---- Keyboard and gamepad. The keys are in Project > Project Settings > Input Map. ----
# "ui_accept" is Enter, and A on a gamepad: it is listed there because Godot's own has Space too.

const MOVES := { "walk_left": "l", "walk_right": "r", "walk_up": "u", "walk_down": "d", "shift_up": "U", "shift_down": "D" }

func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if %Help.visible:
		_help_input(event)
		return
	var yes := event.is_action_pressed("ui_accept")
	if %Credits.visible:
		if yes:
			%Credits.accept()
		elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("undo"):
			%Credits.back()
		%Credits.move(int(event.is_action_pressed("walk_down", true)) - int(event.is_action_pressed("walk_up", true)))
		return
	if _ended:
		if yes or event.is_action_pressed("ui_cancel"):
			show_title()
		return
	if _titled:
		if yes:
			open_stage(_next_stage())
		return
	if %Album.visible:
		if yes:
			%Album.accept()
		elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("undo"):
			show_title()
		for action: String in MOVES:
			if event.is_action_pressed(action) and MOVES[action] in "lrud":
				%Album.press(MOVES[action])
		return
	if event.is_action_pressed("ui_cancel"):
		_show_help()
		return
	if _board.building:
		return
	for action: String in MOVES:
		if event.is_action_pressed(action):
			_play.press(MOVES[action])
		elif event.is_action_released(action):
			_play.release(MOVES[action])
	if event.is_action_pressed("undo"):
		_undo()
	elif event.is_action_pressed("restart"):
		_ask_restart()
	elif %Say.visible and yes:
		(%SayButtons.get_child(0) as Button).pressed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_play.release()
		_sound.pause(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		_sound.pause(false)


func _undo() -> void:
	if not _play.past.is_empty():
		_sound.say("undo")
	_play.undo()


func _on_move(_from: Rules.State, dir: String, kind: String) -> void:
	var pos := _play.now.pos
	var world: int = _play.maze.worlds[pos.z]
	var ground := Sound.KINDS[world]
	if kind == "shift":
		_sound.shift(world, dir == "U")
	elif kind == "walk":
		_sound.step("wood" if _play.maze.at(pos) == "=" and ground != "cave" else ground)      # in the cave it is a ridge of rock
	elif dir in "UD":
		_sound.say("blocked")
	else:
		_sound.bump("water" if _play.maze.at(pos + Rules.DIRS[dir]) == "w" and ground != "sky" else ground)


func _on_ended() -> void:
	if _play.now.dead != "":
		_sound.say("lost")
		return
	_sound.done()
	if stage >= 0 and _play.now.steps < _best.get_value("steps", _key(stage), 100000):
		_best.set_value("steps", _key(stage), _play.now.steps)
		_best.save(records)
	if stage == stages.size() - 1 and _all_done():
		_leave()


func _on_built(rebuilt: bool) -> void:
	_board.edited = _builder.maze
	_board.edited_view = _builder.view
	if rebuilt or not %Scroll.visible:
		_make_maps()
		_layout()
	_refresh()


# ---- Layout and texts ----

const EDGE := 10.0         ## from the edge of the screen to a control, in our own units
const BUTTON := 44.0
const CHIP := 46.0         ## a small map, where there is room for it
const LINE := 22.0         ## a line of the text above the controls
const THUMB := 188.0       ## how far the arrows and shift buttons reach in from the side of a wide screen

var _wide := false         ## controls beside the maze instead of above and below it


func _arrange() -> void:
	# Our own units: upright phones are 390 wide, a phone on its side is 430 high, computers are 760 high.
	var win := get_window()
	var flat_phone := touch and win.size.x > win.size.y * 1.6
	var phone := win.size.x < win.size.y * 0.7
	%ShiftPad.keys = not touch
	%Tips.touch = touch
	var units := Vector2i(760, 430) if flat_phone else (Vector2i(390, 400) if phone else Vector2i(390, 760))
	if win.content_scale_size != units:
		win.content_scale_size = units
	if _play.maze:
		_layout()
		_refresh()


## The world takes the whole screen. The controls float over the walls around the maze, never over a tile she can walk on.
func _layout() -> void:
	var safe := _safe_edges()
	var top := EDGE + safe.x
	var bottom := size.y - EDGE - safe.y
	var building := _board.building
	# how large a tile can be with the controls above and below, or beside it; the outer walls may lie under them
	var over := top + BUTTON + 6
	var under: float = size.y - bottom + %ShiftPad.custom_minimum_size.y + 6 + 18 + LINE * (3 if size.x < 500 else 2)
	var inside := Board.ACROSS - 2
	var tall_tile := minf(size.x / Board.ACROSS, (size.y - over - under) / inside)
	var wide_tile := minf(size.y / Board.ACROSS, (size.x - THUMB * 2) / inside)
	_wide = wide_tile > tall_tile
	_board.tile = maxf(maxf(wide_tile, tall_tile), 8.0)
	var band := minf(_board.tile * Board.ACROSS, size.x)
	_board.clear = Rect2((size.x - band) / 2, 0, band, size.y) if _wide else Rect2((size.x - band) / 2, over, band, size.y - over - under)

	_put(%Menu, Vector2(EDGE, top), Vector2(BUTTON, BUTTON))
	_put(%Restart, Vector2(size.x - EDGE - BUTTON, top), Vector2(BUTTON, BUTTON))
	_put(%Undo, Vector2(size.x - EDGE - BUTTON * 2 - 6, top), Vector2(BUTTON, BUTTON))
	_put(%BarPlay, Vector2(size.x - EDGE - 76, top), Vector2(76, BUTTON))
	var name_at := EDGE + BUTTON + 10
	_put(%StageName, Vector2(name_at, top + (9.0 if building else 0.0)), Vector2(%Undo.position.x - name_at - 6, 24))
	_put(%Steps, Vector2(name_at, top + 23), Vector2(140, 20))
	_put(%DPad, Vector2(EDGE, bottom - %DPad.custom_minimum_size.y), %DPad.custom_minimum_size)
	_put(%ShiftPad, Vector2(size.x - EDGE, bottom) - %ShiftPad.custom_minimum_size, %ShiftPad.custom_minimum_size)

	if %Maps.get_parent() != (%Side if building else %Hud):
		%Maps.reparent(%Side if building else %Hud, false)
		if building:
			%Side.move_child(%Maps, 0)
		else:
			%Hud.move_child(%Maps, %ShiftPad.get_index() + 1)
	# the small maps are a stack, like the worlds. On an upright phone it has to fit on the outer wall at the left
	%Maps.vertical = not building
	if not building:
		var maze := _play.maze
		# on a big map they may lie over tiles, because the camera keeps her out from under them
		var wall := (size.x - float(maze.width) * _board.tile) / 2 + _board.tile
		var chip := CHIP if maze.big() else clampf(floorf(wall) - 2, 20, CHIP)
		for b: MapButton in %Maps.get_children():
			b.custom_minimum_size = Vector2(chip, chip)
		var at := Vector2(EDGE if maze.big() else minf(EDGE, floorf(wall - chip) - 1), top + BUTTON + 6)
		_put(%Maps, at, Vector2.ZERO)
		_board.corner = Rect2(at, %Maps.get_combined_minimum_size()).grow(4) if %Maps.visible else Rect2()
	# building: the board on top or on the left, and its tools in what is left
	%Scroll.visible = building
	if not building:
		_put(_board, Vector2.ZERO, size)
	else:
		var head := top + BUTTON + 6
		var beside := size.x > size.y
		var room := Vector2(size.x - 300 - EDGE * 2, bottom - head) if beside else Vector2(size.x, minf(size.x, size.y * 0.5))
		_put(_board, Vector2(0, head), room)
		var tools := Vector2(room.x + EDGE, head) if beside else Vector2(EDGE, head + room.y + 6)
		_put(%Scroll, tools, Vector2(size.x - EDGE, bottom) - tools)
	if not building:
		%Tips.refit()
	_fit_help()


func _put(node: Control, at: Vector2, box: Vector2) -> void:
	node.position = at
	node.size = box


## Room for a phone's notch and home bar, as (top, bottom) in our own units.
func _safe_edges() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	return Vector2(safe.position.y, screen.y - safe.end.y) * size.y / screen.y


func _make_maps() -> void:
	var maze := _builder.maze if _board.building else _play.maze
	for c in %Maps.get_children():
		%Maps.remove_child(c)
		c.queue_free()
	%Maps.visible = maze.maps.size() > 1 or _board.building
	for z in maze.maps.size():
		var b := MapButton.new()
		b.z = z
		b.custom_minimum_size = Vector2(CHIP, CHIP)
		b.named = _board.building
		b.pressed.connect(func() -> void:
			if _board.building:
				_builder.view = z
				_on_built(false)
			else:
				_play.look(z)
				if _play.view != _play.now.pos.z or _play.far:
					_sound.say("look"))
		%Maps.add_child(b)


## The small maps hang on one cord, from the top world to the bottom one.
func _draw_cord() -> void:
	if %Maps.vertical:
		var x: float = roundf(%Maps.size.x / 2)
		%Maps.draw_rect(Rect2(x - 3, 4, 6, %Maps.size.y - 8), IconButton.INK)
		%Maps.draw_rect(Rect2(x - 2, 4, 3, %Maps.size.y - 8), Color("c9a05a"))


func _refresh() -> void:
	var building := _board.building
	var maze := _builder.maze if building else _play.maze
	var now := _play.now
	var view := _builder.view if building else (now.pos.z if _play.busy else _play.view)
	for c: Control in [%Undo, %Restart, %Steps]:
		c.visible = not building
	%Tips.visible = not building
	%BarPlay.visible = building
	%DPad.visible = not building and (not _wide or touch)
	if building:
		%ShiftPad.hide()
	_board.refresh()
	if not building and not _titled:
		_sound.music(maze.worlds[now.pos.z])

	var back: Color = Worlds.ALL[maze.worlds[view]].back
	create_tween().tween_property(%Back, "color", back, 0.3)
	%StageName.text = "Build a stage" if building else ("Your stage" if stage < 0 else stages[stage].title)

	if %Maps.get_child_count() != maze.maps.size():
		_make_maps()
	for b: MapButton in %Maps.get_children():
		b.maze = maze
		b.state = null if building else now
		b.seen = null if building else _play.seen(b.z)
		b.shown = b.z == view
		b.here = b.shown if building else b.z == now.pos.z
		if building:
			b.detail = ""
		elif b.z == now.pos.z:
			b.detail = "Alena is here"
		elif b.shown:
			b.detail = "Just looking"
		else:
			b.detail = "Too far to shift" if absi(b.z - now.pos.z) > 1 else _play.describe(b.z)
		b.refresh()
	%Keys.text = _keys_text(maze)
	if building:
		%Say.hide()
		_toast("")
		return

	%Steps.text = "%d %s%s" % [now.steps, "step" if now.steps == 1 else "steps", ", has key" if now.key else ""]
	%Undo.disabled = _play.past.is_empty()
	%Restart.disabled = now.steps == 0
	_show_words()
	var rest := 0.3 if now.over() else 1.0
	%DPad.modulate.a = rest
	%ShiftPad.modulate.a = rest
	_show_say()


## What to say over the world: a note or the poison count, otherwise the tip that fits, or the hint until her first step.
func _show_words() -> void:
	if _board.building or _play.now == null:
		return
	var now := _play.now
	var words := _play.note
	if words == "" and now.poison > 0:
		words = "Poison: %d %s left" % [now.poison, "move" if now.poison == 1 else "moves"]
	elif words == "" and %Tips.on:
		words = %Tips.words
	elif words == "" and now.steps == 0 and stage >= 0:
		words = stages[stage].hint
	_toast("" if now.over() else words, Color("ffb3e6") if now.poison > 0 and _play.note == "" else Color.WHITE)


## How to play, for the guide: with fingers or with keys.
func _keys_text(maze: Maze) -> String:
	if touch:
		return "Tap a tile to walk there. Or swipe, or use the arrows, and hold to keep going." \
			+ ("\nTap a round button to shift. Hold it to only look: let go, and you are back." if maze.maps.size() > 1 else "") \
			+ ("\nTap a small map to see that world." if maze.maps.size() > 1 else "") \
			+ "\nAt the top right are Undo, one step at a time, and Restart."
	return "Arrows or WASD walk, hold to keep going. " + ("E shifts to the world above, Q to the one below; hold a round button to only look. " if maze.maps.size() > 1 else "") \
		+ "Z undoes, R restarts. Or click where to go."


var _said := ""            ## what the toast should say now
var _words := ""           ## what is written on it, also while it fades
var _tint := Color.WHITE
var _fade: Tween

## A few words over the world: the hint until her first step, notes, and the poison count. "" lets them fade away.
func _toast(words: String, tint := Color.WHITE) -> void:
	if words != "":
		var font := get_theme_font("font", "Label")
		var beside: float = (size.x - _board.tile * Board.ACROSS) / 2 + _board.tile
		var room := clampf(beside - EDGE * 2, 130, 260) if _wide else size.x - EDGE * 2
		var frame := Vector2(24, 13)
		var need := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, room - frame.x, 15)
		_words = words
		_tint = tint
		%Toast.queue_redraw()
		%Toast.size = Vector2(minf(ceilf(need.x) + frame.x + 2, room), ceilf(need.y) + frame.y)
		var at := Vector2(size.x - EDGE - %Toast.size.x, %Restart.position.y + BUTTON + 8)
		if not _wide:   # just above the controls
			at = Vector2((size.x - %Toast.size.x) / 2, %ShiftPad.position.y - 6 - %Toast.size.y)
		%Toast.position = at.round()
	if words == _said:
		return
	_said = words
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(%Toast, "modulate:a", 1.0 if words != "" else 0.0, 0.12 if words != "" else 0.5)


## Drawn by hand: a wrapping Label only knows its height a frame too late.
func _draw_toast() -> void:
	var font := get_theme_font("font", "Label")
	%Toast.draw_multiline_string(font, Vector2(12, 6 + font.get_ascent(15)), _words, HORIZONTAL_ALIGNMENT_CENTER,
		%Toast.size.x - 24, 15, -1, Color("fff6e0") * _tint)


func _show_say() -> void:
	var now := _play.now
	%Say.visible = now.over() and not _play.busy and not _leaving and not _ended
	if not %Say.visible:
		return
	for c in %SayButtons.get_children():
		%SayButtons.remove_child(c)
		c.queue_free()
	if now.won:
		%SayTitle.text = "Out of the maze"
		%SayText.text = _result()
		if stage < 0:
			_say_button("Back to building", build)
		elif stage < stages.size() - 1:
			_say_button("Next stage", open_stage.bind(stage + 1))
		_say_button("Replay", _play.restart)
		if stage == stages.size() - 1:
			_say_button("Quit", show_title)
	else:
		%SayTitle.text = "The poison won" if now.dead == "poison" else "Ouch, spikes"
		%SayText.text = "Undo as far back as you like."
		_say_button("Undo", _play.undo)
		_say_button("Restart", _ask_restart)
	_place_say()


func _result() -> String:
	var steps := _play.now.steps
	return "%d steps, the shortest way there is." % steps if steps == _shortest else "%d steps. The shortest way takes %d." % [steps, _shortest]


func _say_button(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = FOCUS_NONE
	_on_paper(b, %SayButtons.get_child_count() == 0)
	b.pressed.connect(action)
	%SayButtons.add_child(b)


## A button on a sheet of paper: dark for the one to press first, light for the others.
func _on_paper(b: Button, first: bool) -> void:
	b.remove_theme_color_override("font_color")
	b.remove_theme_color_override("font_hover_color")
	for s: String in ["normal", "hover"]:
		b.remove_theme_stylebox_override(s)
		var box: StyleBoxFlat = get_theme_stylebox(s, "Button").duplicate()
		box.bg_color = INK if first else Color("e4d6bd")
		b.add_theme_stylebox_override(s, box)
	if not first:
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)


func _place_say() -> void:
	%Say.size = Vector2(minf(size.x - EDGE * 2, 340), 0)
	var y: float = size.y - EDGE - _safe_edges().y - %Say.size.y
	var her := _board.maze_rect().position.y + _play.now.pos.y * _board.tile
	if _wide and her > size.y / 2:   # not on top of her
		y = EDGE
	%Say.position = Vector2((size.x - %Say.size.x) / 2, y).round()


## What the tiles in this stage do.
var _option := 0           ## the option of the menu that Enter presses
@onready var _options: VBoxContainer = %MenuBox     ## the options on the sheet now: the menu, or the question before a restart

## The menu during a stage: a list of options on a sheet of paper.
func _show_help() -> void:
	%HelpTitle.text = "Build a stage" if _board.building else "Paused"
	_options = %MenuBox
	_pick_option(0)
	_open_sheet(false)


## Restarting loses the steps for good, so it asks first, unless there is nothing to lose.
func _ask_restart() -> void:
	if _play.now.steps == 0:
		return
	if _play.now.won:
		_play.restart()
		return
	_play.calm()
	%HelpTitle.text = "Restart?"
	%AskText.text = "You will lose your progress in this stage.\nAre you sure?"
	_options = %AskBox
	_pick_option(0)
	_open_sheet(false)


func _pick_option(n: int) -> void:
	_option = clampi(n, 0, _options.get_child_count() - 1)
	for i in _options.get_child_count():
		_on_paper(_options.get_child(i), i == _option)


func _help_input(event: InputEvent) -> void:
	var yes := event.is_action_pressed("ui_accept")
	var back := event.is_action_pressed("ui_cancel")
	var way := int(event.is_action_pressed("walk_down", true)) - int(event.is_action_pressed("walk_up", true))
	if %HelpTiles.visible:
		if yes or back:
			_show_help()
		%HelpScroll.scroll_vertical += way * 60
	elif back:
		%Help.hide()
	elif yes:
		(_options.get_child(_option) as Button).pressed.emit()
	elif way != 0:
		_pick_option(_option + way)


## The second page of the menu: the text about this stage, and what each tile in it does.
func _show_elements() -> void:
	%HelpTitle.text = "Guide"
	%AboutTitle.text = "" if stage < 0 else stages[stage].title
	%AboutText.text = "" if stage < 0 else stages[stage].hint
	for c in %HelpTiles.get_children():
		c.queue_free()
	for tile in "E#wv=*~+x":   # k and D (key, door) are left out for now
		if not _board.building and not _play.maze.holds(tile):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(32, 40)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.draw.connect(func() -> void: Worlds.draw_icon(icon, tile, Vector2.ZERO, 2.0))
		var text := Label.new()
		text.text = "%s\n%s" % Worlds.TILES[tile]
		text.add_theme_color_override("font_color", INK)
		text.add_theme_font_size_override("font_size", 15)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(icon)
		row.add_child(text)
		%HelpTiles.add_child(row)
	_open_sheet(true)


func _open_sheet(elements: bool) -> void:
	%MenuBox.visible = not elements and _options == %MenuBox
	%AskBox.visible = not elements and _options == %AskBox
	%AskText.visible = %AskBox.visible
	%HelpTiles.visible = elements
	%About.visible = elements and not _board.building and %AboutText.text != ""
	%Keys.visible = elements
	%ElementsBack.visible = elements
	%HelpScroll.scroll_vertical = 0
	%Help.show()
	if not elements:
		_fit_help()
		return
	%HelpPaper.modulate.a = 0.0             # wrapped texts know their height a frame later
	_fit_help()
	await get_tree().process_frame
	await get_tree().process_frame
	_fit_help()
	%HelpPaper.modulate.a = 1.0


## The sheet is as high as what is on it, and the middle scrolls if that is more than the screen.
func _fit_help() -> void:
	var elements: bool = %HelpTiles.visible
	var rest := 160.0 if elements else 100.0       # the heading, the edges and the button below
	%HelpScroll.custom_minimum_size = Vector2(minf(size.x - 60, 360 if elements else 270), minf(%HelpList.get_combined_minimum_size().y, size.y - rest))
