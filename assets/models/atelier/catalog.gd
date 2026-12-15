## View-only atelier catalog. Loading is lazy so a roster lookup imports only the selected character.
extends RefCounted

## Summon class ID to evolution ID, matching WeaponData. Both forms have their own mesh.
const EVOLUTIONS: Dictionary = {
	"skeleton_warrior": "death_knight",
	"skeleton_archer": "gravebow",
	"skeleton_mage": "lich",
	"grave_mender": "profane_bishop",
	"bone_hounds": "hellhound",
	"grave_rogue": "shadow_reaper",
	"corpse_abomination": "bone_colossus",
	"crypt_gargoyle": "cathedral_horror",
	"frost_wraith": "winter_revenant",
	"banshee": "keening_lady",
	"spawn_of_the_deep": "leviathan",
	"powder_wraith": "magazine_lord",
	"bound_succubus": "lilim_matriarch",
}

## Comparison pages, in order. Each row contains one or two model IDs.
const PAGES: Array = [
	["skeleton_warrior", "death_knight"],
	["skeleton_archer", "gravebow"],
	["skeleton_mage", "lich"],
	["grave_mender", "profane_bishop"],
	["bone_hounds", "hellhound"],
	["grave_rogue", "shadow_reaper"],
	["corpse_abomination", "bone_colossus"],
	["crypt_gargoyle", "cathedral_horror"],
	["frost_wraith", "winter_revenant"],
	["banshee", "keening_lady"],
	["spawn_of_the_deep", "leviathan"],
	["powder_wraith", "magazine_lord"],
	["bound_succubus", "lilim_matriarch"],
	["crypt_warder"],
	["gravecaller", "wither_witch"],
	["bone_oracle", "houndmaster"],
	["crimson_footman", "templar_knight"],
	["purifier"],
]

## Each path points to a rigged GLB with embedded textures, authored facing +Z.
const PATHS: Dictionary = {
	"skeleton_warrior": "res://assets/models/atelier/summons/skeleton_warrior.glb",
	"death_knight": "res://assets/models/atelier/summons/death_knight.glb",
	"skeleton_archer": "res://assets/models/atelier/summons/skeleton_archer.glb",
	"gravebow": "res://assets/models/atelier/summons/gravebow.glb",
	"skeleton_mage": "res://assets/models/atelier/summons/skeleton_mage.glb",
	"lich": "res://assets/models/atelier/summons/lich.glb",
	"grave_mender": "res://assets/models/atelier/summons/grave_mender.glb",
	"profane_bishop": "res://assets/models/atelier/summons/profane_bishop.glb",
	"bone_hounds": "res://assets/models/atelier/summons/bone_hounds.glb",
	"hellhound": "res://assets/models/atelier/summons/hellhound.glb",
	"grave_rogue": "res://assets/models/atelier/summons/grave_rogue.glb",
	"shadow_reaper": "res://assets/models/atelier/summons/shadow_reaper.glb",
	"corpse_abomination": "res://assets/models/atelier/summons/corpse_abomination.glb",
	"bone_colossus": "res://assets/models/atelier/summons/bone_colossus.glb",
	"crypt_gargoyle": "res://assets/models/atelier/summons/crypt_gargoyle.glb",
	"cathedral_horror": "res://assets/models/atelier/summons/cathedral_horror.glb",
	"frost_wraith": "res://assets/models/atelier/summons/frost_wraith.glb",
	"winter_revenant": "res://assets/models/atelier/summons/winter_revenant.glb",
	"banshee": "res://assets/models/atelier/summons/banshee.glb",
	"keening_lady": "res://assets/models/atelier/summons/keening_lady.glb",
	"spawn_of_the_deep": "res://assets/models/atelier/summons/spawn_of_the_deep.glb",
	"leviathan": "res://assets/models/atelier/summons/leviathan.glb",
	"powder_wraith": "res://assets/models/atelier/summons/powder_wraith.glb",
	"magazine_lord": "res://assets/models/atelier/summons/magazine_lord.glb",
	"bound_succubus": "res://assets/models/atelier/summons/bound_succubus.glb",
	"lilim_matriarch": "res://assets/models/atelier/summons/lilim_matriarch.glb",
	"crypt_warder": "res://assets/models/atelier/summons/crypt_warder.glb",
	"gravecaller": "res://assets/models/atelier/heroes/gravecaller.glb",
	"wither_witch": "res://assets/models/atelier/heroes/wither_witch.glb",
	"bone_oracle": "res://assets/models/atelier/heroes/bone_oracle.glb",
	"houndmaster": "res://assets/models/atelier/heroes/houndmaster.glb",
	"crimson_footman": "res://assets/models/atelier/covenant/crimson_footman.glb",
	"templar_knight": "res://assets/models/atelier/covenant/templar_knight.glb",
	"purifier": "res://assets/models/atelier/covenant/purifier.glb",
}


## Return a fresh instance, or null for an unknown ID. The caller owns the node.
static func make(id: String, evolved: bool = false) -> Node3D:
	var key: String = EVOLUTIONS.get(id, id) if evolved else id
	if not PATHS.has(key):
		return null
	var source: PackedScene = load(PATHS[key]) as PackedScene
	return source.instantiate() as Node3D if source != null else null
