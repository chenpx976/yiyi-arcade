class_name LocaleText
extends RefCounted

## Translate the source template before formatting or combining display text.
static func text(source: String) -> String:
	return str(TranslationServer.translate(source))
