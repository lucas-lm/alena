extends SceneTree
## godot --headless --path . -s tests/run.gd
## Checks the rules and the stages, then plays every stage through the real scene.

var _failed := 0


func _initialize() -> void:
	_run()


func check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("FAILED  ", what)


func rule(what: String, map: String, moves: String, ends: Vector3i, poison := 0, end := "") -> void:
	var maze := Maze.parse(map)
	var s := Rules.begin(maze)
	for m in moves:
		var next := Rules.step(maze, s, m)
		if next:
			s = next
	var how := "won" if s.won else s.dead
	check(maze.error == "" and s.pos == ends and s.poison == poison and how == end,
		"%s: ended at %s, poison %d, %s %s" % [what, s.pos, s.poison, how, maze.error])


func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func press(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)


func click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)


func touch(finger: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func drag(finger: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = root.get_final_transform() * at
	Input.parse_input_event(e)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _controls(main: Control) -> Array[Control]:
	var all: Array[Control] = []
	for id: String in ["DPad", "ShiftPad", "Menu", "Undo", "Maps", "Toast"]:
		var c: Control = main.get_node("%" + id)
		if c.is_visible_in_tree() and (id != "Toast" or main._said != ""):
			all.append(c)
	return all


## Every control is on the screen, apart from the others, and only over the outer walls of a small maze.
func _check_controls(main: Control, where: String) -> void:
	var board: Board = main.get_node("%Board")
	var inside := board.maze_rect().grow(-board.tile - 0.1)
	var all := _controls(main)
	for c in all:
		var r := c.get_global_rect()
		check(Rect2(Vector2.ZERO, main.size).grow(1).encloses(r), "%s: %s is on screen: %s" % [where, c.name, r])
		if not main.get_node("%Play").maze.big():
			check(not r.intersects(inside), "%s: %s is clear of the maze: %s, %s" % [where, c.name, r, inside])
		for other in all:
			if c.get_index() < other.get_index():
				# the upper left corner of the arrows is empty
				var corner := c.name == "DPad" and other.name == "Maps" and other.get_global_rect().end.x < r.position.x + 60 and other.get_global_rect().end.y < r.position.y + 58
				check(corner or not r.intersects(other.get_global_rect()), "%s: %s and %s overlap" % [where, c.name, other.name])


func _check_clear_of_her(main: Control) -> void:
	var board: Board = main.get_node("%Board")
	var pos: Vector3i = main.get_node("%Play").now.pos
	var her := Rect2(board.maze_rect().position + Vector2(pos.x, pos.y) * board.tile, Vector2.ONE * board.tile).grow(-1)
	for c in _controls(main):
		check(not c.get_global_rect().intersects(her), "%s: %s does not cover her at %s" % [main.size, c.name, pos])


## Every world can be painted, every stage gets a landmark, and nothing stands on a path or hides one.
func _check_sceneries(main: Control) -> void:
	check(Scenery.SHEETS.size() == Worlds.ALL.size() and Scenery.LOOKS.size() == Worlds.ALL.size(), "every world has a picture and a light")
	check(WorldLayer.FEET * 2 + 2 <= Scenery.T - Scenery.UP, "she and her shadow are on the ground, not on the wall in front")
	check(Worlds.DOORS.get_size() == Vector2(Worlds.DOOR.x * Worlds.ALL.size(), Worlds.DOOR.y), "every world has a door")
	check(Worlds.EXITS[Worlds.exit].name == "Light portal" and Worlds.EXITS.size() == 4, "the exit is the light portal, and the others are kept")
	for looks: Dictionary in Worlds.EXITS.slice(1):
		check(looks.sheet.get_size() == Worlds.DOOR * Vector2(Worlds.ALL.size(), 2), "%s has every picture of every world" % looks.name)
	for data: StageData in main.stages:
		for world in Worlds.ALL.size():
			var maze := Maze.parse(data.map)
			maze.worlds[0] = world
			var scenery := Scenery.new()
			root.add_child(scenery)
			scenery.paint(maze, 0, Rect2i(-2, -5, maze.width + 4, maze.height + 10))
			var what := "%s as %s" % [data.title, Worlds.ALL[world].name]
			check(not scenery._marks.is_empty(), what + " has a landmark")
			for m: Vector2 in scenery._marks:
				for i in 9:
					var at := Vector2i(m.floor()) + Vector2i(i % 3 - 1, i / 3 - 1)
					check(not scenery._is_open(at.x, at.y), "%s: the landmark is clear of the paths at %s" % [what, at])
			for row: int in scenery._rows:
				for thing: Array in scenery._rows[row]:
					if thing[0] >= 10 and thing[0] <= 14 and world in [2, 4]:      # trees and stones
						var at := Vector2i((thing[1] / Scenery.T).floor())
						check(not scenery._is_open(at.x, at.y), "%s: nothing high stands on a path at %s" % [what, at])
			scenery.free()


## Spots with walls on all four sides. She covers such a hole, so after a shift into one she seems to stand in a wall.
## Where she starts does not count: stage 2 shuts her in on purpose, and says so.
func _holes(maze: Maze) -> int:
	var count := 0
	for z in maze.maps.size():
		for y in maze.height:
			for x in maze.width:
				var shut := maze.at(Vector3i(x, y, z)) not in "#wvS"
				for d: String in ["l", "r", "u", "d"]:
					shut = shut and Rules.solid(maze.at(Vector3i(x, y, z) + Rules.DIRS[d]))
				count += int(shut)
	return count


## A bridge ends broken where it stops over the water, and whole where it reaches the ground. The river flows on past the map.
func _check_bridges() -> void:
	var scenery := Scenery.new()
	root.add_child(scenery)
	for crossing: Array in [["#ww#\n.==.\n#ww#\nS#E#", [0, 0]], ["#www#\n.=w=.\n#www#\nS##E#", [1, 2]], ["#www#\n#w=w#\n#www#\nS##E#", [3]], ["#vvv#\n.=v=.\n#vvv#\nS##E#", [1, 2]],
			["S#.#E\nww=ww\nww=ww\nwwwww", [4, 5]], ["wwwww\nww=ww\nww=ww\nS#.#E", [6, 4]]]:
		var maze := Maze.parse(crossing[0])
		check(maze.error == "", "a map with a bridge can be read: %s" % maze.error)
		scenery.paint(maze, 0, Rect2i(-2, -2, maze.width + 4, maze.height + 4))
		var pieces := []
		var rows := scenery._rows.keys()
		rows.sort()
		for row: int in rows:
			for thing: Array in scenery._rows[row]:
				if thing[0] >= Scenery.PIECE:
					pieces.append(thing[0] - Scenery.PIECE)
		check(pieces == crossing[1], "the pieces of the bridge fit, got %s for\n%s" % [pieces, crossing[0]])
	scenery.paint(Maze.parse("#ww#\n.==.\nS#E#"), 0, Rect2i(-2, -2, 8, 7))
	check(scenery._tile(1, -5) == "w" and scenery._tile(1, 5) == "#" and scenery._tile(-1, 1) == "#", "a river flows on past the edge, and nothing else does")
	check(scenery._gap(1, 1) == "w" and scenery._gap(0, 1) == "", "there is water below a bridge over a river")
	scenery.paint(Maze.parse("#vv#\n.==.\nS#E#"), 0, Rect2i(-2, -2, 8, 7))
	check(scenery._gap(2, 1) == "v" and scenery._tile(1, -5) == "v", "and a cliff below one over a cliff, which goes on past the edge too")
	scenery.paint(Maze.parse("@ cave\n#www#\n.===.\n#www#\nS##E#"), 0, Rect2i(-2, -2, 9, 8))
	check(scenery._rows.values().all(func(row: Array) -> bool: return row.all(func(thing: Array) -> bool: return thing[0] < Scenery.PIECE)), "over lava there is a ridge of rock and no wood")
	var swamp := Maze.parse("@ marsh\nS.wwwwwwwww.E\n..wwwwwwwww..\n..wwwwwwwww..\n..wwwwwwwww..\n..=========..\n..wwwwwwwww..\n..wwwwwwwww..\n..wwwwwwwww..")
	scenery.paint(swamp, 0, Rect2i(-2, -2, swamp.width + 4, swamp.height + 4))
	var grown := 0
	for row: int in scenery._rows:
		for thing: Array in scenery._rows[row]:
			if thing[0] >= 19 and thing[0] < Scenery.PIECE:
				grown += 1
				var at := Vector2i((thing[1] / Scenery.T).floor())
				check(scenery._tile(at.x, at.y) == "w" and (thing[0] < 22 or scenery._tile(at.x, at.y - 1) == "w"), "what grows in the swamp hides no path at %s" % at)
	check(grown > 0 and not scenery.fog.is_empty(), "things grow in the swamp, and there is fog")
	check(scenery.fog.all(func(cell: Vector2i) -> bool: return absi(cell.y - 4) > 1), "the fog stays off the bridge")
	scenery.free()


func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	load("res://scripts/main.gd").records = "user://test_records.cfg"      # leave the player's own records alone
	var main: Control = scene.instantiate()
	root.add_child(main)
	main._use_language("en")      # not that of this computer: the checks read the English texts
	await process_frame
	await process_frame
	var play: Play = main.get_node("%Play")
	var board: Board = main.get_node("%Board")
	var big: int = main.stages.size() - 1        # the last stage is a big one

	# the title screen: the world shifts around her, and Play opens the first stage
	var title: TitleScreen = main.get_node("%Title")
	var album: StageAlbum = main.get_node("%Album")
	check(title.visible and not main.get_node("%Hud").visible, "the game starts with the title")
	check(title.world == TitleScreen.START, "the title starts in the garden")
	for i in TitleScreen.ROUND.size():
		var before := title.world
		title.shift()
		check(absi(title.world - before) == 1, "the title only shifts to a neighbouring world")
	check(title.world == TitleScreen.START, "and ends where it began")
	for screen: Vector2i in [Vector2i(360, 640), Vector2i(390, 664), Vector2i(1080, 2340), Vector2i(844, 390), Vector2i(667, 375),
			Vector2i(768, 1024), Vector2i(1000, 760), Vector2i(1920, 1080), Vector2i(800, 800)]:
		main.touch = screen.x > screen.y
		root.size = screen
		await _wait(0.05)
		main._arrange()
		await process_frame
		var parts := [title._name_box, title.her_box(), title._play.get_rect(), title._stages.get_rect(), title._settings.get_rect(), title._about.get_rect()]
		for i in parts.size():
			check(Rect2(Vector2.ZERO, title.size).encloses(parts[i]), "title on %s: part %d is on screen: %s" % [screen, i, parts[i]])
			for j in i:
				check(not parts[i].intersects(parts[j]), "title on %s: parts %d and %d overlap" % [screen, j, i])
	main.touch = false
	root.size = Vector2i(1000, 760)
	await _wait(0.05)
	main._arrange()
	await _check_credits(main)
	key(KEY_RIGHT, true)
	key(KEY_RIGHT, false)
	await process_frame
	check(play.now.steps == 0, "she does not walk on the title screen")
	tap(KEY_SPACE)
	await process_frame
	check(title.visible, "Space does nothing on the title screen")
	tap(KEY_ENTER)
	await process_frame
	check(not title.visible and main.get_node("%Hud").visible and main.stage == 0, "Enter starts stage 1")
	var first: Tips = main.get_node("%Tips")
	check(first.tip.say == "", "the first tip does not come at once")
	_pause(first)
	check(first.tip.say == "Reach the exit" and "WASD" in first.tip.more, "stage 1 starts with the goal and how to walk: %s" % first.tip)
	_check_controls(main, "right after the start")

	# every stage can be read, written back and solved in the number of steps it claims
	for data: StageData in main.stages:
		var maze := Maze.parse(data.map)
		check(maze.error == "" and maze.to_text() == data.map, "%s reads and writes the same text" % data.title)
		check(Rules.solve(maze).length() == data.shortest, "%s has the right shortest" % data.title)
		check(_holes(maze) == 0, "%s has %d holes of one tile, where she looks stuck in a wall" % [data.title, _holes(maze)])

	# the rules, one by one: map, steps, then where she ends, poison left, how it ended
	rule("walls block", "#####\n#S#E#\n#####", "r", Vector3i(1, 1, 0))
	rule("ice slides to the next floor", "#######\n#S**.E#\n#######", "r", Vector3i(4, 1, 0))
	rule("ice stops at a wall", "######\n#S**##\n#E####\n######", "r", Vector3i(3, 1, 0))
	rule("shifting onto ice does not slide", "####\n#*.#\n####\n\n####\n#SE#\n####", "U", Vector3i(1, 1, 0))
	rule("walls block shifting", "####\n##.#\n####\n\n####\n#SE#\n####", "U", Vector3i(1, 1, 1))
	rule("spikes are safe while down", "#####\n#SxE#\n#####", "r", Vector3i(2, 1, 0))
	rule("spikes are up on every third step, and she loses", "#######\n#S..xE#\n#######", "rrr", Vector3i(4, 1, 0), 0, "spikes")
	rule("poison starts the count", "#####\n#S~E#\n#####", "r", Vector3i(2, 1, 0), 6)
	rule("poison counts down", "######\n#S~.E#\n######", "rrlr", Vector3i(3, 1, 0), 3)
	rule("she loses when the poison runs out", "######\n#S~.E#\n######", "rrlrlrl", Vector3i(2, 1, 0), 0, "poison")
	rule("a herb cures", "######\n#S~+E#\n######", "rr", Vector3i(3, 1, 0))
	rule("water blocks walking", "#####\n#SwE#\n#####", "r", Vector3i(1, 1, 0))
	rule("and shifting", "####\n#w.#\n####\n\n####\n#SE#\n####", "U", Vector3i(1, 1, 1))
	rule("a cliff blocks walking", "#####\n#SvE#\n#####", "r", Vector3i(1, 1, 0))
	rule("and shifting", "####\n#v.#\n####\n\n####\n#SE#\n####", "U", Vector3i(1, 1, 1))
	rule("a bridge crosses a cliff too", "######\n#S==E#\n#vvvv#\n######", "rrr", Vector3i(4, 1, 0), 0, "won")
	rule("a bridge crosses it", "######\n#S==E#\n#wwww#\n######", "rr", Vector3i(3, 1, 0))
	rule("and goes on in the next world", "######\n#ww=E#\n######\n\n######\n#S==w#\n######", "rrrUr", Vector3i(4, 1, 0), 0, "won")
	rule("the exit wins", "####\n#SE#\n####", "r", Vector3i(2, 1, 0), 0, "won")

	# play every stage with real key presses, quickly
	var keys := { "l": KEY_LEFT, "r": KEY_RIGHT, "u": KEY_UP, "d": KEY_DOWN, "U": KEY_E, "D": KEY_Q }
	board.still = true
	for i in main.stages.size():
		main.open_stage(i)
		for m in Rules.solve(play.maze):
			tap(keys[m])
			await process_frame
		check(play.now.won and main.get_node("%Say").visible == (i < big), "stage %d can be finished by keyboard" % (i + 1))

	# with every stage finished, the last one leads to the ending: out of the exit and once through all the worlds
	tap(KEY_Z)
	await process_frame
	check(play.now.won and main._leaving, "nothing gets in between while the curtain falls")
	await _wait(Worlds.EXITS[Worlds.exit].time + 0.25)
	check(title.visible and title._ending and not main._leaving and not main.get_node("%Hud").visible, "the ending has its own screen")
	check(title._home.visible and not title._play.visible and not title._stages.visible and "%d steps" % main.stages[big].shortest in title._result, "with one button and the steps: %s" % title._result)
	var been := {}
	for i in TitleScreen.ROUND.size():
		check(title._wait < 10.0, "the ending goes on to the next world")
		title.shift()
		been[title.world] = true
	check(been.size() == 5 and title.world == TitleScreen.START and title._wait == INF, "it passes through all the worlds once and stays in the garden")
	for screen: Vector2i in [Vector2i(360, 640), Vector2i(390, 664), Vector2i(1080, 2340), Vector2i(844, 390), Vector2i(667, 375),
			Vector2i(768, 1024), Vector2i(1000, 760), Vector2i(1920, 1080), Vector2i(800, 800)]:
		main.touch = screen.x > screen.y
		root.size = screen
		await _wait(0.05)
		main._arrange()
		await process_frame
		var her := title.her_box()
		var parts := [title._name_box, her.expand(her.end + Vector2(TitleScreen.DOOR * TitleScreen.ZOOM, 0)), title._home.get_rect()]
		for i in parts.size():
			check(Rect2(Vector2.ZERO, title.size).encloses(parts[i]), "ending on %s: part %d is on screen: %s" % [screen, i, parts[i]])
			for j in i:
				check(not parts[i].intersects(parts[j]), "ending on %s: parts %d and %d overlap" % [screen, j, i])
	main.touch = false
	root.size = Vector2i(1000, 760)
	await _wait(0.05)
	main._arrange()
	tap(KEY_SPACE)
	await process_frame
	check(title._ending, "Space does nothing at the ending")
	tap(KEY_ENTER)
	await process_frame
	check(title.visible and not title._ending and title._play.visible and not title._home.visible, "Enter goes from the ending to the title screen")
	check(title._play.words == "Continue" and title._play.small == "%d  %s" % [big + 1, main.stages[big].title], "the title does not change after finishing, got %s, %s" % [title._play.words, title._play.small])
	# from the title, the album opens and closes
	title._stages.pressed.emit()
	await process_frame
	check(album.visible and not title.visible, "the title opens the album")
	tap(KEY_ESCAPE)
	await process_frame
	check(title.visible and not album.visible, "Esc in the album goes back to the title")

	# the album knows what is finished
	main.show_stages()
	await process_frame
	for i in main.stages.size():
		check(album._done[i], "stage %d is finished in the album" % (i + 1))
	main._best.erase_section_key("steps", main._key(3))
	main.show_stages()
	check(album._done[2] and not album._done[3], "and what is not")
	check(main._next_stage() == 3, "Continue goes to the stage that is not finished")
	main.show_title()
	check(title._play.words == "Continue" and title._play.small.begins_with("4  "), "and the title names it, got %s, %s" % [title._play.words, title._play.small])
	main.open_stage(big)
	for m in Rules.solve(play.maze):
		play.move(m)
	await _wait(1.1)
	check(play.now.won and main.get_node("%Say").is_visible_in_tree(), "the last stage is not the end while another one is left")
	var ways_on: Array = main.get_node("%SayButtons").get_children()
	check(ways_on.map(func(b: Button) -> String: return b.text) == ["Replay", "Quit"], "then it offers Replay and Quit")
	ways_on[1].pressed.emit()
	await process_frame
	check(title.visible and not title._ending, "Quit goes to the title screen")
	main.show_stages()
	album._pick(0)
	for k: Key in [KEY_SPACE, KEY_RIGHT, KEY_RIGHT, KEY_ENTER]:
		tap(k)
	await process_frame
	check(main.stage == 2 and not album.visible, "the arrow keys and Enter pick a stage, got %d" % (main.stage + 1))
	for screen: Vector2i in [Vector2i(360, 640), Vector2i(844, 390), Vector2i(1024, 768), Vector2i(1280, 800)]:
		root.size = screen
		await _wait(0.05)
		main._arrange()
		main.show_stages()
		await process_frame
		await process_frame
		for i in album._cards.size():
			var spot := album._cards[i].get_global_rect()
			check(spot.size.x >= 44 and spot.position.x >= 0 and spot.end.x <= main.size.x + 1, "%s: stage %d can be tapped in the album: %s" % [screen, i + 1, spot])
	click(album._cards[1].get_global_rect().get_center())
	await _wait(0.1)
	check(main.stage == 1 and not album.visible, "a click on a photo opens that stage")
	main.show_stages()
	check(album._cards.size() == main.stages.size(), "the album has a place for each stage and no more")
	for i in main.stages.size():
		tap(KEY_RIGHT)
	tap(KEY_ENTER)
	await process_frame
	check(main.stage == big and not album.visible, "the arrow keys stop at the last stage, got %d" % (main.stage + 1))
	main.open_stage(1)
	for screen: Vector2i in [Vector2i(360, 640), Vector2i(844, 390), Vector2i(1280, 800)]:
		root.size = screen
		await _wait(0.05)
		main._arrange()
		main.open_stage(big)
		play.open(Maze.parse("###########\n#S.*~+x=wE#\n###########"))          # one of every element
		play.move("r")
		for page: String in ["_ask_restart", "_ask_quit", "_show_help", "_show_audio", "_show_settings", "_show_elements"]:
			main.call(page)
			await _wait(0.1)
			var paper: Rect2 = main.get_node("%HelpPaper").get_global_rect()
			check(main.get_global_rect().encloses(paper) and paper.size.y > 150, "%s: %s fits: %s" % [screen, page, paper])
			if page != "_show_elements":
				check(main.get_node("%HelpList").size.y <= main.get_node("%HelpScroll").size.y + 1, "%s: every option shows without scrolling" % screen)
	play.restart()
	# the menu by keyboard: down to the elements, back, and Enter on the first option goes on playing
	main._show_help()
	tap(KEY_DOWN)
	tap(KEY_SPACE)
	await process_frame
	check(main.get_node("%Help").visible and not main.get_node("%HelpTiles").visible, "Space does nothing in the menu")
	tap(KEY_ENTER)
	await process_frame
	check(main.get_node("%HelpTiles").visible and main.get_node("%HelpTiles").get_child_count() > 0, "the menu opens the guide")
	check(main.get_node("%AboutText").text == main.stages[main.stage].hint and main.get_node("%About").visible, "the guide has the text about the stage")
	tap(KEY_ESCAPE)
	await process_frame
	check(main.get_node("%Help").visible and main.get_node("%MenuBox").visible, "Esc goes back to the menu")
	tap(KEY_ENTER)
	await process_frame
	check(not main.get_node("%Help").visible and play.now.steps == 0, "Enter keeps playing")
	main._show_help()
	press(JOY_BUTTON_A)
	await process_frame
	check(not main.get_node("%Help").visible, "A on a gamepad accepts in the menu")
	main._show_help()
	click(Vector2(8, main.size.y - 8))
	await process_frame
	check(not main.get_node("%Help").visible, "a click beside the menu closes it")
	# the guide says how to play, with fingers or with keys
	for fingers: bool in [true, false]:
		main.touch = fingers
		main._arrange()
		main.open_stage(1)
		main._show_elements()
		await _wait(0.1)
		var how: Label = main.get_node("%Keys")
		check(how.is_visible_in_tree() and ("Swipe" in how.text) == fingers and ("WASD" in how.text) != fingers and ("E shifts" in how.text) != fingers and not "Space" in how.text \
			and main.get_node("%ShiftPad").keys != fingers, "the guide explains the controls, touch %s: %s" % [fingers, how.text])
		main.get_node("%Help").hide()
	root.size = Vector2i(1000, 760)
	await _wait(0.05)
	main._arrange()

	await _check_sounds(main)

	# records from when the files still counted with their numbers
	main._best.clear()
	main._best.set_value("steps", "04_all_the_way_down", 27)
	main._best.set_value("game", "last", "04_all_the_way_down")
	main._forget_numbers()
	check(main._best.get_value("steps", main._key(3), 0) == 27 and main._best.get_value("game", "last") == main._key(3), "old records still count")

	# controls, with animations running
	board.still = false
	var one := "#######\n#S..#.#\n##.##.#\n#...#.#\n#.#...#\n#.#.#E#\n#######"
	var two := "#######\n#######\n#.##.##\n#.###.#\n#.....#\n####..#\n#######\n\n#######\n#..#..#\n#.S#E.#\n#..#..#\n#..####\n#..#..#\n#######"
	var place := func(cell: Vector2i) -> Vector2:
		return board.global_position + board.map_rect().position + (board._world.position + (Vector2(cell) + Vector2(0.5, 0.5)) * WorldLayer.T) * board._window.scale
	play.open(Maze.parse(one))
	tap(KEY_RIGHT)
	tap(KEY_RIGHT)
	await create_timer(0.8).timeout
	check(play.now.steps == 2, "two quick presses walk two steps, got %d" % play.now.steps)
	play.open(Maze.parse(one))
	key(KEY_RIGHT, true)
	await create_timer(1.0).timeout
	key(KEY_RIGHT, false)
	check(play.now.pos.x == 3 and play.now.steps == 2, "holding walks to the wall and stops")
	play.open(Maze.parse(one))
	await process_frame
	click(place.call(Vector2i(5, 5)))
	await create_timer(3.0).timeout
	check(play.now.won, "clicking the exit walks there")
	play.open(Maze.parse(two))
	for k: Key in [KEY_DOWN, KEY_LEFT, KEY_DOWN]:
		tap(k)
		await create_timer(0.35).timeout
	var z := play.now.pos.z
	tap(KEY_SPACE)
	await create_timer(0.5).timeout
	check(play.now.pos.z == z and play.note == "", "Space does not shift")
	tap(KEY_E)
	await create_timer(0.5).timeout
	check(play.now.pos.z != z, "E shifts")
	play.undo()
	press(JOY_BUTTON_A)
	await create_timer(0.5).timeout
	check(play.now.pos.z == z, "A on a gamepad does not shift")
	press(JOY_BUTTON_RIGHT_SHOULDER)
	await process_frame
	check(play.now.pos.z != z, "RB on a gamepad shifts")
	var opening: float = board._rift.material.get_shader_parameter("opening")
	check(opening < 10.0 and board._world.modulate == Color.WHITE, "a second shift starts closed and without a jump, got %s" % opening)
	await create_timer(0.5).timeout
	play.undo()
	check(play.now.pos.z == z, "undo takes the shift back")
	await process_frame
	var steps := play.now.steps
	click(place.call(Vector2i(play.now.pos.x, play.now.pos.y)))
	await create_timer(0.5).timeout
	check(play.now.pos.z == z and play.now.steps == steps, "tapping Alena does not shift")

	# Undo is put away: no button, and Z does nothing
	var undo: Button = main.get_node("%Undo")
	tap(KEY_Z)
	await process_frame
	check(not undo.visible and play.now.steps == steps and steps > 0, "Undo is put away")

	# Restart asks first, and then nothing is left to undo
	var sheet: Control = main.get_node("%Help")
	board.still = true
	play.open(Maze.parse(one))
	tap(KEY_R)
	await process_frame
	var again: Button = main.get_node("%Restart")
	check(not sheet.visible and again.disabled, "Restart is disabled before the first step")
	main._show_help()
	var options: Array = main.get_node("%MenuBox").get_children().map(func(b: Button) -> String: return b.text)
	check(options == ["Resume", "Guide", "Audio", "Restart", "Quit"], "Restart is in the menu, before Quit: %s" % [options])
	for i in 3:
		tap(KEY_DOWN)
	await process_frame
	check(main._option == 4, "the arrow keys skip Restart while it is disabled, got %d" % main._option)
	tap(KEY_UP)
	await process_frame
	check(main._option == 2, "in both directions, got %d" % main._option)
	sheet.hide()
	play.move("r")
	check(not again.disabled, "and enabled after it")
	for how: String in ["Esc", "Enter", "beside", "menu"]:
		play.open(Maze.parse(one))
		play.move("r")
		play.move("r")
		if how == "Esc":
			tap(KEY_R)
		else:
			tap(KEY_ESCAPE)
			for i in 3 if how == "menu" else 0:
				tap(KEY_DOWN)
			await _wait(0.1)      # the menu has to be in its place before the click
			if how == "menu":
				tap(KEY_ENTER)
			else:
				click(again.get_global_rect().get_center())
		await process_frame
		check(sheet.visible and main.get_node("%AskBox").is_visible_in_tree() and not main.get_node("%MenuBox").visible and play.now.steps == 2, "Restart asks first")
		if how == "beside":
			click(Vector2(8, main.size.y - 8))
		else:
			tap(KEY_ESCAPE if how == "Esc" else KEY_ENTER)
		await process_frame
		check(not sheet.visible and play.now.steps == 2 and play.past.size() == 2, "%s keeps the run" % how)
	tap(KEY_R)
	tap(KEY_DOWN)
	tap(KEY_SPACE)
	await process_frame
	check(sheet.visible and play.now.steps == 2, "Space does not restart")
	tap(KEY_ENTER)
	await process_frame
	check(not sheet.visible and play.now.steps == 0 and play.now.pos == Vector3i(1, 1, 0), "the second option restarts")
	check(play.past.is_empty() and undo.disabled and again.disabled, "and leaves nothing to undo")
	tap(KEY_ESCAPE)
	await process_frame
	check(main.get_node("%MenuBox").is_visible_in_tree() and not main.get_node("%AskBox").visible, "the menu still has its own options")
	sheet.hide()

	# Quit always asks first
	var at_stage: int = main.stage
	var front: Control = main.get_node("%Title")
	var quit_button: Button = main.get_node("%ToTitle")
	var ask_yes: Button = main.get_node("%AskYes")
	play.move("r")
	main._show_help()
	for i in 4:
		tap(KEY_DOWN)
	tap(KEY_ENTER)
	await process_frame
	check(main.get_node("%AskBox").is_visible_in_tree() and not front.visible and ask_yes.text == "Quit", "Quit asks first")
	tap(KEY_ENTER)
	await process_frame
	check(not sheet.visible and not front.visible and play.now.steps == 1, "the first option keeps the run")
	main._ask_restart()
	check(ask_yes.text == "Restart", "the question of Restart is its own again")
	main._ask_quit()
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await process_frame
	check(front.visible and not sheet.visible, "the second option quits")
	main.open_stage(at_stage)
	main._show_help()
	quit_button.pressed.emit()
	await process_frame
	var ask_text: Label = main.get_node("%AskText")
	check(main.get_node("%AskBox").is_visible_in_tree() and not front.visible and ask_text.text == "Are you sure?", "Quit asks before the first step too")
	ask_yes.pressed.emit()
	await process_frame
	check(front.visible and not sheet.visible, "and then quits")
	main.open_stage(at_stage)
	for m in Rules.solve(play.maze):
		play.move(m)
	main._show_help()
	quit_button.pressed.emit()
	await process_frame
	check(main.get_node("%AskBox").is_visible_in_tree() and not front.visible and ask_text.text == "Are you sure?", "and after a finished run")
	main.open_stage(at_stage)
	play.open(Maze.parse(one))
	for m in Rules.solve(play.maze):
		play.move(m)
	tap(KEY_SPACE)
	await process_frame
	check(play.now.won and main.get_node("%Say").visible, "Space does nothing on the panel after a stage")
	(main.get_node("%SayButtons").get_children().filter(func(b: Button) -> bool: return b.text == "Replay")[0] as Button).pressed.emit()
	check(not sheet.visible and play.now.steps == 0 and play.past.is_empty(), "Replay after a win does not ask")
	play.open(Maze.parse("#######\n#S..xE#\n#######"))
	for m in "rrr":
		play.move(m)
	check(play.now.dead == "spikes" and main.get_node("%SayButtons").get_child_count() == 1, "without Undo, a lost run can only be restarted")
	(main.get_node("%SayButtons").get_child(0) as Button).pressed.emit()
	check(play.now.steps == 0 and play.past.is_empty() and not sheet.visible, "so there is nothing to ask")
	for m in "rrr":
		play.move(m)
	main._show_help()
	again.pressed.emit()
	check(play.now.steps == 0 and not sheet.visible, "and Restart in the menu closes it then")
	board.still = false

	# touch: every finger counts once, whatever number the phone gives it
	main.touch = true
	main._arrange()
	var open_maze := "#####\n#...#\n#.%s.#\n#...#\n#####"
	var three := "\n\n".join([open_maze % "E", open_maze % ".", open_maze % "S"])
	var pad: ShiftPad = main.get_node("%ShiftPad")
	var arrows: DPad = main.get_node("%DPad")
	var arrow := func(dir: String) -> Vector2: return arrows.global_position + arrows.arrow(dir).get_center()
	for f: Array in [[0, 1], [7, 8], [8, 7]]:
		play.open(Maze.parse(three))
		await _wait(0.05)
		var up := pad.global_position + Vector2(pad.spot("U").x, pad.spot("U").y)
		touch(f[0], up, true)
		await _wait(0.08)
		touch(f[0], up, false)
		await _wait(0.9)
		check(play.now.pos.z == 1, "a tap shifts once, ended on map %d" % play.now.pos.z)

		play.open(Maze.parse(three))
		await _wait(0.05)
		touch(f[0], up, true)
		await _wait(0.4)
		check(play.view == 1 and play.now.pos.z == 2, "holding looks without shifting")
		drag(f[0], up + Vector2(-90, -90))
		await _wait(0.05)
		check(play.view == 2, "sliding away stops looking")
		touch(f[0], up + Vector2(-90, -90), false)
		await _wait(0.5)
		check(play.now.steps == 0, "sliding away cancels the shift")
		touch(f[0], up, true)
		await _wait(0.4)
		touch(f[0], up, false)
		await _wait(0.6)
		check(play.view == 2 and play.now.pos.z == 2 and play.now.steps == 0, "letting go after a look closes it and does not shift")
		touch(f[0], up, true)
		await _wait(0.4)
		drag(f[0], up + Vector2(-90, -90))
		drag(f[0], up)
		touch(f[0], up, false)
		await _wait(0.5)
		check(play.now.steps == 0, "nor does it after sliding away and back")
		touch(f[0], up, true)
		await _wait(0.2)
		touch(f[0], up, false)
		await _wait(0.6)
		check(play.now.pos.z == 1 and play.now.steps == 1, "a slow tap after a look still shifts")

		play.open(Maze.parse(three))
		await _wait(0.05)
		var right: Vector2 = arrow.call("r")
		touch(f[0], right, true)                           # hold right...
		await _wait(0.6)
		check(play.now.pos == Vector3i(3, 2, 2), "holding an arrow walks to the wall, ended at %s" % play.now.pos)
		touch(f[1], up, true)                              # ...shift with the other thumb...
		await _wait(0.08)
		touch(f[1], up, false)
		await _wait(0.6)
		drag(f[0], arrow.call("u"))                        # ...and slide to up without letting go
		await _wait(0.6)
		touch(f[0], arrow.call("u"), false)
		await _wait(0.05)
		check(play.now.pos == Vector3i(3, 1, 1), "two thumbs work together, ended at %s" % play.now.pos)

		play.open(Maze.parse(three))
		await _wait(0.05)
		touch(f[0], right, true)
		await _wait(0.12)
		touch(f[0], right, false)
		await _wait(0.4)
		check(play.now.steps == 1, "one tap on an arrow is one step, got %d" % play.now.steps)

	# holding stops beside danger; a new press steps into it
	play.open(Maze.parse("######\n#S.~E#\n######"))
	await _wait(0.05)
	touch(0, arrow.call("r"), true)
	await _wait(0.9)
	touch(0, arrow.call("r"), false)
	check(play.now.pos == Vector3i(2, 1, 0), "holding stops beside poison, ended at %s" % play.now.pos)
	touch(0, arrow.call("r"), true)
	await _wait(0.1)
	touch(0, arrow.call("r"), false)
	await _wait(0.2)
	check(play.now.pos == Vector3i(3, 1, 0), "a new press steps into it")
	check(main._words == "Poison: 6 steps left", "the poison counts steps, got %s" % main._words)

	# the world covers the whole screen, 12 tiles are as wide as an upright phone, and no control covers a tile she can walk on
	for screen: Vector2i in [Vector2i(390, 664), Vector2i(360, 640), Vector2i(375, 667), Vector2i(390, 844), Vector2i(412, 780), Vector2i(1080, 2340)]:
		root.size = screen
		await _wait(0.1)
		main._arrange()
		for i in main.stages.size():
			main.open_stage(i)
			await process_frame
			await process_frame
			var seen := board.get_global_transform() * board.map_rect()
			check(seen.is_equal_approx(Rect2(Vector2.ZERO, main.size)), "%s stage %d fills the screen: %s of %s" % [screen, i + 1, seen, main.size])
			check(is_equal_approx(board._window.size.x, 12 * 16.0), "%s stage %d is 12 tiles wide" % [screen, i + 1])
			_check_controls(main, "%s stage %d" % [screen, i + 1])
			var chips := main.get_node("%Maps").get_children()
			for n in range(1, chips.size()):
				check(chips[n].position.y >= chips[n - 1].position.y + chips[n - 1].size.y, "%s stage %d: the minimaps are a stack" % [screen, i + 1])
			if play.maze.big():
				check(chips[0].size.x >= 44, "%s stage %d: the minimaps are large enough to tap: %s" % [screen, i + 1, chips[0].size])
				play.look(play.now.pos.z)
				check(not board.map_rect().grow(Board.FRAME - 1).intersects(main.get_node("%Maps").get_global_rect()), "%s: a map shown large is clear of the minimaps" % screen)
				# not only on the way to the door: she is never under a minimap
				board.still = true
				for y in play.maze.height:
					for x in play.maze.width:
						if not play.blocked(Vector3i(x, y, 1)):
							play.now.pos = Vector3i(x, y, 1)
							play._reset_view()
							_check_clear_of_her(main)
				board.still = false

	# the same on its side, on tablets and on computers, where the maze has to fit between the controls
	for screen: Vector2i in [Vector2i(844, 390), Vector2i(667, 375), Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(1280, 800), Vector2i(1000, 760), Vector2i(1920, 1080), Vector2i(800, 800)]:
		root.size = screen
		await _wait(0.1)
		main._arrange()
		for i in main.stages.size():
			main.open_stage(i)
			await process_frame
			_check_controls(main, "%s stage %d" % [screen, i + 1])
			check(board.clear.size.x <= board.tile * 12 + 0.1, "%s stage %d shows no more than 12 tiles across" % [screen, i + 1])
	root.size = Vector2i(1000, 760)
	await _wait(0.1)
	main._arrange()

	# a big map scrolls: she stays on screen, and looking shows the same part of the other world
	for n: int in main.stages.size():
		if not Maze.parse(main.stages[n].map).big():
			continue
		board.still = true
		main.open_stage(n)
		await process_frame
		await process_frame
		var view := Rect2(Vector2.ZERO, board._window.size)
		for m in Rules.solve(play.maze):
			play.move(m)
			await process_frame
			var spot := Vector2(play.now.pos.x, play.now.pos.y) * WorldLayer.T + board._world.position
			check(view.encloses(Rect2(spot, Vector2(16, 16))), "she is on screen at %s" % play.now.pos)
			_check_clear_of_her(main)
		check(play.now.won, "the big map can be finished")
		play.restart()
		await process_frame
		await process_frame
		var at := board.map_rect().position + (board._world.position + Vector2(1.5, 2.5) * WorldLayer.T) * board._window.scale
		check(board.cell_at(at) == Vector2i(1, 2), "a tap finds the right tile, got %s" % board.cell_at(at))
		play.open(Maze.parse(main.stages[n].map))
		await process_frame
		var part := [board._world.position, board._window.size, board._window.scale]
		play.peek(0)
		await process_frame
		check(board._world.z == 0 and not board._rift.visible and play.now.steps == 0, "looking fills the screen with the other world")
		check(part == [board._world.position, board._window.size, board._window.scale], "and shows the same part of it")
		play.peek(-1)
		await process_frame
		check(board._world.z == play.now.pos.z and part[0] == board._world.position, "letting go shows her own world again")
		play.look(1)
		check(play.far and is_equal_approx(board._window.size.x, play.maze.width * 16.0), "a minimap opens the whole map")
		play.walk_to(Vector2i(1, 1))
		check(not play.far and play.now.steps == 0, "a tap goes back to her")
		play.look(0)
		play.move(Rules.solve(play.maze)[0])
		check(not play.far and play.now.steps == 1, "walking goes back to her")
		for screen: Vector2i in [Vector2i(360, 640), Vector2i(844, 390), Vector2i(1024, 768)]:
			root.size = screen
			await _wait(0.1)
			main._arrange()
			main.open_stage(n)
			await process_frame
			for m in Rules.solve(play.maze):
				play.move(m)
				await process_frame
				_check_clear_of_her(main)
		root.size = Vector2i(1000, 760)
		await _wait(0.1)
		main._arrange()
		board.still = false

	await _check_motion(main)
	await _check_tips(main)
	await _check_language(main)
	_check_sceneries(main)
	_check_bridges()

	DirAccess.remove_absolute("user://test_records.cfg")
	print("All good." if _failed == 0 else "%d checks failed." % _failed)
	quit(mini(_failed, 1))


## Two seconds in which she stands still.
## What moves between two pictures: it never holds up the player, and it always ends where it should.
func _check_motion(main: Control) -> void:
	var play: Play = main.get_node("%Play")
	var board: Board = main.get_node("%Board")
	var rests := func() -> bool: return board._world.z == play.now.pos.z and not board._rift.visible and not board._halo.visible and board._world.scale == Vector2.ONE and board._world.modulate == Color.WHITE
	check(LivingLight.KINDS.size() == Worlds.ALL.size() and WorldLayer.DUST.size() == Worlds.ALL.size(), "every world has its living light and its dust")
	for room: Vector2 in [Vector2(192, 416), Vector2(400, 192)]:
		for at: Vector2 in [Vector2(8, 8), room / 2, Vector2(room.x - 8, 60)]:
			var open := Rift.opening(1.0, Rift.reach(at, room))
			for corner: Vector2 in [Vector2.ZERO, Vector2(room.x, 0), Vector2(0, room.y), room]:
				check(corner.distance_to(at) + 8.0 * sqrt(2.0) + Rift.LATE + Rift.GROW < open, "an open rift covers the corner %s from %s" % [corner, at])
	var inc := FileAccess.get_file_as_string("res://scripts/rift.gdshaderinc")
	check(inc.contains("* %.1f;" % Rift.LATE) and inc.contains("far / %.1f," % Rift.GROW), "the picture of a rift and its size go by the same numbers")
	board.still = false
	main.open_stage(2)
	await _wait(1.2)
	check(not main._passage.visible, "the rift between two stages closes by itself")
	check(rests.call() and not board.guided, "a stage starts at rest")
	play.peek(2)
	check(board._rift.visible and not play.busy, "looking opens a rift, and nothing has to wait")
	await _wait(0.5)
	check(board._world.z == 2 and not board._rift.visible, "then the other world fills the screen")
	play.peek(-1)
	check(board._rift.visible, "and letting go closes it again")
	await _wait(0.4)
	check(rests.call(), "until only her own world is left")
	play.move("U")
	await _wait(0.6)
	check(play.now.pos.z == 0 and rests.call(), "a shift ends at rest")
	play.undo()
	check(play.now.pos.z == 1 and board._rift.visible and not play.busy, "Undo closes the rift, and nothing has to wait")
	play.move("U")
	await _wait(0.6)
	check(play.now.pos.z == 0 and rests.call(), "a shift in the middle of that ends at rest too")
	play.undo()
	await _wait(0.4)
	play.move("l")
	await _wait(0.8)
	check(board._world.past.size() == 1 and board._puffs.is_empty(), "her steps are remembered for the footprints, and the dust settles")
	play.undo()
	await _wait(0.4)
	check(board._world.past.is_empty() and board._world.hero_at == Vector2(play.now.pos.x, play.now.pos.y), "Undo takes the footprints back, and she is where she was")
	main.open_stage(5)
	await _wait(0.3)
	play.peek(0)
	check(board._rift.visible, "looking opens a rift on a big map too")
	await _wait(0.4)
	check(board._world.z == 0 and not board._rift.visible and board._world.modulate == Color.WHITE, "until the other world fills the screen")
	play.look(1)
	check(play.far and not board._rift.visible, "a minimap shows a whole world")
	play.look(1)
	check(not play.far and rests.call(), "and a second tap goes back to her, without a rift")
	for exit in Worlds.EXITS.size():
		Worlds.exit = exit
		var time: float = Worlds.EXITS[exit].time
		main.open_stage(0)
		check(board.guided, "the guided tour has the footprints to itself")
		for m in Rules.solve(play.maze):
			play.move(m)
			await _wait(0.45)
		check(play.now.won and main.get_node("%Say").visible, "%s: the panel can be used while she leaves" % Worlds.EXITS[exit].name)
		await _wait(time + 0.4)
		check(main.get_node("%Say").modulate.a == 1.0, "%s: the panel is there when she is gone" % Worlds.EXITS[exit].name)
		var gone := true
		for i in 45:      # the picture is drawn afresh every now and then, and she must not come back with it
			await _wait(0.05)
			gone = gone and board._world.leaving > time
		check(gone, "%s: she stays gone" % Worlds.EXITS[exit].name)
		check(exit == 0 or board._door._there == 1.0, "%s: it stays lit" % Worlds.EXITS[exit].name)
		play.undo()
		await _wait(0.4)
		check(board._world.leaving == -1.0 and board._world.hero, "%s: Undo brings her back out" % Worlds.EXITS[exit].name)
	Worlds.exit = Worlds.LIGHT_PORTAL
	check(Leaving._tops.size() == Leaving.HOLE.size.x and Leaving._tops.max() < 28 and Leaving._tops.min() >= Leaving.HOLE.position.y, "the opening of the door is found in its picture")
	# off the screen between two pictures, so the next checks do not see it
	main._passage.stop()


func _pause(tips: Tips) -> void:
	for i in 20:
		tips._process(0.1)


## The tips of stage 1 fit what she does, also after a detour. Their card and arrow never cover the maze or a control.
func _check_tips(main: Control) -> void:
	var play: Play = main.get_node("%Play")
	var board: Board = main.get_node("%Board")
	var tips: Tips = main.get_node("%Tips")
	board.still = true
	# for each stage: the moves, what the tip says then, which control it is about, and how long the trail is
	var ways := [
		[["", "Reach the exit", "walk", 0], ["l", "Swap the world", "U", 0], ["lu", "Blocked here", "walk", 2], ["U", "Walk past the hedge", "walk", 4],
			["Urr", "Walk past the hedge", "walk", 2], ["Urrr", "Now shift back", "D", 0], ["UrrrD", "", "", 0], ["lUD", "Swap the world", "U", 0], ["UrrrrD", "", "", 0]],
		[["", "A stack of worlds", "D", 0], ["D", "No skipping worlds", "", 0], ["Drr", "No skipping worlds", "", 0], ["DU", "", "", 0], ["DrD", "", "", 0], ["DrDrU", "", "", 0]]]
	for screen: Vector2i in [Vector2i(360, 640), Vector2i(390, 664), Vector2i(1080, 2340), Vector2i(844, 390), Vector2i(667, 375), Vector2i(768, 1024), Vector2i(800, 800), Vector2i(1000, 760)]:
		main.touch = screen != Vector2i(1000, 760)
		root.size = screen
		await _wait(0.05)
		main._arrange()
		for way: Array in ways[0].map(func(w: Array) -> Array: return w + [0]) + ways[1].map(func(w: Array) -> Array: return w + [1]):
			main.open_stage(way[4])
			for m: String in way[0]:
				play.move(m)
			_pause(tips)
			await process_frame
			var what := "%s stage %d after \"%s\"" % [screen, way[4] + 1, way[0]]
			if main.touch and way[1] == "Reach the exit":
				way[2] = "swipe"
			check(tips.tip.say == way[1] and tips.tip.use == way[2] and tips._trail.size() == way[3], "%s the tip is %s, got: %s %s" % [what, way[1], tips.tip, tips._trail])
			check(main._said == "", "%s the hint does not show too: %s" % [what, main._said])
			if way[1] == "":
				continue
			var inside := board.maze_rect().grow(-board.tile - 0.1)
			check((tips.inside().get_center() - inside.get_center()).length() < 1.0 and absf(tips.inside().size.x - inside.size.x) < 1.0, "%s the trail lies on the tiles: %s, %s" % [what, tips.inside(), inside])
			check(tips.arrow.has_area() == (way[2] in ["U", "D"] or (way[4] == 0 and way[2] == "walk" and way[0] in ["", "U"] and main.get_node("%DPad").visible)), "%s an arrow points at the control" % what)
			check((tips.tip.keys == "") == (main.touch or way[0] == "lu" or way[2] == ""), "%s keys are shown on computers only: %s" % [what, tips.tip.keys])
			for box: Rect2 in [tips.card.grow(3), tips.arrow]:
				if not box.has_area():
					continue
				check(Rect2(Vector2.ZERO, main.size).encloses(box) and not box.intersects(inside), "%s the card and the arrow are clear of the maze: %s, %s" % [what, box, inside])
				for c in _controls(main):
					if box != tips.arrow or c.name not in ["DPad", "ShiftPad"]:
						check(not box.intersects(c.get_global_rect()), "%s %s is not covered: %s" % [what, c.name, box])
			if way[1] == "Reach the exit":
				check(tips._second != null and not tips._second_at.intersects(tips.card) and Rect2(Vector2.ZERO, main.size).encloses(tips._second_at), "%s the arrow at the exit has room: %s, %s" % [what, tips._second_at, tips.card])
			if way[2] == "swipe":      # the hand stays clear of her, the card and the controls all along its way
				for at: Vector2 in tips.slide():
					var hand := Rect2(at - Tips.HAND_TIP * Tips.HAND_PIXEL, Vector2(Tips.HAND[0].length(), Tips.HAND.size()) * Tips.HAND_PIXEL)
					var her := Rect2(tips._middle(Vector2i(play.now.pos.x, play.now.pos.y)) - Vector2.ONE * board.tile * 0.3, Vector2.ONE * board.tile * 0.6)
					check(not hand.intersects(tips.card) and not hand.intersects(her) and inside.has_point(at), "%s the hand has room: %s" % [what, hand])
					for c in _controls(main):
						check(not hand.intersects(c.get_global_rect()), "%s the hand is clear of %s" % [what, c.name])
			if tips.tip.goal in ["maps", "skip"]:
				for box: Rect2 in [inside, main.get_node("%Maps").get_global_rect(), tips.card]:
					check(tips._second != null and not tips._second_at.intersects(box), "%s the arrow beside the minimaps has room: %s, %s" % [what, tips._second_at, box])
			# the arrow may use the empty corners of the controls, but not lie on a button
			var arrows: DPad = main.get_node("%DPad")
			var pad: ShiftPad = main.get_node("%ShiftPad")
			for dir: String in ["U", "D"]:
				var window := pad.global_position + Vector2(pad.spot(dir).x, pad.spot(dir).y)
				check(not tips.arrow.has_area() or tips.tip_of_arrow.distance_to(window) > pad.spot(dir).z + 5, "%s the arrow stays off the shift buttons" % what)
				if tips.arrow.has_area() and way[2] == dir:
					check(tips.tip_of_arrow.distance_to(window) < pad.spot(dir).z + 25, "%s the arrow points at the right button" % what)
			for dir: String in DPad.SPOTS:
				check(not arrows.visible or not tips.arrow.has_area() or not tips.arrow.grow(-4).intersects(Rect2(arrows.global_position + arrows.arrow(dir).position, arrows.arrow(dir).size)), "%s the arrow stays off the walking buttons" % what)
			check(not tips.arrow.has_area() or not tips.card.intersects(tips.arrow), "%s the arrow is clear of the card" % what)
	# the first tip gives time to look around, and its arrows come after the card
	main.open_stage(0)
	main._arrange()
	for i in 10:
		tips._process(0.1)
	check(tips.tip.say == "" and tips.modulate.a == 0.0, "a new stage starts without a card")
	for i in 5:
		tips._process(0.1)
	check(tips.tip.say != "" and tips.modulate.a > 0.0 and tips._marks.modulate.a == 0.0, "then the card comes, without its arrows")
	_pause(tips)
	check(tips._marks.modulate.a == 1.0, "and then the arrows")
	main.open_stage(0)
	play.move("l")
	for i in 6:
		tips._process(0.1)
	check(tips.tip.say == "Swap the world" and tips._marks.modulate.a > 0.0, "whoever walks at once goes on with the next tip: %s" % tips.tip)
	# a tip goes at once when it is done, and the next one waits until she stands still
	main.open_stage(0)
	play.move("l")
	check(tips.tip.say == "", "a tip goes away when it is done")
	tips._process(0.1)
	check(tips.tip.say == "", "the next one does not come while she walks")
	# holding the button too long
	play.peek(0)
	tips._shift_pad.peeked.emit(0)
	play.peek(-1)
	_pause(tips)
	check("only looks" in tips.tip.more, "after a look the tip says why nothing happened: %s" % tips.tip)
	play.undo()
	_pause(tips)
	check("only looks" in tips.tip.more and play.now.steps == 0, "Undo does not bring back what she has learned: %s" % tips.tip)
	# a note goes before the tip
	for m in "luU":
		play.move(m)
	_pause(tips)
	check(main._said == TranslationServer.translate("Blocked by a snowy pine") and tips.modulate.a == 0.0, "the card makes room for a note: %s" % main._said)
	main.open_stage(0)
	for m in "UrrrD":
		play.move(m)
	play.restart()
	_pause(tips)
	check(tips.tip.say == "", "a restart does not start the tour again: %s" % tips.tip)
	# stage 1 on a touch screen: a finger on the maze works like a joystick, as the hand shows, also when it starts on the card
	main.touch = true
	main._arrange()
	main.open_stage(0)
	_pause(tips)
	board.still = false
	var spot := tips.card.get_center()
	touch(0, spot, true)
	drag(0, spot + Vector2(-30, 0))
	await _wait(0.8)
	check(play.now.pos == Vector3i(1, 2, 1) and tips.tip.say != "Reach the exit", "a slide walks, and the first card is done: %s, %s" % [play.now.pos, tips.tip])
	drag(0, spot + Vector2(-30, -30))
	await _wait(0.6)
	drag(0, spot + Vector2(0, -30))
	await _wait(1.2)
	check(play.now.pos == Vector3i(3, 1, 1), "without letting go it turns, and goes on up to the hedge: %s" % play.now.pos)
	drag(0, spot + Vector2(0, 0))
	touch(0, spot, false)
	await _wait(0.8)
	check(play.now.pos == Vector3i(3, 2, 1), "and letting go stops her: %s" % play.now.pos)
	board.still = true
	for n in range(2, main.stages.size()):
		main.open_stage(n)
		_pause(tips)
		check(main._said == TranslationServer.translate(main.stages[n].hint) and tips.tip.say == "", "stage %d has no tour, but shows its hint: %s" % [n + 1, main._said])
	main.touch = false
	root.size = Vector2i(1000, 760)
	await _wait(0.05)
	main._arrange()
	board.still = false


## The music follows her through the worlds without starting over, and every sound is there.
func _check_sounds(main: Control) -> void:
	check(Worlds.ALENA.resource_path == "res://art/alena.png" and load("res://art/alena_cloak.png").get_size() == Worlds.ALENA.get_size(),
		"she wears her bow and scarf, and the hidden cloak fits in their place")
	var sound: Sound = main.get_node("%Sound")
	var play: Play = main.get_node("%Play")
	for stream: AudioStreamOggVorbis in Sound.MUSIC:
		check(stream.loop and is_equal_approx(stream.get_length(), Sound.MUSIC[0].get_length()), "the music of all worlds has the same length and repeats")
	for ground: String in Sound.KINDS + ["wood"]:
		for i in 3:
			check(ResourceLoader.exists("res://audio/step_%s_%d.wav" % [ground, i + 1]), "a step on %s" % ground)
	for wall: String in Sound.KINDS + ["water"]:
		check(ResourceLoader.exists("res://audio/bump_%s.wav" % wall), "a bump into %s" % wall)
	for way: String in ["up", "down"]:
		check(ResourceLoader.exists("res://audio/shift_%s.wav" % way), "a shift %s" % way)
	for what: String in ["blocked", "look", "tap", "undo", "done", "lost"]:
		check(ResourceLoader.exists("res://audio/%s.wav" % what) and Sound.LOUD.has(what), "the sound \"%s\"" % what)

	var full := Sound.STEPS
	var music_bar: VolumeBar = main.get_node("%MusicVolume")
	var sound_bar: VolumeBar = main.get_node("%SoundVolume")
	check(sound.music_volume == full and sound.sound_volume == full, "music and sounds are at full volume for a new player")
	main._best.set_value("game", "sound", false)
	main._load_volumes()
	check(sound.music_volume == 0 and sound.sound_volume == 0 and music_bar.volume == full, "who had turned the sound off before there were two volumes still has it off")
	main._best.erase_section_key("game", "sound")
	main._load_volumes()

	# the page opens from the title screen and leads back to it; each volume has its own knob and switch
	main.show_title()
	click(main.get_node("%Title")._settings.get_global_rect().get_center())
	await _wait(0.1)
	check(music_bar.is_visible_in_tree() and sound_bar.is_visible_in_tree() and not main.get_node("%MenuBox").visible, "the settings on the title screen have the volumes")
	var bar := music_bar.get_global_rect()
	click(Vector2(bar.get_center().x, bar.position.y + VolumeBar.RAIL))
	await process_frame
	check(sound.music_volume == full / 2 and sound.sound_volume == full, "a tap in the middle of the rail halves the music only, got %d and %d" % [sound.music_volume, sound.sound_volume])
	var knob := Vector2(bar.end.x - 30, bar.position.y + VolumeBar.LINE / 2)
	click(knob)
	await process_frame
	check(sound.music_volume == 0 and music_bar.volume == full / 2 and sound.sound_volume == full, "the switch turns off the music only, and its volume stays")
	main._load_volumes()
	check(sound.music_volume == 0 and music_bar.volume == full / 2, "the game remembers both the switch and the volume")
	click(knob)
	await process_frame
	check(sound.music_volume == full / 2, "and on again, as loud as before")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await process_frame
	check(sound.sound_volume == 0 and sound.music_volume == full / 2, "Enter turns off the volume that is picked")
	tap(KEY_LEFT)
	await process_frame
	check(sound.sound_volume == full - 1, "moving the knob turns it on")
	for i in full:
		tap(KEY_LEFT)
	await process_frame
	check(sound.sound_volume == 0 and not sound_bar.on, "all the way down is off")
	tap(KEY_ENTER)
	await process_frame
	check(sound.sound_volume == full / 2 and sound_bar.on, "from there the switch goes to the middle")
	tap(KEY_ENTER)
	tap(KEY_UP)
	tap(KEY_ENTER)
	await process_frame
	check(sound.sound_volume == 0 and sound.music_volume == 0, "both can be off")
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await process_frame
	check(not main.get_node("%Help").visible and main._titled, "Enter on Back goes back to the title screen")
	for b: VolumeBar in [music_bar, sound_bar]:
		b._slider.value = full
	check(sound.music_volume == full and sound.sound_volume == full, "both are at full volume again")
	main.open_stage(1)
	main._show_help()
	main.get_node("%AudioButton").pressed.emit()
	check(music_bar.is_visible_in_tree() and not main.get_node("%LanguageBox").visible, "the menu during a stage has the volumes without the languages")
	tap(KEY_ESCAPE)
	await process_frame
	check(main.get_node("%MenuBox").is_visible_in_tree(), "from the menu, the page of the volumes leads back to the menu")
	main.get_node("%Help").hide()

	main.open_stage(1)
	var home: int = play.maze.worlds[play.now.pos.z]
	check(sound.world == home and sound._music[home].playing, "the music of the first world plays")
	await _wait(0.3)
	for z in play.maze.maps.size():      # as after a shift, but to every world of the stage in turn
		sound.music(play.maze.worlds[z])
	var last: int = play.maze.worlds[-1]
	check(sound._music[last].playing and absf(sound._music[last].get_playback_position() - sound._music[home].get_playback_position()) < 0.1, "the next world goes on at the same place in the song")
	await _wait(Sound.FADE + 0.2)
	for w in Sound.MUSIC.size():
		check(sound._music[w].playing == (w == last), "only one world is heard after a shift: %d" % w)
	sound.music_volume = 0
	sound.sound_volume = 0
	check(not sound._music.any(func(p: AudioStreamPlayer) -> bool: return p.playing), "without sound there is no music")
	main.show_title()
	check(sound.world == TitleScreen.START, "the title screen has the music of the garden")
	# from here on it stays off: sounds that still play when Godot ends count as leaked
	main.open_stage(1)


## The credits open from the title screen, and the licences that have to come with the game are there.
func _check_credits(main: Control) -> void:
	var credits: CreditsPage = main.get_node("%Credits")
	click(main.get_node("%Title")._about.get_global_rect().get_center())
	await process_frame
	check(credits.visible and credits._made.visible, "the title screen opens the credits")
	tap(KEY_ENTER)
	await process_frame
	check(credits._licences.visible, "Enter opens the licences")
	var parts := CreditsPage.licence_texts()
	for i in parts.size() + 1:
		await process_frame
	check(credits._left.is_empty() and credits._licences.size.y > 5000, "all of the licences are on the page")
	var all := "\n".join(parts.map(func(part: Array) -> String: return part[1]))
	for words: String in ["Permission is hereby granted, free of charge", "Copyright 2021 The Pixelify Sans Project Authors", "Copyright 2020 Braille Institute", "SIL OPEN FONT LICENSE", "FreeType"]:
		check(words in all, "the licences have \"%s\"" % words)
	check(credits._middle.size.x <= main.size.x, "the credits are not wider than the screen")
	tap(KEY_DOWN)
	await process_frame
	check(credits._scroll.scroll_vertical > 0, "the arrow keys scroll")
	tap(KEY_ESCAPE)
	await process_frame
	check(credits.visible and credits._made.visible, "Esc goes back to the credits")
	tap(KEY_ESCAPE)
	await process_frame
	check(not credits.visible and main.get_node("%Title").visible, "and then to the title screen")


## The player's language, the page to pick one, and whether every text is translated and has room.
func _check_language(main: Control) -> void:
	for pair: Array in [["pt_BR", "pt"], ["pt_PT", "pt"], ["pt", "pt"], ["pt-BR", "pt"], ["en_US", "en"], ["fr_FR", "en"], ["", "en"]]:
		check(Language.fitting(pair[0]) == pair[1], "a device in \"%s\" gets the game in %s, not %s" % [pair[0], pair[1], Language.fitting(pair[0])])
	for code: String in Language.ALL:
		if code != "en":
			_check_translation(main, code)

	# the page opens from the title screen, changes everything at once and is remembered
	var title: TitleScreen = main.get_node("%Title")
	var sheet: Control = main.get_node("%Help")
	var play: Play = main.get_node("%Play")
	var languages: Array = main.get_node("%Languages").get_children()
	check(languages.map(func(b: Button) -> String: return b.text) == Language.ALL.values(), "the page has every language")
	main.get_node("%Board").still = true
	main.show_title()
	await process_frame
	check(not main._best.has_section_key("game", "language"), "the device decides until the player has picked a language")
	var world := title.world
	click(title._settings.get_global_rect().get_center())
	await process_frame
	check(sheet.visible and languages[0].is_visible_in_tree() and not main.get_node("%MenuBox").visible, "the settings on the title screen have the languages")
	tap(KEY_ESCAPE)
	await process_frame
	check(not sheet.visible and Language.now() == "en", "Esc changes nothing")
	main._show_settings()
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	await process_frame
	check(Language.now() == "pt" and sheet.visible and title.visible and title.world == world, "the arrow keys pick Portuguese, and the page stays open")
	check(title._play.small.ends_with(TranslationServer.translate(main.stages[main.stage].title)), "the button names the stage in the new language: %s" % title._play.small)
	var saved := ConfigFile.new()
	saved.load(main.records)
	check(saved.get_value("game", "language", "") == "pt", "it is remembered")
	tap(KEY_RIGHT)
	await process_frame
	check(Language.now() == "pt", "right stops at the last language")
	tap(KEY_ENTER)
	await process_frame
	check(Language.now() == "en" and sheet.visible, "Enter goes around")
	click(languages[1].get_global_rect().get_center())
	await process_frame
	check(Language.now() == "pt" and sheet.visible, "a click picks one too")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await process_frame
	check(not sheet.visible and main._titled, "Back leads to the title screen")

	# everything has room in every language
	for code: String in Language.ALL:
		main._use_language(code)
		for data: StageData in main.stages:
			var words := TranslationServer.translate(data.title)
			check(_wide(main, "Label", words, 14) <= 118, "%s: \"%s\" fits below its photo" % [code, words])      # the smallest photo is 104 wide
			check(_wide(main, "Button", words, 19) <= 216, "%s: \"%s\" fits between the buttons" % [code, words])
		for words: String in ["Out of every maze"]:
			check(_wide(main, "Button", TranslationServer.translate(words), 40) <= 366, "%s: \"%s\" fits on the ending" % [code, words])
		for world_of: Dictionary in Worlds.ALL:
			check(_wide(main, "Button", TranslationServer.translate(world_of.name), 17) <= 80, "%s: \"%s\" fits on the shift button" % [code, world_of.name])
		for screen: Vector2i in [Vector2i(360, 640), Vector2i(1080, 2340), Vector2i(844, 390), Vector2i(667, 375), Vector2i(768, 1024), Vector2i(1000, 760)]:
			main.touch = screen != Vector2i(1000, 760)
			root.size = screen
			await _wait(0.05)
			main._arrange()
			for i in main.stages.size():
				main.open_stage(i)
				await process_frame
				_check_controls(main, "%s %s stage %d" % [code, screen, i + 1])
			play.open(Maze.parse("###########\n#S.*~+x=wE#\n###########"))
			play.move("r")
			for page: String in ["_ask_restart", "_ask_quit", "_show_help", "_show_audio", "_show_settings"]:
				main.call(page)
				await process_frame
				var paper: Rect2 = main.get_node("%HelpPaper").get_global_rect()
				check(main.get_global_rect().encloses(paper) and main.get_node("%HelpList").size.y <= main.get_node("%HelpScroll").size.y + 1, "%s %s: %s fits without scrolling: %s" % [code, screen, page, paper])
				check(main.get_node("%HelpList").size.x <= main.get_node("%HelpScroll").size.x + 1, "%s %s: %s is not cut off at the side" % [code, screen, page])
			sheet.hide()
			play.open(Maze.parse("#######\n#S..xE#\n#######"))      # the panel with the longest buttons, and the one with the longest text
			for moves: String in ["rrr", "rr"]:
				play.restart()
				for m in moves:
					play.move(m)
				if moves == "rr":
					play.now.won = true
					main._refresh()
				await process_frame
				var panel: Rect2 = main.get_node("%Say").get_global_rect()
				check(main.get_node("%Say").visible and main.get_global_rect().encloses(panel) and panel.size.x <= 341, "%s %s: the panel fits: %s" % [code, screen, panel])
	for code: String in Language.ALL:
		if code != "en":
			main._use_language(code)
			await _check_tips(main)      # the cards of the tour are larger or smaller now
	main._use_language("en")
	main._best.erase_section_key("game", "language")


func _wide(main: Control, type: String, words: String, tall: int) -> float:
	return main.get_theme_font("font", type).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x


## Every English text has a translation with the same places for numbers, and no translation is left from a text that has changed.
func _check_translation(main: Control, code: String) -> void:
	var used := _texts(main)
	var known := {}
	var one := ""
	var many := ""      # only for a text that counts something
	for line in FileAccess.get_file_as_string("res://translations/%s.po" % code).split("\n"):
		var words := line.substr(line.find("\"") + 1).trim_suffix("\"").c_unescape()
		if line.begins_with("msgid_plural"):
			many = words
		elif line.begins_with("msgid"):
			one = words
			many = ""
		elif line.begins_with("msgstr"):
			known[many if line.begins_with("msgstr[1]") else one] = words
	known.erase("")
	var holes := RegEx.create_from_string("%[a-z]")
	var find_holes := func(words: String) -> Array: return holes.search_all(words).map(func(m: RegExMatch) -> String: return m.get_string())
	check(used.size() > 100, "the texts of the game are found, got %d" % used.size())
	for words: String in used:
		check(known.has(words), "%s has no translation for \"%s\"" % [code, words])
	for words: String in known:
		check(used.has(words), "%s translates \"%s\", which the game does not say" % [code, words])
		var other: String = known[words]
		check(other != "" and find_holes.call(other) == find_holes.call(words), "%s says \"%s\" for \"%s\"" % [code, other, words])
		for font: Font in [main.get_theme_font("font", "Button"), main.get_theme_font("font", "Label")]:
			for c in other.replace("\n", ""):
				check(font.has_char(c.unicode_at(0)), "the fonts have the letter %s of \"%s\"" % [c, other])
	main._use_language(code)
	check(main.tr_n("%d step", "%d steps", 1) == known["%d step"] and main.tr_n("%d step", "%d steps", 2) == known["%d steps"], "%s counts one step and two steps" % code)
	main._use_language("en")


## All English texts for players: from the code, the scene, the stages, and the lists of worlds, tiles and credits.
func _texts(main: Control) -> Dictionary:
	var all := {}
	var quoted := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*[A-Za-z](?:[^\"\\\\]|\\\\.)*)\"")
	var places := [      # where a text can stand in a script, and in the scene
		RegEx.create_from_string("\\btr(?:_n)?\\(\"(?:[^\"\\\\]|\\\\.)*\"(?:, \"(?:[^\"\\\\]|\\\\.)*\")?[,)]"),
		RegEx.create_from_string("\\.(?:text|words|tooltip_text) = .*"),
		RegEx.create_from_string("\\b(?:_say_button|_say|_ask)\\(.*"),
		RegEx.create_from_string("(?m)^(?:text|words|tooltip_text) = .*"),
	]
	for file in Array(DirAccess.get_files_at("res://scripts")).filter(func(f: String) -> bool: return f.ends_with(".gd")).map(func(f: String) -> String: return "res://scripts/" + f) + ["res://main.tscn"]:
		var source := FileAccess.get_file_as_string(file)
		for place: RegEx in places:
			for found in place.search_all(source):
				for text in quoted.search_all(found.get_string().get_slice("\t#", 0)):
					var words := text.get_string(1).c_unescape()
					if words.length() > 2 and words.left(1) >= "A" and words.left(1) <= "Z" or words.begins_with("%d "):      # not the names of controls and keys, such as "walk"
						all[words] = true
	for data: StageData in main.stages:
		all[data.title] = true
		all[data.hint] = true
	for world: Dictionary in Worlds.ALL:
		all[world.name] = true
		all["Blocked by " + world.block] = true
		all["Blocked by " + world.river] = true
	for tile: String in Worlds.TILES:
		all[Worlds.TILES[tile][0]] = true
		all[Worlds.TILES[tile][1]] = true
	for part in CreditsPage.MADE:
		all[part[0]] = true
		all[part[1]] = true
	for words: String in ["Out of every maze", "Thank you for playing!",      # lists, whose lines are translated when they are drawn
			"Thank you for playing.", "Alena is made with free software and fonts. These are their licences.", "Inside Godot Engine", "Godot itself uses these. Their licences are below."]:
		all[words] = true
	for name: String in ["Lucas Miranda", "Godot Engine\ngodotengine.org", "Blocked by %s"]:      # names stay as they are
		all.erase(name)
	return all
