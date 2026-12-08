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
##                         count (bolts per volley), spread (rad between bolts of a fan),
##                         gap (optional: s between the bolts of a volley, fired one after another and
##                         each aimed afresh: a burst; without it the volley is one fan);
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
##   fly       Dictionary  FlierKit (the Censer Angel; its "charge" is the swoop): height (lift of its feet
##                         above the ground while it hovers, m), low (lift at the bottom of a swoop, m),
##                         dive (lift lost per s while it swoops, m/s), climb (lift regained per s after, m/s),
##                         shadow (radius of its ground shadow, m, view);
##   shield    Dictionary  ShieldKit (the Shieldbearer): arc (half-angle of the shield's front, rad), block
##                         (share of a hit's damage that gets through the front, 0..1), turn (how fast the
##                         shield turns to face the necromancer, rad/s);
##   keg       Dictionary  KegKit (the Powder Runner): fuse_range (m from the necromancer it lights its fuse), fuse (s
##                         until the blast), fuse_slow (share of walking speed kept while lit, 0..1), radius (blast, m),
##                         damage (HP to the necromancer), enemy_damage (HP to every other enemy in it), clear (feet this
##                         high above the ground pass over it, m);
##   barrage   Dictionary  TideMinibossKit (the Black Tide's minibosses): range (m, it throws within it), interval (s),
##                         warn (s each mark shows), shape ("ring" or "lane"), damage (HP, once per mark), clear (feet
##                         this high pass over it, m), stand (bool: it stops while the marks show); "ring": count (discs:
##                         one on the necromancer, the rest around), spread (m from his spot to the ring), radius (disc,
##                         m), optional spawn (kind id raised on each disc) and spawn_count; "lane": length, width (m);
##   elite     bool        an elite (GDD §7: a tougher variant, gold outline, always drops gold);
##   miniboss  bool        the depth's miniboss (the HUD shows its health bar);
##   boss      bool        a depth boss (spawned by the Boss Gate, never by the timeline);
##   act       String      optional: the ActData id of the act the kind belongs to (absent = Act I's Covenant); the
##                         autotest leaves another act's kinds out of its tallies while none spawned, the Codex
##                         names the act;
##   codex     String      optional: one line of what it does, shown after its place on its Codex entry.
class_name EnemyData
extends RefCounted

## A flier (row "fly") whose feet are lifted more than this above the ground is out of reach of the ground
## attacks in GROUND_ONLY_SOURCES and of contact, m (it is low, and hittable by all, only at a swoop's bottom).
const AIR_LOW_LIFT: float = 1.2  # TUNING (not in GDD), GDD §7 "Melee strikes reach them only when they dive"
## Damage sources (weapon and relic ids) that strike along the ground: Sim.damage_enemy() drops their hits on a
## flier lifted above AIR_LOW_LIFT. Everything else (shots, beams, lightning, blasts, the Gargoyle's dive) reaches it.
const GROUND_ONLY_SOURCES: Array[String] = ["skeleton_warrior", "bone_hounds", "corpse_abomination", "grave_rogue",
		"flaming_sword", "plague_cloud", "meteor_call", "frost_wraith", "spawn_of_the_deep", "grave_mender", "undertow", "bone_mines", "wheel_of_eyes", "bone_wall", "relic_sled_ribs", "relic_gravel_heel"]  # TUNING (not in GDD)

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
		"id": "vael", "name": "Marshal Vael, the Crimson Bulwark",  # GDD §7 stage 2's boss (N1's name)
		# HP is the base before the stage's hp_mult (×2.5 on the Crimson March: 55,000; Sir Alaric's base), fixed (no run-time growth, GDD §8).
		# Contact damage 0: his melee is his own (VaelKit), so it counts toward the boss tally. His kit's numbers: BossData.VAEL_*.
		"hp": 22000.0, "speed": 4.5, "contact_dps": 0.0, "xp": 200.0, "gold_chance": 1.0, "gold": 150,  # TUNING (not in GDD)
		"radius": 1.6, "centre": 2.0, "sprite": "res://assets/sprites/vael.png",  # TUNING (not in GDD), N1's sprite (120 px: 4.3 m tall)
		"behaviour": "res://scripts/sim/enemies/vael_kit.gd",
		"boss": true,
	},
	{
		"id": "seraphine", "name": "Grand Inquisitor Seraphine",  # GDD §7 stage 3's boss, the run's last (N1's name)
		# HP is the base before the stage's hp_mult (×6 in the Sanctum: 180,000, the longest fight), fixed (no run-time growth, GDD §8).
		# Contact damage 0: her melee is her own (SeraphineKit). Her kit's numbers: BossData.SERAPHINE_*.
		"hp": 30000.0, "speed": 3.5, "contact_dps": 0.0, "xp": 300.0, "gold_chance": 1.0, "gold": 200,  # TUNING (not in GDD)
		"radius": 1.4, "centre": 2.2, "sprite": "res://assets/sprites/seraphine.png",  # TUNING (not in GDD), N1's sprite (130 px: 4.7 m tall)
		"behaviour": "res://scripts/sim/enemies/seraphine_kit.gd",
		"boss": true,
		# Her blink's arrival nova: a shockwave ring out along the ground (jump it). Range -1: she never slams on her own (CovenantKit).
		"slam": {"range": -1.0, "windup": 0.0, "speed": 13.0, "max_radius": 22.0, "width": 1.0, "damage": 20.0, "jump_clear": 0.5, "cooldown": 0.0},  # TUNING (not in GDD)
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
	{
		"id": "zealot", "name": "Covenant Zealot",  # GDD §7 fodder: the swarm (N1's Sister of the Scourge sprite)
		# Faster and frailer than a recruit and spawned in dense packs (SpawnData "pack"): a wall to cut through or outrun.
		"hp": 12.0, "speed": 5.6, "contact_dps": 6.0, "xp": 0.7, "gold_chance": 0.03, "gold": 1,  # TUNING (not in GDD), dies to any one hit early
		"radius": 0.4, "centre": 0.85, "sprite": "res://assets/sprites/zealot.png", "behaviour": "",  # TUNING (not in GDD)
	},
	{
		"id": "acolyte", "name": "Covenant Acolyte",  # GDD §7 ranged (N1's Chaplain sprite)
		"hp": 26.0, "speed": 4.2, "contact_dps": 5.0, "xp": 2.5, "gold_chance": 0.08, "gold": 1,  # TUNING (not in GDD)
		"radius": 0.45, "centre": 0.9, "sprite": "res://assets/sprites/acolyte.png",  # TUNING (not in GDD)
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		# A burst of three slow bolts 0.35 s apart, each aimed afresh at the body centre: chest high, so a slide passes
		# under them, and slow (9 m/s), so a hop or a step aside clears each one. It keeps walking at 70% while it fires.
		"shot": {"range": 22.0, "interval": 3.2, "windup": 0.6, "aim_slow": 0.7, "speed": 9.0, "life": 3.0, "damage": 4.0, "radius": 0.3, "count": 3, "spread": 0.0, "gap": 0.35},  # TUNING (not in GDD)
	},
	{
		"id": "censer_angel", "name": "Censer Angel",  # GDD §7 flier (N1's Choir Angel sprite)
		"hp": 40.0, "speed": 4.6, "contact_dps": 10.0, "xp": 4.0, "gold_chance": 0.12, "gold": 2,  # TUNING (not in GDD)
		"radius": 0.5, "centre": 0.9, "sprite": "res://assets/sprites/censer_angel.png",  # TUNING (not in GDD)
		"behaviour": "res://scripts/sim/enemies/flier_kit.gd",
		# It hovers 4.5 m up (out of the ground strikes' reach), then shows a lane through the necromancer for 1.1 s and
		# swoops down it, low enough to hit and be hit, and climbs again: step out of the lane or hop it.
		"charge": {"min": 5.0, "max": 16.0, "telegraph": 1.1, "speed": 15.0, "length": 22.0, "width": 1.6, "damage": 10.0, "cooldown": 6.0},  # TUNING (not in GDD)
		"fly": {"height": 4.5, "low": 0.3, "dive": 14.0, "climb": 2.5, "shadow": 0.7},  # TUNING (not in GDD)
	},
	{
		"id": "shieldbearer", "name": "Shieldbearer",  # GDD §7 heavy (N1's sprite)
		"hp": 140.0, "speed": 3.0, "contact_dps": 14.0, "xp": 6.0, "gold_chance": 0.2, "gold": 3,  # TUNING (not in GDD)
		"radius": 0.6, "centre": 1.0, "sprite": "res://assets/sprites/shieldbearer.png",  # TUNING (not in GDD)
		"behaviour": "res://scripts/sim/enemies/shield_kit.gd",
		# Its shield takes 80% off hits from its front 126° (it turns at 1.5 rad/s to face the necromancer): flank it at
		# speed, hit it from behind with ghosts, or use blasts and other hits that carry no direction.
		"shield": {"arc": 1.1, "block": 0.2, "turn": 1.5},  # TUNING (not in GDD)
	},
	# --- Act II, the Black Tide (GDD §15.0 "Acts: Act II, the Black Tide") -------------------------------------
	# The three bosses have their own kits (CrowKit, MarrecKit, VandermereKit). PLACEHOLDERS: the three minibosses run the
	# Cathedral Guardian's charge and slam, so the act plays end to end.
	{
		"id": "crow", "name": "Captain Crow",  # N1's Smuggler's Cutter boss (the Gull King); the Smugglers' Cove's boss
		# HP is the base before the stage's hp_mult (×1.15 at Act II's first position: 25,300), Sir Alaric's base: the act's
		# own ×1.15 makes him the step tougher. Contact damage 0: his cutlass is his own (CrowKit). Kit numbers: CrowData.
		"hp": 22000.0, "speed": 5.4, "contact_dps": 0.0, "xp": 150.0, "gold_chance": 1.0, "gold": 100,  # TUNING (not in GDD); a quicker walk than Sir Alaric's 5.0 (a duelist)
		"radius": 1.4, "centre": 1.6, "sprite": "res://assets/sprites/tide/crow.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/crow_kit.gd",
		"boss": true, "act": "black_tide",
		"codex": "A fast duelist: lunges, leaps onto you, strings of powder barrels; below half his Fire Ship burns lines across the beach.",  # TUNING (not in GDD)
		# Cutlass Lunge: a short-warned lane, then a fast dash; step out of it sideways.
		"charge": {"min": 5.0, "max": 24.0, "telegraph": 0.9, "speed": 30.0, "length": 26.0, "width": 2.6, "damage": 18.0, "cooldown": 5.0},  # TUNING (not in GDD)
		# His leap's landing shockwave (CrowKit starts it): jump it. Range -1: he never slams on his own.
		"slam": {"range": -1.0, "windup": 0.0, "speed": 14.0, "max_radius": 20.0, "width": 1.0, "damage": 14.0, "jump_clear": 0.5, "cooldown": 0.0},  # TUNING (not in GDD)
		# His pistol: one ball at the chest every 4 s within 24 m (slide under it or step aside).
		"shot": {"range": 24.0, "interval": 4.0, "windup": 0.7, "aim_slow": 0.6, "speed": 20.0, "life": 2.0, "damage": 10.0, "radius": 0.35, "count": 1, "spread": 0.0},  # TUNING (not in GDD)
	},
	{
		"id": "marrec", "name": "Admiral Marrec",  # N1's Treasure Galleon boss (the Sea Wolf); the Wrecked Fleet's boss
		# HP is the base before the stage's hp_mult (×2.875 at Act II's second position: 63,250), Marshal Vael's base.
		# Contact damage 0: her cutlass is her own (MarrecKit). Kit numbers: MarrecData.
		"hp": 22000.0, "speed": 4.5, "contact_dps": 0.0, "xp": 200.0, "gold_chance": 1.0, "gold": 150,  # TUNING (not in GDD)
		"radius": 1.4, "centre": 1.7, "sprite": "res://assets/sprites/tide/marrec.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/marrec_kit.gd",
		"boss": true, "act": "black_tide",
		"codex": "Commands the guns: broadsides in lanes (stand in the gaps), mortar barrages, a low chain shot to hop; Gold Fever brings her marines.",  # TUNING (not in GDD)
		# Rapier Lunge: a lane, then a dash; step out of it.
		"charge": {"min": 6.0, "max": 22.0, "telegraph": 1.0, "speed": 24.0, "length": 28.0, "width": 2.4, "damage": 20.0, "cooldown": 7.0},  # TUNING (not in GDD)
	},
	{
		"id": "vandermere", "name": "Captain Vandermere",  # N1's Maelstrom boss, the act's last
		# HP is the base before the stage's hp_mult (×6.9 at Act II's third position: 207,000), Seraphine's base; his Oath halves
		# hits while his crew stands. Contact damage 0: his melee is his own (VandermereKit). Kit numbers: VandermereData.
		"hp": 30000.0, "speed": 3.5, "contact_dps": 0.0, "xp": 300.0, "gold_chance": 1.0, "gold": 200,  # TUNING (not in GDD)
		"radius": 1.4, "centre": 1.8, "sprite": "res://assets/sprites/tide/vandermere.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/vandermere_kit.gd",
		"boss": true, "act": "black_tide",
		"codex": "His drowned crew holds his Oath (cut it down to hurt him); the Heave rolls waves round the whirlpool, anchors fall where you stand, and at the last the Maelstrom closes.",  # TUNING (not in GDD)
		# Lantern Volley: a fan of five slow spectral shots every 5 s within 26 m; step through a gap.
		"shot": {"range": 26.0, "interval": 5.0, "windup": 0.8, "aim_slow": 0.5, "speed": 11.0, "life": 3.0, "damage": 9.0, "radius": 0.4, "count": 5, "spread": 0.22},  # TUNING (not in GDD)
	},
	{
		"id": "gorran", "name": "Bosun Gorran",  # N1's Cutter event boss; the Smugglers' Cove's miniboss
		"hp": 1500.0, "speed": 4.2, "contact_dps": 14.0, "xp": 80.0, "gold_chance": 1.0, "gold": 8,  # TUNING (not in GDD) PLACEHOLDER: the Cathedral Guardian's
		"radius": 0.9, "centre": 1.1, "sprite": "res://assets/sprites/tide/bosun_gorran.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/tide_miniboss_kit.gd",  # TUNING (not in GDD): its charge or slam and one move of its own
		"miniboss": true, "act": "black_tide",
		# The Ram: N1's ram longboat as his own charge down a wide lane.
		"charge": {"min": 6.0, "max": 20.0, "telegraph": 1.0, "speed": 18.0, "length": 22.0, "width": 3.0, "damage": 14.0, "cooldown": 9.0},  # TUNING (not in GDD), the Cathedral Guardian's
		# Keg Toss: five kegs land on and around the necromancer's spot after 1.2 s; keep moving and none is under him.
		"barrage": {"range": 22.0, "interval": 7.0, "warn": 1.2, "shape": "ring", "count": 5, "spread": 4.5, "radius": 2.2, "damage": 12.0, "clear": 1.0, "stand": false},  # TUNING (not in GDD)
	},
	{
		"id": "hollow_eye", "name": "Old Hollow-Eye",  # N1's Galleon miniboss; the Wrecked Fleet's
		"hp": 1500.0, "speed": 4.2, "contact_dps": 14.0, "xp": 80.0, "gold_chance": 1.0, "gold": 8,  # TUNING (not in GDD) PLACEHOLDER
		"radius": 1.0, "centre": 1.3, "sprite": "res://assets/sprites/tide/old_hollow_eye.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/tide_miniboss_kit.gd",  # TUNING (not in GDD): its charge or slam and one move of its own
		"miniboss": true, "act": "black_tide",
		# The Kraken's Wake: his slam's ring runs out along the ground (jump it).
		"slam": {"range": 9.0, "windup": 1.0, "speed": 12.0, "max_radius": 18.0, "width": 1.0, "damage": 12.0, "jump_clear": 0.5, "cooldown": 8.0},  # TUNING (not in GDD), the Cathedral Guardian's
		# Tentacle Lash: he stops, a 28 m lane runs from him through the necromancer for 1.2 s, then a tentacle slams down
		# all of it (a hop does not clear it): step sideways out of the strip.
		"barrage": {"range": 24.0, "interval": 6.5, "warn": 1.2, "shape": "lane", "length": 28.0, "width": 3.0, "damage": 16.0, "clear": 99.0, "stand": true},  # TUNING (not in GDD)
	},
	{
		"id": "ghost_bosun", "name": "The Ghost Bosun",  # N1's Maelstrom miniboss
		"hp": 1500.0, "speed": 4.2, "contact_dps": 14.0, "xp": 80.0, "gold_chance": 1.0, "gold": 8,  # TUNING (not in GDD) PLACEHOLDER
		"radius": 0.7, "centre": 1.0, "sprite": "res://assets/sprites/tide/ghost_bosun.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/tide_miniboss_kit.gd",  # TUNING (not in GDD): its charge or slam and one move of its own
		"miniboss": true, "act": "black_tide",
		"charge": {"min": 6.0, "max": 20.0, "telegraph": 1.0, "speed": 18.0, "length": 22.0, "width": 3.0, "damage": 14.0, "cooldown": 9.0},  # TUNING (not in GDD), the Cathedral Guardian's
		# The Whistle (N1: "whose whistle summons a spectral longboat"): six marks ring the necromancer at 7 m for 1.2 s,
		# then a drowned deckhand climbs out of each (a light blow to one standing on a mark): his crew closes from all sides.
		"barrage": {"range": 26.0, "interval": 11.0, "warn": 1.2, "shape": "ring", "count": 7, "spread": 7.0, "radius": 1.4, "damage": 6.0, "clear": 1.0, "stand": true, "spawn": "deckhand", "spawn_count": 1},  # TUNING (not in GDD)
	},
	# --- Act II's crew (GDD §15.0 "Black Tide kinds"): N1's Black Tide kinds and sprites, one per role of
	# spawn_tide_data.gd, each set beside the Act I kind whose role it takes (the act's own +15% HP / +10% damage
	# and the stage positions multiply them as they do the Covenant's).
	{
		"id": "deckhand", "name": "Deckhand",  # N1's Deckhand: the crew, cutlass and boots (fodder; the recruit's role)
		"hp": 20.0, "speed": 4.6, "contact_dps": 8.0, "xp": 1.0, "gold_chance": 0.04, "gold": 1,  # TUNING (not in GDD), the recruit's, a touch faster
		"radius": 0.45, "centre": 0.72, "sprite": "res://assets/sprites/tide/deckhand.png", "behaviour": "",  # TUNING (not in GDD), N1's sprite (40 px: 1.4 m)
		"act": "black_tide",
	},
	{
		"id": "reef_shark", "name": "Reef Shark",  # N1's Reef Shark (fast pack fodder; the zealot's role)
		# The fastest fodder of the act (6 m/s), frail, in dense packs: a wall to cut through or outrun.
		"hp": 12.0, "speed": 6.0, "contact_dps": 6.0, "xp": 0.7, "gold_chance": 0.03, "gold": 1,  # TUNING (not in GDD), the zealot's but faster
		"radius": 0.4, "centre": 0.85, "sprite": "res://assets/sprites/tide/reef_shark.png", "behaviour": "",  # TUNING (not in GDD), N1's sprite (48 px: 1.7 m)
		"act": "black_tide",
	},
	{
		"id": "powder_runner", "name": "Powder Runner",  # N1's Powder Runner: a lit keg that blasts both sides
		"hp": 14.0, "speed": 6.2, "contact_dps": 4.0, "xp": 1.0, "gold_chance": 0.05, "gold": 1,  # TUNING (not in GDD)
		"radius": 0.45, "centre": 0.72, "sprite": "res://assets/sprites/tide/powder_runner.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/keg_kit.gd",
		"act": "black_tide",
		# It lights its fuse 2.5 m from the necromancer, slows to a quarter and blows 1 s later (3 m): at running pace he is
		# 6+ m away by then. Hurts the necromancer about a crossbow bolt and a half; 30 to each enemy in it (a footman's third).
		"keg": {"fuse_range": 2.5, "fuse": 1.0, "fuse_slow": 0.25, "radius": 3.0, "damage": 8.0, "enemy_damage": 30.0, "clear": 1.2},  # TUNING (not in GDD), N1 1 s fuse
	},
	{
		"id": "musketeer", "name": "Musketeer",  # N1's Musketeer: ranged fodder, ordinary shots (the acolyte's role)
		"hp": 28.0, "speed": 4.0, "contact_dps": 5.0, "xp": 3.0, "gold_chance": 0.08, "gold": 1,  # TUNING (not in GDD)
		"radius": 0.45, "centre": 0.75, "sprite": "res://assets/sprites/tide/musketeer.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		"act": "black_tide",
		# One musket ball, fast (18 m/s) but after a long 1 s aim line that slows it to 30%: be moving across the line when it
		# fires (no lead); chest high, so a slide passes under it.
		"shot": {"range": 26.0, "interval": 4.0, "windup": 1.0, "aim_slow": 0.3, "speed": 18.0, "life": 2.0, "damage": 6.0, "radius": 0.3, "count": 1, "spread": 0.0},  # TUNING (not in GDD)
	},
	{
		"id": "gunnery_mate", "name": "Gunnery Mate",  # N1's Gunnery Mate with a swivel gun (heavy ranged; the crossbowman's role)
		"hp": 50.0, "speed": 3.6, "contact_dps": 6.0, "xp": 5.0, "gold_chance": 0.12, "gold": 2,  # TUNING (not in GDD)
		"radius": 0.45, "centre": 0.75, "sprite": "res://assets/sprites/tide/gunnery_mate.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		"act": "black_tide",
		# Grapeshot: a fan of five slow balls (12 m/s, 8° apart) after a 1.1 s aim, short reach (~22 m): close in fast and
		# pass to one side, or keep away; at 20 m the fan is ~11 m wide, so a step aside is not enough: run across it.
		"shot": {"range": 18.0, "interval": 5.0, "windup": 1.1, "aim_slow": 0.2, "speed": 12.0, "life": 1.8, "damage": 4.0, "radius": 0.3, "count": 5, "spread": 0.14},  # TUNING (not in GDD)
	},
	{
		"id": "boarding_bruiser", "name": "Boarding Bruiser",  # N1's Boarding Bruiser: slow, tough (the footman's role; the Reckoning's crowd)
		"hp": 90.0, "speed": 3.6, "contact_dps": 15.0, "xp": 3.0, "gold_chance": 0.10, "gold": 2,  # TUNING (not in GDD), the footman's, a little tougher
		"radius": 0.6, "centre": 1.0, "sprite": "res://assets/sprites/tide/boarding_bruiser.png", "behaviour": "",  # TUNING (not in GDD), N1's sprite (56 px: 2 m)
		"act": "black_tide",
	},
	{
		"id": "swashbuckler", "name": "Swashbuckler",  # N1's Swashbuckler: the duellist's rapier lunge (the templar's role)
		"hp": 120.0, "speed": 4.4, "contact_dps": 12.0, "xp": 6.0, "gold_chance": 0.15, "gold": 2,  # TUNING (not in GDD)
		"radius": 0.5, "centre": 0.8, "sprite": "res://assets/sprites/tide/swashbuckler.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		"act": "black_tide",
		# The Lunge: from 3-10 m she stops, shows a narrow 12 m lane for 0.8 s and lunges down it at 26 m/s, every 4.5 s:
		# shorter, quicker and more often than a Templar's charge; a step sideways (or a hop: it is chest high) clears it.
		"charge": {"min": 3.0, "max": 10.0, "telegraph": 0.8, "speed": 26.0, "length": 12.0, "width": 1.4, "damage": 10.0, "cooldown": 4.5},  # TUNING (not in GDD)
	},
	{
		"id": "ghost_longboat", "name": "Ghost Longboat",  # N1's spectral longboat (the Ghost Bosun's), as the act's flier
		"hp": 60.0, "speed": 4.2, "contact_dps": 10.0, "xp": 5.0, "gold_chance": 0.15, "gold": 2,  # TUNING (not in GDD)
		"radius": 0.9, "centre": 0.75, "sprite": "res://assets/sprites/tide/ghost_longboat.png",  # TUNING (not in GDD), N1's sprite (74 px: 2.7 m long)
		"behaviour": "res://scripts/sim/enemies/flier_kit.gd",
		"act": "black_tide",
		# It sails 4 m up, then shows a wide 24 m lane through the necromancer for 1.2 s and swoops down it: step out of it.
		"charge": {"min": 5.0, "max": 18.0, "telegraph": 1.2, "speed": 14.0, "length": 24.0, "width": 2.4, "damage": 12.0, "cooldown": 7.0},  # TUNING (not in GDD)
		"fly": {"height": 4.0, "low": 0.3, "dive": 12.0, "climb": 2.5, "shadow": 1.2},  # TUNING (not in GDD)
	},
	{
		"id": "hull_crab", "name": "Hull Crab",  # N1's Hull Crab: an armoured front (the shieldbearer's role)
		"hp": 160.0, "speed": 2.8, "contact_dps": 14.0, "xp": 6.0, "gold_chance": 0.2, "gold": 3,  # TUNING (not in GDD)
		"radius": 0.8, "centre": 0.8, "sprite": "res://assets/sprites/tide/hull_crab.png",  # TUNING (not in GDD), N1's sprite (56 px wide: 2 m)
		"behaviour": "res://scripts/sim/enemies/shield_kit.gd",
		"act": "black_tide",
		# Its shell takes 85% off hits from its front 150°, but it turns slowly (1 rad/s): circle it at speed.
		"shield": {"arc": 1.3, "block": 0.15, "turn": 1.0},  # TUNING (not in GDD)
	},
	{
		"id": "boatswain", "name": "Boatswain",  # N1's Boatswain: the bellow that drives the crew (the banner bearer's role)
		"hp": 110.0, "speed": 3.8, "contact_dps": 8.0, "xp": 6.0, "gold_chance": 0.25, "gold": 3,  # TUNING (not in GDD)
		"radius": 0.5, "centre": 0.75, "sprite": "res://assets/sprites/tide/boatswain.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/banner_kit.gd",
		"act": "black_tide",
		# Every other enemy within 8 m closes 35% faster while he lives (a wider, milder push than the Banner Bearer's).
		"aura": {"radius": 8.0, "haste": 0.35, "pulse": 1.6},  # TUNING (not in GDD)
	},
	{
		"id": "voodoo_navigator", "name": "Voodoo Navigator",  # N1's Voodoo Navigator: curses the ground (the inquisitor's role)
		"hp": 40.0, "speed": 3.8, "contact_dps": 6.0, "xp": 4.0, "gold_chance": 0.10, "gold": 2,  # TUNING (not in GDD)
		"radius": 0.45, "centre": 0.8, "sprite": "res://assets/sprites/tide/voodoo_navigator.png",  # TUNING (not in GDD), N1's sprite
		"behaviour": "res://scripts/sim/enemies/holy_ground_kit.gd",
		"act": "black_tide",
		# A cursed circle where the necromancer stood fills for 1.5 s (N1's mark), then festers for 4 s: hop it or go around.
		"zone": {"range": 18.0, "interval": 6.0, "windup": 1.5, "aim_slow": 0.3, "radius": 2.8, "life": 4.0, "dps": 12.0, "jump_clear": 0.5, "cap": 10},  # TUNING (not in GDD), N1 1.5 s
	},
	{
		"id": "elite_bruiser", "name": "Iron-Shod Bruiser",  # GDD §7 elite: a boarding bruiser that stamps the deck (the shielded footman's slot)
		"hp": 400.0, "speed": 3.6, "contact_dps": 16.0, "xp": 15.0, "gold_chance": 1.0, "gold": 8,  # TUNING (not in GDD); elites always drop gold (GDD §7)
		"radius": 0.65, "centre": 1.0, "sprite": "res://assets/sprites/tide/elite_bruiser.png",  # TUNING (not in GDD), N1's sprite with a gold outline (GDD §7)
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		"elite": true, "act": "black_tide",
		# The Stamp: within 7 m it stops for 1 s, then a ring runs out 14 m along the ground: jump it.
		"slam": {"range": 7.0, "windup": 1.0, "speed": 11.0, "max_radius": 14.0, "width": 1.0, "damage": 12.0, "jump_clear": 0.5, "cooldown": 7.0},  # TUNING (not in GDD)
	},
	{
		"id": "elite_runner", "name": "Powder Hauler",  # GDD §7 elite: a fast runner with the "splitting" modifier (the splitting purifier's slot)
		"hp": 140.0, "speed": 6.8, "contact_dps": 12.0, "xp": 12.0, "gold_chance": 1.0, "gold": 6,  # TUNING (not in GDD); elites always drop gold (GDD §7)
		"radius": 0.5, "centre": 0.75, "sprite": "res://assets/sprites/tide/elite_runner.png",  # TUNING (not in GDD), N1's Powder Runner with a gold outline (GDD §7)
		"behaviour": "res://scripts/sim/enemies/covenant_kit.gd",
		"elite": true, "act": "black_tide",
		# Killed, it spills four Powder Runners, each with its own lit-on-contact keg: kill it far from you, or run.
		"split": {"kind": "powder_runner", "count": 4},  # TUNING (not in GDD)
	},
]
