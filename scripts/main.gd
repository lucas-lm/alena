extends Control
## The screen around the board: stage buttons, map pictures, controls and texts.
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
		_sound.beep(520, 0.1))
	%Guide.pressed.connect(_show_help)
	%Menu.pressed.connect(_show_help)
	%CloseHelp.pressed.connect(%Help.hide)
	%BarPlay.pressed.connect(func() -> void: open_stage(maxi(stage, 0)))
	_board.resized.connect(_place_say)
	%Say.resized.connect(_place_say)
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


func _on_move(_from: Rules.State, dir: String, kind: String) -> void:
	match kind:
		"bump":
			_sound.beep(110, 0.08)
		"walk":
			_sound.beep(210, 0.07)
		"shift":
			_sound.beep(140, 0.3)
			_sound.beep(620 if dir == "U" else 420, 0.22)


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
	if rebuilt:
		_make_maps()
	_refresh()


# ---- Layout and texts ----

func _wide() -> bool:
	return size.x >= 600


## A phone held upright: the maze always takes the full width, and everything else fits in what is left.
func _phone() -> bool:
	var win := get_window().size
	return win.x < win.y * 0.7


const BAR := 42.0          ## heights on a phone, in our own units
const CONTROLS := 178.0    ## text and buttons under the maze
const STRIP := 48.0        ## the row of small maps

## Gives the maze the full width and all the height there is. Very short screens lose the small maps first.
func _fit_phone() -> void:
	var maze := _builder.maze if _board.building else _play.maze
	var full := size.x * maze.height / maze.width
	var room := size.y - BAR - CONTROLS
	if not _board.building:
		%Maps.visible = maze.maps.size() > 1 and room - STRIP >= size.x * 0.75
		_board.custom_minimum_size.y = maxf(room - (STRIP if %Maps.visible else 0.0), 200)
		return
	%Maps.visible = _board.building or (maze.maps.size() > 1 and room - STRIP >= full)
	_board.custom_minimum_size.y = minf(full, maxf(room, 200))


## Touch screens held sideways: arrows on the left, maze in the middle, shift buttons on the right.
func _sideways() -> bool:
	return _wide() and touch


func _arrange() -> void:
	# Our own units: tall phones and computers are laid out on 390 x 760; a phone on its side gets larger controls.
	var win := get_window()
	var flat_phone := touch and win.size.x > win.size.y * 1.6
	var phone := _phone()
	var units := Vector2i(760, 430) if flat_phone else (Vector2i(390, 400) if phone else Vector2i(390, 760))
	if win.content_scale_size != units:
		win.content_scale_size = units
	var wide := _wide()
	var sideways := _sideways()
	%Body.vertical = not wide
	var edge := maxi(12, int((size.x - 1000) / 2)) if wide else (8 if phone else 12)
	var top := 4 if phone else 10
	for side: String in ["left", "right"]:
		%Margin.add_theme_constant_override("margin_" + side, edge)
	var safe := _safe_edges()
	%Margin.add_theme_constant_override("margin_top", top + int(safe.x))
	%Margin.add_theme_constant_override("margin_bottom", top + int(safe.y))
	%Maps.vertical = wide and not sideways
	_move(%Info, %Left if sideways else %Side, 0 if wide else -1)
	%Info.visible = not phone
	%Bar.visible = phone
	%Header.visible = not phone
	_move(%StageName, %Bar if phone else %Info, 1 if phone else 0)
	%StageName.size_flags_horizontal = SIZE_EXPAND_FILL
	%StageName.autowrap_mode = TextServer.AUTOWRAP_OFF if phone else TextServer.AUTOWRAP_WORD
	%StageName.clip_text = phone
	%StageName.add_theme_font_size_override("font_size", 18 if phone else 24)
	for b: Control in [%Undo, %Restart]:
		_move(b, %Bar if phone else %Status, -1)
	for b: Control in [%Mode, %SoundButton, %Stages]:
		_move(b, %MenuBox if phone else %Header, -1)
	if not phone:
		%Header.move_child(%Guide, 2)
	%Page.add_theme_constant_override("separation", 4 if phone else 8)
	%Side.add_theme_constant_override("separation", 4 if phone else 8)
	%Playing.add_theme_constant_override("separation", 4 if phone else 8)
	%Body.add_theme_constant_override("separation", 4 if phone else 10)
	%Steps.custom_minimum_size.y = 38 if phone else 0
	%Steps.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	%Steps.add_theme_font_size_override("font_size", 14 if phone else 16)
	_board.bleed = edge if phone else 0
	_board.size_flags_vertical = SIZE_FILL if phone else SIZE_EXPAND_FILL
	_board.custom_minimum_size.y = 0
	%Scroll.size_flags_vertical = SIZE_EXPAND_FILL if phone or wide else SIZE_FILL
	_move(%DPad, %Left if sideways else %Pad, -1 if sideways else 0)
	%DPad.visible = not wide or touch
	%DPad.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_END if sideways else SIZE_SHRINK_CENTER
	# sideways, the shift buttons sink to the corner where the right thumb rests
	var fill := SIZE_EXPAND_FILL if sideways or phone else SIZE_FILL
	%Side.size_flags_vertical = fill
	%Playing.size_flags_vertical = fill
	%Pad.size_flags_vertical = fill
	%ShiftPad.size_flags_vertical = SIZE_SHRINK_END if sideways else SIZE_SHRINK_CENTER
	%Playing.move_child(%Pad, 1 if sideways or phone else 0)
	if _play.maze:
		_make_maps()
		_refresh()


func _move(node: Control, to: Container, place: int) -> void:
	if node.get_parent() != to:
		node.reparent(to, false)
	to.move_child(node, place)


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
	var wide := _wide()
	var phone := _phone()
	if phone:
		_fit_phone()
	%Undo.visible = not (phone and building)
	%Restart.visible = %Undo.visible
	%BarPlay.visible = building
	%Left.visible = _sideways()
	%DPad.modulate.a = 0.0 if building else 1.0
	_board.refresh()

	var back: Color = Worlds.ALL[maze.worlds[view]].back
	create_tween().tween_property(%Back, "color", back, 0.3)
	%Mode.text = "Play" if building else "Build"
	%Playing.visible = not building
	%Builder.visible = building
	# On a phone the builder scrolls under the board; while playing everything fits.
	%Scroll.custom_minimum_size = Vector2(250 if _sideways() else 260, 0) if wide else Vector2(0, size.y * 0.45 if building and not phone else 0.0)
	%Scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if wide or building else ScrollContainer.SCROLL_MODE_DISABLED
	%StageName.text = "Build a stage" if building else ("Your stage" if stage < 0 else stages[stage].title)
	%Hint.text = "Pick a map and a tile, then paint on the board." if building else ("Made in the builder." if stage < 0 else stages[stage].hint)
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
		b.wide = wide and not _sideways()
		b.slim = phone
		if building:
			b.detail = ""
		elif b.z == now.pos.z:
			b.detail = "Alena is here"
		elif b.shown:
			b.detail = "Just looking"
		else:
			b.detail = "Too far to shift" if absi(b.z - now.pos.z) > 1 else _play.describe(b.z)
		b.refresh()
	if building:
		%Say.hide()
		return

	var steps := "%d %s" % [now.steps, "step" if now.steps == 1 else "steps"]
	if now.key:
		steps += ", has key"
	if now.poison > 0:
		steps += "\nPoison: %d moves left" % now.poison
	if phone and now.steps == 0:
		steps = %Hint.text          # there is no other place for the hint on a phone
	elif phone:
		steps = steps.replace("\n", ". ")
	%Steps.text = _play.note if _play.note != "" else steps
	%Steps.modulate = Color("ffb3e6") if now.poison > 0 else Color.WHITE
	%Undo.disabled = _play.past.is_empty()
	%Keys.visible = wide and not touch
	%Keys.text = "Arrows or WASD walk, hold to keep going. " + ("Space shifts; hold a round button to look first. " if maze.maps.size() > 1 else "") \
		+ ("If two worlds are open, E goes up and Q goes down. " if maze.maps.size() > 2 else "") \
		+ "Z undoes, R restarts. Or click where to go."
	_show_say()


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
	var r := _board.map_rect()
	%Say.size = Vector2(r.size.x, 0)
	%Say.position = Vector2(r.position.x, r.end.y - %Say.size.y)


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
