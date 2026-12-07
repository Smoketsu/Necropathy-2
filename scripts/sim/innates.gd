## Innates: the one hook for the characters' innate passives (GDD §9 "one innate passive each";
## CharacterData). Sim calls start() once at run start (after the starting weapons are held) and
## step() every tick while the character has an innate; both act only through the existing paths
## (RunStats.add() for stats, the held weapon's own stats for the Houndmaster's hound). The Gravecaller
## has none, so a run with him never enters here. Deterministic: reads only the sim's own state.
## Innates whose effect is a plain stat (the Wither Witch's Duration) are CharacterData "stats" rows.
class_name Innates
extends RefCounted

const CD := preload("res://scripts/data/character_data.gd")
const S := preload("res://scripts/data/stat_data.gd")


## Once, at run start: the Houndmaster's extra hound on her Bone Hounds.
static func start(sim: Sim) -> void:
	if sim.innate == "extra_hound":
		var w: Weapon = sim.arsenal.weapon("bone_hounds")
		if w != null:
			w.stats["ghosts"] = int(w.stats.get("ghosts", 0)) + CD.HOUNDMASTER_EXTRA_HOUNDS


## Every tick: the Bone Oracle's damage from speed, kept in RunStats as a pct gain that follows the
## momentum speed in ORACLE_STEP steps (only the change goes in, so other sources are untouched).
static func step(sim: Sim) -> void:
	if sim.innate != "speed_damage":
		return
	var want: float = clampf((sim.motor.speed() - CD.ORACLE_SPEED_FROM) * CD.ORACLE_DAMAGE_PER_MS, 0.0, CD.ORACLE_DAMAGE_CAP)
	want = snappedf(want, CD.ORACLE_STEP)
	if not is_equal_approx(want, sim.innate_applied):
		sim.stats.add(S.Stat.DAMAGE, 0.0, want - sim.innate_applied)
		sim.innate_applied = want
