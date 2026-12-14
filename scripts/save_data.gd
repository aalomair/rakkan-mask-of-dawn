extends Node
## Persistent user:// settings & records for Rakkan.

const PATH := "user://rakkan_save.cfg"

var language := "en"
var music := 0.8
var sfx := 0.85
var time_trial := false
var screen_shake := true
var shadows := true
var best_time := 0.0
var best_fruits := 0
var box_gem := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	Loc.set_lang(language)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	language = str(cfg.get_value("settings", "language", "en"))
	if language != "ar" and language != "en":
		language = "en"
	music = clampf(float(cfg.get_value("settings", "music", 0.8)), 0.0, 1.0)
	sfx = clampf(float(cfg.get_value("settings", "sfx", 0.85)), 0.0, 1.0)
	time_trial = bool(cfg.get_value("settings", "time_trial", false))
	screen_shake = bool(cfg.get_value("settings", "screen_shake", true))
	shadows = bool(cfg.get_value("settings", "shadows", true))
	best_time = maxf(0.0, float(cfg.get_value("records", "best_time", 0.0)))
	best_fruits = int(cfg.get_value("records", "best_fruits", 0))
	box_gem = bool(cfg.get_value("records", "box_gem", false))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "language", language)
	cfg.set_value("settings", "music", music)
	cfg.set_value("settings", "sfx", sfx)
	cfg.set_value("settings", "time_trial", time_trial)
	cfg.set_value("settings", "screen_shake", screen_shake)
	cfg.set_value("settings", "shadows", shadows)
	cfg.set_value("records", "best_time", best_time)
	cfg.set_value("records", "best_fruits", best_fruits)
	cfg.set_value("records", "box_gem", box_gem)
	cfg.save(PATH)


func set_language(l: String) -> void:
	language = l if l in ["en", "ar"] else "en"
	Loc.set_lang(language)
	save_settings()


func fmt_time(seconds: float) -> String:
	if seconds <= 0.0:
		return Loc.t("no_best")
	var cs := int(round(seconds * 100.0))
	var m := cs / 6000
	var s := (cs / 100) % 60
	var c := cs % 100
	return "%02d:%02d.%02d" % [m, s, c]
