extends Node

const DEFAULT_LOCALE := "fr"


func _ready() -> void:
	# The editor binary starts before the CSV importer on a clean checkout.
	# Running the project with that binary loads the now-imported resources here.
	if OS.has_feature("editor"):
		for path: String in ProjectSettings.get_setting("internationalization/locale/translations"):
			var translation := load(path) as Translation
			TranslationServer.add_translation(translation)
	# Language selection can set the locale after this startup default.
	TranslationServer.set_locale(DEFAULT_LOCALE)
