class_name Rules
extends RefCounted
## The rules of the game. No drawing and no input here, so tests and the stage checker use the same code.

const POISON := 6         ## moves left after touching poison
const DIRS := {
	"l": Vector3i(-1, 0, 0), "r": Vector3i(1, 0, 0), "u": Vector3i(0, -1, 0), "d": Vector3i(0, 1, 0),
	"U": Vector3i(0, 0, -1), "D": Vector3i(0, 0, 1),   # shift to the world above or below
}


class State:
	var pos: Vector3i
	var steps := 0
	var poison := 0       ## moves left, 0 when healthy
	var key := false
	var won := false
	var dead := ""        ## "", "spikes" or "poison"

	func over() -> bool:
		return won or dead != ""


static func begin(maze: Maze) -> State:
	var s := State.new()
	s.pos = maze.start
	return s


## Spikes go down, down, up.
static func spikes_up(steps: int) -> bool:
	return steps % 3 == 2


static func solid(tile: String, key: bool) -> bool:
	return tile in "#wv" or (tile == "D" and not key)


## One move. Returns the next state, or null when the way is blocked.
static func step(maze: Maze, s: State, dir: String) -> State:
	var d: Vector3i = DIRS[dir]
	var p := s.pos + d
	var c := maze.at(p)
	if solid(c, s.key):
		return null
	if d.z == 0:
		while c == "*" and not solid(maze.at(p + d), s.key):   # slide
			p += d
			c = maze.at(p)
	var t := State.new()
	t.pos = p
	t.steps = s.steps + 1
	t.poison = s.poison
	t.key = s.key or c == "k"
	if c == "E":
		t.won = true
	elif c == "x" and spikes_up(s.steps):
		t.dead = "spikes"
	elif c == "+":
		t.poison = 0
	elif s.poison > 0:
		t.poison -= 1
		if t.poison == 0:
			t.dead = "poison"
	elif c == "~":
		t.poison = POISON
	return t


## The shortest solution as a string of moves, or "" when there is no way out.
static func solve(maze: Maze) -> String:
	var states: Array[State] = [begin(maze)]
	var parents := PackedInt32Array([-1])
	var moves: Array[String] = [""]
	var seen := {}
	seen[_id(maze, states[0])] = true
	var i := 0
	while i < states.size():
		for dir: String in DIRS:
			var t := step(maze, states[i], dir)
			if t == null or t.dead != "":
				continue
			if t.won:
				var path := dir
				var e := i
				while e > 0:
					path = moves[e] + path
					e = parents[e]
				return path
			var k := _id(maze, t)
			if not seen.has(k):
				seen[k] = true
				states.append(t)
				parents.append(i)
				moves.append(dir)
		i += 1
	return ""


static func _id(maze: Maze, s: State) -> int:
	var cell := (s.pos.z * maze.height + s.pos.y) * maze.width + s.pos.x
	return ((cell * 7 + s.poison) * 3 + s.steps % 3) * 2 + int(s.key)
