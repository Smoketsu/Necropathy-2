## SaveGame: the one owner of the save file (GDD §15.0 "Save, title screen, Arsenal and unlocks"):
## achievements earned, the best value each condition counter reached in one run (the Arsenal's
## progress), and which unlockable weapons are switched off. A ConfigFile at UnlockData.SAVE_PATH
## (user://; on the Web the browser's storage) with a version number; a missing, unreadable or
## other-version file gives the defaults, never a crash. Nothing else reads or writes user://. The
## autotest and the self-check never load the real file (the self-check's round trip uses its own
## path through this class). The view builds a run's blocked set from it once, before the run
## (blocked()); the sim never sees this object.
class_name SaveGame
extends RefCounted

const UD := preload("res://scripts/data/unlock_data.gd")

## Path this save reads and writes (UnlockData.SAVE_PATH in play; a scratch path in the self-check).
var path: String = UD.SAVE_PATH
## Earned achievement ids, as keys (value true).
var earned: Dictionary = {}
## Best value each condition type (UnlockData "type") reached in one run, by type.
var best: Dictionary = {}
## Unlockable weapon ids the player switched off in the Arsenal, as keys (value true); originals are never stored.
var weapon_off: Dictionary = {}


## Reads the save at `p`; a missing, corrupt or other-version file gives an empty (default) save.
static func load_from(p: String = UD.SAVE_PATH) -> SaveGame:
	var s := SaveGame.new()
	s.path = p
	var cf := ConfigFile.new()
	if not FileAccess.file_exists(p) or cf.load(p) != OK:
		return s
	if int(cf.get_value("meta", "version", -1)) != UD.SAVE_VERSION:
		return s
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
	return s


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
	return cf.save(path) == OK


## The ids a run started now must not offer (Unlocks.blocked_set over the lock rows).
func blocked() -> Dictionary:
	return Unlocks.blocked_set(UD.ROWS, earned, weapon_off)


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


## Earns every achievement (the debug menu's "Unlock all").
func unlock_all() -> void:
	for row: Dictionary in UD.ROWS:
		earned[row["id"]] = true


## Back to the defaults (the debug menu's "Reset save"); the caller saves.
func reset() -> void:
	earned.clear()
	best.clear()
	weapon_off.clear()


## Deletes the file at `p` if it exists (the self-check cleans its scratch save up).
static func erase(p: String) -> void:
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
