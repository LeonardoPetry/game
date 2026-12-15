# Translation keys follow docs/arquitetura.md, section 10: pt_BR is the source
# language, so every key another language translates must exist in pt_BR. A key
# missing from en is allowed (it falls back to Portuguese) and is only listed,
# until English becomes a release target.
extends GutTest

const SOURCE := "res://i18n/pt_BR.po"
const TRANSLATIONS: Array[String] = ["res://i18n/en.po"]


func test_every_translated_key_exists_in_portuguese() -> void:
	var source_keys := _msgids(SOURCE)
	assert_gt(source_keys.size(), 0, "%s has no keys" % SOURCE)
	for path: String in TRANSLATIONS:
		for key: String in _msgids(path):
			assert_has(source_keys, key, "%s has a key that pt_BR does not: %s" % [path, key])


func test_lists_keys_still_missing_in_each_translation() -> void:
	var source_keys := _msgids(SOURCE)
	for path: String in TRANSLATIONS:
		var keys := _msgids(path)
		var missing: Array[String] = []
		for key: String in source_keys:
			if not keys.has(key):
				missing.append(key)
		if not missing.is_empty():
			gut.p("%s still misses %d key(s): %s" % [path, missing.size(), ", ".join(missing)])
	pass_test("missing translations are listed, not failed")


# Keys are single-line identifiers, so reading the msgid lines is enough; the
# empty msgid is the PO header.
func _msgids(path: String) -> Array[String]:
	var keys: Array[String] = []
	var file := FileAccess.open(path, FileAccess.READ)
	assert_not_null(file, "cannot open %s" % path)
	if file == null:
		return keys
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.begins_with("msgid \"") and line.ends_with("\""):
			var key := line.substr(7, line.length() - 8)
			if not key.is_empty():
				keys.append(key)
	return keys
