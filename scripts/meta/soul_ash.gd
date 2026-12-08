## SoulAsh: what a run earns (GDD §9 "Soul Ash: earned by every run (kills, bosses, depth reached,
## Pact stacks), kept on death"; numbers in MetaData). breakdown() reads a run's quest counters
## (Quests.counters()) and gives the lines the results panel shows and the total Main banks at the
## run's end. A cheated (DEBUG) run earns none. Pure.
class_name SoulAsh
extends RefCounted

const MD := preload("res://scripts/data/meta_data.gd")


## The run's Soul Ash as lines [label, amount] (only lines above 0; a later act's bonus, then the curse line last) for the
## counters `c`; empty if `cheated`.
static func breakdown(c: Dictionary, cheated: bool) -> Array:
	var out: Array = []
	if cheated:
		return out
	var parts: Array = [
		["Kills", int(floor(float(c.get("kills", 0)) * MD.ASH_PER_KILL))],
		["Bosses", int(c.get("boss_kills", 0)) * MD.ASH_PER_BOSS],
		["Minibosses", int(c.get("minibosses", 0)) * MD.ASH_PER_MINIBOSS],
		["Stages", int(c.get("stages_cleared", 0)) * MD.ASH_PER_STAGE],
		["Victory", int(c.get("won", 0)) * MD.ASH_VICTORY],
	]
	var sub: int = 0
	for p: Array in parts:
		if int(p[1]) > 0:
			out.append(p)
			sub += int(p[1])
	var act_i: int = clampi(int(c.get("act_n", 1)) - 1, 0, ActData.ACTS.size() - 1)  # the act played (ActData "ash_mult")
	var act_bonus: int = int(floor(float(sub) * (float(ActData.ACTS[act_i]["ash_mult"]) - 1.0)))
	if act_bonus > 0:
		out.append([String(ActData.ACTS[act_i]["name"]), act_bonus])
	var curse: int = int(floor(float(sub) * MD.ASH_PER_CURSE * float(c.get("curses", 0))))
	if curse > 0:
		out.append(["Curses x%d" % int(c.get("curses", 0)), curse])
	return out


## The total of breakdown lines `lines`, Soul Ash.
static func total(lines: Array) -> int:
	var t: int = 0
	for p: Array in lines:
		t += int(p[1])
	return t
