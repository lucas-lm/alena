extends SceneTree
## Saves a picture of a stage after some steps. Needs a display; AGENTS.md shows how to do without a monitor.
## godot --path . --resolution 780x1328 -s tests/screenshot.gd -- STAGE MOVES FILE [PART] [touch] [peek] [map] [pt]
##   STAGE  a number, or "title", "stages", "credits", "licences", "audio", "settings", "menu" or "guide" for those screens
##   MOVES  l r u d walk, U D shift up or down; "-" for none. On the title, each letter is one shift
##   PART   0 to 1: stop that far into the last step, to look at an animation
##   peek   hold the shift button to look into the next world;  map  tap the minimap of her own world
##   touch  lay the screen out as on a touch screen (only matters when it is wider than tall)
##   pt     in Portuguese, or the code of another language. Otherwise it is English


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		printerr("Usage: -- STAGE MOVES FILE [PART] [touch]")
		quit(1)
		return
	var moves := args[1].replace("-", "")
	var part := float(args[3]) if args.size() > 3 and args[3].is_valid_float() else 1.0
	var scene: PackedScene = load("res://main.tscn")
	load("res://scripts/main.gd").records = "user://shot_%d.cfg" % OS.get_process_id()     # leave the player's own records alone, and those of the tests
	var main: Control = scene.instantiate()
	main.touch = "touch" in args
	root.add_child(main)
	main.get_node("%Sound").music_volume = 0
	main.get_node("%Sound").sound_volume = 0
	var code := "en"
	for arg in args.slice(3):
		code = arg if Language.ALL.has(arg) else code
	main._use_language(code)
	await process_frame
	if args[0] == "title":
		main.show_title()
	elif args[0] == "stages":
		main.show_stages()
	elif args[0] in ["credits", "licences"]:
		main.show_title()
		main.show_credits()
		main.get_node("%Credits")._show_page(args[0] == "licences")
	elif args[0] == "settings":
		main.show_title()
		main._show_settings()
	elif args[0] in ["menu", "guide"]:
		main.open_stage(0)
		main.get_node("%Play").move("l")
		main.call("_show_help" if args[0] == "menu" else "_show_elements")
	elif args[0] == "audio":
		main.open_stage(0)
		main._show_audio()
	else:
		main.open_stage(int(args[0]) - 1)
	if args[0] == "title":
		var title: TitleScreen = main.get_node("%Title")
		for m in moves:
			title.shift()
		title.set_process(false)
		title._opened = part
		title._old.world = title._old.world if part < 1.0 else title.world
		title._show_rift()
		title._old.queue_redraw()
		moves = ""
	var play: Play = main.get_node("%Play")
	var board: Board = main.get_node("%Board")
	for i in moves.length():
		play.move(moves[i])
		if i == moves.length() - 1 and part < 1.0:
			board._tween.pause()
			board._tween.custom_step(part * (0.34 if moves[i] in "UD" else play.pace))
			break
		while play.busy:
			await process_frame
	if "peek" in args:
		play.peek(play.now.pos.z + (1 if play.now.pos.z == 0 else -1))
	elif "map" in args:
		play.look(play.now.pos.z)
	await create_timer(3.0 if main.get_node("%Tips").on else 0.5).timeout      # let the background finish changing colour, and the first tip come
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(args[2])
	print("Saved " + args[2] if error == OK else "Could not save " + args[2])
	DirAccess.remove_absolute(load("res://scripts/main.gd").records)
	quit(0 if error == OK else 1)
