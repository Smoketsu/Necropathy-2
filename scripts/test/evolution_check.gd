## EvolutionCheck: asserts the evolution rule (GDD §5, §6) on a fresh Sim, run by the
## autotest before its run: every weapon row has an evolution row and a real paired
## tome; a weapon at EVO_READY_WEAPON with its tome at EVO_READY_TOME (Ready) is eligible and
## evolves (stronger, new sprite) exactly once; a maxed weapon without its tome and a
## weapon one level short with its tome maxed are not eligible and do not evolve.
## Then every weapon, maxed and evolved, fights for EVOLVED_FIGHT s alone on its own fresh Sim (the
## necromancer standing still, cards skipped): each evolved form must deal damage.
## Prints one line per part; returns true if every claim held.
class_name EvolutionCheck
extends RefCounted

const R := preload("res://scripts/data/run_data.gd")
const W := preload("res://scripts/data/weapon_data.gd")

## Seconds the evolved weapons fight in the second part of the check.
const EVOLVED_FIGHT: float = 12.0  # TUNING (not in GDD), test only (was 20 s for all weapons on one Sim)
## Ticks between two enemies put down next to the necromancer in the fight.
const FIGHT_SPAWN_TICKS: int = 15  # TUNING (not in GDD), test only
## Distance from the necromancer at which the fight's enemies appear, m.
const FIGHT_SPAWN_DISTANCE: float = 5.0  # TUNING (not in GDD), test only
## Enemy kind put down in the fight (index into EnemyData.KINDS; 1 = the Crimson Footman).
const FIGHT_KIND: int = 1  # TUNING (not in GDD), test only
## HP multiplier of the fight's enemies (tough, so every weapon gets to hit them).
const FIGHT_HP_MULT: float = 4.0  # TUNING (not in GDD), test only
## Weapons that cannot deal damage alone standing still, and what their fight gives them (GDD §15.0 "The last
## six spells"): "kills" = the enemies come in threes at 1× HP and the necromancer
## cannot be hurt, so the starting weapon makes the kills a kill burst needs and a burst has neighbours to hit;
## "moving" = the necromancer runs forward (a trail weapon lays nothing standing).
const FIGHT_NEEDS: Dictionary = {"corpse_explosion": "kills", "bone_mines": "moving"}  # TUNING (not in GDD), test only


static func run() -> bool:
	var ok: bool = true
	for row: Dictionary in W.ROWS:
		ok = ok and not Arsenal.evolution_row(row["id"]).is_empty() and not Arsenal.tome_row(row["tome"]).is_empty()
	var sim := Sim.new(1)
	var ars: Arsenal = sim.arsenal
	ars.add_weapon("skeleton_warrior")  # maxed below, but its tome (Command) is never taken
	ars.add_weapon("bone_spear")  # its tome is maxed below, but it stops one level short
	for w: Weapon in ars.weapons:
		for n in R.EVO_READY_WEAPON - 1 - (1 if w.id == "bone_spear" else 0):
			w.level_up(1.0)
	for n in R.EVO_READY_TOME:
		ars.add_tome(Arsenal.weapon_row("shadow_bolt")["tome"], 1.0, sim.stats)
		ars.add_tome(Arsenal.weapon_row("bone_spear")["tome"], 1.0, sim.stats)
	var bolt: Weapon = ars.weapon("shadow_bolt")
	var dmg: float = float(bolt.stats["damage"])
	var spr: String = bolt.row["sprite"]
	var eligible: Array[String] = ars.eligible_evolutions()
	ok = ok and eligible == ["shadow_bolt"]
	ok = ok and not ars.evolve("skeleton_warrior") and not ars.evolve("bone_spear")
	ok = ok and ars.evolve("shadow_bolt") and bolt.evolved and float(bolt.stats["damage"]) > dmg and bolt.row["sprite"] != spr
	ok = ok and not ars.evolve("shadow_bolt") and ars.eligible_evolutions().is_empty()
	ok = ok and not ars.weapon("skeleton_warrior").evolved and not ars.weapon("bone_spear").evolved
	print("evolution_check: %s (eligible before=%s)" % ["PASS" if ok else "FAIL", ",".join(eligible)])
	return _evolved_fight() and ok


## Every weapon at EVO_READY_WEAPON and evolved (the recipe bypassed), each alone on its own fresh Sim
## beside the starting weapon (with all of them on one Sim, the strongest killed everything before the
## slower ones landed a hit: 19 weapons, Dec 7, 2026); true if each dealt damage.
static func _evolved_fight() -> bool:
	var ok: bool = true
	var parts := PackedStringArray()
	for row: Dictionary in W.ROWS:
		var sim := Sim.new(1)
		var w: Weapon = sim.arsenal.weapon(row["id"])
		if w == null:
			w = sim.arsenal.add_weapon(row["id"])
		for n in R.EVO_READY_WEAPON - 1:
			w.level_up(1.0)
		w.evolve(Arsenal.evolution_row(w.id))
		var inp := PlayerInput.new()
		var need: String = FIGHT_NEEDS.get(w.id, "")
		if need == "moving":
			inp.move = Vector2(0.0, 1.0)
		sim.god = need == "kills"
		var n: int = 0
		while sim.t < EVOLVED_FIGHT and sim.state != Sim.State.DEAD:
			if sim.state == Sim.State.CARDS:
				sim.pick(0)
				continue
			if sim.ticks % FIGHT_SPAWN_TICKS == 0:  # a tough enemy close by, on a fixed spiral (no RNG)
				n += 1
				var a: float = float(n) * 2.4
				var q := Vector2(sim.motor.pos.x, sim.motor.pos.z) + Vector2(cos(a), sin(a)) * FIGHT_SPAWN_DISTANCE
				sim.spawner.spawn_at(sim, FIGHT_KIND, q, 1.0 if need == "kills" else FIGHT_HP_MULT)
				if need == "kills":
					sim.spawner.spawn_at(sim, FIGHT_KIND, q + Vector2(0.7, 0.0))
					sim.spawner.spawn_at(sim, FIGHT_KIND, q + Vector2(0.0, 0.7))
			sim.step(inp)
		var d: float = float(sim.damage_by.get(w.id, 0.0))
		ok = ok and d > 0.0
		parts.append("%s=%.0f" % [w.row["evolution"], d])
	print("evolution_fight: %s (%.0f s each, damage %s)" % ["PASS" if ok else "FAIL", EVOLVED_FIGHT, " ".join(parts)])
	return ok
