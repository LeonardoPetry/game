# Guards the palette strips of card #39 (assets/graphics/palette/) as the game
# sees them after the import. The final shader (#40) maps every pixel to these
# tones, so a lossy import (VRAM compression, which Godot picks by itself for a
# texture it detects in 3D) or mipmaps would shift the whole palette without any
# error. tools/art_pipeline/test_lut.py checks the PNGs against the art guide;
# this file checks that the import keeps them exact.
extends GutTest

const STRIPS: Array[String] = [
	"res://assets/graphics/palette/palette.png",
	"res://assets/graphics/palette/palette_accent.png",
]


func _source(path: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(path))


func test_strips_are_one_pixel_high() -> void:
	for path: String in STRIPS:
		var texture: Texture2D = load(path)
		assert_not_null(texture, path)
		assert_eq(texture.get_height(), 1, path)
		assert_eq(texture.get_width(), _source(path).get_width(), path)


func test_import_keeps_every_tone_exact() -> void:
	for path: String in STRIPS:
		var texture: Texture2D = load(path)
		var imported: Image = texture.get_image()
		assert_false(imported.is_compressed(), "%s: import comprimido altera os tons" % path)
		assert_false(imported.has_mipmaps(), "%s: mipmaps misturam tons vizinhos" % path)
		imported.convert(Image.FORMAT_RGB8)
		var source: Image = _source(path)
		source.convert(Image.FORMAT_RGB8)
		for x: int in source.get_width():
			assert_eq(imported.get_pixel(x, 0), source.get_pixel(x, 0), "%s, pixel %d" % [path, x])
