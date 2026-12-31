extends Control
## Everything that floats over the world: buttons, map pictures, controls and texts, and the menu.
## To add a stage: right-click stages/ > New Resource > StageData, then drag it into "Stages" in the inspector.

@export var stages: Array[StageData] = []

static var records := "user://records.cfg"
const INK := Color("2b2233")
const UNDO := false      ## Undo is put away for now: its button, its key and what the texts say about it. play.gd can still do it

var touch := DisplayServer.is_touchscreen_available()
var stage := 0
var _best := ConfigFile.new()
var _passage := Passage.new()      ## the rift from one screen to the next

@onready var _play: Play = %Play
@onready var _board: Board = %Board
@onready var _sound: Sound = %Sound


func _ready() -> void:
	_best.load(records)
	_use_language(_best.get_value("game", "language", Language.fitting(Language.now())))
	_make_languages()
	_forget_numbers()
	_board.setup(_play)
	%Tips.setup(_play, _board, %DPad, %ShiftPad, %Maps)
	_play.changed.connect(_refresh)
	_play.animate.connect(_on_move)
	_play.ended.connect(_on_ended)
	_board.tapped.connect(_play.walk_to)
	_board.swiped.connect(_play.press)
	_board.lifted.connect(_play.release)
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
		_pass_through()
		_play.restart())
	%AudioButton.pressed.connect(_show_audio)
	%Title.settings_pressed.connect(_show_settings)
	%MusicVolume.changed.connect(_on_volume.bind(%MusicVolume, "music"))
	%SoundVolume.changed.connect(_on_volume.bind(%SoundVolume, "sounds"))
	%Title.play_pressed.connect(func() -> void: open_stage(_next_stage()))
	%Title.stages_pressed.connect(show_stages)
	%Title.home_pressed.connect(show_title)
	%Title.about_pressed.connect(show_credits)
	%Credits.closed.connect(show_title)
	%Album.chosen.connect(open_stage)
	%Album.closed.connect(show_title)
	_on_paper(%ElementsBack, true)
	%ToElements.pressed.connect(_show_elements)
	%ElementsBack.pressed.connect(_leave_page)
	%ToTitle.pressed.connect(show_title)
	%Menu.pressed.connect(_show_help)
	%CloseHelp.pressed.connect(%Help.hide)
	%Help.gui_input.connect(func(event: InputEvent) -> void:     # a tap beside the sheet closes it too
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			%Help.hide())
	%Say.resized.connect(_place_say)
	%Toast.draw.connect(_draw_toast)
	%Maps.draw.connect(_draw_cord)
	resized.connect(_arrange)
	_arrange()
	for b: BaseButton in find_children("*", "BaseButton", true, false):
		if b != %Undo:
			b.pressed.connect(_sound.say.bind("tap"))
	%Title.entered.connect(_sound.music)
	add_child(_passage)
	_load_volumes()
	if "--cloak" in OS.get_cmdline_user_args():      # hidden: Alena in a dark cloak
		Worlds.ALENA = load("res://art/alena_cloak.png")
	_choose_exits()
	_choose_colors()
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


## "--exits" shows a button that goes through Worlds.EXITS, and so does X. "--exit=2" starts with the second one.
func _choose_exits() -> void:
	Worlds.exit = Worlds.LIGHT_PORTAL
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--exit="):
			Worlds.exit = clampi(int(arg.trim_prefix("--exit=")) - 1, 0, Worlds.EXITS.size() - 1)
	if not "--exits" in OS.get_cmdline_user_args():
		return
	_try_out(KEY_X, func() -> String: return "%d/%d  %s" % [Worlds.exit + 1, Worlds.EXITS.size(), Worlds.EXITS[Worlds.exit].name],
		func() -> void: Worlds.exit = (Worlds.exit + 1) % Worlds.EXITS.size())


## "--colors" shows a button that goes through the colours of her bow and scarf, and so does C.
func _choose_colors() -> void:
	if not "--colors" in OS.get_cmdline_user_args():
		return
	var looks: Array[String] = ["alena", "alena_wine", "alena_plum", "alena_violet", "alena_midnight", "alena_black"]
	var names: Array[String] = ["Red (now)", "Wine", "Plum", "Violet", "Midnight", "Black"]
	var at := [0]
	_try_out(KEY_C, func() -> String: return "%d/%d  %s" % [at[0] + 1, looks.size(), names[at[0]]],
		func() -> void:
			at[0] = (at[0] + 1) % looks.size()
			Worlds.ALENA = load("res://art/%s.png" % looks[at[0]]))


## A button over the world, only for trying something out. words: what is on it; go_on: what it does.
func _try_out(code: Key, words: Callable, go_on: Callable) -> void:
	var next := Button.new()
	next.name = "TryOut"
	next.focus_mode = Control.FOCUS_NONE
	next.add_theme_font_override("font", preload("res://fonts/AtkinsonHyperlegible.ttf"))
	next.add_theme_font_size_override("font_size", 15)
	var back := StyleBoxFlat.new()
	back.bg_color = Color("422e60")
	back.border_color = Color("fff3d6")
	back.set_border_width_all(2)
	back.set_corner_radius_all(4)
	back.set_content_margin_all(7)
	for state: String in ["normal", "hover", "pressed"]:
		next.add_theme_stylebox_override(state, back)
	var key := InputEventKey.new()
	key.physical_keycode = code
	next.shortcut = Shortcut.new()
	next.shortcut.events = [key]
	next.shortcut_in_tooltip = false
	var show_name := func() -> void:
		next.text = words.call()
		next.reset_size()
	next.pressed.connect(func() -> void:
		go_on.call()
		show_name.call()
		_board.refresh())
	%Hud.add_child(next)
	var place := func() -> void:      # below the name of the stage, and at the bottom where the hint is up there
		var top: float = %Menu.position.y + BUTTON + 6
		next.position = Vector2(size.x - EDGE - next.size.x, top) if size.x < 500 else Vector2((size.x - next.size.x) / 2, size.y - EDGE - next.size.y)
	next.resized.connect(place)
	%Menu.item_rect_changed.connect(place)
	resized.connect(place)
	show_name.call()


# ---- Screens: the title, the album of the stages and a stage ----

var _titled := false       ## the title screen shows
var _ended := false        ## it shows the ending
var _leaving := false      ## the last stage is finished, and the curtain falls before the ending
var _fall: Tween           ## the curtain

## Hides the other screens and opens a rift into the new one, so nothing changes with a jump.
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
	if not stays or not title and not album:      # from one stage to the next, only the stage changes
		_pass_through()


## Opens a rift in a picture of the screen as it is now. Call it before or right after changing something: the picture is from the last frame.
func _pass_through() -> void:
	if _fall:
		_fall.kill()
	%Curtain.hide()
	if _board.still:
		return
	if Engine.get_frames_drawn() > 2:
		_passage.open(_where_she_is)
	else:        # the game has only just started, so there is no picture yet
		_draw_curtain(1.0)
		_fall.tween_property(%Curtain, "modulate:a", 0.0, 0.3)
		_fall.tween_callback(%Curtain.hide)


## Where the rift opens on the screen that shows now, in our own units.
func _where_she_is() -> Vector2:
	if %Credits.visible:
		return %Title._about.get_global_rect().get_center()
	if _titled:
		return %Title.her_box().get_center()
	if %Album.visible:
		return %Album.middle()
	return _board.maze_rect().position + (Vector2(_play.now.pos.x, _play.now.pos.y) + Vector2(0.5, 0.4)) * _board.tile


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
	_fall.tween_property(%Curtain, "modulate:a", 1.0, 0.5).set_delay(Worlds.EXITS[Worlds.exit].time - 0.45)
	_fall.tween_callback(show_ending)


func show_ending() -> void:
	_play.calm()
	_change_screen(true, false, true)
	%Title.end(_result())


func show_title() -> void:
	_change_screen(true, false)
	stage = _next_stage()
	%Tips.open("")
	_play.open(Maze.parse(stages[stage].map))      # out of sight, but the layout needs one
	_make_maps()
	_layout()
	_refresh()
	%Title.open(not _best.has_section("steps") and not _best.has_section_key("game", "last"), _next_words())


## The stage that the big button goes to.
func _next_words() -> String:
	return "%d  %s" % [stage + 1, tr(stages[stage].title)]


## Opened from the title screen only: in a stage, the way on is the next stage.
func show_stages() -> void:
	_play.calm()
	var done: Array[bool] = []
	for i in stages.size():
		done.append(_best.has_section_key("steps", _key(i)))
	_change_screen(false, true)
	%Album.open(stages, done, stage)


## They belong to the title screen, and lead back to it.
func show_credits() -> void:
	%Credits.open()
	%Title.hide()
	_pass_through()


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


## The music and the sounds are on and at full volume until the player changes them.
func _load_volumes() -> void:
	var usual: bool = _best.get_value("game", "sound", true)      # there was one switch for both before 2026-12-30
	for bar: Array in [[%MusicVolume, "music"], [%SoundVolume, "sounds"]]:
		bar[0].put(clampi(_best.get_value("game", bar[1], Sound.STEPS), 0, Sound.STEPS), _best.get_value("game", bar[1] + "_on", usual))
	_use_volumes()


func _use_volumes() -> void:
	_sound.music_volume = %MusicVolume.volume if %MusicVolume.on else 0
	_sound.sound_volume = %SoundVolume.volume if %SoundVolume.on else 0


## what: "music" or "sounds", as in the records. A footstep tells how loud the sounds are now.
func _on_volume(bar: VolumeBar, what: String) -> void:
	var moved: bool = bar.volume != _best.get_value("game", what, Sound.STEPS)
	_use_volumes()
	if moved and bar == %SoundVolume:
		_sound.step(Sound.KINDS[maxi(_sound.world, 0)])
	_best.set_value("game", what, bar.volume)
	_best.set_value("game", what + "_on", bar.on)
	_best.save(records)


func open_stage(n: int) -> void:
	_change_screen(false, false)
	stage = n
	if _best.get_value("game", "last", "") != _key(n):
		_best.set_value("game", "last", _key(n))
		_best.save(records)
	_play.open(Maze.parse(stages[n].map))
	%Tips.open(_key(n))
	_board.guided = %Tips.on
	_make_maps()
	_layout()
	_refresh()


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
	if not UNDO:
		return
	if not _play.past.is_empty():
		_sound.say("undo")
	_play.undo()


func _on_move(_from: Rules.State, dir: String, kind: String) -> void:
	var pos := _play.now.pos
	var world: int = _play.maze.worlds[pos.z]
	var ground := Sound.KINDS[world]
	if kind == "shift":
		_sound.shift(dir == "U")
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
	if _play.now.steps < _best.get_value("steps", _key(stage), 100000):
		_best.set_value("steps", _key(stage), _play.now.steps)
		_best.save(records)
	if stage == stages.size() - 1 and _all_done():
		_leave()


# ---- Layout and texts ----

const EDGE := 10.0         ## from the edge of the screen to a control, in our own units
const BUTTON := 44.0
const CHIP := 46.0         ## a minimap, where there is room for it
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
	%Undo.visible = UNDO
	_put(%Undo, Vector2(size.x - EDGE - BUTTON, top), Vector2(BUTTON, BUTTON))
	var name_at := EDGE + BUTTON + 10
	_put(%StageName, Vector2(name_at, top), Vector2((%Undo.position.x - 6 if UNDO else size.x - EDGE) - name_at, 24))
	_put(%Steps, Vector2(name_at, top + 23), Vector2(140, 20))
	_put(%DPad, Vector2(EDGE, bottom - %DPad.custom_minimum_size.y), %DPad.custom_minimum_size)
	_put(%ShiftPad, Vector2(size.x - EDGE, bottom) - %ShiftPad.custom_minimum_size, %ShiftPad.custom_minimum_size)

	# the minimaps are a stack, like the worlds. On an upright phone it has to fit on the outer wall at the left
	var maze := _play.maze
	# on a big map they may lie over tiles, because the camera keeps her out from under them
	var wall := (size.x - float(maze.width) * _board.tile) / 2 + _board.tile
	var chip := CHIP if maze.big() else clampf(floorf(wall) - 2, 20, CHIP)
	for b: MapButton in %Maps.get_children():
		b.custom_minimum_size = Vector2(chip, chip)
	var at := Vector2(EDGE if maze.big() else minf(EDGE, floorf(wall - chip) - 1), top + BUTTON + 6)
	_put(%Maps, at, Vector2.ZERO)
	_board.corner = Rect2(at, %Maps.get_combined_minimum_size()).grow(4) if %Maps.visible else Rect2()
	_put(_board, Vector2.ZERO, size)
	%DPad.visible = not _wide or touch
	%Tips.refit(_wide, over)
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
	var maze := _play.maze
	for c in %Maps.get_children():
		%Maps.remove_child(c)
		c.queue_free()
	%Maps.visible = maze.maps.size() > 1
	for z in maze.maps.size():
		var b := MapButton.new()
		b.z = z
		b.custom_minimum_size = Vector2(CHIP, CHIP)
		b.pressed.connect(func() -> void:
			_play.look(z)
			if _play.view != _play.now.pos.z or _play.far:
				_sound.say("look"))
		%Maps.add_child(b)


## The minimaps hang on one cord, from the top world to the bottom one.
func _draw_cord() -> void:
	var x: float = roundf(%Maps.size.x / 2)
	%Maps.draw_rect(Rect2(x - 3, 4, 6, %Maps.size.y - 8), IconButton.INK)
	%Maps.draw_rect(Rect2(x - 2, 4, 3, %Maps.size.y - 8), Color("c9a05a"))


func _refresh() -> void:
	var maze := _play.maze
	var now := _play.now
	var view := now.pos.z if _play.busy else _play.view
	%DPad.visible = not _wide or touch
	_board.refresh()
	if not _titled:
		_sound.music(maze.worlds[now.pos.z])

	var back: Color = Worlds.ALL[maze.worlds[view]].back
	create_tween().tween_property(%Back, "color", back, 0.3)
	%StageName.text = stages[stage].title

	if %Maps.get_child_count() != maze.maps.size():
		_make_maps()
	for b: MapButton in %Maps.get_children():
		b.maze = maze
		b.state = now
		b.shown = b.z == view
		b.here = b.z == now.pos.z
		if b.z == now.pos.z:
			b.detail = tr("Alena is here")
		elif b.shown:
			b.detail = tr("Just looking")
		else:
			b.detail = tr("Too far to shift") if absi(b.z - now.pos.z) > 1 else _play.describe(b.z)
		b.refresh()
	%Keys.text = _keys_text(maze)

	%Steps.text = tr_n("%d step", "%d steps", now.steps) % now.steps
	%Undo.disabled = _play.past.is_empty()
	%Restart.disabled = now.steps == 0
	var words := _play.note
	if words == "" and now.poison > 0:
		words = tr_n("Poison: %d step left", "Poison: %d steps left", now.poison) % now.poison
	elif words == "" and now.steps == 0 and not %Tips.on:
		words = tr(stages[stage].hint)
	_toast("" if now.over() else words, Color("ffb3e6") if now.poison > 0 and _play.note == "" else Color.WHITE)
	var rest := 0.3 if now.over() else 1.0
	%DPad.modulate.a = rest
	%ShiftPad.modulate.a = rest
	_show_say()


## How to play, for the guide: with fingers or with keys.
func _keys_text(maze: Maze) -> String:
	var shifts := maze.maps.size() > 1
	var lines: Array[String] = []
	if touch:
		lines.append(tr("Swipe to walk. Keep your finger down to go on, and slide it to turn. Or use the arrows, or tap a tile."))
		if shifts:
			lines.append(tr("Tap a round button to shift. Hold it to only look: let go, and you are back."))
			lines.append(tr("Tap a minimap to see that world."))
		if UNDO:
			lines.append(tr("At the top right is Undo, one step at a time."))
		lines.append(tr("Restart is in the menu."))
		return "\n".join(lines)
	lines.append(tr("Arrows or WASD walk, hold to keep going."))
	if shifts:
		lines.append(tr("E shifts to the world above, Q to the one below; hold a round button to only look."))
	if UNDO:
		lines.append(tr("Z undoes."))
	lines.append(tr("R restarts. Or click where to go."))
	return " ".join(lines)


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
		var at := Vector2(size.x - EDGE - %Toast.size.x, %Menu.position.y + (BUTTON + 8 if UNDO else 0.0))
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
	var was: bool = %Say.visible
	%Say.visible = now.over() and not _play.busy and not _leaving and not _ended
	if not %Say.visible:
		return
	for c in %SayButtons.get_children():
		%SayButtons.remove_child(c)
		c.queue_free()
	%SayText.visible = now.won or UNDO
	if now.won:
		%SayTitle.text = "Out of the maze"
		%SayText.text = _result()
		if stage < stages.size() - 1:
			_say_button("Next stage", open_stage.bind(stage + 1))
		_say_button("Replay", func() -> void:
			_pass_through()
			_play.restart())
		if stage == stages.size() - 1:
			_say_button("Quit", show_title)
	else:
		%SayTitle.text = "The poison won" if now.dead == "poison" else "Ouch, spikes"
		%SayText.text = "Undo as far back as you like."
		if UNDO:
			_say_button("Undo", _play.undo)
		_say_button("Restart", _ask_restart)
	_place_say()
	if not was:
		_arrive(%Say, Worlds.EXITS[Worlds.exit].time * 0.8 if now.won else 0.0)


var _arriving: Tween

## A sheet or a panel comes softly: it fades in and grows the last bit. It can be used at once.
func _arrive(what: Control, wait := 0.0) -> void:
	if _arriving:
		_arriving.kill()
	what.scale = Vector2.ONE
	what.modulate.a = 1.0
	if _board.still:
		return
	var grow := func(p: float) -> void:
		what.pivot_offset = what.size / 2
		what.scale = Vector2.ONE * lerpf(0.9, 1.0, p)
		what.modulate.a = clampf(p * 1.6, 0.0, 1.0)
	grow.call(0.0)
	_arriving = create_tween()
	_arriving.tween_method(grow, 0.0, 1.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)


func _result() -> String:
	var steps := _play.now.steps
	var shortest := stages[stage].shortest
	return tr("%d steps, the shortest way there is.") % steps if steps == shortest else tr("%d steps. The shortest way takes %d.") % [steps, shortest]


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
	var off := StyleBoxFlat.new()
	off.bg_color = Color("e4d6bd", 0.45)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.35))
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
	%HelpTitle.text = "Paused"
	_options = %MenuBox
	_pick_option(0)
	_open_sheet(_options)


## Restarting loses the steps for good, so it asks first, unless there is nothing to lose. Without Undo, a lost run is nothing to keep.
func _ask_restart() -> void:
	if _play.now.steps == 0:
		return
	if _play.now.won or _play.now.over() and not UNDO:
		%Help.hide()
		_pass_through()
		_play.restart()
		return
	_play.calm()
	%HelpTitle.text = "Restart?"
	%AskText.text = "You will lose your progress in this stage.\nAre you sure?"
	_options = %AskBox
	_pick_option(0)
	_open_sheet(_options)


func _pick_option(n: int) -> void:
	n = clampi(n, 0, _options.get_child_count() - 1)
	while (_options.get_child(n) as Button).disabled:      # Restart, before the first step. It is never the first or the last one
		n += -1 if n < _option else 1
	_option = n
	for i in _options.get_child_count():
		_on_paper(_options.get_child(i), i == _option)


func _help_input(event: InputEvent) -> void:
	var yes := event.is_action_pressed("ui_accept")
	var back := event.is_action_pressed("ui_cancel")
	var way := int(event.is_action_pressed("walk_down", true)) - int(event.is_action_pressed("walk_up", true))
	if %AudioBox.visible:
		var bar: VolumeBar = [%MusicVolume, %SoundVolume, null, null][_option]
		var languages: bool = _option == 2 and %LanguageBox.visible
		var more := int(event.is_action_pressed("walk_right", true)) - int(event.is_action_pressed("walk_left", true))
		if back or yes and bar == null and not languages:
			_leave_page()
		elif languages and (yes or more != 0):      # left and right go to the one beside it, and Enter goes around
			var at := Language.ALL.keys().find(Language.now()) + (1 if yes else more)
			var many := Language.ALL.size()
			_choose_language(Language.ALL.keys()[at % many if yes else clampi(at, 0, many - 1)])
		elif yes:
			bar.flip()
		elif more != 0 and bar:
			bar.nudge(more)
		elif way != 0:
			_pick_volume(_option + way)
	elif %HelpTiles.visible:
		if yes or back:
			_leave_page()
		%HelpScroll.scroll_vertical += way * 60
	elif back:
		%Help.hide()
	elif yes:
		(_options.get_child(_option) as Button).pressed.emit()
	elif way != 0:
		_pick_option(_option + way)


## A page of the menu: how loud the music and the sounds are.
func _show_audio() -> void:
	%HelpTitle.text = "Audio"
	_open_sheet(%AudioBox)
	_pick_volume(0)


## The page of the title screen: the same volumes, and the languages below them.
func _show_settings() -> void:
	%HelpTitle.text = "Settings"
	_open_sheet(%AudioBox, %LanguageBox)
	_pick_volume(0)


## What the keys change: the music, the sounds, on the title screen the language, or the button below them.
## Fingers do not need to see which one it is.
func _pick_volume(n: int) -> void:
	var last := 3 if %LanguageBox.visible else 2
	_option = clampi(n, 0, last)
	%MusicVolume.picked = _option == 0 and not touch
	%SoundVolume.picked = _option == 1 and not touch
	%LanguageBox.queue_redraw()
	_on_paper(%ElementsBack, _option == last or touch)


# ---- The language: a part of the settings on the title screen ----

func _make_languages() -> void:
	for code: String in Language.ALL:
		var b := Button.new()
		b.text = Language.ALL[code]
		b.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(_choose_language.bind(code))
		%Languages.add_child(b)
	%LanguageBox.draw.connect(func() -> void:
		if _option == 2 and not touch:
			%LanguageBox.draw_rect(Rect2(Vector2.ZERO, %LanguageBox.size).grow(4), Color(VolumeBar.PALE, 0.55)))
	_mark_language()


## The one in use is dark.
func _mark_language() -> void:
	for i in Language.ALL.size():
		_on_paper(%Languages.get_child(i), Language.ALL.keys()[i] == Language.now())


## The device decides until the player has picked one. The new words come through a rift, like a new screen, and the page stays open.
func _choose_language(code: String) -> void:
	_best.set_value("game", "language", code)
	_best.save(records)
	if code != Language.now():
		_pass_through()
		_use_language(code)
		%Title.name_next(_next_words())
		_mark_language()


func _use_language(code: String) -> void:
	Language.use(code)
	if OS.has_feature("web"):      # the loading screen comes before the records can be read, so the page remembers it too
		var page := JavaScriptBridge.get_interface("loading")
		if page:
			page.speak(Language.now(), _best.has_section_key("game", "language"))


## Back from a page to the menu, or to the title screen.
func _leave_page() -> void:
	if _titled:
		%Help.hide()
	else:
		_show_help()


## Another page of the menu: the text about this stage, and what each tile in it does.
func _show_elements() -> void:
	%HelpTitle.text = "Guide"
	_on_paper(%ElementsBack, true)
	%AboutTitle.text = stages[stage].title
	%AboutText.text = stages[stage].hint
	for c in %HelpTiles.get_children():
		c.queue_free()
	for tile in "E#wv=*~+x":
		if not _play.maze.holds(tile):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(32, 40)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.draw.connect(func() -> void: Worlds.draw_icon(icon, tile, Vector2.ZERO, 2.0))
		var text := Label.new()
		text.text = "%s\n%s" % [tr(Worlds.TILES[tile][0]), tr(Worlds.TILES[tile][1])]
		text.add_theme_color_override("font_color", INK)
		text.add_theme_font_size_override("font_size", 15)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(icon)
		row.add_child(text)
		%HelpTiles.add_child(row)
	_open_sheet(%HelpTiles)


## page: %MenuBox, %AskBox, %AudioBox or %HelpTiles. more: what stands below it.
func _open_sheet(page: Control, more: Control = null) -> void:
	var elements := page == %HelpTiles
	%MenuBox.visible = page == %MenuBox
	%AskBox.visible = page == %AskBox
	%AudioBox.visible = page == %AudioBox
	%LanguageBox.visible = more == %LanguageBox
	%AskText.visible = %AskBox.visible
	%HelpTiles.visible = elements
	%About.visible = elements and %AboutText.text != ""
	%Keys.visible = elements
	%ElementsBack.visible = elements or page == %AudioBox
	%HelpScroll.scroll_vertical = 0
	var was: bool = %Help.visible
	%Help.show()
	if not elements:
		_fit_help()
		_arrive(%HelpPaper)
		if not was and not _board.still:
			%Help.self_modulate.a = 0.0
			create_tween().tween_property(%Help, "self_modulate:a", 1.0, 0.18)
		else:
			%Help.self_modulate.a = 1.0
		return
	%HelpPaper.modulate.a = 0.0             # wrapped texts know their height a frame later
	_fit_help()
	await get_tree().process_frame
	await get_tree().process_frame
	_fit_help()
	%HelpPaper.modulate.a = 1.0
	_arrive(%HelpPaper)


## The sheet is as high as what is on it, and the middle scrolls if that is more than the screen.
func _fit_help() -> void:
	var elements: bool = %HelpTiles.visible
	var rest := 160.0 if %ElementsBack.visible else 100.0       # the heading, the edges and the button below
	%HelpScroll.custom_minimum_size = Vector2(minf(size.x - 60, 360 if elements else 270), minf(%HelpList.get_combined_minimum_size().y, size.y - rest))
