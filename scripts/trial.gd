class_name Trial
extends RefCounted
## PROTOTYPE: music in the spirit of old online role-playing games, and a darker Alena. The owner mixes them on the playable page; what is chosen stays, the rest goes.
## tools/trial_music.py makes the songs, and "python3 tools/art.py alena" the clothes.

## what, its name, the choices, and a line about each
const ROWS: Array[Array] = [
	["song", "Music", ["As it is now", "Castle walk", "Castle by candlelight", "Old castle, as before", "Open road", "Market fair"],
		["Calm, in a bright key", "The castle as a regular song, at the pace of a walk", "The same song in the evening, slower and softer", "The fast one that sounds like a boss", "Flute, guitar and electric piano over a broken beat", "A folk dance that gets faster and faster"]],
	["look", "Alena", ["As she is now", "Coat, red scarf", "Coat, ash scarf", "Coat, violet scarf", "Coat, no scarf", "Hooded cloak"],
		["Red bow and scarf", "The one from last time", "A faded grey scarf, with no strong colour", "A dark scarf in the violet of the night", "A collar that stands up, with a silver moon on it", "Her face in the shade of a black hood, a red clasp"]],
	["world", "Hear and see it in", ["Sky", "Frost", "Garden", "Marsh", "Cave"],
		["", "", "", "", ""]],
]
const SONGS: Array[String] = ["", "try_walk_", "try_candle_", "try_castle_", "try_road_", "try_fair_"]
const LOOKS: Array[String] = ["alena", "try_coat", "try_ash", "try_violet", "try_collar", "try_hood"]
const FIRST := { song = 1, look = 4 }       ## what the owner meets first

static var pick := { song = 0, look = 0, world = 2 }
static var sheet := true        ## tests turn it off


static func turn(what: String, by: int) -> void:
	for row in ROWS:
		if row[0] == what:
			pick[what] = posmod(pick[what] + by, row[2].size())
	dress()


static func dress() -> void:
	Worlds.ALENA = load("res://art/%s.png" % LOOKS[pick.look])
