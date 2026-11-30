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
##   cleave        melee classes: share of a hit dealt to every enemy within cleave_radius of the target, 0..1;
##   cleave_radius melee classes: m around the target the cleave reaches (× the Area stat).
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
		"desc": "Knights cleave every enemy around the one they strike.",
		"icon": "res://assets/icons/death_knight.png",
		"sprite": "res://assets/sprites/death_knight.png",
		"gains": {"ghosts": 2, "cleave": 0.5, "cleave_radius": 2.0},  # TUNING (not in GDD), N1 Death Knight's cleave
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
		"desc": "Cursed arrows pierce through whole lines of enemies.",
		"icon": "res://assets/icons/gravebow.png",
		"sprite": "res://assets/sprites/gravebow.png",
		"shot_sprite": "res://assets/sprites/void_bolt.png",
		"gains": {"ghosts": 1, "pierce": 3},  # TUNING (not in GDD), N1 Gravebow: piercing arrows
		"mult": {"damage": 1.5},  # TUNING (not in GDD)
	},
	{
		"id": "hellhound",  # GDD §5
		"weapon": "bone_hounds",
		"name": "Hellhound",
		"desc": "Burning hounds whose bites scorch the pack around their prey.",
		"icon": "res://assets/icons/hellhound.png",
		"sprite": "res://assets/sprites/hellhound.png",
		"gains": {"ghosts": 2, "pack_cap": 2, "cleave": 0.35, "cleave_radius": 1.5},  # TUNING (not in GDD), N1 Hellhound's burning bites
		"mult": {"damage": 1.4, "interval": 0.8},  # TUNING (not in GDD)
	},
]
