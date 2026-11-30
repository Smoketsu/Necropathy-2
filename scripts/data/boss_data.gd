## BossData: the depth bosses' own numbers beyond their EnemyData row (GDD §7): Sir
## Alaric's arrival, melee, Call to Arms guard and his Wrath phase. His charge and slam
## are in his row ("charge", "slam"), shared with the kit every Covenant kind uses.
## Read by AlaricKit. Data only, no logic.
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
