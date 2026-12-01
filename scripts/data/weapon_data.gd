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
##   range       target range from the necromancer, m (summons: × the Strike Range stat; the
##               Skeleton Warrior: its slash reach from its own post);
##   arc         Skeleton Warrior: half-angle of the slash cone around the warrior's facing, rad;
##   ghosts      ghosts in the host (int, + the Ghost Count stat);
##   travel      s a striking ghost takes to reach its target (the hit lands at the end);
##   pierce      further enemies a shot passes through (int);
##   spread      Bone Spear: angle between two spears of one cast, rad;
##   cone        Bone Spear: half-angle ahead of the travel direction in which an enemy starts a cast, rad;
##   speed_scale extra damage share per m/s of the necromancer's horizontal speed (0.03 = +3% per m/s);
##   radius      Shadow Blast: blast radius, m (× the Area stat);
##   slow        Shadow Blast: share of walk speed taken from the enemies it hits, 0..1;
##   slow_time   Shadow Blast: s the slow lasts (× the Duration stat);
##   pack_bonus  Bone Hounds: extra damage share per other hound striking the same prey;
##   pack_cap    Bone Hounds: most other hounds that count for pack_bonus (int).
## Evolutions add more keys (EvolutionData).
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
	"arc": ["slash arc", " rad"],
	"pierce": ["pierce", ""],
	"spread": ["spread", " rad"],
	"cone": ["aim cone", " rad"],
	"speed_scale": ["damage per m/s", ""],
	"radius": ["radius", " m"],
	"slow": ["slow", ""],
	"slow_time": ["slow time", " s"],
	"pack_bonus": ["pack bonus", ""],
	"pack_cap": ["pack size", ""],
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
		"desc": "A few ghost warriors hold the ring and slash every enemy in the arc before them.",
		"kind": "summon",
		"role": "melee",
		"script": "res://scripts/sim/weapons/skeleton_warrior.gd",
		"icon": "res://assets/icons/warrior.png",
		"sprite": "res://assets/sprites/warrior.png",
		"tome": "strike_range",  # TUNING (not in GDD): pairings are set in the prototype (GDD §5)
		"evolution": "death_knight",  # GDD §5
		# Reworked Dec 1, 2026 (owner: "reduce the # of warriors, and just have them do a slash attack
		# infront of themselves"; GDD §15.0 "Skeleton Warrior rework"): was 5 ghosts × 20 dmg / 1.0 s,
		# range 8 m from the necromancer, travel 0.12 s (flying strikes, one target each). Now 1-4 ghosts
		# that slash from their posts; fewer ghosts, so each slash hits harder and hits everything in the
		# arc. Old DPS (all ghosts busy): Lv1 100, Lv4 216, Lv5 240, Lv8 520; new, with 2 enemies per
		# slash (a small pack): Lv1 100, Lv4 240, Lv5 274, Lv8 640 (one enemy: half that).
		# ghosts 5 -> 1, damage 20 -> 40, interval 1.0 -> 0.8, range 8 -> 2.6 (now the slash reach from
		# the warrior's post), travel removed, arc new (0.9 rad = 52° each side).
		"base": {"ghosts": 1, "damage": 40.0, "interval": 0.8, "range": 2.6, "arc": 0.9},  # TUNING (not in GDD)
		"levels": [
			{"damage": 8.0},  # Lv 2  # TUNING (not in GDD), changed Dec 1, 2026 (rework): was ghosts +2
			{"ghosts": 1},  # Lv 3  # TUNING (not in GDD), changed Dec 1, 2026 (rework): was damage +4
			{"range": 0.4},  # Lv 4  # TUNING (not in GDD), changed Dec 1, 2026 (rework): was ghosts +2
			{"interval": -0.1},  # Lv 5  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 6  # TUNING (not in GDD), changed Dec 1, 2026 (rework): was ghosts +2
			{"arc": 0.2},  # Lv 7  # TUNING (not in GDD), changed Dec 1, 2026 (rework): was damage +6
			{"ghosts": 1, "damage": 8.0},  # Lv 8  # TUNING (not in GDD), changed Dec 1, 2026 (rework): was ghosts +2, damage +6
		],
	},
	{
		"id": "bone_spear",
		"name": "Bone Spear",
		"desc": "Spears fly straight ahead through everything; faster means harder.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/bone_spear.gd",
		"icon": "res://assets/icons/bone_spear.png",
		"sprite": "res://assets/sprites/bone_spear.png",
		"tome": "move_speed",  # TUNING (not in GDD): N1 paired it with a speed passive (Shade Stride)
		"evolution": "ossuary_lance",  # GDD §5
		"base": {"damage": 26.0, "interval": 1.2, "count": 1, "speed": 30.0, "life": 1.2, "hit_radius": 0.6, "pierce": 3, "spread": 0.12, "cone": 1.0, "speed_scale": 0.03},  # TUNING (not in GDD); speed_scale: GDD §5 "damage scales with your speed"
		"levels": [
			{"damage": 6.0},  # Lv 2  # TUNING (not in GDD)
			{"count": 1},  # Lv 3  # TUNING (not in GDD)
			{"pierce": 2},  # Lv 4  # TUNING (not in GDD)
			{"damage": 8.0},  # Lv 5  # TUNING (not in GDD)
			{"interval": -0.2},  # Lv 6  # TUNING (not in GDD)
			{"count": 1},  # Lv 7  # TUNING (not in GDD)
			{"damage": 10.0, "pierce": 2},  # Lv 8  # TUNING (not in GDD)
		],
	},
	{
		"id": "shadow_blast",
		"name": "Shadow Blast",
		"desc": "A burst around you wounds and slows every enemy near.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/shadow_blast.gd",
		"icon": "res://assets/icons/shadow_blast.png",
		"sprite": "res://assets/sprites/shadow_bolt.png",
		"tome": "area",  # TUNING (not in GDD): N1 paired it with an area passive (Abyssal Focus)
		"evolution": "abyssal_detonation",  # GDD §5
		"base": {"damage": 30.0, "interval": 2.5, "radius": 4.5, "slow": 0.3, "slow_time": 1.2},  # TUNING (not in GDD), N1 22 dmg / 80 px / 4 s / 30% for 1 s
		"levels": [
			{"damage": 8.0},  # Lv 2  # TUNING (not in GDD)
			{"radius": 0.8},  # Lv 3  # TUNING (not in GDD)
			{"interval": -0.3},  # Lv 4  # TUNING (not in GDD)
			{"damage": 10.0},  # Lv 5  # TUNING (not in GDD)
			{"slow": 0.1},  # Lv 6  # TUNING (not in GDD)
			{"radius": 0.8},  # Lv 7  # TUNING (not in GDD)
			{"damage": 14.0, "interval": -0.3},  # Lv 8  # TUNING (not in GDD)
		],
	},
	{
		"id": "skeleton_archer",
		"name": "Skeleton Archer",
		"desc": "Ghosts inside the ring loose arrows at the nearest enemy.",
		"kind": "summon",
		"role": "ranged",
		"script": "res://scripts/sim/weapons/skeleton_archer.gd",
		"icon": "res://assets/icons/archer.png",
		"sprite": "res://assets/sprites/archer.png",
		"shot_sprite": "res://assets/sprites/arrow.png",
		"tome": "damage",  # TUNING (not in GDD): N1 paired the Gravebow with a precision passive
		"evolution": "gravebow",  # GDD §5
		"base": {"ghosts": 3, "damage": 16.0, "interval": 1.3, "range": 18.0, "speed": 26.0, "life": 1.0, "hit_radius": 0.6, "turn": 3.0},  # GDD §4 range (RANGED_RANGE); the rest TUNING (not in GDD)
		"levels": [
			{"ghosts": 1},  # Lv 2  # TUNING (not in GDD)
			{"damage": 4.0},  # Lv 3  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 4  # TUNING (not in GDD)
			{"pierce": 1},  # Lv 5  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 6  # TUNING (not in GDD)
			{"damage": 6.0},  # Lv 7  # TUNING (not in GDD)
			{"ghosts": 1, "interval": -0.2},  # Lv 8  # TUNING (not in GDD)
		],
	},
	{
		"id": "bone_hounds",
		"name": "Bone Hounds",
		"desc": "A pack of ghost hounds bites one prey, harder together and at speed.",
		"kind": "summon",
		"role": "melee",
		"script": "res://scripts/sim/weapons/bone_hounds.gd",
		"icon": "res://assets/icons/bone_hound.png",
		"sprite": "res://assets/sprites/bone_hound.png",
		"tome": "ghost_count",  # TUNING (not in GDD): the many-ghosts class pairs with the Legion
		"evolution": "hellhound",  # GDD §5
		"base": {"ghosts": 6, "damage": 7.0, "interval": 0.9, "range": 8.0, "travel": 0.1, "pack_bonus": 0.12, "pack_cap": 4, "speed_scale": 0.02},  # GDD §4 range; the rest TUNING (not in GDD), GDD §5 "bite harder together; scale with speed"
		"levels": [
			{"ghosts": 2},  # Lv 2  # TUNING (not in GDD)
			{"damage": 2.0},  # Lv 3  # TUNING (not in GDD)
			{"ghosts": 2},  # Lv 4  # TUNING (not in GDD)
			{"interval": -0.1},  # Lv 5  # TUNING (not in GDD)
			{"ghosts": 2},  # Lv 6  # TUNING (not in GDD)
			{"damage": 3.0},  # Lv 7  # TUNING (not in GDD)
			{"ghosts": 2, "pack_cap": 2},  # Lv 8  # TUNING (not in GDD)
		],
	},
]
