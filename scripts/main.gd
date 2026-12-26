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
	_board.setup(_play)
	for i in stages.size():
		var b := Button.new()
		b.text = str(i + 1)
		b.tooltip_text = stages[i].title
		b.focus_mode = FOCUS_NONE
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(30, 0)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_override("font", get_theme_font("font", "Label"))   # the pixel font's 5 looks like an S
		for s: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var box: StyleBox = get_theme_stylebox(s, "Button").duplicate()
			box.content_margin_left = 0
			box.content_margin_right = 0
			b.add_theme_stylebox_override(s, box)
		b.draw.connect(func() -> void:
			if _best.has_section_key("steps", _key(i)):
				b.draw_rect(Rect2(0, b.size.y - 4, b.size.x, 4), Color("ffd166")))
		b.pressed.connect(open_stage.bind(i))
		%Stages.add_child(b)

	_play.changed.connect(_refresh)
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
	%Undo.pressed.connect(_play.undo)
	%Restart.pressed.connect(_play.restart)
	%Mode.pressed.connect(func() -> void:
		if _board.building:
			open_stage(maxi(stage, 0))
		else:
			build())
	%SoundButton.pressed.connect(func() -> void:
		_sound.on = not _sound.on
		%SoundButton.text = "Sound on" if _sound.on else "Sound off"
		_sound.beep(520, 0.1)
		if _sound.on:
			_sound.warm_up())
	%Menu.pressed.connect(_show_help)
	%CloseHelp.pressed.connect(%Help.hide)
	%BarPlay.pressed.connect(func() -> void: open_stage(maxi(stage, 0)))
	%Say.resized.connect(_place_say)
	%Toast.draw.connect(_draw_toast)
	resized.connect(_arrange)
	_arrange()
	open_stage(_first_stage())


## Stage 1, or another one with "-- --stage=11" on the command line or in the args of a web page.
func _first_stage() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stage="):
			return clampi(int(arg.trim_prefix("--stage=")) - 1, 0, stages.size() - 1)
	return 0


func open_stage(n: int) -> void:
	%Help.hide()
	stage = n
	_board.edited = null
	var maze := _builder.maze if n < 0 else Maze.parse(stages[n].map)
	_shortest = Rules.solve(maze).length() if n < 0 else stages[n].shortest
	_play.open(Maze.parse(maze.to_text()))
	_make_maps()
	_layout()
	_refresh()


func build() -> void:
	%Help.hide()
	_play.calm()
	_play.busy = false
	_builder.open(stages[1].map)


func _key(n: int) -> String:
	return stages[n].resource_path.get_file().get_basename()


# ---- Keyboard and gamepad. The keys are in Project > Project Settings > Input Map. ----

const MOVES := { "walk_left": "l", "walk_right": "r", "walk_up": "u", "walk_down": "d", "shift_up": "U", "shift_down": "D" }

func _unhandled_input(event: InputEvent) -> void:
	if %Help.visible:
		if event.is_action_pressed("shift_any") or event.is_action_pressed("ui_cancel"):
			%Help.hide()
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
		_play.undo()
	elif event.is_action_pressed("restart"):
		_play.restart()
	elif %Say.visible and (event.is_action_pressed("shift_any") or event.is_action_pressed("ui_accept")):
		(%SayButtons.get_child(0) as Button).pressed.emit()
	elif event.is_action_pressed("shift_any"):
		_play.shift_any()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_play.release()


func _on_move(_from: Rules.State, _dir: String, kind: String) -> void:
	match kind:
		"bump":
			_sound.beep(110, 0.08)
		"walk":
			_sound.beep(210, 0.07)
		"shift":
			_sound.shift(_play.maze.worlds[_play.now.pos.z])


func _on_ended() -> void:
	if _play.now.dead != "":
		_sound.beep(80, 0.3)
		return
	_sound.beep(660, 0.1)
	_sound.beep(880, 0.25)
	if stage >= 0 and _play.now.steps < _best.get_value("steps", _key(stage), 100000):
		_best.set_value("steps", _key(stage), _play.now.steps)
		_best.save(records)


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
const CHIP := 46.0         ## a small map
const LINE := 22.0         ## a line of the text above the controls
const THUMB := 188.0       ## how far the arrows and shift buttons reach in from the side of a wide screen

var _wide := false         ## controls beside the maze instead of above and below it


func _arrange() -> void:
	# Our own units: upright phones are 390 wide, a phone on its side is 430 high, computers are 760 high.
	var win := get_window()
	var flat_phone := touch and win.size.x > win.size.y * 1.6
	var phone := win.size.x < win.size.y * 0.7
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
	var several := (_builder.maze if building else _play.maze).maps.size() > 1
	# how large a tile can be with the controls above and below, or beside it; the outer walls may lie under them
	var over := top + BUTTON + 6 + (CHIP + 6 if several else 0.0)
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
	%Maps.vertical = _wide and not building
	if not building:
		_put(%Maps, Vector2(EDGE, top + BUTTON + 6), Vector2.ZERO)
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
	%HelpScroll.custom_minimum_size.x = minf(size.x - 32, 480)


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
				_play.look(z))
		%Maps.add_child(b)


func _refresh() -> void:
	var building := _board.building
	var maze := _builder.maze if building else _play.maze
	var now := _play.now
	var view := _builder.view if building else (now.pos.z if _play.busy else _play.view)
	for c: Control in [%Undo, %Restart, %Steps]:
		c.visible = not building
	%BarPlay.visible = building
	%DPad.visible = not building and (not _wide or touch)
	if building:
		%ShiftPad.hide()
	_board.refresh()

	var back: Color = Worlds.ALL[maze.worlds[view]].back
	create_tween().tween_property(%Back, "color", back, 0.3)
	%Mode.text = "Play" if building else "Build"
	%StageName.text = "Build a stage" if building else ("Your stage" if stage < 0 else stages[stage].title)
	for i in stages.size():
		(%Stages.get_child(i) as Button).set_pressed_no_signal(i == stage and not building)
		%Stages.get_child(i).queue_redraw()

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
	%Keys.visible = not touch
	%Keys.text = _keys_text(maze)
	if building:
		%Say.hide()
		_toast("")
		return

	%Steps.text = "%d %s%s" % [now.steps, "step" if now.steps == 1 else "steps", ", has key" if now.key else ""]
	%Undo.disabled = _play.past.is_empty()
	var words := _play.note
	if words == "" and now.poison > 0:
		words = "Poison: %d %s left" % [now.poison, "move" if now.poison == 1 else "moves"]
	elif words == "" and now.steps == 0 and stage >= 0:
		words = stages[stage].hint
		if stage == 0 and not touch and _wide:
			words += "\n" + %Keys.text
	_toast("" if now.over() else words, Color("ffb3e6") if now.poison > 0 and _play.note == "" else Color.WHITE)
	var rest := 0.3 if now.over() else 1.0
	%DPad.modulate.a = rest
	%ShiftPad.modulate.a = rest
	_show_say()


func _keys_text(maze: Maze) -> String:
	return "Arrows or WASD walk, hold to keep going. " + ("Space shifts; hold a round button to look first. " if maze.maps.size() > 1 else "") \
		+ ("If two worlds are open, E goes up and Q goes down. " if maze.maps.size() > 2 else "") \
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
	%Say.visible = now.over() and not _play.busy
	if not %Say.visible:
		return
	for c in %SayButtons.get_children():
		%SayButtons.remove_child(c)
		c.queue_free()
	if now.won:
		%SayTitle.text = "Out of the maze"
		%SayText.text = "%d steps, the shortest way there is." % now.steps if now.steps == _shortest \
			else "%d steps. The shortest way takes %d." % [now.steps, _shortest]
		if stage < 0:
			_say_button("Back to building", build)
		elif stage < stages.size() - 1:
			_say_button("Next stage", open_stage.bind(stage + 1))
		_say_button("Play again", _play.restart)
	else:
		%SayTitle.text = "The poison won" if now.dead == "poison" else "Ouch, spikes"
		%SayText.text = "Undo as far back as you like."
		_say_button("Undo", _play.undo)
		_say_button("Restart", _play.restart)
	_place_say()


func _say_button(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = FOCUS_NONE
	var first := %SayButtons.get_child_count() == 0
	for s: String in ["normal", "hover"]:
		var box: StyleBoxFlat = get_theme_stylebox(s, "Button").duplicate()
		box.bg_color = INK if first else Color("e4d6bd")
		b.add_theme_stylebox_override(s, box)
	if not first:
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
	b.pressed.connect(action)
	%SayButtons.add_child(b)


func _place_say() -> void:
	%Say.size = Vector2(minf(size.x - EDGE * 2, 340), 0)
	var y: float = size.y - EDGE - _safe_edges().y - %Say.size.y
	var her := _board.maze_rect().position.y + _play.now.pos.y * _board.tile
	if _wide and her > size.y / 2:   # not on top of her
		y = EDGE
	%Say.position = Vector2((size.x - %Say.size.x) / 2, y).round()


## What the tiles in this stage do.
func _show_help() -> void:
	for c in %HelpTiles.get_children():
		c.queue_free()
	for tile in "E#*~+x":   # k and D (key, door) are left out for now
		if not _board.building and not _play.maze.holds(tile):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(40, 50)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.draw.connect(func() -> void: Worlds.draw_icon(icon, tile, Vector2.ZERO, 2.5))
		var text := Label.new()
		text.text = "%s\n%s" % Worlds.TILES[tile]
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(icon)
		row.add_child(text)
		%HelpTiles.add_child(row)
	%Help.show()
