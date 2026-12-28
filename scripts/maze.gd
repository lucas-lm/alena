class_name Maze
extends RefCounted
## One to five maps of equal size, stacked top to bottom. Read from and written to plain text.
##
##   @ frost garden     optional first line: the world of each map
##   #######            # wall   . floor   S start   E exit   * ice
##   #S.*..#            ~ poison   + herb   x spikes   k key   D door
##   #######            w water   v cliff   = bridge
##                      a blank line separates two maps

const TILES := "#.SE*~+xkDwv="
const MAX := 24           ## tiles on the longest side
const ONE_SCREEN := 12    ## larger maps scroll
const WORLDS: Array[String] = ["sky", "frost", "garden", "marsh", "cave"]
const USUAL := [[2], [1, 2], [1, 2, 3], [1, 2, 3, 4], [0, 1, 2, 3, 4]]  ## worlds for 1 to 5 maps when none are named

var maps: Array = []      ## maps[z][y][x] is a one-letter String
var worlds: Array = []    ## worlds[z] is an index into WORLDS
var width := 0
var height := 0
var start := Vector3i.ZERO
var error := ""           ## set when the text could not be read


static func parse(text: String) -> Maze:
	var m := Maze.new()
	m._read(text)
	return m


func _read(text: String) -> void:
	var lines := text.strip_edges().split("\n")
	var named := lines[0].begins_with("@")
	if named:
		for n in lines[0].substr(1).strip_edges().to_lower().split(" ", false):
			if n not in WORLDS:
				error = "\"%s\" is not a world. Use %s." % [n, ", ".join(WORLDS)]
				return
			worlds.append(WORLDS.find(n))
		lines = lines.slice(1)
	var map: Array = []
	for line in lines + PackedStringArray([""]):
		var row := line.strip_edges()
		if row.is_empty():
			if not map.is_empty():
				maps.append(map)
			map = []
		else:
			map.append(Array(row.split("")))
	if maps.is_empty() or maps.size() > 5:
		error = "A stage has 1 to 5 maps; this has %d." % maps.size()
		return
	if not named:
		worlds = USUAL[maps.size() - 1].duplicate()
	if worlds.size() != maps.size():
		error = "The first line names %d worlds, but there are %d maps." % [worlds.size(), maps.size()]
		return
	height = maps[0].size()
	width = maps[0][0].size()
	if mini(width, height) < 3 or maxi(width, height) > MAX:
		error = "Maps must be 3 to %d tiles on each side." % MAX
		return
	var starts := 0
	var exits := 0
	for z in maps.size():
		for row: Array in maps[z]:
			if maps[z].size() != height or row.size() != width:
				error = "Map %d is not %d by %d like the first." % [z + 1, width, height]
				return
		for y in height:
			for x in width:
				var c: String = maps[z][y][x]
				if not TILES.contains(c):
					error = "\"%s\" on map %d is not a tile." % [c, z + 1]
					return
				if c == "S":
					start = Vector3i(x, y, z)
					starts += 1
				elif c == "E":
					exits += 1
	if starts != 1 or exits != 1:
		error = "A stage needs exactly one start (S) and one exit (E)."


func to_text() -> String:
	var names := worlds.map(func(w: int) -> String: return WORLDS[w])
	var blocks := maps.map(func(m: Array) -> String:
		return "\n".join(m.map(func(r: Array) -> String: return "".join(r))))
	return "@ %s\n%s" % [" ".join(names), "\n\n".join(blocks)]


## Too large for one screen: the board follows Alena, and the small maps fill in as she looks around.
func big() -> bool:
	return maxi(width, height) > ONE_SCREEN


func has(p: Vector3i) -> bool:
	return p.z >= 0 and p.z < maps.size() and p.y >= 0 and p.y < height and p.x >= 0 and p.x < width


func at(p: Vector3i) -> String:
	return maps[p.z][p.y][p.x] if has(p) else "#"


func put(p: Vector3i, tile: String) -> void:
	maps[p.z][p.y][p.x] = tile


func holds(tile: String) -> bool:
	return maps.any(func(m: Array) -> bool: return m.any(func(r: Array) -> bool: return r.has(tile)))
