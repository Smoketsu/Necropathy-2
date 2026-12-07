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
##   catch_burst   Orb Shield: share of the orb's damage a caught enemy bolt bursts for, 0+;
##   catch_radius  Orb Shield: radius of that burst, m (× Area);
##   back          Flaming Sword: 1 = the swing also cuts (and burns) the same arc behind him (int);
##   sweeps        Death Ray: full circles the beam turns each cast (int; the row starts at 1);
##   cluster       Meteor Call: smaller strikes ringed around each meteor (int);
##   cluster_spread Meteor Call: how far out those strikes land, m;
##   cluster_radius Meteor Call: their radius, share of the meteor's, 0..1;
##   cluster_damage Meteor Call: their damage, share of the meteor's, 0..1;
##   rot           Plague Cloud: share of the cloud's damage a rotting enemy takes per ROT_TICK, 0+;
##   rot_time      Plague Cloud: s a rot lasts (× Duration; refreshed while in a cloud);
##   spread        Plague Cloud: farthest the rot leaps to the next enemy, m;
##   burst         Soul Siphon: share of the drain's damage a bound enemy's death bursts for, 0+;
##   burst_radius  Soul Siphon: radius of that burst, m;
##   (pierce, catch_burst, catch_radius, back, cluster*, rot*, spread, burst* are the keys no weapon row starts with; the others add to the row's own keys.)
##   shatter       Frost Wraith: share of its freeze hit dealt around a frozen enemy that dies while frozen, 0+;
##   shatter_radius Frost Wraith: radius of that shatter, m (× Area);
##   shatter_cap   Frost Wraith: most shatters in one tick (int; a chain carries on over the next ticks);
##   (pierce, catch_burst, catch_radius and the shatter keys are the keys no weapon row starts with; the others add
##   to the row's own keys, a missing one starting at 0: the Cathedral Horror's `stagger` / `stagger_time`.)
##   charm_elites  Bound Succubus: 1 = elites may be charmed too (int; the Lilim Matriarch);
##   ward          Grave Mender: share of every hit on the necromancer cut for `ward_time` s after a pulse, 0..1;
##   ward_time     Grave Mender: s the ward holds after each pulse (the Profane Bishop; both start at 0).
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
	{
		"id": "eclipse_ward",  # GDD §5
		"weapon": "orb_shield",
		"name": "Eclipse Ward",
		"desc": "Seven eclipse orbs sweep faster; every enemy bolt they catch bursts.",
		"icon": "res://assets/icons/eclipse_ward.png",
		"sprite": "res://assets/sprites/eclipse_orb.png",
		# Added Dec 3, 2026. Lv8 + Eclipse Ward = 7 orbs × 42 dmg, spin 5.0 (pass gap 0.18 s, held to the 0.5 s
		# re-hit time): 84 per enemy in the band, ~500 with 6 in it, plus 63-damage bursts on caught bolts
		# (Death Knight ~1200-1800 on a pack, Void Barrage ~900).
		"gains": {"orbs": 2, "hit_radius": 0.25, "catch_burst": 1.5, "catch_radius": 2.0},  # TUNING (not in GDD), N1 Eclipse Ward
		"mult": {"damage": 1.5, "spin": 1.25},  # TUNING (not in GDD)
	},
	{
		"id": "chains_of_the_damned",  # GDD §5
		"weapon": "soul_chains",
		"name": "Chains of the Damned",
		"desc": "The chain drags through ten enemies, leaps farther and holds them slower.",
		"icon": "res://assets/icons/chains_of_the_damned.png",
		"sprite": "res://assets/sprites/orb.png",
		# Added Dec 3, 2026. Lv8 + Chains of the Damned = 56 dmg × 10 enemies / 0.88 s ~636 on a pack of 10, slow 40%.
		"gains": {"chains": 3, "jump": 1.5, "slow": 0.15},  # TUNING (not in GDD), N1 Chains of the Damned
		"mult": {"damage": 1.4, "interval": 0.8},  # TUNING (not in GDD)
	},
	{
		"id": "sword_at_the_gate",  # GDD §5
		"weapon": "flaming_sword",
		"name": "Sword at the Gate",
		"desc": "The blade cuts ahead and behind at once, farther and hotter; the arcs burn longer.",
		"icon": "res://assets/icons/sword_at_the_gate.png",
		"sprite": "res://assets/sprites/orb.png",
		# Added Dec 5, 2026. Lv8 + Sword at the Gate = 118 dmg / 1.2 s both ways, reach 5.4 m, burn 1.1/s: ~170 per enemy,
		# ~1000 on 3 ahead and 3 behind (Death Knight ~1200-1800 on a pack).
		"gains": {"back": 1, "range": 0.8, "burn": 0.3},  # TUNING (not in GDD)
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "event_horizon",  # GDD §5
		"weapon": "death_ray",
		"name": "Event Horizon",
		"desc": "The beam reaches farther and turns twice round every cast.",
		"icon": "res://assets/icons/event_horizon.png",
		"sprite": "res://assets/sprites/orb.png",
		# Added Dec 5, 2026. Lv8 + Event Horizon = 2 passes × 55 dmg / 2.2 s = 50 per enemy within 16 m, ~600 with 12 in reach.
		"gains": {"sweeps": 1, "range": 2.0},  # TUNING (not in GDD)
		"mult": {"damage": 1.3},  # TUNING (not in GDD)
	},
	{
		"id": "extinction_event",  # GDD §5
		"weapon": "meteor_call",
		"name": "Extinction Event",
		"desc": "Every meteor brings a ring of smaller strikes crashing down around it.",
		"icon": "res://assets/icons/extinction_event.png",
		"sprite": "res://assets/sprites/corpse_boulder_burning.png",
		# Added Dec 5, 2026. Lv8 + Extinction Event = 2 meteors of 168 dmg, each ringed by 4 strikes of 84 dmg (2.2 m, 3.5 m
		# out) every 2.3 s: a crowd around a pack takes ~900.
		"gains": {"cluster": 4, "cluster_spread": 3.5, "cluster_radius": 0.6, "cluster_damage": 0.5},  # TUNING (not in GDD)
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "pestilence",  # GDD §5
		"weapon": "plague_cloud",
		"name": "Pestilence",
		"desc": "Enemies the cloud touches rot, and the rot leaps from enemy to enemy.",
		"icon": "res://assets/icons/pestilence.png",
		"sprite": "res://assets/sprites/orb.png",
		# Added Dec 5, 2026. Lv8 + Pestilence = 4 clouds of 27 dmg a tick (53 DPS inside), and every rotting enemy (up to 24)
		# takes 13 a tick (27 DPS) for 3 s, passing it on within 3 m (a first try with 48 at 0.6 out-damaged everything).
		"gains": {"clouds": 1, "rot": 0.5, "rot_time": 3.0, "spread": 3.0},  # TUNING (not in GDD)
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "necrotic_blight",  # GDD §5
		"weapon": "wither",
		"name": "Necrotic Blight",
		"desc": "The blight spreads wider, bites deeper and drags every enemy inside to a crawl.",
		"icon": "res://assets/icons/necrotic_blight.png",
		"sprite": "res://assets/sprites/orb.png",
		# Added Dec 5, 2026. Lv8 + Necrotic Blight = 18 dmg / 0.5 s = 36 DPS in 5.2 m, shred +45%, enemies inside 25% slower.
		"gains": {"vuln": 0.15, "slow": 0.25},  # TUNING (not in GDD)
		"mult": {"damage": 1.5, "radius": 1.3},  # TUNING (not in GDD)
	},
	{
		"id": "soul_rapture",  # GDD §5
		"weapon": "soul_siphon",
		"name": "Soul Rapture",
		"desc": "Two more tethers bite harder and heal more; a bound enemy that dies bursts.",
		"icon": "res://assets/icons/soul_rapture.png",
		"sprite": "res://assets/sprites/orb.png",
		# Added Dec 5, 2026. Lv8 + Soul Rapture = 6 tethers × 27 dmg / 0.5 s = 324 on the strongest, bursts of 40 within
		# 2.5 m on each kill; heal held to 6 HP/s.
		"gains": {"tethers": 2, "heal_cap": 2, "burst": 1.5, "burst_radius": 2.5},  # TUNING (not in GDD)
		"mult": {"damage": 1.5},  # TUNING (not in GDD)
	},
	{
		"id": "lich",  # GDD §5
		"weapon": "skeleton_mage",
		"name": "Lich",
		"desc": "A fourth caster joins; the orbs burst wider and far harder.",
		"icon": "res://assets/icons/lich.png",
		"sprite": "res://assets/sprites/lich.png",
		# Added Dec 5, 2026. Lv8 + Lich = 4 × 99 dmg / 1.8 s, burst 3.3 m: 220 per enemy in the burst, ~1100 on a pack
		# of 5 (Death Knight ~1200-1800 on 2-3).
		"gains": {"ghosts": 1, "burst_radius": 0.6},  # TUNING (not in GDD)
		"mult": {"damage": 1.5},  # TUNING (not in GDD)
	},
	{
		"id": "bone_colossus",  # GDD §5
		"weapon": "corpse_abomination",
		"name": "Bone Colossus",
		"desc": "Colossi stomp a far wider ring that crushes harder and holds the pack longer.",
		"icon": "res://assets/icons/bone_colossus.png",
		"sprite": "res://assets/sprites/bone_colossus.png",
		# Added Dec 5, 2026. Lv8 + Bone Colossus = 2 × 168 dmg / 2.3 s, ring 3.7 m, stagger 80% for 1.5 s: 146 per enemy
		# in the ring, ~1460 on the ~10 it holds.
		"gains": {"stomp_radius": 0.8, "stagger": 0.2, "stagger_time": 0.4},  # TUNING (not in GDD)
		"mult": {"damage": 1.6},  # TUNING (not in GDD)
	},
	{
		"id": "shadow_reaper",  # GDD §5
		"weapon": "grave_rogue",
		"name": "Shadow Reaper",
		"desc": "Reapers dash a longer, wider lane; their cuts bite deeper and bleed far more.",
		"icon": "res://assets/icons/shadow_reaper.png",
		"sprite": "res://assets/sprites/shadow_reaper.png",
		# Added Dec 5, 2026. Lv8 + Shadow Reaper = 3 × 72.8 dmg × 2.2 (bleed) / 1.3 s on a 9 m lane: 370 per enemy, ~1480
		# on a lane of 4.
		"gains": {"range": 2.0, "lane_width": 0.3, "bleed": 0.4},  # TUNING (not in GDD)
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "cathedral_horror",  # GDD §5
		"weapon": "crypt_gargoyle",
		"name": "Cathedral Horror",
		"desc": "Stone horrors dive more often onto a wider mark, crushing and staggering all beneath.",
		"icon": "res://assets/icons/cathedral_horror.png",
		"sprite": "res://assets/sprites/cathedral_horror.png",
		# Added Dec 5, 2026. Lv8 + Cathedral Horror = 3 × 137.6 dmg / 1.79 s, dive 3.4 m, stagger 50% for 0.6 s: 231 per
		# enemy in the dive, ~1600 on 7.
		"gains": {"dive_radius": 1.0, "stagger": 0.5, "stagger_time": 0.6},  # TUNING (not in GDD)
		"mult": {"damage": 1.6, "interval": 0.85},  # TUNING (not in GDD)
	},
	{
		"id": "winter_revenant",  # GDD §5
		"weapon": "frost_wraith",
		"name": "Winter Revenant",
		"desc": "Revenants chill and freeze wider, and an enemy that dies frozen shatters into the ones around it.",
		"icon": "res://assets/icons/winter_revenant.png",
		"sprite": "res://assets/sprites/winter_revenant.png",
		# Added Dec 5, 2026. Lv8 + Winter Revenant = 3 × 57 dmg / 2.6 s, freeze 2.5 m: 66 per enemy frozen, and each kill
		# among them a 57-damage shatter in 2 m (at most 6 a tick): a frozen pack that starts dying keeps dying.
		"gains": {"aura_radius": 0.6, "freeze_radius": 0.6, "shatter": 1.0, "shatter_radius": 2.0, "shatter_cap": 6},  # TUNING (not in GDD), N1 Winter Revenant's shatter
		"mult": {"damage": 1.5},  # TUNING (not in GDD)
	},
	{
		"id": "keening_lady",  # GDD §5
		"weapon": "banshee",
		"name": "Keening Lady",
		"desc": "The keening carries far wider, slows harder and leaves enemies far weaker.",
		"icon": "res://assets/icons/keening_lady.png",
		"sprite": "res://assets/sprites/keening_lady.png",
		# Added Dec 7, 2026. Lv8 + Keening Lady = 2 × 38 dmg / 2.5 s in 5.5 m: 31 per enemy, slow 60%, enemies' contact
		# and bolts 45% weaker for 3.5 s.
		"gains": {"wail_radius": 1.0, "weak": 0.15, "slow": 0.15, "weak_time": 0.5},  # TUNING (not in GDD)
		"mult": {"damage": 1.6},  # TUNING (not in GDD)
	},
	{
		"id": "leviathan",  # GDD §5
		"weapon": "spawn_of_the_deep",
		"name": "Leviathan",
		"desc": "A third horror rises; its grip is wider and longer and crushes far harder.",
		"icon": "res://assets/icons/leviathan.png",
		"sprite": "res://assets/sprites/leviathan.png",
		# Added Dec 7, 2026. Lv8 + Leviathan = 3 × 112 dmg / 2.9 s, grab 3.1 m, held 1.6 s: 116 per enemy held, ~1100 on
		# the ~10 it holds.
		"gains": {"ghosts": 1, "grab_radius": 0.8, "hold_time": 0.2},  # TUNING (not in GDD)
		"mult": {"damage": 1.6},  # TUNING (not in GDD)
	},
	{
		"id": "magazine_lord",  # GDD §5
		"weapon": "powder_wraith",
		"name": "Magazine Lord",
		"desc": "A third bomber joins; the bursts are wider and far harder, and they re-form sooner.",
		"icon": "res://assets/icons/magazine_lord.png",
		"sprite": "res://assets/sprites/magazine_lord.png",
		# Added Dec 7, 2026. Lv8 + Magazine Lord = 3 × 330 dmg / 5.1 s, burst 4.4 m: 194 per enemy in the burst, ~2700 on
		# the ~14 it holds (the biggest single hit of any class, 330).
		"gains": {"ghosts": 1, "blast_radius": 1.0},  # TUNING (not in GDD)
		"mult": {"damage": 1.5, "reform": 0.7},  # TUNING (not in GDD)
	},
	{
		"id": "lilim_matriarch",  # GDD §5
		"weapon": "bound_succubus",
		"name": "Lilim Matriarch",
		"desc": "Her charms last longer, bite far harder and bend even elites.",
		"icon": "res://assets/icons/lilim_matriarch.png",
		"sprite": "res://assets/sprites/lilim_matriarch.png",
		# Added Dec 7, 2026. Lv8 + Lilim Matriarch = 3 charmed × 54 dmg / 0.5 s = up to 324 on three victims, 6 s charms,
		# elites too (never a boss or the miniboss; still at most three).
		"gains": {"charm_time": 1.0, "charm_elites": 1},  # TUNING (not in GDD)
		"mult": {"damage": 1.6},  # TUNING (not in GDD)
	},
	{
		"id": "profane_bishop",  # GDD §5
		"weapon": "grave_mender",
		"name": "Profane Bishop",
		"desc": "Each pulse heals more, sears harder and wards you: hits on you are cut for a moment after.",
		"icon": "res://assets/icons/profane_bishop.png",
		"sprite": "res://assets/sprites/profane_bishop.png",
		# Added Dec 7, 2026. Lv8 + Profane Bishop = 2 × 11.7 HP / 4.1 s = 5.7 HP/s (still under the shared 8 HP/s), each
		# pulse a 30% ward for 1.0 s (about half the time with two bishops), the ring 32 per pulse in 3.5 m.
		"gains": {"ward": 0.3, "ward_time": 1.0, "pulse_radius": 0.5},  # TUNING (not in GDD)
		"mult": {"heal": 1.3, "damage": 2.0},  # TUNING (not in GDD)
	},
	{
		"id": "grave_eruption",  # GDD §5
		"weapon": "corpse_explosion",
		"name": "Grave Eruption",
		"desc": "Corpses erupt wider and harder, and the dead they make erupt in turn, three deep.",
		"icon": "res://assets/icons/grave_eruption.png",
		"sprite": "res://assets/sprites/spells/corpse_charge.png",
		# Added Dec 7, 2026. Lv8 + Grave Eruption = 73 per enemy in 3.5 m, 4 charges / 0.85 s, chains 3 links deep (held
		# to 3 bursts a tick and 10 a second): a dying pack keeps dying.
		"gains": {"chain": 2, "radius": 0.8, "count": 1},  # TUNING (not in GDD)
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "maelstrom",  # GDD §5
		"weapon": "undertow",
		"name": "Maelstrom",
		"desc": "Each wave ends in a whirlpool that drags the pack into its eye and holds it there.",
		"icon": "res://assets/icons/maelstrom.png",
		"sprite": "res://assets/sprites/spells/undertow_crest.png",  # the crest stays; the whirlpool is drawn as rings
		# Added Dec 7, 2026. Lv8 + Maelstrom = waves of 46 and, at each wave's end, a 3 m vortex for 2.5 s pulling at
		# 6 m/s and tearing 23 every 0.5 s (46 DPS on every enemy held; bosses resist the pull).
		"gains": {"vortex_time": 2.5, "vortex_radius": 3.0, "pull": 6.0, "vortex_damage": 0.5, "wave_width": 0.3},  # TUNING (not in GDD)
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "killing_ground",  # GDD §5
		"weapon": "bone_mines",
		"name": "Killing Ground",
		"desc": "More mines, linked: one bursting sets off every armed mine near it, rippling down your trail.",
		"icon": "res://assets/icons/killing_ground.png",
		"sprite": "res://assets/sprites/spells/bone_mine.png",
		# Added Dec 7, 2026. Lv8 + Killing Ground = 12 mines of 76 in 2.7 m, linked within 6 m: one touch can fire the
		# whole trail (each mine once: at most 16 bursts).
		"gains": {"mines": 4, "radius": 0.4, "link": 6.0},  # TUNING (not in GDD)
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "ophanim",  # GDD §5
		"weapon": "wheel_of_eyes",
		"name": "Ophanim",
		"desc": "Four burning wheels roll out around you at once, wider, harder and rebounding longer.",
		"icon": "res://assets/icons/ophanim.png",
		"sprite": "res://assets/sprites/spells/ophan.png",
		# Added Dec 7, 2026. Lv8 + Ophanim = 4 wheels of 57 / 1.4 s, hub reach 1.5 m, 5 rebounds.
		"gains": {"count": 2, "hit_radius": 0.3, "bounces": 2},  # TUNING (not in GDD)
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
	{
		"id": "charnel_bastion",  # GDD §5
		"weapon": "bone_wall",
		"name": "Charnel Bastion",
		"desc": "A third, longer wall that holds a moment longer and tears harder; each bursts into bone when it falls.",
		"icon": "res://assets/icons/charnel_bastion.png",
		"sprite": "res://assets/sprites/spells/bone_wall_bastion.png",
		# Added Dec 7, 2026. Lv8 + Charnel Bastion = three 7 m walls tearing 22 every 0.25 s (90 DPS per enemy touching),
		# held 1.3 s, and a fall burst of 90 within 1.5 m of the line.
		"gains": {"length": 2.0, "hold_time": 0.3, "walls": 1, "burst": 4.0, "burst_radius": 1.5},  # TUNING (not in GDD)
		"mult": {"damage": 1.5},  # TUNING (not in GDD)
	},
	{
		"id": "doomsday",  # GDD §5
		"weapon": "heros_fist",
		"name": "Doomsday",
		"desc": "The fist hurls them much farther, and every landing bursts like a falling star.",
		"icon": "res://assets/icons/doomsday.png",
		"sprite": "res://assets/sprites/spells/guardian_fist.png",
		# Added Dec 7, 2026. Lv8 + Doomsday = 105 a hit, throws of 13.5 m, and a 126 burst in 2.5 m at each landing.
		"gains": {"throw": 4.0, "burst": 1.2, "burst_radius": 2.5},  # TUNING (not in GDD)
		"mult": {"damage": 1.4},  # TUNING (not in GDD)
	},
]
