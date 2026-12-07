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
##   levels     Array       WEAPON_TABLE_LEVEL - 1 Dictionaries: the gains for reaching level 2, 3, ... 8.
##                          A float gain is multiplied by the card's rarity (RunData.RARITY_MULT);
##                          an int gain (ghosts, count) is not (GDD §15.0, M1 foundation);
##   beyond     Array       the gains past WEAPON_TABLE_LEVEL, as a cycle: level L (9..WEAPON_MAX_LEVEL)
##                          takes beyond[(L - 9) % size] (rarity as above). Its first entry is always a
##                          damage step: a step whose stat already sits at its limit gives the first
##                          entry instead (Weapon.gains_for()), so no card is ever empty;
##   beyond_limit Dictionary key -> the furthest a beyond step takes that stat (a ceiling for a rising
##                          stat, a floor for a falling one such as interval); levels 2-8 and the
##                          evolution are never held to it. Counts stay small: the screen and the
##                          frame time (owner: few warriors, few archers).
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
##               (slow, slow_time as Shadow Blast's; range: the first leap from the necromancer);
##   burn        Flaming Sword: share of the swing's damage the flame left in its arc deals per second (0 = none);
##   burn_time   Flaming Sword: s the flame stays in the arc (× the Duration stat)
##               (range: the swing's reach, × Area; arc: its half-angle around his facing, rad);
##   width       Death Ray: the beam's half-width, m (× the Area stat);
##   sweep_time  Death Ray: s the beam takes to turn one full circle (range: its length, m);
##   warn        Meteor Call: s from the circle's mark to the impact
##               (radius: the circle, m, × Area; range: how far it looks for a pack, m; count: meteors per cast);
##   cloud_time  Plague Cloud: s a cloud stays (× the Duration stat);
##   clouds      Plague Cloud: clouds alive at once (int; never past SpellData.CLOUD_CAP)
##               (radius: a cloud, m, × Area; range: how far it looks for a pack; damage: per CLOUD_TICK);
##   vuln        Wither: extra share of damage enemies inside the field take from every other weapon, 0..0.8
##               (radius: the field, m, × Area; interval: s between its ticks);
##   tethers     Soul Siphon: enemies bound at once (int; never past SpellData.TETHER_CAP);
##   leech       Soul Siphon: share of the HP drained that heals the necromancer, 0..1;
##   heal_cap    Soul Siphon: most HP per second it can heal (int, so card rarity never raises it)
##               (range: where a tether holds, m; interval: s between drains).
## The five later summon classes (Dec 5, 2026, GDD §15.0 "Five more summon classes"; range and travel as above):
##   burst_radius  Skeleton Mage: m around the orb's landing point within which its burst hits (× Area);
##   stomp_radius  Corpse Abomination: m around the landing point within which the stomp hits (× Area);
##   stagger       Corpse Abomination (and the Cathedral Horror's dive): share of walk speed taken from
##                 every enemy hit, 0..1 (bosses and the miniboss at most `boss_slow`);
##   stagger_time  s the stagger lasts (× the Duration stat);
##   lane_width    Grave Rogue: m either side of the dash lane within which an enemy body is cut;
##   bleed         Grave Rogue: share of each cut's damage dealt again as a bleed over `bleed_time`, 0+;
##   bleed_time    Grave Rogue: s the bleed takes (× the Duration stat);
##   dive_radius   Crypt Gargoyle: m around the dive point within which the dive hits (× Area);
##   orbit_radius  Crypt Gargoyle: radius of its circle above the necromancer, m;
##   orbit_height  Crypt Gargoyle: height of that circle above his feet, m;
##   spin          Crypt Gargoyle: how fast the circle turns, rad/s (as Orb Shield's);
##   aura_radius   Frost Wraith: m around its post within which enemies are chilled (× Area);
##   aura_tick     Frost Wraith: s between two chill passes;
##   chill         Frost Wraith: share of walk speed the chill takes, 0..1;
##   freeze_radius Frost Wraith: m around the freeze point within which enemies are locked in ice (× Area);
##   freeze_time   Frost Wraith: s the freeze lasts (× the Duration stat);
##   freeze_cap    Frost Wraith: the most s one freeze holds, after the Duration stat (a pack is never held for good);
##   thaw_grace    Frost Wraith: s after a freeze ends before that enemy can be frozen again;
##   freeze        Frost Wraith: share of walk speed a freeze takes, 0..1 (below 1, so it can be given back);
##   boss_slow     Frost Wraith, Corpse Abomination, Crypt Gargoyle: the most a freeze or stagger slows a
##                 boss or the miniboss, 0..1 (they are slowed, never locked).
## The last five summon classes (Dec 7, 2026, GDD §15.0 "The last five summon classes"; range, travel, boss_slow as above):
##   wail_radius   Banshee: m around her post within which the wail hits (× Area);
##   weak          Banshee: share of damage a wailed enemy's contact and bolts lose while weakened, 0..1 (never stacks);
##   weak_time     Banshee: s the slow and the weakness last (× the Duration stat)
##                 (slow: share of walk speed the wail takes, 0..1);
##   grab_radius   Spawn of the Deep: m around the grab point within which enemies are held (× Area);
##   hold_time     Spawn of the Deep: s a grab holds (× the Duration stat); damage: the whole squeeze over it;
##   hold_cap      Spawn of the Deep: the most s one grab holds, after the Duration stat;
##   hold          Spawn of the Deep: share of walk speed the hold takes, 0..1 (below 1, so it can be given back)
##                 (thaw_grace: s after a hold before any class may hold that enemy again, Sim.holds);
##   squeeze_tick  Spawn of the Deep: s between two squeezes of the held enemies;
##   blast_radius  Powder Wraith: m around the burst point within which the burst hits (× Area);
##   reform        Powder Wraith: s after its burst before it re-forms at its post (it cannot fly again before);
##   charms        Bound Succubus: enemies charmed at once (int; at most 3);
##   charm_time    Bound Succubus: s a charm lasts (× the Duration stat);
##   charm_cap     Bound Succubus: the most s one charm lasts, after the Duration stat;
##   seek          Bound Succubus: farthest a charmed enemy looks for an enemy to attack, m;
##   bite_every    Bound Succubus: s between two bites of a charmed enemy on its victim;
##   bite_reach    Bound Succubus: m between the two bodies within which a charmed enemy bites;
##   heal          Grave Mender: HP each pulse heals (Sim.weapon_heal(): the shared ceiling);
##   pulse_radius  Grave Mender: m round the necromancer within which a pulse nips enemies (× Area).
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
	"burn": ["burn per s", ""],
	"burn_time": ["burn time", " s"],
	"width": ["beam width", " m"],
	"sweep_time": ["sweep time", " s"],
	"warn": ["warning", " s"],
	"cloud_time": ["cloud time", " s"],
	"clouds": ["clouds", ""],
	"vuln": ["shred", ""],
	"tethers": ["tethers", ""],
	"leech": ["leech", ""],
	"heal_cap": ["heal per s", ""],
	"burst_radius": ["burst radius", " m"],
	"stomp_radius": ["stomp radius", " m"],
	"stagger": ["stagger", ""],
	"stagger_time": ["stagger time", " s"],
	"lane_width": ["lane width", " m"],
	"bleed": ["bleed", ""],
	"bleed_time": ["bleed time", " s"],
	"dive_radius": ["dive radius", " m"],
	"aura_radius": ["chill radius", " m"],
	"chill": ["chill", ""],
	"freeze_radius": ["freeze radius", " m"],
	"freeze_time": ["freeze time", " s"],
	"wail_radius": ["wail radius", " m"],
	"weak": ["weaken", ""],
	"weak_time": ["weaken time", " s"],
	"grab_radius": ["grab radius", " m"],
	"hold_time": ["hold time", " s"],
	"blast_radius": ["blast radius", " m"],
	"reform": ["re-form time", " s"],
	"charms": ["charms", ""],
	"charm_time": ["charm time", " s"],
	"heal": ["heal", " HP"],
	"pulse_radius": ["pulse radius", " m"],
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
		# Past Lv 8 (owner Dec 4, 2026: "items ... keep leveling up to 50"; GDD §15.0 "Levels to 50 and 99"): Lv 8 / 20 / 35 / 50 on one target: 353 / 634 / 950 / 1250 DPS (×3.5).
		"beyond": [{"damage": 2.0}, {"damage": 2.0}, {"interval": -0.02}, {"damage": 2.0}, {"damage": 2.0}, {"count": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"interval": 0.5, "count": 5},  # TUNING (not in GDD)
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
		# Past Lv 8 (owner Dec 4, 2026: "items ... keep leveling up to 50"; GDD §15.0 "Levels to 50 and 99"): per enemy in the arc: 320 / 583 / 887 / 1217 DPS (×3.8); the squad stops at 5 (owner: few warriors).
		"beyond": [{"damage": 3.0}, {"damage": 3.0}, {"range": 0.1}, {"damage": 3.0}, {"interval": -0.02}, {"damage": 3.0}, {"ghosts": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"range": 3.6, "interval": 0.6, "ghosts": 5},  # TUNING (not in GDD)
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
		# Past Lv 8 (owner Dec 4, 2026: "items ... keep leveling up to 50"; GDD §15.0 "Levels to 50 and 99"): on one target, standing: 150 / 272 / 391 / 537 DPS (×3.6).
		"beyond": [{"damage": 2.0}, {"damage": 2.0}, {"pierce": 1}, {"damage": 2.0}, {"interval": -0.03}, {"damage": 2.0}, {"count": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"pierce": 12, "interval": 0.8, "count": 4},  # TUNING (not in GDD)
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
		# Past Lv 8 (owner Dec 4, 2026: "items ... keep leveling up to 50"; GDD §15.0 "Levels to 50 and 99"): per enemy in the blast: 33 / 54 / 84 / 119 DPS (×3.7), radius 6.1 -> 7.3 m.
		"beyond": [{"damage": 4.5}, {"damage": 4.5}, {"radius": 0.15}, {"damage": 4.5}, {"interval": -0.05}],  # TUNING (not in GDD)
		"beyond_limit": {"radius": 8.0, "interval": 1.5},  # TUNING (not in GDD)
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
		# Past Lv 8 (owner Dec 4, 2026: "items ... keep leveling up to 50"; GDD §15.0 "Levels to 50 and 99"): on one target: 153 / 277 / 413 / 562 DPS (×3.7); 4 archers at most.
		"beyond": [{"damage": 2.2}, {"damage": 2.2}, {"interval": -0.02}, {"damage": 2.2}, {"pierce": 1}, {"damage": 2.2}, {"ghosts": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"interval": 0.8, "pierce": 3, "ghosts": 4},  # TUNING (not in GDD)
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
		# Past Lv 8 (owner Dec 4, 2026: "items ... keep leveling up to 50"; GDD §15.0 "Levels to 50 and 99"): one enemy per bite: 200 / 352 / 537 / 743 DPS (×3.7); 6 hounds at most.
		"beyond": [{"damage": 1.8}, {"damage": 1.8}, {"bite_radius": 0.05}, {"damage": 1.8}, {"interval": -0.02}, {"damage": 1.8}, {"ghosts": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"bite_radius": 2.0, "interval": 0.65, "ghosts": 6},  # TUNING (not in GDD)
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
		# Past Lv 8 (owner Dec 4, 2026: "items ... keep leveling up to 50"; GDD §15.0 "Levels to 50 and 99"): per enemy in the band: 56 / 84 / 131 / 188 DPS (×3.4).
		"beyond": [{"damage": 1.5}, {"damage": 1.5}, {"interval": -0.02}, {"damage": 1.5}, {"hit_radius": 0.03}, {"damage": 1.5}, {"orbs": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"interval": 0.35, "hit_radius": 1.2, "orbs": 6},  # TUNING (not in GDD)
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
		# Past Lv 8 (owner Dec 4, 2026: "items ... keep leveling up to 50"; GDD §15.0 "Levels to 50 and 99"): with the chain full: 255 / 418 / 683 / 933 DPS (×3.7); 9 links at most.
		"beyond": [{"damage": 2.2}, {"damage": 2.2}, {"jump": 0.1}, {"damage": 2.2}, {"interval": -0.02}, {"damage": 2.2}, {"chains": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"jump": 6.0, "interval": 0.9, "chains": 9},  # TUNING (not in GDD)
	},
	{
		"id": "flaming_sword",
		"name": "Flaming Sword",
		"desc": "You swing a great flaming blade on a steady beat, cutting every enemy in the wide arc ahead.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/flaming_sword.gd",
		"icon": "res://assets/icons/flaming_sword.png",
		"sprite": "res://assets/sprites/orb.png",  # no shot of its own (the swing is an effect); the debug menu and models never draw it
		"tome": "damage",  # TUNING (not in GDD): the Tome of Ruin, a heavy blow
		"evolution": "sword_at_the_gate",  # GDD §5
		# Added Dec 5, 2026 (GDD §15.0 "Six more spells"). Paper DPS per enemy in the arc: Lv1 50 / 1.4 s = 36 (two in the
		# arc ~71; Skeleton Warrior Lv1 100 on 2, Shadow Bolt 36 on one); Lv8 84 / 1.2 s = 70 direct + the burn (0.8 × 84 =
		# 67/s for 1.5 s, ~40 for an enemy walking through) ~110, ~330 on 3 in its 4.6 m, 143° wedge (Warrior Lv8 640 on 2).
		"base": {"damage": 50.0, "interval": 1.4, "range": 4.0, "arc": 1.0, "burn": 0.0, "burn_time": 1.5},  # TUNING (not in GDD)
		"levels": [
			{"damage": 10.0},  # Lv 2  # TUNING (not in GDD)
			{"range": 0.6},  # Lv 3  # TUNING (not in GDD)
			{"burn": 0.5},  # Lv 4  # TUNING (not in GDD): the flame starts to linger in the arc
			{"interval": -0.2},  # Lv 5  # TUNING (not in GDD)
			{"arc": 0.25},  # Lv 6  # TUNING (not in GDD)
			{"damage": 12.0},  # Lv 7  # TUNING (not in GDD)
			{"damage": 12.0, "burn": 0.3},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy in the arc 110 / 180 / 245 / 315 DPS at Lv 8 / 20 / 35 / 50 (×2.9; ×4 on a pack with the wider arc).
		"beyond": [{"damage": 5.0}, {"damage": 5.0}, {"range": 0.1}, {"damage": 5.0}, {"interval": -0.03}, {"damage": 5.0}, {"arc": 0.05}],  # TUNING (not in GDD)
		"beyond_limit": {"range": 5.6, "interval": 0.9, "arc": 1.5},  # TUNING (not in GDD)
	},
	{
		"id": "death_ray",
		"name": "Death Ray",
		"desc": "A beam from your staff sweeps a full circle around you, searing every enemy it passes.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/death_ray.gd",
		"icon": "res://assets/icons/death_ray.png",
		"sprite": "res://assets/sprites/orb.png",  # no shot of its own (the beam is an effect)
		"tome": "xp_gain",  # TUNING (not in GDD): the Tome of Insight, the seeing eye's ray
		"evolution": "event_horizon",  # GDD §5
		# Added Dec 5, 2026. It hits every enemy within its long reach once a sweep, so its damage is per enemy in reach,
		# kept well under Shadow Blast's per enemy because its circle is ~5x the area: Lv1 20 / 2.8 s = 7 per enemy within
		# 11 m (Blast Lv1 12 within 4.5 m); Lv8 42 / 2.2 s = 19 per enemy within 14 m (Blast Lv8 33 within 6 m), ~230 with
		# 12 in reach (Soul Chains Lv8 ~255 with the chain full). A first try at 32 / 2.6 s did twice Shadow Bolt's damage at Lv 2.
		"base": {"damage": 20.0, "interval": 2.8, "range": 11.0, "width": 0.5, "sweep_time": 1.0, "sweeps": 1},  # TUNING (not in GDD)
		"levels": [
			{"damage": 5.0},  # Lv 2  # TUNING (not in GDD)
			{"range": 1.5},  # Lv 3  # TUNING (not in GDD)
			{"interval": -0.3},  # Lv 4  # TUNING (not in GDD)
			{"damage": 7.0},  # Lv 5  # TUNING (not in GDD)
			{"width": 0.2},  # Lv 6  # TUNING (not in GDD)
			{"range": 1.5},  # Lv 7  # TUNING (not in GDD)
			{"damage": 10.0, "interval": -0.3},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy in reach 19 / 30 / 40 / 50 DPS (×2.6; ×3.1 counting the longer reach, 14 -> 15.2 m).
		"beyond": [{"damage": 2.2}, {"damage": 2.2}, {"range": 0.2}, {"damage": 2.2}, {"interval": -0.04}, {"damage": 2.2}, {"width": 0.05}],  # TUNING (not in GDD)
		"beyond_limit": {"range": 18.0, "interval": 1.5, "width": 1.0},  # TUNING (not in GDD)
	},
	{
		"id": "meteor_call",
		"name": "Meteor Call",
		"desc": "A circle marks the densest pack near you; a moment later a meteor falls on it.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/meteor_call.gd",
		"icon": "res://assets/icons/meteor_call.png",
		"sprite": "res://assets/sprites/corpse_boulder_burning.png",  # the falling meteor (a cosmetic shot)
		"tome": "area",  # TUNING (not in GDD): the Tome of Reach, wider strikes (not the Tome of Fate: it is locked, and a locked tome must not hold back an unlocked weapon's evolution)
		"evolution": "extinction_event",  # GDD §5
		# Added Dec 5, 2026. A delayed hit on a pack (some walk out of the circle): per enemy struck Lv1 60 / 2.8 s = 21,
		# ~65 with 3 caught in 2.8 m; Lv8 120 / 2.3 s = 52 per enemy, two meteors on two packs, ~520 with 5 caught each in
		# 3.6 m (Shadow Blast Lv8 ~228 on a pack of 7, Soul Chains Lv8 ~255).
		"base": {"damage": 60.0, "interval": 2.8, "count": 1, "range": 18.0, "radius": 2.8, "warn": 1.0},  # TUNING (not in GDD)
		"levels": [
			{"damage": 15.0},  # Lv 2  # TUNING (not in GDD)
			{"radius": 0.4},  # Lv 3  # TUNING (not in GDD)
			{"interval": -0.3},  # Lv 4  # TUNING (not in GDD)
			{"damage": 20.0},  # Lv 5  # TUNING (not in GDD)
			{"count": 1},  # Lv 6  # TUNING (not in GDD)
			{"radius": 0.4},  # Lv 7  # TUNING (not in GDD)
			{"damage": 25.0, "interval": -0.2},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy struck 52 / 74 / 88 / 102 DPS (×2), with up to 3 meteors a cast (×3 on a crowd).
		"beyond": [{"damage": 4.0}, {"damage": 4.0}, {"radius": 0.05}, {"damage": 4.0}, {"interval": -0.03}, {"damage": 4.0}, {"count": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"radius": 4.2, "interval": 1.8, "count": 3},  # TUNING (not in GDD)
	},
	{
		"id": "plague_cloud",
		"name": "Plague Cloud",
		"desc": "A plague cloud settles on a packed crowd and rots every enemy inside for a few seconds.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/plague_cloud.gd",
		"icon": "res://assets/icons/plague_cloud.png",
		"sprite": "res://assets/sprites/orb.png",  # no shot of its own (the cloud is an effect)
		"tome": "duration",  # TUNING (not in GDD): the Tome of Lingering (N1 paired it with Lingering Malediction)
		"evolution": "pestilence",  # GDD §5
		# Added Dec 5, 2026. Damage over time on everything inside (enemies walk through it toward the necromancer): per
		# enemy inside Lv1 10 / 0.5 s = 20 DPS, up to 2 clouds; Lv8 19 / 0.5 s = 38 DPS, up to 3 clouds of 3.2 m
		# (Shadow Blast Lv8 33 per enemy within 6 m).
		"base": {"damage": 10.0, "interval": 2.5, "range": 14.0, "radius": 2.6, "cloud_time": 4.0, "clouds": 2},  # TUNING (not in GDD)
		"levels": [
			{"damage": 2.0},  # Lv 2  # TUNING (not in GDD)
			{"radius": 0.3},  # Lv 3  # TUNING (not in GDD)
			{"cloud_time": 1.0},  # Lv 4  # TUNING (not in GDD)
			{"damage": 3.0},  # Lv 5  # TUNING (not in GDD)
			{"clouds": 1},  # Lv 6  # TUNING (not in GDD)
			{"interval": -0.4},  # Lv 7  # TUNING (not in GDD)
			{"damage": 4.0, "radius": 0.3},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy inside 38 / 54 / 70 / 86 DPS (×2.3; ×3 counting more clouds alive as they last longer).
		"beyond": [{"damage": 1.0}, {"damage": 1.0}, {"radius": 0.05}, {"damage": 1.0}, {"interval": -0.03}, {"damage": 1.0}, {"cloud_time": 0.2}],  # TUNING (not in GDD)
		"beyond_limit": {"radius": 4.0, "interval": 1.5, "cloud_time": 7.0},  # TUNING (not in GDD)
	},
	{
		"id": "wither",
		"name": "Wither",
		"desc": "A decay field around you eats at every enemy inside and makes them take more damage from everything else.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/wither.gd",
		"icon": "res://assets/icons/wither.png",
		"sprite": "res://assets/sprites/orb.png",  # no shot of its own (the field is an effect)
		"tome": "max_hp",  # TUNING (not in GDD): the Tome of Flesh (N1 paired Wither with Necrotic Vigor)
		"evolution": "necrotic_blight",  # GDD §5
		# Added Dec 5, 2026. Low damage of its own, a multiplier on the rest: per enemy inside Lv1 6 / 0.5 s = 12 DPS and
		# +15% from every other weapon; Lv8 12 / 0.5 s = 24 DPS in 4.0 m and +30% (with a Lv8 Shadow Bolt's 353 on one
		# target inside: +106).
		"base": {"damage": 6.0, "interval": 0.5, "radius": 3.2, "vuln": 0.15},  # TUNING (not in GDD)
		"levels": [
			{"damage": 1.5},  # Lv 2  # TUNING (not in GDD)
			{"radius": 0.4},  # Lv 3  # TUNING (not in GDD)
			{"vuln": 0.05},  # Lv 4  # TUNING (not in GDD)
			{"damage": 2.0},  # Lv 5  # TUNING (not in GDD)
			{"radius": 0.4},  # Lv 6  # TUNING (not in GDD)
			{"vuln": 0.05},  # Lv 7  # TUNING (not in GDD)
			{"damage": 2.5, "vuln": 0.05},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy inside 24 / 36 / 47 / 60 DPS (×2.5), the shred 0.30 -> 0.36 (beyond stops at 0.45; SpellData.VULN_CEILING 0.8 over all).
		"beyond": [{"damage": 0.6}, {"damage": 0.6}, {"radius": 0.05}, {"damage": 0.6}, {"vuln": 0.01}, {"damage": 0.6}, {"interval": -0.01}],  # TUNING (not in GDD)
		"beyond_limit": {"radius": 5.0, "vuln": 0.45, "interval": 0.4},  # TUNING (not in GDD)
	},
	{
		"id": "soul_siphon",
		"name": "Soul Siphon",
		"desc": "Soul tethers bind the strongest enemies near you and drain them, healing you a little.",
		"kind": "spell",
		"script": "res://scripts/sim/weapons/soul_siphon.gd",
		"icon": "res://assets/icons/soul_siphon.png",
		"sprite": "res://assets/sprites/orb.png",  # no shot of its own (the tethers are an effect)
		"tome": "pickup_radius",  # TUNING (not in GDD): the Tome of Hunger
		"evolution": "soul_rapture",  # GDD §5
		# Added Dec 5, 2026. Single-target pressure on the toughest enemies: Lv1 9 / 0.5 s = 18 DPS per tether × 2 = 36;
		# Lv8 18 / 0.5 s = 36 per tether × 4 = 144 (Shadow Bolt Lv8 353 on one target). Healing: the drain × leech, held
		# to heal_cap HP/s: 2 at Lv1, 4 at Lv8, 6 as Soul Rapture (one footman touching him deals 8 HP/s, a crowd 30+).
		"base": {"damage": 9.0, "interval": 0.5, "range": 9.0, "tethers": 2, "leech": 0.1, "heal_cap": 2},  # TUNING (not in GDD)
		"levels": [
			{"damage": 2.0},  # Lv 2  # TUNING (not in GDD)
			{"tethers": 1},  # Lv 3  # TUNING (not in GDD)
			{"range": 1.5},  # Lv 4  # TUNING (not in GDD)
			{"damage": 3.0, "heal_cap": 1},  # Lv 5  # TUNING (not in GDD)
			{"tethers": 1},  # Lv 6  # TUNING (not in GDD)
			{"leech": 0.05},  # Lv 7  # TUNING (not in GDD)
			{"damage": 4.0, "heal_cap": 1},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per tether 36 / 54 / 72 / 90 DPS (×2.5), 6 tethers at most (×3.75 in all); heal_cap never rises past Lv 8.
		"beyond": [{"damage": 0.9}, {"damage": 0.9}, {"range": 0.2}, {"damage": 0.9}, {"interval": -0.01}, {"damage": 0.9}, {"tethers": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"range": 12.0, "interval": 0.4, "tethers": 6},  # TUNING (not in GDD)
	},
	{
		"id": "skeleton_mage",
		"name": "Skeleton Mage",
		"desc": "Ghost mages on the inner ring lob a slow glowing orb that bursts over the thickest pack.",
		"kind": "summon",
		"role": "ranged",
		"script": "res://scripts/sim/weapons/skeleton_mage.gd",
		"icon": "res://assets/icons/mage.png",
		"sprite": "res://assets/sprites/mage.png",
		"tome": "xp_gain",  # TUNING (not in GDD): N1's Lich paired with Forbidden Knowledge (XP), here the Tome of Insight
		"evolution": "lich",  # GDD §5
		# Added Dec 5, 2026 (GDD §15.0 "Five more summon classes"): the burst caster. Fewer, bigger hits than the
		# Archer, on every enemy in the burst. Per enemy in the burst: Lv1 36 / 2.0 s = 18 DPS (~72 on a pack of 4;
		# Archer 31 on one, Warrior 100 on two), Lv8 3 × 66 / 1.8 s = 110 (~440 on 4; Warrior 640 on two).
		"base": {"ghosts": 1, "damage": 36.0, "interval": 2.0, "range": 16.0, "travel": 0.6, "burst_radius": 2.0},  # TUNING (not in GDD)
		"levels": [
			{"damage": 8.0},  # Lv 2  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 3  # TUNING (not in GDD)
			{"burst_radius": 0.4},  # Lv 4  # TUNING (not in GDD)
			{"damage": 10.0},  # Lv 5  # TUNING (not in GDD)
			{"interval": -0.2},  # Lv 6  # TUNING (not in GDD)
			{"burst_radius": 0.3},  # Lv 7  # TUNING (not in GDD)
			{"ghosts": 1, "damage": 12.0},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy in the burst: 110 / 200 / 286 / 378 DPS at Lv 8 / 20 / 35 / 50 (×3.4, and the burst 2.7 -> 3.0 m); 4 mages at most.
		"beyond": [{"damage": 3.0}, {"damage": 3.0}, {"burst_radius": 0.05}, {"damage": 3.0}, {"interval": -0.03}, {"damage": 3.0}, {"ghosts": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"burst_radius": 3.5, "interval": 1.5, "ghosts": 4},  # TUNING (not in GDD)
	},
	{
		"id": "corpse_abomination",
		"name": "Corpse Abomination",
		"desc": "A hulking ghost leaps from your side into a pack and stomps: a ring that crushes and staggers.",
		"kind": "summon",
		"role": "melee",
		"script": "res://scripts/sim/weapons/corpse_abomination.gd",
		"icon": "res://assets/icons/abomination.png",
		"sprite": "res://assets/sprites/abomination.png",
		"tome": "max_hp",  # TUNING (not in GDD): the heavy flesh class pairs with the Tome of Flesh
		"evolution": "bone_colossus",  # GDD §5
		# Added Dec 5, 2026 (GDD §15.0 "Five more summon classes"): the ground stomp, heavier, slower and wider than
		# the hounds' bite. Per enemy in the ring: Lv1 60 / 2.6 s = 23 DPS (~92 on 4), Lv8 2 × 105 / 2.3 s = 91
		# (~550 on the 6 a 2.9 m ring holds; Hounds Lv8 200 on one per bite), plus the stagger.
		"base": {"ghosts": 1, "damage": 60.0, "interval": 2.6, "range": 6.0, "travel": 0.3, "stomp_radius": 2.2, "stagger": 0.6, "stagger_time": 0.8, "boss_slow": 0.3},  # TUNING (not in GDD)
		"levels": [
			{"damage": 12.0},  # Lv 2  # TUNING (not in GDD)
			{"stomp_radius": 0.4},  # Lv 3  # TUNING (not in GDD)
			{"interval": -0.3},  # Lv 4  # TUNING (not in GDD)
			{"damage": 15.0},  # Lv 5  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 6  # TUNING (not in GDD)
			{"stagger_time": 0.3},  # Lv 7  # TUNING (not in GDD)
			{"damage": 18.0, "stomp_radius": 0.3},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy in the ring: 91 / 139 / 203 / 265 DPS at Lv 8 / 20 / 35 / 50 (×2.9, and the ring 2.9 -> 3.2 m: ~×3.5 on a pack); two abominations, never more.
		"beyond": [{"damage": 7.0}, {"damage": 7.0}, {"stomp_radius": 0.05}, {"damage": 7.0}, {"interval": -0.04}, {"damage": 7.0}, {"stagger_time": 0.05}],  # TUNING (not in GDD)
		"beyond_limit": {"stomp_radius": 3.6, "interval": 1.8, "stagger_time": 1.5},  # TUNING (not in GDD)
	},
	{
		"id": "grave_rogue",
		"name": "Grave Rogue",
		"desc": "Ghost rogues dash out along a straight line through the enemies and back, cutting all and leaving them bleeding.",
		"kind": "summon",
		"role": "melee",
		"script": "res://scripts/sim/weapons/grave_rogue.gd",
		"icon": "res://assets/icons/rogue.png",
		"sprite": "res://assets/sprites/rogue.png",
		"tome": "luck",  # TUNING (not in GDD): the rogue pairs with the Tome of Fate
		"evolution": "shadow_reaper",  # GDD §5
		# Added Dec 5, 2026 (GDD §15.0 "Five more summon classes"): the dash-through. Per enemy on the lane, the cut
		# and its whole bleed: Lv1 30 × 1.6 / 1.5 s = 32 DPS (~96 on a lane of 3), Lv8 3 × 52 × 1.8 / 1.3 s = 216
		# (~650 on 3; Warrior Lv8 320 per enemy in the arc).
		"base": {"ghosts": 1, "damage": 30.0, "interval": 1.5, "range": 6.0, "travel": 0.15, "lane_width": 0.7, "bleed": 0.6, "bleed_time": 3.0},  # TUNING (not in GDD)
		"levels": [
			{"damage": 6.0},  # Lv 2  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 3  # TUNING (not in GDD)
			{"bleed": 0.2},  # Lv 4  # TUNING (not in GDD)
			{"damage": 8.0},  # Lv 5  # TUNING (not in GDD)
			{"interval": -0.2},  # Lv 6  # TUNING (not in GDD)
			{"range": 1.0},  # Lv 7  # TUNING (not in GDD)
			{"ghosts": 1, "damage": 8.0},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy on the lane: 216 / 403 / 592 / 800 DPS at Lv 8 / 20 / 35 / 50 (×3.7); 4 rogues at most.
		"beyond": [{"damage": 2.5}, {"damage": 2.5}, {"lane_width": 0.03}, {"damage": 2.5}, {"interval": -0.03}, {"damage": 2.5}, {"ghosts": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"lane_width": 1.0, "interval": 1.0, "ghosts": 4},  # TUNING (not in GDD)
	},
	{
		"id": "crypt_gargoyle",
		"name": "Crypt Gargoyle",
		"desc": "Gargoyles circle high above you and dive on a marked pack, then climb back.",
		"kind": "summon",
		"role": "support",
		"script": "res://scripts/sim/weapons/crypt_gargoyle.gd",
		"icon": "res://assets/icons/gargoyle.png",
		"sprite": "res://assets/sprites/gargoyle.png",
		"tome": "pickup_radius",  # TUNING (not in GDD): the hunter from above pairs with the Tome of Hunger
		"evolution": "cathedral_horror",  # GDD §5
		# Added Dec 5, 2026 (GDD §15.0 "Five more summon classes"): the aerial dive (the only class whose hit reaches
		# fliers at height, once any exist: its dive tests 3D distance from the dive point). Per enemy in the dive:
		# Lv1 50 / 2.4 s = 21 DPS (~63 on 3), Lv8 3 × 86 / 2.1 s = 123 (~490 on 4).
		"base": {"ghosts": 1, "damage": 50.0, "interval": 2.4, "range": 14.0, "travel": 0.45, "dive_radius": 1.8, "orbit_radius": 3.0, "orbit_height": 3.5, "spin": 0.9, "boss_slow": 0.3},  # TUNING (not in GDD)
		"levels": [
			{"damage": 10.0},  # Lv 2  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 3  # TUNING (not in GDD)
			{"dive_radius": 0.3},  # Lv 4  # TUNING (not in GDD)
			{"damage": 12.0},  # Lv 5  # TUNING (not in GDD)
			{"interval": -0.3},  # Lv 6  # TUNING (not in GDD)
			{"dive_radius": 0.3},  # Lv 7  # TUNING (not in GDD)
			{"ghosts": 1, "damage": 14.0},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy in the dive: 123 / 221 / 326 / 434 DPS at Lv 8 / 20 / 35 / 50 (×3.5); 4 gargoyles at most.
		"beyond": [{"damage": 4.0}, {"damage": 4.0}, {"dive_radius": 0.05}, {"damage": 4.0}, {"interval": -0.04}, {"damage": 4.0}, {"ghosts": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"dive_radius": 3.2, "interval": 1.7, "ghosts": 4},  # TUNING (not in GDD)
	},
	{
		"id": "frost_wraith",
		"name": "Frost Wraith",
		"desc": "Wraiths on the ring chill every enemy near them, then lock a whole pack in ice for a moment.",
		"kind": "summon",
		"role": "melee",
		"script": "res://scripts/sim/weapons/frost_wraith.gd",
		"icon": "res://assets/icons/frost_wraith.png",
		"sprite": "res://assets/sprites/frost_wraith.png",
		"tome": "duration",  # TUNING (not in GDD): the Tome of Lingering holds the ice longer
		"evolution": "winter_revenant",  # GDD §5
		# Added Dec 5, 2026 (GDD §15.0 "Five more summon classes"): the control class, low damage. Per enemy frozen:
		# Lv1 24 / 3.0 s = 8 DPS, Lv8 3 × 38 / 2.6 s = 44 (Shadow Blast Lv8 33 per enemy), with a pack held 1.5 s
		# of every 2.6 s per wraith and everything near a wraith chilled 30-40%.
		"base": {"ghosts": 1, "damage": 24.0, "interval": 3.0, "range": 5.0, "freeze_radius": 2.2, "freeze_time": 1.2, "freeze_cap": 2.0, "thaw_grace": 1.0, "freeze": 0.95, "boss_slow": 0.35, "aura_radius": 2.4, "aura_tick": 0.25, "chill": 0.3},  # TUNING (not in GDD)
		"levels": [
			{"damage": 6.0},  # Lv 2  # TUNING (not in GDD)
			{"aura_radius": 0.4},  # Lv 3  # TUNING (not in GDD)
			{"freeze_time": 0.3},  # Lv 4  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 5  # TUNING (not in GDD)
			{"interval": -0.4},  # Lv 6  # TUNING (not in GDD)
			{"chill": 0.1},  # Lv 7  # TUNING (not in GDD)
			{"ghosts": 1, "damage": 8.0, "freeze_radius": 0.3},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy frozen: 44 / 81 / 119 / 163 DPS at Lv 8 / 20 / 35 / 50 (×3.7); a freeze holds 2.0 s at most (Duration included), then 1.0 s before that enemy can freeze again; 4 wraiths at most.
		"beyond": [{"damage": 2.0}, {"damage": 2.0}, {"freeze_time": 0.03}, {"damage": 2.0}, {"interval": -0.04}, {"damage": 2.0}, {"ghosts": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"freeze_time": 2.0, "interval": 2.0, "ghosts": 4},  # TUNING (not in GDD)
	},
	{
		"id": "banshee",
		"name": "Banshee",
		"desc": "Ghost banshees wail in a spreading ring that slows enemies and weakens their blows.",
		"kind": "summon",
		"role": "support",
		"script": "res://scripts/sim/weapons/banshee.gd",
		"icon": "res://assets/icons/banshee.png",
		"sprite": "res://assets/sprites/banshee.png",
		"tome": "strike_range",  # TUNING (not in GDD): the Tome of Command, her voice carries the order
		"evolution": "keening_lady",  # GDD §5
		# Added Dec 7, 2026 (GDD §15.0 "The last five summon classes"): the control class, low damage. Per enemy in the
		# ring: Lv1 14 / 2.8 s = 5 DPS, Lv8 2 × 24 / 2.5 s = 19 (Frost Wraith Lv8 44 per frozen enemy), with everything
		# near the necromancer slowed 45% and its contact and bolts 30% weaker almost all the time.
		"base": {"ghosts": 1, "damage": 14.0, "interval": 2.8, "range": 4.0, "wail_radius": 4.0, "slow": 0.35, "weak": 0.25, "weak_time": 2.5, "boss_slow": 0.2},  # TUNING (not in GDD)
		"levels": [
			{"damage": 4.0},  # Lv 2  # TUNING (not in GDD)
			{"weak": 0.05},  # Lv 3  # TUNING (not in GDD)
			{"wail_radius": 0.5},  # Lv 4  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 5  # TUNING (not in GDD)
			{"interval": -0.3},  # Lv 6  # TUNING (not in GDD)
			{"weak_time": 0.5},  # Lv 7  # TUNING (not in GDD)
			{"damage": 6.0, "slow": 0.1},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy in the ring: 19 / 36 / 55 / 78 DPS at Lv 8 / 20 / 35 / 50 (×4); the weakness never grows past Lv 8 (0.30); 3 banshees at most.
		"beyond": [{"damage": 1.5}, {"damage": 1.5}, {"wail_radius": 0.05}, {"damage": 1.5}, {"interval": -0.03}, {"damage": 1.5}, {"ghosts": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"wail_radius": 5.5, "interval": 1.8, "ghosts": 3},  # TUNING (not in GDD)
	},
	{
		"id": "spawn_of_the_deep",
		"name": "Spawn of the Deep",
		"desc": "Tentacles rise from the ground under a pack near you, hold it fast and squeeze.",
		"kind": "summon",
		"role": "melee",
		"script": "res://scripts/sim/weapons/spawn_of_the_deep.gd",
		"icon": "res://assets/icons/spawn_of_the_deep.png",
		"sprite": "res://assets/sprites/spawn_of_the_deep.png",
		"tome": "ghost_count",  # TUNING (not in GDD): the Tome of the Legion, more arms from below
		"evolution": "leviathan",  # GDD §5
		# Added Dec 7, 2026 (GDD §15.0 "The last five summon classes"): the grab, control with real damage. Per enemy
		# held: Lv1 40 / 3.2 s = 13 DPS, Lv8 2 × 70 / 2.9 s = 48 (Abomination Lv8 91 per enemy in the ring), with a
		# pack held fast 1.4 s of every 2.9 s per spawn.
		"base": {"ghosts": 1, "damage": 40.0, "interval": 3.2, "range": 7.0, "grab_radius": 1.8, "hold_time": 1.2, "hold_cap": 1.6, "thaw_grace": 1.0, "hold": 0.97, "boss_slow": 0.4, "squeeze_tick": 0.25},  # TUNING (not in GDD)
		"levels": [
			{"damage": 8.0},  # Lv 2  # TUNING (not in GDD)
			{"grab_radius": 0.3},  # Lv 3  # TUNING (not in GDD)
			{"hold_time": 0.2},  # Lv 4  # TUNING (not in GDD)
			{"damage": 10.0},  # Lv 5  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 6  # TUNING (not in GDD)
			{"interval": -0.3},  # Lv 7  # TUNING (not in GDD)
			{"damage": 12.0, "grab_radius": 0.2},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy held: 48 / 67 / 86 / 107 DPS at Lv 8 / 20 / 35 / 50 (×2.2, the grab 2.3 -> 2.6 m); a grab holds 1.6 s at most (Duration included), then 1.0 s before that enemy can be held again; two spawn, never more.
		"beyond": [{"damage": 3.0}, {"damage": 3.0}, {"grab_radius": 0.05}, {"damage": 3.0}, {"interval": -0.04}, {"damage": 3.0}, {"hold_time": 0.02}],  # TUNING (not in GDD)
		"beyond_limit": {"grab_radius": 2.8, "interval": 2.0, "hold_time": 1.6},  # TUNING (not in GDD)
	},
	{
		"id": "powder_wraith",
		"name": "Powder Wraith",
		"desc": "A powder-keg ghost flies into the thickest pack and bursts, then slowly re-forms at your side.",
		"kind": "summon",
		"role": "support",
		"script": "res://scripts/sim/weapons/powder_wraith.gd",
		"icon": "res://assets/icons/powder_wraith.png",
		"sprite": "res://assets/sprites/powder_wraith.png",
		"tome": "damage",  # TUNING (not in GDD): the Tome of Ruin, the one big blow
		"evolution": "magazine_lord",  # GDD §5
		# Added Dec 7, 2026 (GDD §15.0 "The last five summon classes"): the bomber, the biggest single hit of any class
		# and the longest cooldown. Per enemy in the burst: Lv1 130 / 5.5 s = 24 DPS (one hit of 130; Abomination Lv8
		# 105), Lv8 2 × 220 / 5.1 s = 86 (~690 on the 8 a 3.4 m burst holds; Abomination Lv8 91 per enemy).
		"base": {"ghosts": 1, "damage": 130.0, "interval": 5.5, "range": 15.0, "travel": 0.55, "reform": 2.5, "blast_radius": 2.8},  # TUNING (not in GDD)
		"levels": [
			{"damage": 25.0},  # Lv 2  # TUNING (not in GDD)
			{"blast_radius": 0.3},  # Lv 3  # TUNING (not in GDD)
			{"interval": -0.4},  # Lv 4  # TUNING (not in GDD)
			{"damage": 30.0},  # Lv 5  # TUNING (not in GDD)
			{"reform": -0.4},  # Lv 6  # TUNING (not in GDD)
			{"blast_radius": 0.3},  # Lv 7  # TUNING (not in GDD)
			{"ghosts": 1, "damage": 35.0},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per enemy in the burst: 86 / 117 / 140 / 172 DPS at Lv 8 / 20 / 35 / 50 (×2, the burst 3.4 -> 3.6 m); two wraiths, never more; the interval never drops below 4 s (always longer than the flight and the re-forming).
		"beyond": [{"damage": 8.0}, {"damage": 8.0}, {"blast_radius": 0.04}, {"damage": 8.0}, {"interval": -0.05}, {"damage": 8.0}, {"reform": -0.05}],  # TUNING (not in GDD)
		"beyond_limit": {"blast_radius": 4.0, "interval": 4.0, "reform": 1.5},  # TUNING (not in GDD)
	},
	{
		"id": "bound_succubus",
		"name": "Bound Succubus",
		"desc": "Ghost succubi charm an enemy near you: it turns on its own kind for a while.",
		"kind": "summon",
		"role": "support",
		"script": "res://scripts/sim/weapons/bound_succubus.gd",
		"icon": "res://assets/icons/bound_succubus.png",
		"sprite": "res://assets/sprites/bound_succubus.png",
		"tome": "attack_speed",  # TUNING (not in GDD): the Tome of Haste, quicker charms
		"evolution": "lilim_matriarch",  # GDD §5
		# Added Dec 7, 2026 (GDD §15.0 "The last five summon classes"): the charm, single-target damage plus one enemy
		# taken out of the fight. Per charmed enemy biting: Lv1 18 / 0.5 s = 36 DPS on its victim for 4 s of every 5
		# (~29), Lv8 3 charmed × 34 / 0.5 s = up to 204 on three victims (Warrior Lv8 320 per enemy in the arc).
		"base": {"ghosts": 1, "damage": 18.0, "interval": 5.0, "range": 6.0, "charms": 1, "charm_time": 4.0, "charm_cap": 7.0, "seek": 9.0, "bite_every": 0.5, "bite_reach": 0.5},  # TUNING (not in GDD)
		"levels": [
			{"damage": 4.0},  # Lv 2  # TUNING (not in GDD)
			{"charm_time": 1.0},  # Lv 3  # TUNING (not in GDD)
			{"charms": 1},  # Lv 4  # TUNING (not in GDD)
			{"damage": 6.0},  # Lv 5  # TUNING (not in GDD)
			{"interval": -0.6},  # Lv 6  # TUNING (not in GDD)
			{"range": 1.0},  # Lv 7  # TUNING (not in GDD)
			{"ghosts": 1, "charms": 1, "damage": 6.0},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: per charmed enemy biting: 68 / 104 / 140 / 176 DPS at Lv 8 / 20 / 35 / 50 (×2.6); three charmed at most, two succubi.
		"beyond": [{"damage": 1.5}, {"damage": 1.5}, {"charm_time": 0.05}, {"damage": 1.5}, {"interval": -0.05}, {"damage": 1.5}, {"range": 0.1}],  # TUNING (not in GDD)
		"beyond_limit": {"charm_time": 6.0, "interval": 3.0, "range": 8.0},  # TUNING (not in GDD)
	},
	{
		"id": "grave_mender",
		"name": "Grave Mender",
		"desc": "Ghost menders pulse a small heal to you on a slow beat; the pulse nips enemies close by.",
		"kind": "summon",
		"role": "support",
		"script": "res://scripts/sim/weapons/grave_mender.gd",
		"icon": "res://assets/icons/mender.png",
		"sprite": "res://assets/sprites/mender.png",
		"tome": "xp_gain",  # TUNING (not in GDD): the Tome of Insight, the mender's learning
		"evolution": "profane_bishop",  # GDD §5
		# Added Dec 7, 2026 (GDD §15.0 "The last five summon classes"): the healer. Lv1 5 HP / 4.5 s = 1.1 HP/s, Lv8
		# 2 × 9 HP / 4.1 s = 4.4 HP/s (Soul Siphon Lv8 4 HP/s), and all weapon healing shares one 8 HP/s ceiling
		# (CombatData.WEAPON_HEAL_CAP; one footman's contact is 8 HP/s, a crowd 30+). The ring: 8 -> 16 per pulse.
		"base": {"ghosts": 1, "damage": 8.0, "interval": 4.5, "range": 2.5, "heal": 5.0, "pulse_radius": 2.5},  # TUNING (not in GDD)
		"levels": [
			{"heal": 1.0},  # Lv 2  # TUNING (not in GDD)
			{"damage": 4.0},  # Lv 3  # TUNING (not in GDD)
			{"interval": -0.4},  # Lv 4  # TUNING (not in GDD)
			{"heal": 1.5},  # Lv 5  # TUNING (not in GDD)
			{"pulse_radius": 0.5},  # Lv 6  # TUNING (not in GDD)
			{"ghosts": 1},  # Lv 7  # TUNING (not in GDD)
			{"heal": 1.5, "damage": 4.0},  # Lv 8  # TUNING (not in GDD)
		],
		# Past Lv 8: heal 9 -> 12 HP a pulse, 3 menders and pulses 4.1 -> 3.0 s at most: ~12 HP/s asked, held to the shared 8 HP/s ceiling.
		"beyond": [{"damage": 1.0}, {"damage": 1.0}, {"pulse_radius": 0.05}, {"damage": 1.0}, {"interval": -0.04}, {"heal": 0.2}, {"ghosts": 1}],  # TUNING (not in GDD)
		"beyond_limit": {"pulse_radius": 3.5, "interval": 3.0, "heal": 12.0, "ghosts": 3},  # TUNING (not in GDD)
	},
]
