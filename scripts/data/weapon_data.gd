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
##               Skeleton Warrior: its slash reach from its own post; Bone Hounds: the leap's
##               reach from the hound's post);
##   arc         Skeleton Warrior: half-angle of the slash cone around the warrior's facing, rad;
##   ghosts      ghosts in the host (int, + the Ghost Count stat);
##   travel      s a striking ghost takes to reach its target (the hit lands at the end; Bone
##               Hounds: each half of the pounce, out to the landing and back to the post);
##   bite_radius Bone Hounds: m around the landing point within which the bite hits (× the Area stat);
##   pierce      further enemies a shot passes through (int);
##   spread      Bone Spear: angle between two spears of one cast, rad;
##   cone        Bone Spear: half-angle ahead of the travel direction in which an enemy starts a cast, rad;
##   speed_scale extra damage share per m/s of the necromancer's horizontal speed (0.03 = +3% per m/s);
##   radius      Shadow Blast: blast radius, m (× the Area stat);
##   slow        Shadow Blast: share of walk speed taken from the enemies it hits, 0..1;
##   slow_time   Shadow Blast, Soul Chains: s the slow lasts (× the Duration stat);
##   orbs        Orb Shield: orbs on the ring (int);
##   spin        Orb Shield: how fast the ring turns, rad/s;
##   reach_y     Orb Shield: most height between an orb and an enemy's body centre for a hit, m
##               (radius: the orbit's radius, × Area; hit_radius: an orb's reach, × Area; interval: the least
##               time before the orbs hit the same enemy again);
##   height      Orb Shield: height of the ring above the necromancer's feet, m (chest high, so the orbs show
##               over the enemies they hit);
##   chains      Soul Chains: enemies one bolt strikes in a row (int);
##   jump        Soul Chains: farthest leap from one struck enemy to the next, m (× the Area stat)
##               (slow, slow_time as Shadow Blast's; range: the first leap from the necromancer).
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
	"bite_radius": ["bite radius", " m"],
	"orbs": ["orbs", ""],
	"spin": ["orbit speed", " rad/s"],
	"chains": ["chain", ""],
	"jump": ["leap", " m"],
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
		"desc": "Spears fly at the nearest enemy in the way you move and through everything beyond; faster means harder.",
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
		"desc": "A few ghost archers on the inner ring turn and loose a heavy arrow at the nearest enemy.",
		"kind": "summon",
		"role": "ranged",
		"script": "res://scripts/sim/weapons/skeleton_archer.gd",
		"icon": "res://assets/icons/archer.png",
		"sprite": "res://assets/sprites/archer.png",
		"shot_sprite": "res://assets/sprites/arrow.png",
		"tome": "damage",  # TUNING (not in GDD): N1 paired the Gravebow with a precision passive
		"evolution": "gravebow",  # GDD §5
		# Reworked Dec 2, 2026 (owner approved "fewer of them, clearer attacks" after the Skeleton Warrior
		# rework; GDD §15.0 "Skeleton Archer and Bone Hounds rework"): was 3 ghosts × 16 dmg / 1.3 s, growing
		# to 7 ghosts × 26 dmg / 1.1 s. Now 1-3 archers (4 as the Gravebow), each arrow far heavier, so the
		# single-target DPS stays near the old one. On paper, old: Lv1 37, Lv3 62, Lv5 77 (+pierce 1), Lv7 120,
		# Lv8 166; new: Lv1 31, Lv3 71, Lv5 80 (pierce 1 from Lv4), Lv7 102, Lv8 153. Measured (necromancer
		# still, tough enemies walking in, 30 s; old -> new): Lv1 43 -> ~47, Lv3 67 -> ~80, Lv5 80 -> ~90,
		# Lv8 173-197 -> ~175-215 (more arrows on screen meet a homing target, so measured runs above paper).
		# ghosts 3 -> 1, damage 16 -> 34, interval 1.3 -> 1.1; range and the shot numbers unchanged.
		"base": {"ghosts": 1, "damage": 34.0, "interval": 1.1, "range": 18.0, "speed": 26.0, "life": 1.0, "hit_radius": 0.6, "turn": 3.0},  # GDD §4 range (RANGED_RANGE); the rest TUNING (not in GDD)
		"levels": [
			{"damage": 5.0},  # Lv 2  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was ghosts +1
			{"ghosts": 1},  # Lv 3  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was damage +4
			{"pierce": 1},  # Lv 4  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was ghosts +1
			{"damage": 5.0},  # Lv 5  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was pierce +1
			{"interval": -0.1},  # Lv 6  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was ghosts +1
			{"damage": 7.0},  # Lv 7  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was damage +6
			{"ghosts": 1},  # Lv 8  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was ghosts +1, interval -0.2
		],
	},
	{
		"id": "bone_hounds",
		"name": "Bone Hounds",
		"desc": "A small pack of ghost hounds pounce from your side and bite everything where they land; faster means harder.",
		"kind": "summon",
		"role": "melee",
		"script": "res://scripts/sim/weapons/bone_hounds.gd",
		"icon": "res://assets/icons/bone_hound.png",
		"sprite": "res://assets/sprites/bone_hound.png",
		"tome": "ghost_count",  # TUNING (not in GDD): the many-ghosts class pairs with the Legion
		"evolution": "hellhound",  # GDD §5
		# Reworked Dec 2, 2026 (owner approved "fewer of them, clearer attacks"; GDD §15.0 "Skeleton Archer
		# and Bone Hounds rework"): was 6 ghosts × 7 dmg / 0.9 s flying at one shared prey from 8 m around
		# the necromancer, pack bonus +12% per other hound mid-strike (up to 4, 6 at Lv 8), growing to 14
		# hounds × 12 dmg / 0.8 s. Now 2-5 hounds that pounce from their posts (out and back, `travel` s
		# each way) and bite everything within `bite_radius` of the landing. Old single-target DPS (pack
		# bonus ~+7%): Lv1 50, Lv3 86, Lv5 120, Lv8 ~230; new, one enemy per bite: Lv1 49, Lv3 87, Lv5 98,
		# Lv8 200 (two enemies in the bite: double). Measured (necromancer still, tough enemies walking in,
		# 30 s; old -> new, sparse / dense crowd): Lv1 42 / 43 -> 44 / 76, Lv3 72 / 74 -> 69 / 108, Lv5 114 /
		# 110 -> 87 / 161, Lv8 205 / 203 -> 149 / 287: lower on a lone enemy, higher in a crowd.
		# ghosts 6 -> 2, damage 7 -> 22, range 8 (from the necromancer) -> 5 (the leap from the hound's
		# post), travel 0.1 -> 0.25 (now each half of the leap), bite_radius new, pack_bonus / pack_cap
		# removed (an invisible bonus; the bite's area replaces it); interval and speed_scale unchanged.
		"base": {"ghosts": 2, "damage": 22.0, "interval": 0.9, "range": 5.0, "travel": 0.25, "bite_radius": 1.0, "speed_scale": 0.02},  # TUNING (not in GDD), GDD §5 "scale with speed"
		"levels": [
			{"damage": 4.0},  # Lv 2  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was ghosts +2
			{"ghosts": 1},  # Lv 3  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was damage +2
			{"bite_radius": 0.3},  # Lv 4  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was ghosts +2
			{"interval": -0.1},  # Lv 5  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 6  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was ghosts +2
			{"damage": 6.0},  # Lv 7  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was damage +3
			{"ghosts": 1},  # Lv 8  # TUNING (not in GDD), changed Dec 2, 2026 (rework): was ghosts +2, pack_cap +2
		],
	},
	{
		"id": "orb_shield",
		"name": "Orb Shield",
		"desc": "Soul orbs circle you, strike every enemy they touch and catch enemy bolts.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/orb_shield.gd",
		"icon": "res://assets/icons/orb_shield.png",
		"sprite": "res://assets/sprites/orb.png",
		"tome": "max_hp",  # TUNING (not in GDD): the shield pairs with the Tome of Flesh (a defensive build)
		"evolution": "eclipse_ward",  # GDD §5
		# Added Dec 3, 2026 (GDD §15.0 "Orb Shield and Soul Chains"). It hits what passes through its ring, so its
		# damage depends on how many enemies are in the band (radius ± hit_radius + the body, so 0.2-2.6 m from the
		# necromancer at Lv 1: it covers the enemies hugging him as well as the ones walking in; a first try with a
		# 1.8 m ring and 0.55 m orbs missed every enemy closer than ~0.8 m, which is where they stand). One enemy in the band is hit once per orb
		# pass, at most every `interval` s: pass gap = TAU / (orbs × spin). Paper DPS with 3 / 4 / 4 / 5 enemies in
		# the band: Lv1 14 per enemy (gap 0.98 s) ~43; Lv4 28 per enemy (gap 0.65 s) ~110; Lv5 35 per enemy ~141;
		# Lv8 56 per enemy (gap 0.31 s, held to 0.5 s) ~280. Shadow Bolt on one target: Lv1 36, Lv5 123, Lv8 353.
		"base": {"orbs": 2, "damage": 14.0, "interval": 0.5, "radius": 1.4, "spin": 3.2, "hit_radius": 0.75, "reach_y": 1.6, "height": 1.4},  # TUNING (not in GDD)
		"levels": [
			{"damage": 4.0},  # Lv 2  # TUNING (not in GDD)
			{"orbs": 1},  # Lv 3  # TUNING (not in GDD)
			{"hit_radius": 0.15},  # Lv 4  # TUNING (not in GDD)
			{"damage": 5.0},  # Lv 5  # TUNING (not in GDD)
			{"orbs": 1},  # Lv 6  # TUNING (not in GDD)
			{"spin": 0.8},  # Lv 7  # TUNING (not in GDD)
			{"orbs": 1, "damage": 5.0},  # Lv 8  # TUNING (not in GDD)
		],
	},
	{
		"id": "soul_chains",
		"name": "Soul Chains",
		"desc": "Soul lightning leaps from you to an enemy, then enemy to enemy, slowing each.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/soul_chains.gd",
		"icon": "res://assets/icons/soul_chains.png",
		"sprite": "res://assets/sprites/orb.png",  # no shot of its own (the bolt is an effect); the debug menu and models never draw it
		"tome": "duration",  # TUNING (not in GDD): the Tome of Lingering lengthens its slow
		"evolution": "chains_of_the_damned",  # GDD §5
		# Added Dec 3, 2026 (GDD §15.0 "Orb Shield and Soul Chains"). A pack weapon: every enemy in the chain takes the
		# full hit. Paper DPS with the chain full: Lv1 22 × 3 / 1.3 s ~51 (17 on a lone enemy); Lv5 27 × 4 / 1.1 s ~98;
		# Lv8 40 × 7 / 1.1 s ~255 (36 alone). Shadow Bolt on one target: Lv1 36, Lv5 123, Lv8 353; Shadow Blast on a
		# pack of 7 at Lv8: 62 × 7 / 1.9 s ~228.
		"base": {"damage": 22.0, "interval": 1.3, "chains": 3, "range": 14.0, "jump": 4.0, "slow": 0.25, "slow_time": 1.0},  # TUNING (not in GDD)
		"levels": [
			{"damage": 5.0},  # Lv 2  # TUNING (not in GDD)
			{"chains": 1},  # Lv 3  # TUNING (not in GDD)
			{"jump": 1.0},  # Lv 4  # TUNING (not in GDD)
			{"interval": -0.2},  # Lv 5  # TUNING (not in GDD)
			{"chains": 1},  # Lv 6  # TUNING (not in GDD)
			{"damage": 7.0},  # Lv 7  # TUNING (not in GDD)
			{"chains": 2, "damage": 6.0},  # Lv 8  # TUNING (not in GDD)
		],
	},
]
