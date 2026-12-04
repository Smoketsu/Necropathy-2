## BossData: the stage bosses' own numbers beyond their EnemyData row (GDD §7): Sir
## Alaric's arrival, melee, Call to Arms guard and his Wrath phase (his charge and slam
## are in his row, shared with the kit every Covenant kind uses); Marshal Vael's Arrow Storm,
## Phalanx, Holy Standard, Last Stand and Templar Charge; Grand Inquisitor Seraphine's Lance of
## Dawn, Judgment, Blink, phases and the Last Light's closing ring. A boss's HP is its row's
## "hp" × the stage's hp_mult (BossKit._arrive()); every damage number here is before the
## stage's damage_mult (Sim.damage_player() applies it). Read by AlaricKit, VaelKit and
## SeraphineKit. Data only, no logic.
class_name BossData
extends RefCounted

## Distance from the necromancer at which Sir Alaric arrives when the Boss Gate opens, m.
const ALARIC_SPAWN_DISTANCE: float = 22.0  # TUNING (not in GDD)
## Sir Alaric's melee: damage while the necromancer stands within his reach, HP/s.
const ALARIC_MELEE_DPS: float = 20.0  # TUNING (not in GDD)
## His melee reach beyond his body radius, measured to the necromancer's centre on the ground plane, m.
const ALARIC_MELEE_REACH: float = 1.2  # TUNING (not in GDD)
## Seconds between his Calls to Arms (a guard appears around him).
const ALARIC_CALL_INTERVAL: float = 22.0  # TUNING (not in GDD)
## Seconds before his first Call to Arms after he arrives.
const ALARIC_CALL_FIRST: float = 8.0  # TUNING (not in GDD)
## The guard of one Call to Arms: [kind id, count] pairs (N1's infantry, plus a Templar).
const ALARIC_GUARD: Array = [["footman", 6], ["crossbowman", 2], ["templar", 1]]  # TUNING (not in GDD)
## Distance from Sir Alaric at which his guard appears, m.
const ALARIC_GUARD_RADIUS: float = 5.0  # TUNING (not in GDD)
## Share of his HP below which he enters Wrath (N1's phase 2), 0..1.
const ALARIC_WRATH_AT: float = 0.5  # TUNING (not in GDD), N1 decision
## Multiplier on his charge / slam cooldowns and his Call to Arms interval in Wrath, ×.
const ALARIC_WRATH_COOLDOWN: float = 0.65  # TUNING (not in GDD)
## Multiplier on his walking speed in Wrath, ×.
const ALARIC_WRATH_SPEED: float = 1.3  # TUNING (not in GDD)

# --- Marshal Vael, the Crimson Bulwark (stage 2; VaelKit) ---------------------------------
# HP: his EnemyData row is the base, before the stage's hp_mult (×2.5 on the Crimson March).
# Damage numbers are base too: Sim.damage_player() applies the stage's damage_mult once.

## Distance from the necromancer at which Marshal Vael arrives, m.
const VAEL_SPAWN_DISTANCE: float = 26.0  # TUNING (not in GDD)
## His melee (a sword cut while the necromancer stands in reach), HP/s.
const VAEL_MELEE_DPS: float = 18.0  # TUNING (not in GDD)
## His melee reach beyond his body radius, m.
const VAEL_MELEE_REACH: float = 1.4  # TUNING (not in GDD)
## Within this distance of the necromancer he holds his ground (a commander, not a chaser), m.
const VAEL_HOLD_RANGE: float = 12.0  # TUNING (not in GDD)
## Arrow Storm: seconds between storms (× the phase's cooldown multiplier).
const VAEL_VOLLEY_EVERY: float = 8.0  # TUNING (not in GDD)
## Seconds after he arrives before the first Arrow Storm.
const VAEL_VOLLEY_FIRST: float = 3.0  # TUNING (not in GDD)
## Lanes in one sweep of an Arrow Storm (side by side across the field), count.
const VAEL_VOLLEY_LANES: int = 5  # TUNING (not in GDD)
## Width of one storm lane, m.
const VAEL_VOLLEY_WIDTH: float = 5.0  # TUNING (not in GDD)
## Distance between neighbouring storm lanes' centre lines, m (a thin visible seam between lanes, still
## too narrow to stand in: the body's 0.4 m radius reaches both).
const VAEL_VOLLEY_SPACING: float = 5.6  # TUNING (not in GDD)
## Length of one storm lane along the Vael-to-necromancer axis, m (centred on the necromancer).
const VAEL_VOLLEY_LENGTH: float = 60.0  # TUNING (not in GDD)
## Seconds a storm lane shows before its arrows land.
const VAEL_VOLLEY_WARN: float = 1.4  # TUNING (not in GDD)
## Seconds between neighbouring lanes appearing (the sweep crosses 5.6 m every 0.35 s, ~16 m/s: run
## ahead of its far edge or cross back through a lane that already landed; running away along it is no use).
const VAEL_VOLLEY_STEP: float = 0.35  # TUNING (not in GDD)
## Damage of one storm lane's arrows, HP (a hop does not dodge them; Grave Step's i-frames do).
const VAEL_VOLLEY_DAMAGE: float = 14.0  # TUNING (not in GDD)
## Last Stand: seconds after the first sweep that a second sweep comes from the other side.
const VAEL_VOLLEY_CROSS_DELAY: float = 0.9  # TUNING (not in GDD)
## Phalanx: seconds between calls (× the phase's cooldown multiplier).
const VAEL_PHALANX_EVERY: float = 26.0  # TUNING (not in GDD)
## Seconds after he arrives before the first Phalanx.
const VAEL_PHALANX_FIRST: float = 7.0  # TUNING (not in GDD)
## The shield line, in order from one end to the other (kind ids).
const VAEL_PHALANX: Array = ["footman", "elite_footman", "footman", "elite_footman", "footman", "elite_footman", "footman"]  # TUNING (not in GDD)
## Gap between neighbours in the shield line, m.
const VAEL_PHALANX_GAP: float = 1.6  # TUNING (not in GDD)
## Distance from the necromancer, toward Vael, at which the shield line forms, m.
const VAEL_PHALANX_AHEAD: float = 10.0  # TUNING (not in GDD)
## Seconds the line's place shows on the ground before the soldiers stand there.
const VAEL_PHALANX_WARN: float = 1.0  # TUNING (not in GDD)
## Holy Standard (Rally): seconds between plantings (× the phase's cooldown multiplier).
const VAEL_RALLY_EVERY: float = 22.0  # TUNING (not in GDD)
## Seconds after he arrives before the first planting.
const VAEL_RALLY_FIRST: float = 15.0  # TUNING (not in GDD)
## Seconds he stands planted with his standard.
const VAEL_RALLY_TIME: float = 6.0  # TUNING (not in GDD)
## Radius of the standard's aura, m.
const VAEL_RALLY_RADIUS: float = 12.0  # TUNING (not in GDD)
## Extra share of walking speed for every other enemy in the aura (a Banner Bearer gives 0.4), 0+.
const VAEL_RALLY_HASTE: float = 0.7  # TUNING (not in GDD)
## Damage he takes while planted, × (the window to punish him).
const VAEL_RALLY_VULN: float = 1.5  # TUNING (not in GDD)
## Seconds between the standard's view pulses.
const VAEL_RALLY_PULSE: float = 1.5  # TUNING (not in GDD)
## Share of his HP below which he makes his Last Stand, 0..1.
const VAEL_LAST_STAND_AT: float = 0.5  # TUNING (not in GDD), N1 used 0.3
## Multiplier on every cooldown in his Last Stand, ×.
const VAEL_LAST_STAND_COOLDOWN: float = 0.7  # TUNING (not in GDD)
## Multiplier on his walking speed in his Last Stand, ×.
const VAEL_LAST_STAND_SPEED: float = 1.3  # TUNING (not in GDD)
## Templar Charge (Last Stand only): seconds between calls (× the cooldown multiplier).
const VAEL_CAVALRY_EVERY: float = 12.0  # TUNING (not in GDD)
## Seconds after the Last Stand begins before the first Templar Charge.
const VAEL_CAVALRY_FIRST: float = 2.0  # TUNING (not in GDD)
## Templars in one charge (they appear around the necromancer and charge through his spot), count.
const VAEL_CAVALRY_COUNT: int = 3  # TUNING (not in GDD)
## Distance from the necromancer at which the charging Templars appear, m (their 20 m lane ends past him).
const VAEL_CAVALRY_DIST: float = 15.0  # TUNING (not in GDD)
## Seconds the Templars' lanes show before they charge (longer than a Templar's own 0.9 s).
const VAEL_CAVALRY_WARN: float = 1.5  # TUNING (not in GDD)

# --- Grand Inquisitor Seraphine, Voice of the Dawn (stage 3; SeraphineKit) -----------------
# HP: her EnemyData row is the base, before the stage's hp_mult (×6 in the Sanctum).
# Damage numbers are base too: Sim.damage_player() applies the stage's damage_mult once.

## Distance from the necromancer at which Seraphine arrives, m.
const SERAPHINE_SPAWN_DISTANCE: float = 24.0  # TUNING (not in GDD)
## Her melee (a touch of radiance in reach), HP/s.
const SERAPHINE_MELEE_DPS: float = 16.0  # TUNING (not in GDD)
## Her melee reach beyond her body radius, m.
const SERAPHINE_MELEE_REACH: float = 1.2  # TUNING (not in GDD)
## Within this distance of the necromancer she stops advancing (a caster), m.
const SERAPHINE_HOLD_RANGE: float = 9.0  # TUNING (not in GDD)
## Share of her HP below which phase 2 (Avatar of the Dawn) and phase 3 (The Last Light) begin, 0..1.
const SERAPHINE_PHASES: Array = [0.66, 0.33]  # TUNING (not in GDD), N1 used 0.6 / 0.2
## Multiplier on every cooldown in phases 1, 2, 3, ×.
const SERAPHINE_COOLDOWN: Array = [1.0, 0.8, 0.65]  # TUNING (not in GDD)
## Lance of Dawn: seconds between beam casts (× the phase's cooldown multiplier).
const SERAPHINE_BEAM_EVERY: float = 9.0  # TUNING (not in GDD)
## Seconds after she arrives before the first beams.
const SERAPHINE_BEAM_FIRST: float = 4.0  # TUNING (not in GDD)
## Beams in one cast in phases 1, 2, 3 (spread evenly round her; the first aimed at the necromancer), count.
const SERAPHINE_BEAMS: Array = [1, 2, 3]  # TUNING (not in GDD)
## Length of a beam from her feet, m.
const SERAPHINE_BEAM_LENGTH: float = 34.0  # TUNING (not in GDD)
## Width of a beam, m.
const SERAPHINE_BEAM_WIDTH: float = 2.0  # TUNING (not in GDD)
## Seconds a beam's line shows before it ignites (she stands still from the cast to the end of the burn).
const SERAPHINE_BEAM_WARN: float = 1.4  # TUNING (not in GDD)
## Seconds a beam burns, turning round her.
const SERAPHINE_BEAM_BURN: float = 3.0  # TUNING (not in GDD)
## Turning speed of a burning beam, rad/s (9 m/s at 15 m: outrun it close in, or hop it).
const SERAPHINE_BEAM_SPIN: float = 0.6  # TUNING (not in GDD)
## Damage of a beam, HP (once per beam).
const SERAPHINE_BEAM_DAMAGE: float = 18.0  # TUNING (not in GDD)
## A beam burns at the shins: feet at least this high above the ground pass over it, m (a hop peaks at 1.8 m).
const SERAPHINE_BEAM_CLEAR: float = 0.6  # TUNING (not in GDD)
## Judgment: seconds between judgments (× the phase's cooldown multiplier).
const SERAPHINE_JUDGE_EVERY: float = 15.0  # TUNING (not in GDD)
## Seconds after she arrives before the first Judgment.
const SERAPHINE_JUDGE_FIRST: float = 10.0  # TUNING (not in GDD)
## Radius of the judged ground, centred on the necromancer, m.
const SERAPHINE_JUDGE_RADIUS: float = 20.0  # TUNING (not in GDD)
## Safe discs inside the judged ground, count.
const SERAPHINE_JUDGE_SAFE: int = 3  # TUNING (not in GDD)
## Radius of a safe disc, m (the feet's centre must be inside it).
const SERAPHINE_JUDGE_SAFE_RADIUS: float = 2.8  # TUNING (not in GDD)
## Distance range of the safe discs' centres from the necromancer, m (min, max).
const SERAPHINE_JUDGE_SAFE_DIST: Vector2 = Vector2(6.0, 11.0)  # TUNING (not in GDD)
## Seconds the judgment shows before it falls in phases 1, 2, 3 (reach a safe disc, or leave the judged ground).
const SERAPHINE_JUDGE_WARN: Array = [2.6, 2.3, 2.0]  # TUNING (not in GDD)
## Damage of a judgment, HP (a hop does not dodge it; Grave Step's i-frames do).
const SERAPHINE_JUDGE_DAMAGE: float = 30.0  # TUNING (not in GDD)
## Blink: seconds between blinks (× the phase's cooldown multiplier).
const SERAPHINE_BLINK_EVERY: float = 11.0  # TUNING (not in GDD)
## Seconds after she arrives before the first blink.
const SERAPHINE_BLINK_FIRST: float = 7.0  # TUNING (not in GDD)
## Distance from the necromancer of her blink's destination, m.
const SERAPHINE_BLINK_DIST: float = 12.0  # TUNING (not in GDD)
## Radius of the destination's mark, m (her arrival nova, her row's "slam", then runs out from it along the ground: jump it).
const SERAPHINE_BLINK_RADIUS: float = 3.0  # TUNING (not in GDD)
## Seconds the destination shows before she appears there.
const SERAPHINE_BLINK_WARN: float = 1.2  # TUNING (not in GDD)
## Adds called with each blink from phase 2 on: [kind id, count] pairs (their holy ground layers on her patterns).
const SERAPHINE_ADDS: Array = [["radiant_inquisitor", 2]]  # TUNING (not in GDD)
## Distance from her destination at which the adds appear, m.
const SERAPHINE_ADDS_RADIUS: float = 4.0  # TUNING (not in GDD)
## The Last Light (phase 3): radius of the closing ring of holy fire when it lights, m (centred where she stands).
const SERAPHINE_RING_START: float = 45.0  # TUNING (not in GDD)
## The smallest radius the ring closes to, m.
const SERAPHINE_RING_MIN: float = 16.0  # TUNING (not in GDD)
## How fast the ring closes, m/s (45 -> 16 m in about 24 s).
const SERAPHINE_RING_SPEED: float = 1.2  # TUNING (not in GDD)
## Damage outside the ring to feet on the ground, HP/s (hop over its edge to come back in).
const SERAPHINE_RING_DPS: float = 30.0  # TUNING (not in GDD)
## Feet at least this high above the ground are not burned by the ring, m.
const SERAPHINE_RING_CLEAR: float = 0.5  # TUNING (not in GDD)
## Her blink destinations stay this far inside the ring, m.
const SERAPHINE_RING_KEEP: float = 4.0  # TUNING (not in GDD)
