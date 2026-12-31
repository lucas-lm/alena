class_name Trial
extends RefCounted
## PROTOTYPE: music in the spirit of old online role-playing games, and a darker Alena. The owner mixes them on the playable page; what is chosen stays, the rest goes.
## tools/trial_music.py makes the songs, and "python3 tools/art.py alena" the clothes.

## what, its name, the choices, and a line about each
const ROWS: Array[Array] = [
	["song", "Music", ["As it is now", "Castle by candlelight"],
		["Calm, in a bright key", "Yours so far: slow and soft, with clarinet, harp and piano"]],
	["look", "Alena", ["As she is now", "Hooded cloak", "Hood and mask", "Mask at the side", "Runaway puppet", "Hooded puppet", "Lost swordswoman"],
		["Red bow and scarf", "Yours so far, now with a little light on its edge", "A smooth white mask with red strokes, her eyes shine behind it", "The same mask, pushed up so that her face shows",
		"After Celine Kimi: thorns, one red eye, torn cloth and strings", "Your hood in the colours of the puppet", "After Ygnizem: worn armour, empty eyes, wisps of mist"]],
	["world", "Hear and see it in", ["Sky", "Frost", "Garden", "Marsh", "Cave"],
		["", "", "", "", ""]],
]
const SONGS: Array[String] = ["", "try_candle_"]
const LOOKS: Array[String] = ["alena", "try_hood", "try_mask", "try_maskup", "try_doll", "try_dollhood", "try_lost"]
const FIRST := { song = 1, look = 2 }       ## what the owner meets first

static var pick := { song = 0, look = 0, world = 2 }
static var sheet := true        ## tests turn it off


static func turn(what: String, by: int) -> void:
	for row in ROWS:
		if row[0] == what:
			pick[what] = posmod(pick[what] + by, row[2].size())
	dress()


static func dress() -> void:
	Worlds.ALENA = load("res://art/%s.png" % LOOKS[pick.look])
