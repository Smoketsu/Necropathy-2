## WeaponData: the weapon registry (GDD §5): one row per spell or summon class. Adding
## a weapon is one new script under scripts/sim/weapons/ plus one row here. Read by
## Arsenal (which loads `script`), LevelUps, the bot, the HUD and the autotest.
## Data only, no logic.
##
## Row keys:
##   id         String      unique id; also the damage source id given to Sim.damage_enemy();
##   name       String      card and HUD name;
##   desc       String      card text for a new weapon;
##   kind       String      "spell" (fires from the necromancer) or "summon" (ghosts in the host);
##   role       String      summon only: "melee" (strikes from the ring) or "ranged" / "support"
##                          (posts inside the ring and slightly above; "ranged" fires shots);
##   script     String      the Weapon subclass that runs it (res:// path);
##   icon       String      card / HUD icon (32×32 N1 icon);
##   sprite     String      billboard: the shot sprite of a spell, the ghost sprite of a summon class;
##   shot_sprite String     summon "ranged" only: the sprite of its shots;
##   tome       String      id of the paired tome (TomeData) for its evolution (M2);
##   evolution  String      id of its evolution (M2; nothing reads it yet);
##   base       Dictionary  the level 1 numbers (keys below);
##   levels     Array       WEAPON_MAX_LEVEL - 1 Dictionaries: the gains for reaching level 2, 3, ...
##                          A float gain is multiplied by the card's rarity (RunData.RARITY_MULT);
##                          an int gain (ghosts, count) is not (GDD §15.0, M1 foundation).
##
## Number keys a row may use (each weapon reads only its own):
##   damage      HP per hit (× the Damage stat);
##   interval    s between attacks (÷ the Attack Speed stat; never below MIN_INTERVAL);
##   count       shots per cast (int);
##   speed       shot flight speed, m/s;
##   life        shot lifetime, s;
##   turn        homing turn rate, rad/s (0 = straight);
##   hit_radius  distance from an enemy's body centre at which a shot hits, m;
##   range       target range from the necromancer, m (summons: × the Strike Range stat);
##   ghosts      ghosts in the host (int, + the Ghost Count stat);
##   travel      s a striking ghost takes to reach its target (the hit lands at the end).
class_name WeaponData
extends RefCounted

## Shortest time between two attacks of one weapon or ghost, s (attack speed cannot go past it).
const MIN_INTERVAL: float = 0.08  # TUNING (not in GDD)

## Card text for each number key: [label, unit suffix]. A gain prints as "+6 damage" or "-0.08 s interval".
const LABELS: Dictionary = {
	"damage": ["damage", ""],
	"interval": ["interval", " s"],
	"count": ["shots", ""],
	"speed": ["speed", " m/s"],
	"life": ["lifetime", " s"],
	"turn": ["homing", ""],
	"hit_radius": ["hit radius", " m"],
	"range": ["range", " m"],
	"ghosts": ["ghosts", ""],
	"travel": ["strike time", " s"],
}

## Every weapon, in card order.
const ROWS: Array[Dictionary] = [
	{
		"id": "shadow_bolt",
		"name": "Shadow Bolt",
		"desc": "Homing bolts seek the nearest enemy.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/shadow_bolt.gd",
		"icon": "res://assets/icons/shadow_bolt.png",
		"sprite": "res://assets/sprites/shadow_bolt.png",
		"tome": "attack_speed",  # TUNING (not in GDD): pairings are set in the prototype (GDD §5)
		"evolution": "void_barrage",  # GDD §5
		"base": {"damage": 25.0, "interval": 0.7, "count": 1, "speed": 22.0, "life": 1.6, "turn": 8.0, "hit_radius": 0.7, "range": 20.0},  # TUNING (not in GDD), the M0 values but interval 0.8 -> 0.7
		"levels": [
			{"damage": 6.0},  # Lv 2  # TUNING (not in GDD)
			{"count": 1},  # Lv 3  # TUNING (not in GDD)
			{"damage": 6.0},  # Lv 4  # TUNING (not in GDD)
			{"interval": -0.1},  # Lv 5  # TUNING (not in GDD)
			{"count": 1},  # Lv 6  # TUNING (not in GDD)
			{"damage": 8.0},  # Lv 7  # TUNING (not in GDD)
			{"count": 1, "damage": 8.0},  # Lv 8  # TUNING (not in GDD)
		],
	},
	{
		"id": "skeleton_warrior",
		"name": "Skeleton Warrior",
		"desc": "Ghosts strike the nearest enemies around you.",
		"kind": "summon",
		"role": "melee",
		"script": "res://scripts/sim/weapons/skeleton_warrior.gd",
		"icon": "res://assets/icons/warrior.png",
		"sprite": "res://assets/sprites/warrior.png",
		"tome": "strike_range",  # TUNING (not in GDD): pairings are set in the prototype (GDD §5)
		"evolution": "death_knight",  # GDD §5
		"base": {"ghosts": 5, "damage": 20.0, "interval": 1.0, "range": 8.0, "travel": 0.12},  # GDD §4 range / travel; ghosts, damage, interval TUNING (not in GDD)
		"levels": [
			{"ghosts": 2},  # Lv 2  # TUNING (not in GDD)
			{"damage": 4.0},  # Lv 3  # TUNING (not in GDD)
			{"ghosts": 2},  # Lv 4  # TUNING (not in GDD)
			{"interval": -0.1},  # Lv 5  # TUNING (not in GDD)
			{"ghosts": 2},  # Lv 6  # TUNING (not in GDD)
			{"damage": 6.0},  # Lv 7  # TUNING (not in GDD)
			{"ghosts": 2, "damage": 6.0},  # Lv 8  # TUNING (not in GDD)
		],
	},
]
