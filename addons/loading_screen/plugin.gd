@tool
extends EditorPlugin
## loading.html is the page of the web export. It names its pictures, such as "res://art/alena.png", and each name is
## replaced by the picture itself after an export. So they are there before the game is, and there is no copy to keep up to date.

var _exporter := Exporter.new()


func _enter_tree() -> void:
	add_export_plugin(_exporter)


func _exit_tree() -> void:
	remove_export_plugin(_exporter)


class Exporter extends EditorExportPlugin:
	var _page := ""

	func _get_name() -> String:
		return "LoadingScreen"

	func _export_begin(features: PackedStringArray, _is_debug: bool, path: String, _flags: int) -> void:
		_page = path if "web" in features and path.get_extension() == "html" else ""

	func _export_end() -> void:
		if _page == "":
			return
		if _page.is_relative_path():
			_page = ProjectSettings.globalize_path("res://").path_join(_page)
		var html := FileAccess.get_file_as_string(_page)
		if html == "":
			push_error("The loading screen has no pictures: %s was not found." % _page)
			return
		var names := RegEx.create_from_string("res://[\\w/]+\\.png")
		for found in names.search_all(html):
			var picture := FileAccess.get_file_as_bytes(found.get_string())
			if picture.is_empty():
				push_error("The loading screen misses " + found.get_string())
				continue
			html = html.replace(found.get_string(), "data:image/png;base64," + Marshalls.raw_to_base64(picture))
		var file := FileAccess.open(_page, FileAccess.WRITE)
		file.store_string(html)
