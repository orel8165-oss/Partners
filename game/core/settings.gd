extends Node
## Player settings. Saved to user://settings.cfg and applied as soon as they change.

signal changed

const PATH := "user://settings.cfg"
const LANGS := ["he", "en"]

var values := {
	"language": "he", "quality": 1, "subtitle_size": 1, "music": 0.7, "voices": 1.0, "effects": 0.9,
	"camera_speed": 1.0, "invert": false, "left_handed": false, "reduced_motion": false, "show_fps": false,
	"news_seen": "0",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	values.quality = 1
	var f := ConfigFile.new()
	if f.load(PATH) == OK:
		for k: String in values:
			values[k] = f.get_value("settings", k, values[k])
	apply()


func put(key: String, value: Variant) -> void:
	values[key] = value
	var f := ConfigFile.new()
	for k: String in values:
		f.set_value("settings", k, values[k])
	f.save(PATH)
	apply()


func apply() -> void:
	TranslationServer.set_locale(values.language)
	for b: Array in [["Music", values.music], ["Voices", values.voices], ["Effects", values.effects]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(b[1], 0.0001)))
	changed.emit()


func rtl() -> bool:
	return values.language == "he"


func quality() -> int:
	return values.quality
