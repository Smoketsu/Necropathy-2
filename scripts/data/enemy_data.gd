## EnemyData: the enemy kinds (GDD §7), one row each, indexed by their place in KINDS.
## Adding a kind is one row here (plus its sprite, and a behaviour script if it does
## more than walk at the necromancer). Read by Spawner, EnemySwarm, Sim and the view.
## Data only, no logic.
##
## Row keys:
##   id           String  unique id (used by the spawn timeline and the autotest);
##   name         String  display name;
##   hp           float   health at 0:00 on depth 1, HP (grows with run time, SpawnData);
##   speed        float   walking speed, m/s (below RUN_SPEED: moving is the defence);
##   contact_dps  float   damage to the necromancer while touching it, HP/s (grows with run time);
##   xp           float   XP of the soul crystal it drops;
##   gold_chance  float   chance it also drops gold, 0..1 (× (1 + Curse));
##   gold         int     gold in that drop;
##   radius       float   body radius on the ground plane, m (separation and contact);
##   centre       float   height of its body centre above its feet, m (shots and strikes aim there);
##   sprite       String  billboard sprite (feet at the bottom edge);
##   behaviour    String  "" (walk straight at the necromancer) or a res:// path to an
##                        EnemyBehavior subclass that adds to it (elites, bosses, ranged kinds).
##
## Optional keys, read by CovenantKit (scripts/sim/enemies/covenant_kit.gd); a kit's attack
## damage is scaled like its contact damage (run time, the Reckoning's multiplier):
##   shot      Dictionary  aimed volleys of hostile bolts: range (m, it fires within it),
##                         interval (s between volleys), windup (s of aim line before the volley),
##                         aim_slow (share of walking speed kept while aiming, 0..1), speed (m/s),
##                         life (s), damage (HP per bolt), radius (bolt hit radius, m),
##                         count (bolts per volley), spread (rad between bolts of a fan);
##   charge    Dictionary  a telegraphed straight charge: min / max (m, distances it starts from),
##                         telegraph (s the lane shows first, standing still), speed (m/s),
##                         length (m), width (lane width, m), damage (HP, once), cooldown (s);
##   slam      Dictionary  a ground slam whose shockwave ring travels out along the ground (jump it):
##                         range (m, it slams within it), windup (s), speed (ring growth, m/s),
##                         max_radius (m), width (ring band, m), damage (HP, once),
##                         jump_clear (feet this high above the ground pass over it, m), cooldown (s);
##   split     Dictionary  on death it bursts into `count` enemies of kind `kind`;
## Optional keys read by their own behaviours:
##   zone      Dictionary  HolyGroundKit (the Radiant Inquisitor): range (m, it throws within it),
##                         interval (s between throws), windup (s the target disc fills),
##                         aim_slow (share of walking speed kept while winding up, 0..1),
##                         radius (m), life (s the ground burns), dps (HP/s to grounded feet in it),
##                         jump_clear (feet this high above the ground are safe, m), cap (zones at once);
##   aura      Dictionary  BannerKit (the Banner Bearer): radius (m), haste (extra share of walking
##                         speed for every other enemy in it, 0+), pulse (s between its view rings);
##   elite     bool        an elite (GDD §7: a tougher variant, gold outline, always drops gold);
##   miniboss  bool        the depth's miniboss (the HUD shows its health bar);
##   boss      bool        a depth boss (spawned by the Boss Gate, never by the timeline).
class_name EnemyData
extends RefCounted

## Every enemy kind. A kind's index here is its id inside the simulation.
const KINDS: Array[Dictionary] = [
	{
		"id": "recruit", "name": "Covenant Recruit",  # GDD §7 fodder (the M0 enemy)
		"hp": 20.0, "speed": 4.5, "contact_dps": 8.0, "xp": 1.0, "gold_chance": 0.04, "gold": 1,  # TUNING (not in GDD), M0 values but HP 30 -> 20 (one bolt kills early), contact 12 -> 8
		"radius": 0.45, "centre": 0.9, "sprite": "res://assets/sprites/recruit.png", "behaviour": "",  # TUNING (not in GDD)
	},
	{
		"id": "footman", "name": "Crimson Footman",  # GDD §7 fodder: slow, tough
		"hp": 80.0, "speed": 3.8, "contact_dps": 14.0, "xp": 3.0, "gold_chance": 0.10, "gold": 2,  # TUNING (not in GDD)
		"radius": 0.5, "centre": 0.9, "sprite": "res://assets/sprites/footman.png", "behaviour": "",  # TUNING (not in GDD)
	},
	{
		"id": "purifier", "name": "Purifier",  # N1 kind: fast and fragile
		"hp": 22.0, "speed": 6.0, "contact_dps": 10.0, "xp": 2.0, "gold_chance": 0.06, "gold": 1,  # TUNING (not in GDD)
		"radius": 0.45, "centre": 0.85, "sprite": "res://assets/sprites/purifier.png", "behaviour": "",  # TUNING (not in GDD)
	},
	{
		"id": "crossbowman", "name": "Covenant Crossbowman",  # GDD §7 ranged: advances while firing slow, visible shots
		"hp": 30.0, "speed": 4.0, "contact_dps": 6.0, "xp": 3.0, "gold_chance": 0.08, "gold": 1,  # TUNING (not in GDD)
		"radius": 0.45, "centre": 0.9, "sprite": "res://assets/sprites/crossbowman.png",  # TUNING (not in GDD), N1's archer sprite
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		# A single bolt at 14 m/s: aimed where the necromancer is (no lead), so moving dodges it; chest high, so a slide passes under.
		"shot": {"range": 24.0, "interval": 3.5, "windup": 0.8, "aim_slow": 0.4, "speed": 14.0, "life": 3.0, "damage": 5.0, "radius": 0.3, "count": 1, "spread": 0.0},  # TUNING (not in GDD)
	},
	{
		"id": "templar", "name": "Templar Knight",  # GDD §7 heavy: slow, charges in a telegraphed straight line
		"hp": 160.0, "speed": 3.4, "contact_dps": 16.0, "xp": 6.0, "gold_chance": 0.15, "gold": 2,  # TUNING (not in GDD)
		"radius": 0.6, "centre": 1.3, "sprite": "res://assets/sprites/templar.png",  # TUNING (not in GDD), N1's templar sprite
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		"charge": {"min": 4.0, "max": 16.0, "telegraph": 0.9, "speed": 20.0, "length": 20.0, "width": 1.8, "damage": 12.0, "cooldown": 7.0},  # TUNING (not in GDD)
	},
	{
		"id": "elite_footman", "name": "Shielded Footman",  # GDD §7 elite: a footman with the "shielded" modifier
		"hp": 320.0, "speed": 3.8, "contact_dps": 14.0, "xp": 15.0, "gold_chance": 1.0, "gold": 8,  # TUNING (not in GDD), 4× a footman's HP; elites always drop gold (GDD §7)
		"radius": 0.55, "centre": 0.9, "sprite": "res://assets/sprites/elite_footman.png", "behaviour": "",  # TUNING (not in GDD), gold outline (GDD §7)
		"elite": true,
	},
	{
		"id": "elite_purifier", "name": "Splitting Purifier",  # GDD §7 elite: a fast purifier with the "splitting" modifier
		"hp": 140.0, "speed": 7.5, "contact_dps": 14.0, "xp": 12.0, "gold_chance": 1.0, "gold": 6,  # TUNING (not in GDD); elites always drop gold (GDD §7)
		"radius": 0.5, "centre": 0.85, "sprite": "res://assets/sprites/elite_purifier.png",  # TUNING (not in GDD), gold outline (GDD §7)
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		"elite": true,
		"split": {"kind": "purifier", "count": 4},  # TUNING (not in GDD)
	},
	{
		"id": "cathedral_guardian", "name": "Cathedral Guardian",  # GDD §7 the depth's miniboss (N1's Sanctum miniboss)
		"hp": 1500.0, "speed": 4.2, "contact_dps": 14.0, "xp": 80.0, "gold_chance": 1.0, "gold": 8,  # TUNING (not in GDD); its free coffin reward (Coffin.grant_reward()) replaced the 40-gold stand-in
		"radius": 1.0, "centre": 1.4, "sprite": "res://assets/sprites/cathedral_guardian.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		"miniboss": true,
		"charge": {"min": 6.0, "max": 20.0, "telegraph": 1.0, "speed": 18.0, "length": 22.0, "width": 3.0, "damage": 14.0, "cooldown": 9.0},  # TUNING (not in GDD)
		"slam": {"range": 9.0, "windup": 1.0, "speed": 12.0, "max_radius": 18.0, "width": 1.0, "damage": 12.0, "jump_clear": 0.5, "cooldown": 8.0},  # TUNING (not in GDD)
	},
	{
		"id": "alaric", "name": "Sir Alaric, the Gravebreaker",  # GDD §7 depth 1's boss
		# HP is fixed (no run-time growth: the same boss whenever the gate opens, GDD §8), × the depth's HP multiplier.
		# Contact damage 0: his melee is his own (AlaricKit), so it counts toward the boss tally.
		"hp": 22000.0, "speed": 5.0, "contact_dps": 0.0, "xp": 150.0, "gold_chance": 1.0, "gold": 100,  # TUNING (not in GDD)
		"radius": 1.6, "centre": 2.0, "sprite": "res://assets/sprites/alaric.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/alaric_kit.gd",
		"boss": true,
		# Divine Charge: a gold lane, then a dash; the necromancer steps out of it sideways.
		"charge": {"min": 6.0, "max": 30.0, "telegraph": 1.0, "speed": 26.0, "length": 32.0, "width": 3.0, "damage": 20.0, "cooldown": 6.0},  # TUNING (not in GDD)
		# Hammerfall: the slam's shockwave runs out along the ground; jump it.
		"slam": {"range": 14.0, "windup": 0.9, "speed": 14.0, "max_radius": 26.0, "width": 1.0, "damage": 15.0, "jump_clear": 0.5, "cooldown": 5.0},  # TUNING (not in GDD)
	},
	{
		"id": "vael", "name": "Marshal Vael (placeholder)",  # stage 2's boss: a TEMPORARY copy of Sir Alaric's row and kit until Marshal Vael is built
		# HP is fixed (no run-time growth: the same boss whenever the gate opens, GDD §8), × the depth's HP multiplier.
		# Contact damage 0: his melee is his own (AlaricKit), so it counts toward the boss tally.
		"hp": 22000.0, "speed": 5.0, "contact_dps": 0.0, "xp": 150.0, "gold_chance": 1.0, "gold": 100,  # TUNING (not in GDD)
		"radius": 1.6, "centre": 2.0, "sprite": "res://assets/sprites/alaric.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/alaric_kit.gd",
		"boss": true,
		# Divine Charge: a gold lane, then a dash; the necromancer steps out of it sideways.
		"charge": {"min": 6.0, "max": 30.0, "telegraph": 1.0, "speed": 26.0, "length": 32.0, "width": 3.0, "damage": 20.0, "cooldown": 6.0},  # TUNING (not in GDD)
		# Hammerfall: the slam's shockwave runs out along the ground; jump it.
		"slam": {"range": 14.0, "windup": 0.9, "speed": 14.0, "max_radius": 26.0, "width": 1.0, "damage": 15.0, "jump_clear": 0.5, "cooldown": 5.0},  # TUNING (not in GDD)
	},
	{
		"id": "seraphine", "name": "Grand Inquisitor Seraphine (placeholder)",  # stage 3's boss: a TEMPORARY copy of Sir Alaric's row and kit until Seraphine is built
		# HP is fixed (no run-time growth: the same boss whenever the gate opens, GDD §8), × the depth's HP multiplier.
		# Contact damage 0: his melee is his own (AlaricKit), so it counts toward the boss tally.
		"hp": 22000.0, "speed": 5.0, "contact_dps": 0.0, "xp": 150.0, "gold_chance": 1.0, "gold": 100,  # TUNING (not in GDD)
		"radius": 1.6, "centre": 2.0, "sprite": "res://assets/sprites/alaric.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/alaric_kit.gd",
		"boss": true,
		# Divine Charge: a gold lane, then a dash; the necromancer steps out of it sideways.
		"charge": {"min": 6.0, "max": 30.0, "telegraph": 1.0, "speed": 26.0, "length": 32.0, "width": 3.0, "damage": 20.0, "cooldown": 6.0},  # TUNING (not in GDD)
		# Hammerfall: the slam's shockwave runs out along the ground; jump it.
		"slam": {"range": 14.0, "windup": 0.9, "speed": 14.0, "max_radius": 26.0, "width": 1.0, "damage": 15.0, "jump_clear": 0.5, "cooldown": 5.0},  # TUNING (not in GDD)
	},
	{
		"id": "executioner", "name": "Inquisitor of the End",  # GDD §8 the Reckoning's enemy (N1's name); never on the timeline
		"hp": 300.0, "speed": 8.0, "contact_dps": 40.0, "xp": 4.0, "gold_chance": 0.0, "gold": 0,  # TUNING (not in GDD); the Reckoning multiplies HP and damage and raises the speed
		"radius": 0.55, "centre": 1.1, "sprite": "res://assets/sprites/inquisitor.png",  # TUNING (not in GDD), N1's inquisitor sprite
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		"shot": {"range": 30.0, "interval": 2.5, "windup": 0.6, "aim_slow": 0.7, "speed": 18.0, "life": 2.5, "damage": 8.0, "radius": 0.35, "count": 3, "spread": 0.18},  # TUNING (not in GDD)
	},
	{
		"id": "radiant_inquisitor", "name": "Radiant Inquisitor",  # N1's Sanctum kind ("holy zones"), GDD §7 ranged
		"hp": 45.0, "speed": 3.8, "contact_dps": 6.0, "xp": 4.0, "gold_chance": 0.10, "gold": 2,  # TUNING (not in GDD)
		"radius": 0.5, "centre": 1.0, "sprite": "res://assets/sprites/radiant_inquisitor.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/holy_ground_kit.gd",
		# Consecrated ground where the necromancer stood: hop over it, Grave Step through it or go around; a slide burns.
		"zone": {"range": 16.0, "interval": 5.0, "windup": 1.1, "aim_slow": 0.3, "radius": 2.4, "life": 6.0, "dps": 14.0, "jump_clear": 0.5, "cap": 12},  # TUNING (not in GDD)
	},
	{
		"id": "banner_bearer", "name": "Banner Bearer",  # N1's Crimson March kind, GDD §7 (a support kind)
		"hp": 120.0, "speed": 3.6, "contact_dps": 8.0, "xp": 6.0, "gold_chance": 0.25, "gold": 3,  # TUNING (not in GDD)
		"radius": 0.5, "centre": 1.1, "sprite": "res://assets/sprites/banner_bearer.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/banner_kit.gd",
		# Every other enemy within 7 m closes 40% faster until the bearer dies: outrun the pack or cut the bearer down.
		"aura": {"radius": 7.0, "haste": 0.4, "pulse": 2.0},  # TUNING (not in GDD)
	},
]
