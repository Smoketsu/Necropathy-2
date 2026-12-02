## EvolutionData: the evolved form of each weapon (GDD §5, §6), one row per weapon.
## The recipe is N1's owner rule, kept: the weapon at RunData.WEAPON_MAX_LEVEL and its
## paired tome (the WeaponData row's "tome") at RunData.TOME_MAX_LEVEL; Arsenal checks
## it (eligible_evolutions()) and applies the row (evolve()). Adding an evolution is one
## row here plus the weapon row's "tome" and "evolution" keys. Read by Arsenal, Weapon
## and the autotest. Data only, no logic.
##
## Row keys:
##   id          String      the evolution's id (the weapon row's "evolution" names it);
##   weapon      String      id of the weapon it evolves (WeaponData);
##   name        String      card / HUD name of the evolved weapon (replaces the row's "name");
##   desc        String      card text of the evolved weapon (replaces "desc");
##   icon        String      32×32 icon (replaces "icon");
##   sprite      String      billboard (replaces "sprite": the shot of a spell, the ghost of a class);
##   shot_sprite String      optional, ranged classes: replaces the shot sprite;
##   gains       Dictionary  numbers added once, never × rarity (ints stay ints; a new key starts at 0);
##   mult        Dictionary  numbers multiplied once, after the gains (× on the weapon's own value).
##
## Number keys only evolutions bring (each weapon reads only its own; see WeaponData for the rest):
##   pierce        further enemies a shot passes through (int);
##   back          Bone Spear: spears also thrown backward (int);
##   pull          Shadow Blast: m each enemy hit is dragged toward the blast centre;
##   pull_inner    Shadow Blast: share of the radius the pull never drags an enemy inside, 0..1;
##   second        Shadow Blast: share of the blast's damage dealt again by a second detonation, 0..1;
##   second_delay  Shadow Blast: s between the blast and its second detonation;
##   (pierce is the only key no weapon row starts with; the others add to the row's own keys.)
class_name EvolutionData
extends RefCounted

## Every evolution, in WeaponData order.
const ROWS: Array[Dictionary] = [
	{
		"id": "void_barrage",  # GDD §5
		"weapon": "shadow_bolt",
		"name": "Void Barrage",
		"desc": "A storm of piercing void bolts.",
		"icon": "res://assets/icons/void_barrage.png",
		"sprite": "res://assets/sprites/void_bolt.png",
		"gains": {"count": 2, "pierce": 2},  # TUNING (not in GDD), N1 Void Barrage: 4 bolts, pierce 2
		"mult": {"damage": 1.3, "interval": 0.75},  # TUNING (not in GDD)
	},
	{
		"id": "death_knight",  # GDD §5
		"weapon": "skeleton_warrior",
		"name": "Death Knight",
		"desc": "Knights' great slashes reach farther, sweep wider and cut harder.",
		"icon": "res://assets/icons/death_knight.png",
		"sprite": "res://assets/sprites/death_knight.png",
		# Changed Dec 1, 2026 (Skeleton Warrior rework, GDD §15.0): was ghosts +2, cleave 0.5 within 2 m
		# (the slash already hits the whole arc). Now one more knight and a longer, wider slash: Lv8 + Death
		# Knight = 5 ghosts × 84 dmg / 0.7 s, reach 3.6 m, arc 1.4 rad; ~1200 DPS on 2 enemies a slash,
		# ~1800 on 3 (the old knight: ~900 + its cleave, ~1800 on a pack of 3).
		"gains": {"ghosts": 1, "range": 0.6, "arc": 0.3},  # TUNING (not in GDD)
		"mult": {"damage": 1.5},  # TUNING (not in GDD)
	},
	{
		"id": "ossuary_lance",  # GDD §5
		"weapon": "bone_spear",
		"name": "Ossuary Lance",
		"desc": "Great lances skewer every enemy ahead and behind.",
		"icon": "res://assets/icons/ossuary_lance.png",
		"sprite": "res://assets/sprites/ossuary_lance.png",
		"gains": {"count": 1, "back": 2, "pierce": 6, "hit_radius": 0.4},  # TUNING (not in GDD), N1 Ossuary Lance: lances ahead and behind, pierce 8
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "abyssal_detonation",  # GDD §5
		"weapon": "shadow_blast",
		"name": "Abyssal Detonation",
		"desc": "The blast drags enemies inward, then the abyss detonates again.",
		"icon": "res://assets/icons/abyssal_detonation.png",
		"sprite": "res://assets/sprites/void_shard.png",
		"gains": {"pull": 2.5, "pull_inner": 0.35, "second": 0.8, "second_delay": 0.4},  # TUNING (not in GDD), N1 Abyssal Detonation: pull, second hit at 0.8 after 0.4 s
		"mult": {"damage": 1.6, "radius": 1.25, "interval": 0.8},  # TUNING (not in GDD)
	},
	{
		"id": "gravebow",  # GDD §5
		"weapon": "skeleton_archer",
		"name": "Gravebow",
		"desc": "A fourth archer joins; cursed arrows pierce through whole lines of enemies.",
		"icon": "res://assets/icons/gravebow.png",
		"sprite": "res://assets/sprites/gravebow.png",
		"shot_sprite": "res://assets/sprites/void_bolt.png",
		# Changed Dec 2, 2026 (Skeleton Archer rework, GDD §15.0): damage ×1.5 -> ×1.4 (only 4 archers, but
		# each arrow already heavy). Lv8 + Gravebow = 4 archers × 71 dmg / 1.0 s, pierce 4: ~285 DPS on one
		# enemy (the old Gravebow: 8 × 39 / 1.1 s, pierce 4: ~284).
		"gains": {"ghosts": 1, "pierce": 3},  # TUNING (not in GDD), N1 Gravebow: piercing arrows
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "hellhound",  # GDD §5
		"weapon": "bone_hounds",
		"name": "Hellhound",
		"desc": "Burning hounds pounce faster, and each landing scorches a wide patch.",
		"icon": "res://assets/icons/hellhound.png",
		"sprite": "res://assets/sprites/hellhound.png",
		# Changed Dec 2, 2026 (Bone Hounds rework, GDD §15.0): was ghosts +2, pack_cap +2, cleave 0.35 within
		# 1.5 m. Now the pack stays at 5 and each landing burns a wider patch: Lv8 + Hellhound = 5 × 44.8 dmg /
		# 0.64 s, bite 2.1 m: ~350 DPS on one enemy, ~700 on 2, ~1050 on 3 (the old Hellhound: 16 × 16.8 /
		# 0.64 s ~420 + its cleave, ~710 on a pack of 3).
		"gains": {"bite_radius": 0.8},  # TUNING (not in GDD), N1 Hellhound's burning bites
		"mult": {"damage": 1.4, "interval": 0.8},  # TUNING (not in GDD)
	},
]
