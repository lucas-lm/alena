class_name Trial
extends RefCounted
## PROTOTYPE: the choices for the rift and for the exit. The owner mixes them on the playable page; what is chosen stays, the rest goes.

const ROWS: Array[Array] = [
	["shape", "Shape", ["Eye (now)", "Drop on water", "Tear", "Tide", "Tile by tile", "Its own in each world"]],
	["edge", "Edge", ["Red line (now)", "Gold", "Colour of the world", "Rings", "Paper", "No line"]],
	["move", "Movement", ["Even (now)", "Slow and soft", "Fast, then gentle", "Turning", "Swaying"]],
	["sound", "Sound", ["Breath and notes (now)", "Bells", "Water", "Paper", "Deep hum", "Only air"]],
	["exit", "Exit", ["She walks in", "The door closes", "A happy jump first", "Into sparks", "The world closes"]],
]
const SOUNDS: Array[String] = ["", "bells", "water", "paper", "hum", "air"]     ## in the names of the files
const TIMES: Array[float] = [0.34, 0.6, 0.45, 0.45, 0.5]                        ## seconds, one for each movement

static var pick := { shape = 0, edge = 0, move = 0, sound = 0, exit = 0 }
static var sheet := true        ## tests turn it off


static func turn(what: String, by: int) -> void:
	for row in ROWS:
		if row[0] == what:
			pick[what] = posmod(pick[what] + by, row[2].size())


static func time() -> float:
	return TIMES[pick.move]


## How far it has opened at this moment, both from 0 to 1.
static func eased(p: float) -> float:
	match pick.move:
		1: return smoothstep(0.0, 1.0, p)
		2: return 1.0 - pow(1.0 - p, 1.7)
	return p
