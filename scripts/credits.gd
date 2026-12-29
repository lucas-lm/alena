class_name CreditsPage
extends Control
## Who and what is behind the game, from the title screen. Its second page has the licences: those of Godot and of the fonts say
## that their text has to come with the game, so do not take them out. The look is that of the album.

signal closed

const MADE: Array[Array] = [
	["Game", "Lucas Miranda"],
	["Art, music and sounds", "Made for this game"],
	["Engine", "Godot Engine\ngodotengine.org"],
	["Fonts", "Pixelify Sans, by the Pixelify Sans Project Authors\nAtkinson Hyperlegible, by the Braille Institute"],
]
const FONTS := { "Pixelify Sans": "res://fonts/PixelifySans-OFL.txt", "Atkinson Hyperlegible": "res://fonts/AtkinsonHyperlegible-OFL.txt" }
const WIDE := 520.0            ## the text is not wider than this
const EDGE := 20.0

var _reading := false          ## the page with the licences shows
var _left: Array[Array] = []   ## parts of the licences that are not on the page yet: a heading and a text
var _scroll := ScrollContainer.new()
var _middle := MarginContainer.new()
var _made := VBoxContainer.new()
var _licences := VBoxContainer.new()
var _to_licences := IconButton.new()
var _bar := Control.new()
var _back := IconButton.new()


func _ready() -> void:
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 10
	add_child(_scroll)
	_middle.mouse_filter = MOUSE_FILTER_PASS
	_middle.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_middle)
	for page: VBoxContainer in [_made, _licences]:
		page.mouse_filter = MOUSE_FILTER_PASS
		page.add_theme_constant_override("separation", 4)
		_middle.add_child(page)
	var her := Control.new()
	her.custom_minimum_size = Vector2(0, 92)
	her.mouse_filter = MOUSE_FILTER_PASS
	her.texture_filter = TEXTURE_FILTER_NEAREST
	her.draw.connect(func() -> void:
		her.draw_texture_rect_region(Worlds.ALENA, Rect2(roundf(her.size.x / 2) - 44, 0, 88, 88), Worlds.her_region("d", 0)))
	_made.add_child(her)
	for part in MADE:
		_write(_made, part[0], part[1], HORIZONTAL_ALIGNMENT_CENTER)
	_write(_made, "", "Thank you for playing.", HORIZONTAL_ALIGNMENT_CENTER)
	_to_licences.words = "Licences"
	_to_licences.size_flags_horizontal = SIZE_SHRINK_CENTER
	_to_licences.mouse_filter = MOUSE_FILTER_PASS
	_to_licences.pressed.connect(_show_page.bind(true))
	_made.add_child(_to_licences)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_bar.draw.connect(func() -> void:
		_bar.draw_string(get_theme_font("font", "Button"), Vector2(0, 40), "Licences" if _reading else "Credits", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, StageAlbum.INK))
	add_child(_bar)
	_back.picture = "back"
	_back.bare = true
	_back.tooltip_text = "Back (Esc)"
	_back.pressed.connect(back)
	add_child(_back)
	resized.connect(_layout)


func open() -> void:
	show()
	_show_page(false)
	_layout()


## From the licences to the credits, and from there to the title screen.
func back() -> void:
	if _reading:
		_show_page(false)
	else:
		closed.emit()


func accept() -> void:
	if not _reading:
		_to_licences.pressed.emit()


## Arrow keys.
func move(way: int) -> void:
	_scroll.scroll_vertical += way * 60


func _show_page(licences: bool) -> void:
	_reading = licences
	_made.visible = not licences
	_licences.visible = licences
	_scroll.scroll_vertical = 0
	_bar.queue_redraw()
	if licences and _licences.get_child_count() == 0:
		_left = licence_texts()


## This is much text, so the page grows by one part in each frame, and the game does not stop.
func _process(_delta: float) -> void:
	if visible and not _left.is_empty():
		var part: Array = _left.pop_front()
		_write(_licences, part[0], part[1], HORIZONTAL_ALIGNMENT_LEFT)


## Every part has a heading and a text.
static func licence_texts() -> Array[Array]:
	var all: Array[Array] = [["", "Alena is made with free software and fonts. These are their licences."],
		["Godot Engine", _flow(Engine.get_license_text())]]
	for font: String in FONTS:
		all.append([font, _flow(FileAccess.get_file_as_string(FONTS[font]))])
	var heading := "Inside Godot Engine"
	var lines := PackedStringArray(["Godot itself uses these. Their licences are below."])
	for what in Engine.get_copyright_info():
		if what.name == "Godot Engine":
			continue
		for part: Dictionary in what.parts:
			lines.append("%s\n© %s\nLicence: %s" % [what.name, "\n© ".join(part.copyright), part.license])
		if lines.size() > 20:
			all.append([heading, "\n\n".join(lines)])
			heading = ""
			lines.clear()
	all.append([heading, "\n\n".join(lines)])
	var licences := Engine.get_license_info()
	for licence: String in licences:
		all.append([licence, _flow(licences[licence])])
	return all


## The texts have lines of a fixed length. Joins them to whole paragraphs, so that they fit on any screen.
static func _flow(text: String) -> String:
	var paragraphs := PackedStringArray()
	for paragraph in text.strip_edges().replace("\r", "").split("\n\n", false):
		var joined := ""
		var heading := false       # the line before was a short one in capitals, or a line of dashes
		for line in paragraph.split("\n", false):
			var words := line.strip_edges()
			var fresh := heading or words.begins_with("Copyright") or words.begins_with("http") or words.left(1) in "-*(=" or words.left(2).right(1) in ".)"
			joined += words if joined == "" else ("\n" if fresh else " ") + words
			heading = words.begins_with("---") or (words.length() < 40 and words == words.to_upper())
		paragraphs.append(joined)
	return "\n\n".join(paragraphs)


func _write(page: VBoxContainer, heading: String, text: String, align: HorizontalAlignment) -> void:
	for i in 2:
		var words: String = [heading, text][i]
		if words == "":
			continue
		var label := Label.new()
		label.text = words
		label.horizontal_alignment = align
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = MOUSE_FILTER_PASS
		label.add_theme_color_override("font_color", StageAlbum.SOFT if i == 0 else StageAlbum.INK)
		if i == 0:
			label.add_theme_font_override("font", get_theme_font("font", "Button"))
			label.add_theme_font_size_override("font_size", 18)
		elif page == _licences:
			label.add_theme_font_size_override("font_size", 14)
		page.add_child(label)
	var gap := Control.new()
	gap.custom_minimum_size.y = 12
	gap.mouse_filter = MOUSE_FILTER_PASS
	page.add_child(gap)


func _layout() -> void:
	_scroll.position = Vector2(0, StageAlbum.HEAD)
	_scroll.size = Vector2(size.x, size.y - StageAlbum.HEAD)
	var side := int(maxf(EDGE, (size.x - WIDE) / 2))
	_middle.add_theme_constant_override("margin_left", side)
	_middle.add_theme_constant_override("margin_right", side)
	_middle.add_theme_constant_override("margin_bottom", 24)
	_bar.size = Vector2(size.x, StageAlbum.HEAD)
	_back.position = Vector2(10, 10)
	_back.size = Vector2(44, 44)
	_bar.queue_redraw()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), StageAlbum.PAGE)
