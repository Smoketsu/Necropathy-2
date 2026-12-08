"""The model batch of Dec 2026 (GDD §15.0 "Models for the rest of the Act I roster"): one row per unit made through
Tripo (concept image -> one generation -> reduce -> free self-rig).  Plain data, read by make_concept.py, batch_run.py and
self_rig.py's callers; no bpy here.

Row keys (every unit):
  sprite   N1 pixel sprite stem in assets/sprites/ (the look reference sent with the concept request)
  desc     plain character description inserted in the concept prompt (no names, nothing personal)
  height   total height of the mesh in metres, held items and halo included (HEIGHT_M of the reduction)
  tris     triangle target of the reduction (crowd units ~1,500, bosses and big ones more)
  tex      longest texture side in px
  donor    rigged donor model the skeleton and walk come from (file stem in assets/models)
  kind     "enemy" (a baked crowd or a skinned boss in ModelData.ENEMY_MODELS) or "summon" (a ghost, GHOST_MODELS)
"""

# Style words appended to every description: the same look as the five existing concepts.
STYLE: str = ("Hand-painted full-body character concept art, clean smooth painted shading and muted realistic colours, the same style "
              "as the other reference image. The character stands upright in a relaxed A-pose facing the viewer straight on, arms held "
              "slightly away from the body, feet apart and flat on the ground, the whole figure from head to toe visible with a "
              "margin. Plain pure white background, no text, no ground shadow, nothing else in the picture. Keep the costume, colours "
              "and held items of the pixel-art reference image. The other reference image shows the painting style only: do not copy its clothing, armour, shield or objects. Any clothing is modest: high neckline, long closed skirts with no slits.")

UNITS: dict = {
    "purifier": {"sprite": "purifier", "height": 1.75, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "a hooded fire-purifier of a crusader order: a deep crimson pointed hood over a grey iron half-mask, a long cream-white robe with a brown leather belt, brown boots, a short crimson shoulder cape, one hand holding a burning torch low out to the side, the other hand open"},
    "crossbowman": {"sprite": "crossbowman", "height": 1.8, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "a crusader crossbowman: a cream-white hood and tunic with a crimson sash, brown leather bracers and boots, a quiver at the belt, holding a heavy crossbow low in one hand pointing forward"},
    "templar": {"sprite": "templar", "height": 2.6, "tris": 1700, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "a Templar knight: steel plate armour and a closed great-helm, a white surcoat with a red cross, a long crimson cape, holding a tall spear upright in one hand (the spear tip rises far above his head), the other hand open"},
    "zealot": {"sprite": "zealot", "height": 1.8, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "a female crusader battle-sister, fully clothed in a long crimson and white battle dress with gold trim, a white veil over her hair, long gloves and boots, an exaggerated hourglass figure, a long barbed whip hanging from one hand"},
    "acolyte": {"sprite": "acolyte", "height": 1.7, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "a bald crusader acolyte priest in a long cream robe with a wide crimson stole and a gold star emblem, a rope belt, brown boots, one hand holding a gold censer on a short chain low at his side, the other hand open"},
    "shieldbearer": {"sprite": "shieldbearer", "height": 2.0, "tris": 1700, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "a heavy crusader shieldbearer in grey plate armour and a steel helm with a visor slit, a crimson tabard, holding a very tall kite shield (red with a white cross) in front of his body with one arm, a short sword at his hip"},
    "banner_bearer": {"sprite": "banner_bearer", "height": 3.0, "tris": 1700, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "a crusader banner bearer: a small soldier in a grey open helm, grey mail and a white tabard with a red cross, holding a very tall wooden pole upright (the pole rises far above his head) carrying a crimson and gold banner with a gold cross emblem"},
    "radiant_inquisitor": {"sprite": "radiant_inquisitor", "height": 2.3, "tris": 1700, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "a radiant inquisitor: a faceless white hood with a gold sun-halo of rays fixed behind the head, a long cream and crimson robe with gold trim, one hand holding a gold lantern at shoulder height, the other hand open"},
    "inquisitor": {"sprite": "inquisitor", "height": 2.2, "tris": 1700, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "the grand executioner-inquisitor: a faceless white hood with a gold sun-halo of rays fixed behind the head, long flowing white and gold robes with wide trumpet sleeves, both arms held out and open"},
    "censer_angel": {"sprite": "censer_angel", "height": 1.8, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "enemy",
        "desc": "a ghostly angel: a pale blue and white translucent-looking robed figure with long swirling ribbon sleeves, a pale face, small feathered wings folded close behind the back (not wider than the shoulders), the robe hem trailing, arms slightly out"},
    "cathedral_guardian": {"sprite": "cathedral_guardian", "height": 3.8, "tris": 3500, "tex": 512, "donor": "sir_alaric_rigged", "kind": "enemy",
        "desc": "a colossal cathedral guardian golem: a hulking humanoid of pale weathered stone blocks bound with gold bands, a round gold rose-window disc set in the chest, gold spikes like a crown on the head and shoulders, huge fists, thick legs"},
    "vael": {"sprite": "vael", "height": 3.0, "tris": 4500, "tex": 512, "donor": "sir_alaric_rigged", "kind": "enemy",
        "desc": "the Crimson Bulwark, a towering crusader marshal in crimson and gold full plate armour, a tall red plume on a closed great-helm, a huge crimson and gold sunburst kite shield on the left arm, a broadsword with a faintly glowing orange blade in the right hand"},
    "seraphine": {"sprite": "seraphine", "height": 3.4, "tris": 4500, "tex": 512, "donor": "sir_alaric_rigged", "kind": "enemy",
        "desc": "the Grand Inquisitor, a tall woman fully clothed in a long white and crimson gown with gold trim, an exaggerated hourglass figure, a gold sun halo above her head, large white feathered wings half-open close behind her back, holding a tall golden staff topped with a sunburst in one hand"},
    "archer": {"sprite": "archer", "height": 1.6, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a skeleton archer in a mossy green hooded cloak, bare bones visible at the face and hands, a quiver of arrows on the back, holding a wooden longbow low in the left hand"},
    "mage": {"sprite": "mage", "height": 1.9, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a skeleton mage in a tattered blue hooded robe, bony hands, holding a tall wooden staff topped with a glowing blue orb in one hand (the staff rises above the head)"},
    "mender": {"sprite": "mender", "height": 1.7, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a skeleton priest in a green hood and long green robe, a thin gold halo ring fixed above the hooded skull, holding a small censer on a short chain low at his side"},
    "rogue": {"sprite": "rogue", "height": 1.6, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a lean skeleton rogue in a dark grey-blue tattered hooded cloak, bony body, holding a curved dagger low in one hand"},
    "abomination": {"sprite": "abomination", "height": 3.0, "tris": 2500, "tex": 512, "donor": "sir_alaric_rigged", "kind": "summon",
        "desc": "a hulking mossy-green corpse abomination: a huge stitched-flesh brute with pale bone spikes growing from its back and shoulders, enormous fists, thick arms and legs, standing upright"},
    "gargoyle": {"sprite": "gargoyle", "height": 2.0, "tris": 2000, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a bare grey stone gargoyle monster with no armour, no clothes and no shield, standing upright on two legs, a horned head, clawed hands, a tail, large bat-like stone wings half-spread behind the back"},
    "frost_wraith": {"sprite": "frost_wraith", "height": 1.8, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a hooded frost wraith: a tall figure of icy pale-blue mist and tattered hooded robes, glowing pale eyes, ragged sleeves, the robe trailing to the ground with no visible feet, ice shards"},
    "banshee": {"sprite": "banshee", "height": 1.8, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a wailing banshee: a pale grey-blue spectral woman fully clothed in a tattered flowing gown that trails on the ground, long wild grey hair, a mouth open in a scream, arms reaching out, an exaggerated hourglass figure"},
    "spawn_of_the_deep": {"sprite": "spawn_of_the_deep", "height": 2.2, "tris": 2000, "tex": 256, "donor": "footman_rigged", "kind": "summon", "rigid": True,
        "desc": "a squat sea monster: a barnacle-crusted bone and stone dome body with one glowing green eye, a ring of thick green tentacles around its base, sitting low on the ground, no shield and no armour"},
    "powder_wraith": {"sprite": "powder_wraith", "height": 1.6, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a skeleton pirate in a red bandana and a ragged brown coat with a red sash, tall boots, carrying a small powder keg with a lit fuse under one arm"},
    "bound_succubus": {"sprite": "bound_succubus", "height": 1.9, "tris": 1500, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a bound demoness spirit, fully clothed in a tattered black and violet gown, dark leathery bat wings folded behind her, glowing green eyes, iron shackles with short broken chains on both wrists, an exaggerated hourglass figure"},
    "bone_colossus": {"sprite": "bone_colossus", "height": 3.4, "tris": 2500, "tex": 512, "donor": "sir_alaric_rigged", "kind": "summon",
        "desc": "a towering bone colossus: a huge skeletal brute with green moss and bone armour plates, a huge bone club in one hand, horns and bone spikes on the head and shoulders, thick arms and legs, standing upright"},
    "leviathan": {"sprite": "leviathan", "height": 2.6, "tris": 2000, "tex": 256, "donor": "footman_rigged", "kind": "summon", "rigid": True,
        "desc": "a leviathan: a huge bone-armoured sea beast with a spiked bone-plate carapace and a ring of thick blue-green tentacles around its base, glowing green eyes, sitting low on the ground"},
    "cathedral_horror": {"sprite": "cathedral_horror", "height": 2.3, "tris": 2000, "tex": 256, "donor": "footman_rigged", "kind": "summon",
        "desc": "a cathedral horror: a grey stone gargoyle fused with pale bone, glowing green cracks, big bat-like wings half-spread behind it, claws, standing upright on two legs, feet on the ground, no base or pedestal"},
}
