class_name Lang
extends RefCounted
## English / Arabic. The English text in the game is the translation key (data/ar.po), so labels and buttons translate
## themselves; only text put together in code goes through t() first. Arabic mirrors the interface on its own.

const ARABIC := preload("res://fonts/NotoNaskhArabicUI-Regular.ttf")
const LATIN := ["res://fonts/Inter-Regular.otf", "res://fonts/Inter-SemiBold.otf", "res://fonts/DroidSerif-Bold.ttf",
	"res://fonts/DroidSerif-Italic.ttf"]


static func apply(locale: String) -> void:
	for path in LATIN:  # none of these has Arabic letters
		(load(path) as Font).fallbacks = [ARABIC]
	TranslationServer.set_locale("ar" if locale == "ar" else "en")
	UiStyle.title_font().spacing_glyph = 0 if arabic() else 5  # letter spacing would break Arabic joining


static func arabic() -> bool:
	return TranslationServer.get_locale().begins_with("ar")


static func t(text: String) -> String:
	return String(TranslationServer.translate(text))
