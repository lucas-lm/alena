class_name Trial
extends RefCounted
## PROTOTYPE: darker, more chaotic music and darker clothes. The owner mixes them on the playable page; what is chosen stays, the rest goes.
## tools/trial_music.py makes the songs, and "python3 tools/art.py alena" the clothes.

## what, its name, the choices, and a line about each
const ROWS: Array[Array] = [
	["song", "Music", ["As it is now", "Same song, after dark", "Crooked waltz", "Midnight parade"],
		["Calm, in a bright key", "A little chaotic: your tune in a dark key, at twice the speed", "Chaotic: a beat too many, faster and faster until it trips", "Very chaotic: tiptoes first, then everybody runs wild"]],
	["look", "Alena", ["As she is now", "Black ribbon", "Lace and rose", "Little bat"],
		["Red bow and scarf", "Only the accessories: bow, scarf, striped stockings", "Black dress, lace, a red stone and a rose", "A bat in her hair, a torn scarf, odd stockings"]],
	["world", "Hear and see it in", ["Sky", "Frost", "Garden", "Marsh", "Cave"],
		["", "", "", "", ""]],
]
const SONGS: Array[String] = ["", "try_dark_", "try_waltz_", "try_parade_"]
const LOOKS: Array[String] = ["alena", "try_ribbon", "try_lace", "try_bat"]
const FIRST := { song = 2, look = 1 }       ## what the owner meets first

static var pick := { song = 0, look = 0, world = 2 }
static var sheet := true        ## tests turn it off


static func turn(what: String, by: int) -> void:
	for row in ROWS:
		if row[0] == what:
			pick[what] = posmod(pick[what] + by, row[2].size())
	dress()


static func dress() -> void:
	Worlds.ALENA = load("res://art/%s.png" % LOOKS[pick.look])
