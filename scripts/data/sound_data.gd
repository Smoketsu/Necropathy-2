## SoundData: the game's sound and music numbers (GDD §12, §15.0 "Sound"): the sample table (files,
## takes, volume, pitch, per-sound cooldown and voice cap, priority), which sound each fight event
## and each view-detected moment plays, the music tracks and their ducking, and the two generated
## movement loops (wind with speed, the slide's scrape). Samples are N1's (built from Kenney's CC0
## packs, see the README). Read only by the view's Sfx; the simulation never sees any of it. Data
## only, no logic.
class_name SoundData
extends RefCounted

## Folder of the sound effect samples (<file>.ogg, then <file>_2.ogg, ... for more takes).
const SFX_DIR: String = "res://assets/audio/sfx/"  # TUNING (not in GDD)
## Folder of the songs.
const MUSIC_DIR: String = "res://assets/audio/music/"  # TUNING (not in GDD)

## Bus names, created by Sfx with AudioServer.set_bus_count() (never add_bus(): on Godot 4.3's
## Web player add_bus() inserts before Master and mutes everything, N1's lesson).
const BUS_MUSIC: StringName = &"Music"  # TUNING (not in GDD)
## See BUS_MUSIC.
const BUS_SFX: StringName = &"SFX"  # TUNING (not in GDD)

## Pooled one-shot players (the global voice cap), voices.
const MAX_VOICES: int = 24  # TUNING (not in GDD), N1's value
## Positional sounds farther than this from the necromancer are not played, m.
const CULL_DISTANCE: float = 60.0  # TUNING (not in GDD)
## Volume taken off a positional sound at CULL_DISTANCE (linear in distance), dB.
const DISTANCE_ATTEN_DB: float = 14.0  # TUNING (not in GDD)

## The sample table: sound id -> {
##   file      String  base file name in SFX_DIR (several ids may share one file),
##   takes     int     number of takes (file, file_2, ...; one is picked at random), 1..4,
##   db        float   volume, dB (0 = the file's level),
##   pitch     float   base pitch scale, 0.5..2,
##   var       float   random pitch spread, ± share of the pitch, 0..0.2 (view-only randomness),
##   gap       int     least time between two starts of this sound, ms (per-sound cooldown),
##   voices    int     most voices of this sound at once (a new one steals its oldest), 1..8,
##   prio      int     priority when the global pool is full (higher steals lower), 0..3 }.
const SOUNDS: Dictionary = {  # TUNING (not in GDD), all rows
	# Spells and summons (from FxEvents and the ghosts' slashes).
	"bolt_cast": {"file": "bolt_cast", "takes": 3, "db": -14.0, "pitch": 1.0, "var": 0.06, "gap": 60, "voices": 2, "prio": 1},
	"spear_cast": {"file": "spear_cast", "takes": 2, "db": -11.0, "pitch": 1.0, "var": 0.05, "gap": 80, "voices": 2, "prio": 1},
	"bolt_hit": {"file": "bolt_hit", "takes": 3, "db": -16.0, "pitch": 1.0, "var": 0.08, "gap": 45, "voices": 3, "prio": 0},
	"spear_hit": {"file": "spear_hit", "takes": 3, "db": -15.0, "pitch": 1.0, "var": 0.08, "gap": 45, "voices": 3, "prio": 0},
	"orb_hit": {"file": "orb_hit", "takes": 3, "db": -15.0, "pitch": 1.0, "var": 0.08, "gap": 60, "voices": 2, "prio": 0},
	"enemy_hit": {"file": "enemy_hit", "takes": 4, "db": -17.0, "pitch": 1.0, "var": 0.1, "gap": 35, "voices": 3, "prio": 0},
	"enemy_death": {"file": "enemy_death", "takes": 4, "db": -13.0, "pitch": 1.0, "var": 0.12, "gap": 40, "voices": 4, "prio": 0},
	"blast": {"file": "shadow_blast", "takes": 1, "db": -9.0, "pitch": 1.0, "var": 0.06, "gap": 90, "voices": 2, "prio": 2},
	"orb_burst": {"file": "orb_block", "takes": 1, "db": -11.0, "pitch": 1.0, "var": 0.06, "gap": 90, "voices": 2, "prio": 1},
	"hound_bite": {"file": "abom_stomp", "takes": 2, "db": -14.0, "pitch": 1.3, "var": 0.08, "gap": 70, "voices": 2, "prio": 1},
	"chain_arc": {"file": "siphon_hit", "takes": 2, "db": -14.0, "pitch": 1.2, "var": 0.1, "gap": 50, "voices": 3, "prio": 1},
	"slash": {"file": "warrior_bash", "takes": 2, "db": -15.0, "pitch": 1.1, "var": 0.1, "gap": 70, "voices": 2, "prio": 0},
	"arrow": {"file": "frost_bolt", "takes": 2, "db": -16.0, "pitch": 1.25, "var": 0.08, "gap": 70, "voices": 2, "prio": 0},
	"shroud": {"file": "death_nova", "takes": 1, "db": -10.0, "pitch": 1.2, "var": 0.05, "gap": 200, "voices": 1, "prio": 2},
	"blast_misc": {"file": "corpse_burst", "takes": 2, "db": -13.0, "pitch": 1.0, "var": 0.08, "gap": 90, "voices": 2, "prio": 1},
	# The M2 spells (GDD §15.0 "Six more spells"): existing samples, new rows.
	"sword_swing": {"file": "warrior_bash", "takes": 2, "db": -9.0, "pitch": 0.7, "var": 0.06, "gap": 200, "voices": 1, "prio": 2},
	"ray_cast": {"file": "priest_ward", "takes": 1, "db": -11.0, "pitch": 1.5, "var": 0.04, "gap": 300, "voices": 1, "prio": 1},
	"meteor_mark": {"file": "boss_telegraph", "takes": 1, "db": -16.0, "pitch": 1.5, "var": 0.05, "gap": 250, "voices": 1, "prio": 1},
	"meteor_impact": {"file": "boss_impact", "takes": 1, "db": -9.0, "pitch": 1.15, "var": 0.08, "gap": 90, "voices": 3, "prio": 2},
	"plague_cast": {"file": "corpse_burst", "takes": 2, "db": -14.0, "pitch": 0.6, "var": 0.06, "gap": 300, "voices": 1, "prio": 1},
	"wither_pulse": {"file": "death_nova", "takes": 1, "db": -26.0, "pitch": 0.55, "var": 0.03, "gap": 900, "voices": 1, "prio": 0},
	"siphon_drain": {"file": "siphon_hit", "takes": 2, "db": -20.0, "pitch": 0.8, "var": 0.06, "gap": 450, "voices": 1, "prio": 0},
	"rapture_burst": {"file": "death_nova", "takes": 1, "db": -12.0, "pitch": 1.5, "var": 0.06, "gap": 150, "voices": 2, "prio": 1},
	# The last six spells (GDD §15.0 "The last six spells"), from the existing samples.
	"corpse_burst": {"file": "corpse_burst", "takes": 2, "db": -10.0, "pitch": 0.9, "var": 0.1, "gap": 70, "voices": 3, "prio": 1},
	"wave_roll": {"file": "rogue_dash", "takes": 2, "db": -9.0, "pitch": 0.5, "var": 0.05, "gap": 250, "voices": 1, "prio": 1},
	"mine_drop": {"file": "ui_hover", "takes": 1, "db": -22.0, "pitch": 0.7, "var": 0.08, "gap": 150, "voices": 1, "prio": 0},
	"mine_burst": {"file": "abom_stomp", "takes": 2, "db": -10.0, "pitch": 1.2, "var": 0.1, "gap": 60, "voices": 3, "prio": 1},
	"wheel_roll": {"file": "boss_telegraph", "takes": 1, "db": -15.0, "pitch": 1.8, "var": 0.05, "gap": 250, "voices": 1, "prio": 1},
	"wheel_out": {"file": "orb_block", "takes": 1, "db": -13.0, "pitch": 0.7, "var": 0.06, "gap": 120, "voices": 2, "prio": 1},
	"wall_rise": {"file": "warrior_bash", "takes": 2, "db": -9.0, "pitch": 0.5, "var": 0.05, "gap": 300, "voices": 1, "prio": 2},
	"wall_fall": {"file": "corpse_burst", "takes": 2, "db": -10.0, "pitch": 0.6, "var": 0.06, "gap": 120, "voices": 2, "prio": 1},
	"fist_punch": {"file": "abom_stomp", "takes": 2, "db": -7.0, "pitch": 1.0, "var": 0.05, "gap": 200, "voices": 1, "prio": 2},
	"fist_land": {"file": "boss_impact", "takes": 1, "db": -10.0, "pitch": 1.3, "var": 0.08, "gap": 120, "voices": 2, "prio": 1},
	# The later summon classes (GDD §15.0 "Five more summon classes"), from the existing samples.
	"mage_lob": {"file": "bolt_cast", "takes": 3, "db": -15.0, "pitch": 0.7, "var": 0.06, "gap": 90, "voices": 2, "prio": 0},
	"mage_burst": {"file": "corpse_burst", "takes": 2, "db": -11.0, "pitch": 0.85, "var": 0.08, "gap": 90, "voices": 2, "prio": 1},
	"stomp": {"file": "abom_stomp", "takes": 2, "db": -8.0, "pitch": 0.75, "var": 0.06, "gap": 120, "voices": 2, "prio": 2},
	"rogue_dash": {"file": "rogue_dash", "takes": 2, "db": -14.0, "pitch": 1.35, "var": 0.08, "gap": 70, "voices": 2, "prio": 0},
	"dive": {"file": "rogue_dash", "takes": 2, "db": -13.0, "pitch": 0.6, "var": 0.05, "gap": 120, "voices": 2, "prio": 1},
	"dive_land": {"file": "warrior_bash", "takes": 2, "db": -10.0, "pitch": 0.7, "var": 0.06, "gap": 100, "voices": 2, "prio": 1},
	"freeze": {"file": "frost_bolt", "takes": 2, "db": -10.0, "pitch": 0.6, "var": 0.05, "gap": 120, "voices": 2, "prio": 1},
	"wail": {"file": "death_nova", "takes": 1, "db": -12.0, "pitch": 1.7, "var": 0.06, "gap": 200, "voices": 2, "prio": 1},
	"grab": {"file": "abom_stomp", "takes": 2, "db": -11.0, "pitch": 0.55, "var": 0.06, "gap": 150, "voices": 2, "prio": 1},
	"powder_burst": {"file": "boss_impact", "takes": 1, "db": -8.0, "pitch": 1.3, "var": 0.08, "gap": 120, "voices": 2, "prio": 2},
	"powder_fly": {"file": "rogue_dash", "takes": 2, "db": -15.0, "pitch": 0.8, "var": 0.06, "gap": 150, "voices": 2, "prio": 1},
	"charm": {"file": "siphon_hit", "takes": 2, "db": -12.0, "pitch": 1.5, "var": 0.06, "gap": 200, "voices": 2, "prio": 1},
	"mend": {"file": "priest_ward", "takes": 1, "db": -14.0, "pitch": 1.3, "var": 0.04, "gap": 300, "voices": 1, "prio": 1},
	"shatter": {"file": "orb_block", "takes": 1, "db": -12.0, "pitch": 1.6, "var": 0.1, "gap": 60, "voices": 3, "prio": 1},
	# Enemies.
	"holy_ground": {"file": "priest_ward", "takes": 1, "db": -12.0, "pitch": 1.0, "var": 0.05, "gap": 250, "voices": 2, "prio": 1},
	"banner": {"file": "boss_impact", "takes": 1, "db": -14.0, "pitch": 1.3, "var": 0.05, "gap": 300, "voices": 1, "prio": 1},
	"curse": {"file": "death_nova", "takes": 1, "db": -6.0, "pitch": 0.7, "var": 0.0, "gap": 300, "voices": 1, "prio": 3},
	"jar_break": {"file": "corpse_burst", "takes": 2, "db": -9.0, "pitch": 1.7, "var": 0.1, "gap": 60, "voices": 2, "prio": 2},
	"volley_land": {"file": "frost_bolt", "takes": 2, "db": -9.0, "pitch": 0.7, "var": 0.08, "gap": 120, "voices": 2, "prio": 2},  # TUNING (not in GDD): Marshal Vael's arrows
	"judgment": {"file": "boss_impact", "takes": 1, "db": -5.0, "pitch": 0.9, "var": 0.03, "gap": 400, "voices": 1, "prio": 3},  # TUNING (not in GDD)
	"beam": {"file": "priest_ward", "takes": 1, "db": -8.0, "pitch": 0.8, "var": 0.05, "gap": 200, "voices": 2, "prio": 2},  # TUNING (not in GDD)
	"blink": {"file": "death_nova", "takes": 1, "db": -8.0, "pitch": 1.4, "var": 0.05, "gap": 300, "voices": 1, "prio": 2},  # TUNING (not in GDD)
	"telegraph": {"file": "boss_telegraph", "takes": 1, "db": -10.0, "pitch": 1.0, "var": 0.05, "gap": 250, "voices": 2, "prio": 2},
	"boss_arrive": {"file": "boss_arrive", "takes": 1, "db": -4.0, "pitch": 1.0, "var": 0.0, "gap": 1000, "voices": 1, "prio": 3},
	"reckoning": {"file": "reckoning", "takes": 1, "db": -4.0, "pitch": 1.0, "var": 0.0, "gap": 1000, "voices": 1, "prio": 3},
	# The necromancer.
	"hop": {"file": "rogue_dash", "takes": 2, "db": -20.0, "pitch": 1.6, "var": 0.06, "gap": 90, "voices": 1, "prio": 1},
	"land": {"file": "abom_stomp", "takes": 2, "db": -13.0, "pitch": 0.9, "var": 0.06, "gap": 200, "voices": 1, "prio": 1},
	"grave_step": {"file": "rogue_dash", "takes": 2, "db": -8.0, "pitch": 0.85, "var": 0.05, "gap": 150, "voices": 1, "prio": 2},
	"hurt": {"file": "player_hurt", "takes": 2, "db": -8.0, "pitch": 1.0, "var": 0.06, "gap": 300, "voices": 1, "prio": 3},
	"death": {"file": "player_death", "takes": 1, "db": -4.0, "pitch": 1.0, "var": 0.0, "gap": 1000, "voices": 1, "prio": 3},
	"victory": {"file": "ult_decree", "takes": 1, "db": -5.0, "pitch": 1.0, "var": 0.0, "gap": 1000, "voices": 1, "prio": 3},
	"crystal": {"file": "xp_pickup", "takes": 3, "db": -17.0, "pitch": 1.0, "var": 0.1, "gap": 45, "voices": 3, "prio": 1},
	"gold": {"file": "xp_pickup", "takes": 3, "db": -14.0, "pitch": 0.75, "var": 0.05, "gap": 80, "voices": 2, "prio": 1},
	"level_up": {"file": "level_up", "takes": 1, "db": -6.0, "pitch": 1.0, "var": 0.0, "gap": 500, "voices": 1, "prio": 3},
	"altar": {"file": "boss_telegraph", "takes": 1, "db": -8.0, "pitch": 0.8, "var": 0.0, "gap": 400, "voices": 1, "prio": 3},
	"evolve": {"file": "ult_decree", "takes": 1, "db": -6.0, "pitch": 1.25, "var": 0.0, "gap": 500, "voices": 1, "prio": 3},
	"altar_fail": {"file": "player_death", "takes": 1, "db": -9.0, "pitch": 0.7, "var": 0.0, "gap": 500, "voices": 1, "prio": 3},
	"soul_bell": {"file": "ult_decree", "takes": 1, "db": -4.0, "pitch": 0.6, "var": 0.0, "gap": 600, "voices": 1, "prio": 3},  # TUNING (not in GDD), added Dec 7, 2026
	"cairn": {"file": "boss_telegraph", "takes": 1, "db": -7.0, "pitch": 0.65, "var": 0.0, "gap": 400, "voices": 1, "prio": 3},  # TUNING (not in GDD), added Dec 7, 2026
	"ferry": {"file": "chest_open", "takes": 1, "db": -8.0, "pitch": 0.8, "var": 0.0, "gap": 300, "voices": 1, "prio": 3},  # TUNING (not in GDD), added Dec 7, 2026
	"unlock": {"file": "chest_open", "takes": 1, "db": -6.0, "pitch": 1.0, "var": 0.0, "gap": 500, "voices": 1, "prio": 3},
	# UI (every Button and Slider gets these by itself).
	"card_pick": {"file": "card_select", "takes": 1, "db": -6.0, "pitch": 1.0, "var": 0.0, "gap": 100, "voices": 1, "prio": 3},
	"ui_hover": {"file": "ui_hover", "takes": 1, "db": -12.0, "pitch": 1.0, "var": 0.03, "gap": 40, "voices": 1, "prio": 2},
	"ui_slider": {"file": "ui_hover", "takes": 1, "db": -14.0, "pitch": 1.3, "var": 0.0, "gap": 60, "voices": 1, "prio": 2},
	"ui_confirm": {"file": "ui_confirm", "takes": 1, "db": -8.0, "pitch": 1.0, "var": 0.0, "gap": 60, "voices": 1, "prio": 3},
	"ui_back": {"file": "ui_back", "takes": 1, "db": -8.0, "pitch": 1.0, "var": 0.0, "gap": 60, "voices": 1, "prio": 3},
	"panel_open": {"file": "panel_open", "takes": 1, "db": -10.0, "pitch": 1.0, "var": 0.0, "gap": 150, "voices": 1, "prio": 2},
	"panel_close": {"file": "panel_close", "takes": 1, "db": -10.0, "pitch": 1.0, "var": 0.0, "gap": 150, "voices": 1, "prio": 2},
}

## A spell's cast (FxEvents CAST) by weapon id -> sound id; others play CAST_DEFAULT.
const CAST_SOUNDS: Dictionary = {"bone_spear": "spear_cast", "flaming_sword": "sword_swing", "death_ray": "ray_cast", "meteor_call": "meteor_mark", "plague_cloud": "plague_cast", "wither": "wither_pulse", "soul_siphon": "siphon_drain", "corpse_explosion": "", "undertow": "wave_roll", "bone_mines": "mine_drop", "wheel_of_eyes": "wheel_roll", "bone_wall": "wall_rise", "heros_fist": "fist_punch"}  # TUNING (not in GDD)
## See CAST_SOUNDS.
const CAST_DEFAULT: String = "bolt_cast"  # TUNING (not in GDD)
## A hit (FxEvents HIT) by weapon id -> sound id; others play HIT_DEFAULT.
const HIT_SOUNDS: Dictionary = {"shadow_bolt": "bolt_hit", "bone_spear": "spear_hit", "orb_shield": "orb_hit"}  # TUNING (not in GDD)
## See HIT_SOUNDS.
const HIT_DEFAULT: String = "enemy_hit"  # TUNING (not in GDD)
## A blast (FxEvents BLAST) by source id -> sound id; others play BLAST_DEFAULT.
const BLAST_SOUNDS: Dictionary = {  # TUNING (not in GDD)
	"shadow_blast": "blast", "bone_hounds": "hound_bite", "orb_shield": "orb_burst",
	"relic_step_shroud": "shroud", "holy_ground": "holy_ground", "banner_bearer": "banner",
	"curse_skull": "curse", "coin_jar": "jar_break", "evo_altar": "altar",
	"vael_volley": "volley_land", "vael_phalanx": "banner", "vael_rally": "banner",
	"seraphine_beam": "beam", "seraphine_judgment": "judgment", "seraphine_blink": "blink",
	"meteor_call": "meteor_impact", "soul_siphon": "rapture_burst",
	"skeleton_mage": "mage_burst", "corpse_abomination": "stomp", "crypt_gargoyle": "dive_land",
	"frost_wraith": "freeze", "frost_wraith_shatter": "shatter",
	"soul_bell": "soul_bell", "challenge_cairn": "cairn", "ferryman": "ferry", "relic_gravel_heel": "stomp", "relic_drummers_femur": "shroud",
	"banshee": "wail", "spawn_of_the_deep": "grab", "powder_wraith": "powder_burst", "bound_succubus": "charm", "grave_mender": "mend",
	"corpse_explosion": "corpse_burst", "bone_mines": "mine_burst", "wheel_of_eyes": "wheel_out", "bone_wall": "wall_fall", "heros_fist": "fist_land",
	"crow_leap": "stomp", "crow_barrel": "powder_burst", "crow_fire": "meteor_impact",
	"marrec_broadside": "meteor_impact", "marrec_mortar": "blast", "marrec_chain": "chain_arc",
	"vandermere_heave": "wave_roll", "vandermere_anchor": "stomp",
}
## See BLAST_SOUNDS.
const BLAST_DEFAULT: String = "blast_misc"  # TUNING (not in GDD)
## A ghost's recorded attack (GhostHost.slash_tick) by weapon id -> sound id; others play "slash" (a class with a
## slash arc) or "arrow".
const GHOST_SOUNDS: Dictionary = {"skeleton_mage": "mage_lob", "frost_wraith": "", "banshee": "", "spawn_of_the_deep": "", "bound_succubus": "", "grave_mender": ""}  # TUNING (not in GDD): the wraith's freeze is heard from its BLAST
## A ghost leaving its post (GhostHost.pounce_tick) by weapon id -> sound id; others are silent (the hounds' bite is their sound).
const GHOST_LEAP_SOUNDS: Dictionary = {"grave_rogue": "rogue_dash", "crypt_gargoyle": "dive", "powder_wraith": "powder_fly"}  # TUNING (not in GDD)
## A Soul Chains link (FxEvents ARC).
const ARC_SOUND: String = "chain_arc"  # TUNING (not in GDD)
## An enemy death (FxEvents DEATH).
const DEATH_SOUND: String = "enemy_death"  # TUNING (not in GDD)
## A hop counts as a hard landing (its own sound) when it falls faster than this, m/s.
const LAND_MIN_FALL: float = 9.0  # TUNING (not in GDD)
## A hop-chain pitch ladder (GDD §12): each chained hop raises the hop's pitch by this share, up to HOP_LADDER_MAX.
const HOP_LADDER_STEP: float = 0.04  # GDD §12 (the value is TUNING)
## See HOP_LADDER_STEP: the highest extra pitch share, 0..1.
const HOP_LADDER_MAX: float = 0.4  # TUNING (not in GDD)

## Real time between stopping every player and quitting, s (the audio thread frees the playbacks).
const QUIT_DRAIN: float = 0.25  # TUNING (not in GDD)

# --- Music -----------------------------------------------------------------------------

## Music track id -> {file in MUSIC_DIR, db volume, loop start s (the end of the song's intro, N1's
## SongData.LOOPS)}.
const TRACKS: Dictionary = {  # TUNING (not in GDD)
	"title": {"file": "barrow_fields.ogg", "db": -10.0, "loop": 12.63159375},  # N1's "Barrow Frost", slow (76 bpm)
	"run": {"file": "graveyard.ogg", "db": -6.0, "loop": 11.42856250},  # N1's graveyard song, "Where the Bells Rot"
	"boss": {"file": "crimson_march.ogg", "db": -6.0, "loop": 8.57143750},  # N1's "The Crimson March": Sir Alaric and the Reckoning
	"cove": {"file": "cutter.ogg", "db": -6.0, "loop": 7.50000000},  # N1's "Fog on the Cutter" (the Smuggler's Cutter), Act II stage 1
	"fleet": {"file": "galleon.ogg", "db": -6.0, "loop": 6.66665625},  # N1's "Broadside" (the Treasure Galleon), Act II stage 2
	"maelstrom": {"file": "maelstrom.ogg", "db": -6.0, "loop": 7.05881250},  # N1's "Dead Men's Oath" (the Maelstrom), Act II stage 3
}
## The run track of a stage (StageData id -> TRACKS id) where it is not "run" (Act I keeps the Graveyard's song on all three).
const STAGE_MUSIC: Dictionary = {"cove": "cove", "fleet": "fleet", "maelstrom": "maelstrom"}  # TUNING (not in GDD)
## Time for a music crossfade, s (real time).
const MUSIC_FADE: float = 1.5  # TUNING (not in GDD)
## Music level while the card screen, the debug menu or the settings show, dB (added to the track's).
const MUSIC_DUCK_DB: float = -9.0  # TUNING (not in GDD)
## Time for the duck to reach its level, s.
const DUCK_TIME: float = 0.25  # TUNING (not in GDD)

# --- Movement loops (generated in code: filtered noise, no file) ------------------------

## Sample rate of the generated loops, Hz.
const LOOP_RATE: int = 22050  # TUNING (not in GDD)
## Length of a generated loop, s (its ends crossfade for a seamless loop).
const LOOP_SECONDS: float = 2.0  # TUNING (not in GDD)
## Share of a loop crossfaded into its start, 0..0.5.
const LOOP_XFADE: float = 0.25  # TUNING (not in GDD)
## Wind: one-pole low-pass coefficient on white noise (lower = darker), 0..1.
const WIND_LOWPASS: float = 0.06  # TUNING (not in GDD)
## Wind: slow gusts, amplitude swing share (0 = steady), 0..1; GUST_HZ cycles per second (whole cycles per loop).
const WIND_GUST: float = 0.35  # TUNING (not in GDD)
## See WIND_GUST.
const WIND_GUST_HZ: float = 1.0  # TUNING (not in GDD)
## Horizontal speed where the wind starts to be heard and where it is full, m/s.
const WIND_SPEED_START: float = 6.0  # TUNING (not in GDD), about RUN_SPEED
## See WIND_SPEED_START.
const WIND_SPEED_FULL: float = 30.0  # TUNING (not in GDD)
## Wind volume at the start and at full speed, dB.
const WIND_DB_LOW: float = -34.0  # TUNING (not in GDD)
## See WIND_DB_LOW.
const WIND_DB_HIGH: float = -6.0  # TUNING (not in GDD)
## Wind pitch scale at the start and at full speed (pitching filtered noise up brightens it).
const WIND_PITCH_LOW: float = 0.6  # TUNING (not in GDD)
## See WIND_PITCH_LOW.
const WIND_PITCH_HIGH: float = 1.8  # TUNING (not in GDD)
## Extra wind volume while a Grave Step dashes, dB.
const WIND_STEP_BOOST_DB: float = 4.0  # TUNING (not in GDD)
## Slide scrape: low-pass coefficient (brighter than the wind) and grit (share of sparse crackle), 0..1.
const SLIDE_LOWPASS: float = 0.35  # TUNING (not in GDD)
## See SLIDE_LOWPASS.
const SLIDE_GRIT: float = 0.25  # TUNING (not in GDD)
## Slide volume at 0 and at WIND_SPEED_FULL horizontal speed, dB.
const SLIDE_DB_LOW: float = -26.0  # TUNING (not in GDD)
## See SLIDE_DB_LOW.
const SLIDE_DB_HIGH: float = -10.0  # TUNING (not in GDD)
## Slide pitch at 0 and at WIND_SPEED_FULL horizontal speed.
const SLIDE_PITCH_LOW: float = 0.7  # TUNING (not in GDD)
## See SLIDE_PITCH_LOW.
const SLIDE_PITCH_HIGH: float = 1.4  # TUNING (not in GDD)
## Time the loops take to follow speed changes, s (smoothing).
const LOOP_SMOOTH: float = 0.12  # TUNING (not in GDD)
## A loop quieter than this is stopped, dB.
const LOOP_SILENT_DB: float = -60.0  # TUNING (not in GDD)
