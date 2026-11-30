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
]
