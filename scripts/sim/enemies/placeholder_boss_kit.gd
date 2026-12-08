## PlaceholderBossKit: TEMPORARY. Act II's three bosses (Captain Crow, Admiral Marrec, Captain Vandermere;
## EnemyData rows "crow", "marrec", "vandermere", named by the Act II stage rows' "boss") fight with Sir Alaric's
## kit (AlaricKit: the charge and slam of their own rows, the Call to Arms, his melee and Wrath) until their own
## kits land, so the whole act plays end to end (GDD §15.0 "Acts: Act II, the Black Tide"). The bosses agent
## points each row's "behaviour" at the boss's own BossKit and deletes this file once none uses it.
class_name PlaceholderBossKit
extends AlaricKit
