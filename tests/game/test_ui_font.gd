# The interface's font (docs/hud.md, section 7).
extends GutTest

const FONT := preload("res://assets/fonts/PixelifySans-Regular.ttf")


# REGRESSÃO — card #137, seen by Matheus: the font joins "fi" into one glyph
# that reads as an "A" at the interface's size, so the rumor on the map said
# "Dizem que Acaram caixas". Each letter keeps its own glyph.
func test_no_two_letters_are_joined_into_one_glyph() -> void:
	var server := TextServerManager.get_primary_interface()
	for pair: String in ["fi", "fl", "ff", "ffi", "ffl", "fj", "ft", "tt", "ti"]:
		var line := TextLine.new()
		line.add_string(pair, FONT, 11)
		assert_eq(server.shaped_text_get_glyph_count(line.get_rid()), pair.length(), "\"%s\" is joined" % pair)
