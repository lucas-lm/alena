class_name Trial
extends RefCounted
## PROTOTYPE: music in the spirit of old online role-playing games, and a darker Alena. The owner mixes them on the playable page; what is chosen stays, the rest goes.
## tools/trial_music.py makes the songs, and "python3 tools/art.py alena" the clothes.

## what, its name, the choices, and a line about each
const ROWS: Array[Array] = [
	["song", "Music", ["As it is now", "Castle by candlelight"],
		["Calm, in a bright key", "Yours so far: slow and soft, with clarinet, harp and piano"]],
	["look", "Alena", ["As she is now", "Hooded cloak", "Hood on strings", "Hooded ghost knight", "Hooded ember knight"],
		["Red bow and scarf", "Your winner, unchanged", "Your cloak with thorns at the back, hair over one eye, strings and mist", "The same, open over worn armour, with a belt and a sword",
		"The knight in the colours of the puppet: dark red hair, a red eye, copper"]],
	["world", "Hear and see it in", ["Sky", "Frost", "Garden", "Marsh", "Cave"],
		["", "", "", "", ""]],
]
const SONGS: Array[String] = ["", "try_candle_"]
const LOOKS: Array[String] = ["alena", "try_hood", "try_veil", "try_knight", "try_ember"]
const FIRST := { song = 1, look = 3 }       ## what the owner meets first

static var pick := { song = 0, look = 0, world = 2 }
static var sheet := true        ## tests turn it off


static func turn(what: String, by: int) -> void:
	for row in ROWS:
		if row[0] == what:
			pick[what] = posmod(pick[what] + by, row[2].size())
	dress()


static func dress() -> void:
	Worlds.ALENA = load("res://art/%s.png" % LOOKS[pick.look])
