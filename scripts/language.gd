class_name Language
extends RefCounted
## The languages of the game. English is written in the code, in main.tscn and in the stages. The others have a file in translations/
## with every English text and its translation. For a new one: add that file, a line in ALL, and the file in
## Project > Project Settings > Localization.

const ALL := { "en": "English", "pt": "Português" }      ## each one in its own words, so that everybody finds theirs


## The one for a player who has not picked any. locale: that of the device, such as "pt_BR".
static func fitting(locale: String) -> String:
	var code := locale.get_slice("_", 0).get_slice("-", 0)
	return code if ALL.has(code) else "en"


static func now() -> String:
	return TranslationServer.get_locale()


## Labels, buttons and tooltips change by themselves. What is drawn by hand asks tr() the next time it is drawn.
static func use(code: String) -> void:
	TranslationServer.set_locale(code if ALL.has(code) else "en")
