## SaveGame: the one owner of the save file (GDD §15.0 "Save, title screen, Arsenal and unlocks"):
## achievements earned, the best value each condition counter reached in one run (the Arsenal's
## progress), which unlockable weapons are switched off, and the player's settings (its own
## versioned [settings] section, SettingsData: read even when the rest of the file is another
## version; each value type-checked and clamped, defaults for anything missing or wrong). A ConfigFile at UnlockData.SAVE_PATH
## (user://; on the Web the browser's storage) with a version number; a missing, unreadable or
## other-version file gives the defaults, never a crash. Nothing else reads or writes user://. The
## autotest and the self-check never load the real file (the self-check's round trip uses its own
## path through this class). The view builds a run's blocked set from it once, before the run
## (blocked()); the sim never sees this object.
## Version 2 (GDD §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the Codex") adds the
## lifetime totals of the quest counters, Soul Ash, the Ossuary's levels, the chosen character and
## the Codex; a version-1 file is migrated (its achievements, bests and switches kept, the new
## sections at their defaults) and written as version 2 on the next save.
## Version 3 (GDD §15.0 "Acts: Act II, the Black Tide") adds the chosen act ([prefs] act); a version-1 or -2 file
## migrates keeping everything, with Act I chosen, and is written as version 3 on the next save.
class_name SaveGame
extends RefCounted

const UD := preload("res://scripts/data/unlock_data.gd")
const SET := preload("res://scripts/data/settings_data.gd")

## Path this save reads and writes (UnlockData.SAVE_PATH in play; a scratch path in the self-check).
var path: String = UD.SAVE_PATH
## Earned achievement ids, as keys (value true).
var earned: Dictionary = {}
## Best value each condition type (UnlockData "type") reached in one run, by type.
var best: Dictionary = {}
## Unlockable weapon ids the player switched off in the Arsenal, as keys (value true); originals are never stored.
var weapon_off: Dictionary = {}
## Lifetime sum of every quest counter over all finished runs, by counter type (Quests "life" scope).
var totals: Dictionary = {}
## Soul Ash held (to spend in the Ossuary), Soul Ash, 0+.
var ash: int = 0
## Soul Ash earned in all, ever (spending does not lower it), Soul Ash.
var ash_earned: int = 0
## Ossuary levels bought, MetaData.UPGRADES id -> level (absent = 0).
var upgrades: Dictionary = {}
## The character chosen last (CharacterData id), remembered for the next Play.
var character: String = "gravecaller"
## The act chosen last (ActData id), remembered for the next Play (a locked or unknown one plays Act I).
var act: String = "covenant"
## The Codex: "weapon:<id>", "evo:<id>", "tome:<id>", "relic:<id>", "enemy:<id>" (kills), "poi:<id>"
## -> times met (absent = never met, a silhouette).
var codex: Dictionary = {}
## The player's settings, SettingsData key -> value (always every key, defaults where unset).
var settings: Dictionary = SET.DEFAULTS.duplicate()


## Reads the save at `p`; a missing, corrupt or other-version file gives an empty (default) save.
static func load_from(p: String = UD.SAVE_PATH) -> SaveGame:
	var s := SaveGame.new()
	s.path = p
	var cf := ConfigFile.new()
	if not FileAccess.file_exists(p) or cf.load(p) != OK:
		return s
	s.settings = read_settings(cf)
	var version: int = int(cf.get_value("meta", "version", -1))
	if version < UD.SAVE_FIRST_VERSION or version > UD.SAVE_VERSION:
		return s  # a version this build does not know: defaults
	# Versions 1, 2 and 3 share these sections (the migration: an older file keeps them).
	if cf.has_section("earned"):
		for k: String in cf.get_section_keys("earned"):
			if cf.get_value("earned", k, false) == true:
				s.earned[k] = true
	if cf.has_section("best"):
		for k: String in cf.get_section_keys("best"):
			var v: Variant = cf.get_value("best", k, 0)
			if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
				s.best[k] = int(v)
	if cf.has_section("weapons_off"):
		for k: String in cf.get_section_keys("weapons_off"):
			if cf.get_value("weapons_off", k, false) == true and not UD.ORIGINAL_WEAPONS.has(k):
				s.weapon_off[k] = true
	s.totals = _int_section(cf, "totals")
	s.upgrades = _int_section(cf, "upgrades")
	s.codex = _int_section(cf, "codex")
	s.ash = maxi(0, int(cf.get_value("ash", "held", 0)))
	s.ash_earned = maxi(s.ash, int(cf.get_value("ash", "earned", 0)))
	var ch: Variant = cf.get_value("prefs", "character", s.character)
	if typeof(ch) == TYPE_STRING:
		s.character = ch
	var ac: Variant = cf.get_value("prefs", "act", s.act)  # absent before version 3: Act I
	if typeof(ac) == TYPE_STRING:
		s.act = ac
	return s


## Every key of `section` in `cf` whose value is a number, as ints ({} if the section is missing).
static func _int_section(cf: ConfigFile, section: String) -> Dictionary:
	var out: Dictionary = {}
	if cf.has_section(section):
		for k: String in cf.get_section_keys(section):
			var v: Variant = cf.get_value(section, k, 0)
			if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
				out[k] = int(v)
	return out


## Writes the save to its path; returns true on success.
func save() -> bool:
	var cf := ConfigFile.new()
	cf.set_value("meta", "version", UD.SAVE_VERSION)
	for k: String in earned:
		cf.set_value("earned", k, true)
	for k: String in best:
		cf.set_value("best", k, int(best[k]))
	for k: String in weapon_off:
		cf.set_value("weapons_off", k, true)
	for k: String in totals:
		cf.set_value("totals", k, int(totals[k]))
	for k: String in upgrades:
		cf.set_value("upgrades", k, int(upgrades[k]))
	for k: String in codex:
		cf.set_value("codex", k, int(codex[k]))
	cf.set_value("ash", "held", ash)
	cf.set_value("ash", "earned", ash_earned)
	cf.set_value("prefs", "character", character)
	cf.set_value("prefs", "act", act)
	cf.set_value("settings", "version", SET.VERSION)
	for k: String in settings:
		cf.set_value("settings", k, settings[k])
	return cf.save(path) == OK


## The settings in `cf`'s [settings] section: defaults if the section is missing or of another
## version; a value of the wrong type is its default, a number out of range is clamped.
static func read_settings(cf: ConfigFile) -> Dictionary:
	var out: Dictionary = SET.DEFAULTS.duplicate()
	if int(cf.get_value("settings", "version", -1)) != SET.VERSION:
		return out
	for k: String in SET.DEFAULTS:
		if not cf.has_section_key("settings", k):
			continue
		var v: Variant = cf.get_value("settings", k)
		if typeof(SET.DEFAULTS[k]) == TYPE_BOOL:
			if typeof(v) == TYPE_BOOL:
				out[k] = v
		elif typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
			var r: Array = SET.RANGES[k]
			out[k] = clampf(float(v), float(r[0]), float(r[1]))
	return out


## The ids a run started now must not offer (Unlocks.blocked_set over the lock rows).
func blocked() -> Dictionary:
	return Unlocks.blocked_set(Quests.all(), earned, weapon_off)


## Switches an unlockable weapon on or off (an original cannot be switched off: ignored).
func set_weapon_on(id: String, on: bool) -> void:
	if UD.ORIGINAL_WEAPONS.has(id):
		return
	if on:
		weapon_off.erase(id)
	else:
		weapon_off[id] = true


## True if weapon `id` is offered by the save's switches (originals always).
func weapon_on(id: String) -> bool:
	return UD.ORIGINAL_WEAPONS.has(id) or not weapon_off.has(id)


## Raises every best counter to this run's value where it is higher.
func record(counters_now: Dictionary) -> void:
	for k: String in counters_now:
		best[k] = maxi(int(best.get(k, 0)), int(counters_now[k]))


## Adds a finished run's counters to the lifetime totals.
func add_totals(counters_now: Dictionary) -> void:
	for k: String in counters_now:
		totals[k] = int(totals.get(k, 0)) + int(counters_now[k])


## Adds Soul Ash earned (a run's, a quest's reward, the debug menu's).
func earn_ash(n: int) -> void:
	ash += maxi(0, n)
	ash_earned += maxi(0, n)


## Earns every quest without paying its Soul Ash (the debug menu's "Complete all quests").
func complete_all() -> void:
	for q: Dictionary in Quests.all():
		earned[q["id"]] = true


## Earns every achievement (the debug menu's "Unlock all").
func unlock_all() -> void:
	for row: Dictionary in UD.ROWS:
		earned[row["id"]] = true


## Back to the defaults (the debug menu's "Reset save"; the settings are kept); the caller saves.
func reset() -> void:
	earned.clear()
	best.clear()
	weapon_off.clear()
	totals.clear()
	upgrades.clear()
	codex.clear()
	ash = 0
	ash_earned = 0
	character = "gravecaller"
	act = "covenant"


## The ActData index of the chosen act, or 0 (Act I) if it is unknown or not open with `earned`.
func act_index() -> int:
	for i in ActData.ACTS.size():
		if ActData.ACTS[i]["id"] == act and Quests.act_open(i, earned):
			return i
	return 0


## Deletes the file at `p` if it exists (the self-check cleans its scratch save up).
static func erase(p: String) -> void:
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
