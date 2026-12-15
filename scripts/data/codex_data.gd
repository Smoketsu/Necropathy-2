## CodexData: what the Codex lists beyond the content tables it reads by itself (GDD §9 "Codex:
## fills in as runs meet things"; §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the
## Codex"). Weapons, evolutions, tomes, relics, enemy kinds and bosses come straight from their data
## tables (new content appears by itself); the points of interest have no table of their own, so they
## are listed here, each met when its run counter (Quests.counters()) is above 0. Data only, no logic.
##
## Place row keys: id (the Codex key, "poi:<id>"), name, sprite (res:// path), counter (Quests counter
## type that counts it being used), desc.
class_name CodexData
extends RefCounted

## The points of interest, in the Codex's order.
const PLACES: Array[Dictionary] = [
	{"id": "font", "name": "Soul Font", "sprite": "res://assets/sprites/objects/soul_font.png", "counter": "fonts", "desc": "Stand in it to wake it; a boost card when it fills."},  # GDD §8
	{"id": "coffin", "name": "Coffin", "sprite": "res://assets/sprites/objects/coffin.png", "counter": "coffins", "desc": "Gold for an evolution or a relic."},  # GDD §8
	{"id": "mound", "name": "Grave Mound", "sprite": "res://assets/sprites/objects/grave_mound.png", "counter": "mounds", "desc": "Run over it for a ghost."},  # GDD §8
	{"id": "altar", "name": "Evolution Altar", "sprite": "res://assets/sprites/objects/evo_altar.png", "counter": "altars_won", "desc": "Win its challenge to evolve a Ready weapon."},  # GDD §15.0
	{"id": "skull", "name": "Curse Skull", "sprite": "res://assets/sprites/objects/curse_skull.png", "counter": "skulls", "desc": "A stacking curse for more reward."},  # GDD §15.0
	{"id": "pact", "name": "Pact Altar", "sprite": preload("res://scripts/data/poi_data.gd").PACT_ICON, "counter": "pacts", "desc": "Trade a harder horde for more XP, gold and Soul Ash for the rest of this run."},  # GDD §8
	{"id": "vault", "name": "Rib Vault", "sprite": preload("res://scripts/data/poi_data.gd").RIB_ICON, "counter": "vaults", "desc": "Carry speed up the ribbed ramp and over the pit. Approach along the painted arrows."},  # GDD §8
	{"id": "jar", "name": "Coin Jar", "sprite": "res://assets/sprites/objects/coin_jar.png", "counter": "jars", "desc": "Run through it for coins."},  # GDD §15.0
	{"id": "cairn", "name": "Challenge Cairn", "sprite": "res://assets/sprites/objects/challenge_cairn.png", "counter": "cairns", "desc": "Wake its elite pack; kill it for a relic."},  # GDD §8, added Dec 7, 2026
	{"id": "bell", "name": "Soul Bell", "sprite": "res://assets/sprites/objects/soul_bell.png", "counter": "bells", "desc": "Ring it: every crystal on the map comes to you."},  # GDD §8, added Dec 7, 2026
	{"id": "ferryman", "name": "The Ferryman", "sprite": "res://assets/sprites/objects/ferryman.png", "counter": "ferry_buys", "desc": "Relics and rest for gold, once a stage."},  # GDD §8, added Dec 7, 2026
	{"id": "gate", "name": "Boss Gate", "sprite": "res://assets/sprites/objects/boss_gate.png", "counter": "boss_kills", "desc": "Opens on the stage's boss; its portal leads on."},  # GDD §8
]
