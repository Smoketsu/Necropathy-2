# Necropathy 2: Game Design Document

Status: **fourth draft** (Nov 29, 2026; the owner's first answers are in section 15.0). M0 is built and accepted; the M1 foundation is built (section 15.0).
Every number is a starting value to be tuned in the prototype, and is tagged `TUNING`.
Section 15.0, "Resolved Decisions", overrides everything else once the owner starts answering
the open questions in section 15.1.

## Pitch

**Necropathy 2** is a 3D third-person horde survivor. You are a necromancer who runs, jumps,
slides and bunny-hops across a large open map while your spells fire on their own and a host of
ghosts flies with you. You explore for shrines, coffins and grave mounds, stack a build
that gets ridiculous, break the stage boss's gate, and descend. Runs are short (about 10 minutes a
depth), loud, and meant to be broken.

Genre reference: the 3D "survivors-like" (auto-attacking roguelike with momentum movement and an
explorable map). The world, factions, classes and names are Necropathy's own.

## Table of Contents

1. Vision and Pillars
2. Core Loop
3. Player Necromancer and Controls
4. Undead Horde
5. Weapons: Spells and Summon Classes
6. Tomes, Relics, Evolutions and Synergies
7. Enemies and Bosses
8. Maps, Depths and the Run Clock
9. Progression (meta)
10. UI and HUD
11. Art Direction
12. Audio
13. Technical Architecture and Performance Budgets
14. Development Roadmap
15. Resolved Decisions and Open Questions

---

## 1. Vision and Pillars

1. **Momentum is power.** Moving well is the main skill. A player who chains slides and hops
   outruns the swarm, reaches more shrines and gets a stronger build. Standing still is the
   careless way to play.
2. **Spells and a ghost host.** This is still Necropathy. The necromancer's spells fire on their
   own and a host of ghosts fights around them. No other game in the genre has the host, so it
   is the thing to protect.
3. **One weapon per shape.** N1 has 54 spells and 31 summon classes, and many do the same thing
   with a different skin. Here each attack shape exists once (one blast, one slash, one
   lightning, ...), so every weapon is easy to tell apart at a glance.
4. **The map is the loot table.** Power is lying around the map. Every minute is a choice between
   farming the swarm for XP and running to the next shrine.
5. **Break the game.** Relics stack without a cap. A good run ends with numbers that look wrong.
   This is a deliberate change from Necropathy 1, where builds were paced to complete at 16-18
   minutes.
6. **Ten-minute decisions.** A depth is short. One more run should always feel possible.

### What carries over from Necropathy 1, and what does not

| Necropathy 1 rule | Necropathy 2 |
|---|---|
| Autonomous undead horde | **Kept**, as ghosts bound to the necromancer (section 4). |
| Undead are physical bodies that block for the player | **Dropped.** Ghosts block nothing; moving is the only defence. |
| 54 spells and 31 summon classes | **Shrunk** to one per shape: 17 spells and 13 classes (section 5). |
| Enemies always advance on the player, nobody kites | **Kept.** Ranged enemies advance while shooting. |
| The Bone Ring is the only formation | **Kept**, in 3D (section 4). |
| Evolutions come from chests, paired passive must be maxed | **Kept** (coffins; the passive is now a tome). |
| One innate passive per playable character, no exclusive cards | **Kept.** |
| Soul Ash kept on death; Profane Pact trades difficulty for reward | **Kept** (Pact Altars on the map). |
| Data-driven numbers, single paths for modifiers, pooling, determinism per seed, headless autotest | **Kept** (section 13). |
| 20:00 countdown, boss with 3:00 left | **Changed**: 10:00 per depth, the player opens the boss gate (section 8). |
| "Not too powerful too quickly" | **Dropped.** Pillar 5 replaces it. |
| 24 actives for 6 slots | **Changed**: 4 weapon slots + 4 tome slots + unlimited relics. |
| Top-down 2D pixel art | **Changed**: the same pixel sprites as billboards in a 3D world (section 11). |
| Online co-op (lockstep) | **Not in version 1.** The simulation stays deterministic so it can come later. |
| 15 acts, 45 stages | **Not carried.** Version 1 ships 2 maps (section 8). |

---

## 2. Core Loop

**In a run (about 10 minutes a depth):**

1. Drop into a generated map. Spells and ghosts attack on their own; you steer and move.
2. Kill enemies → soul crystals (XP) and gold.
3. Level up → pick 1 of 3 cards (a weapon, a tome, or an upgrade to one you hold).
4. Explore → shrines (free stats), coffins (relics, cost gold), grave mounds (free ghosts),
   Pact Altars (risk for reward), the merchant.
5. Find the **Boss Gate**, open it when ready, kill the boss, **descend** to the next depth with the
   whole build. Or stay until 0:00, when the Reckoning comes for you.
6. Die, or clear depth 3. Bank Soul Ash either way.

**Between runs:** spend Soul Ash in the Ossuary to unlock characters, weapons, tomes and relics
into the pool; complete quests for more unlocks.

---

## 3. Player Necromancer and Controls

Third-person camera behind the necromancer. The player never presses an attack button.

| Action | Keyboard / mouse | Gamepad | Notes |
|---|---|---|---|
| Move | WASD | Left stick | Camera-relative. |
| Camera | Mouse | Right stick | Free orbit; spells and ghosts aim themselves. |
| Jump | Space | A | Hold to hop again on landing (bunny-hop). |
| Slide | Ctrl | B | Keeps and builds speed on downslopes. |
| Grave Step | Shift | RB | Returning from N1: short invulnerable dash, on a cooldown. |
| Dread Rally | Q | LB | Returning from N1: kill-charged ultimate; the whole host surges (section 4). |
| Interact | E | X | Coffins, the merchant, the Boss Gate. Shrines charge by standing in them. |

Platforms: desktop and desktop Web (owner decision). No touch controls in version 1.

### Movement model

The necromancer is a **real momentum simulation** (owner decision): velocity, gravity, friction
and slope forces are stepped every tick, and speed is whatever those produce. Bunny-hopping and
gaining speed by sliding down ramps come out of the simulation, not out of scripted boosts. It
is the game's own fixed-step code, not the engine's rigid bodies, so it feels the same on every
machine and stays deterministic (section 13).

- **Ground run** with fast acceleration, so the necromancer always feels responsive.
- **Jump** with air control. Holding jump re-jumps on the frame of landing with no ground
  friction applied, so a hop chain keeps all of its horizontal speed.
- **Air strafing:** turning the camera while holding a strafe key in the air adds a little speed
  (`AIR_STRAFE_GAIN`), so a clean hop chain slowly accelerates past running speed.
- **Slide** has low friction. On a downslope it adds speed; on flat ground it slowly loses it. A
  slide into a jump carries the slide speed into the air.
- **Grave Step into a slide** (owner decision, section 15.0): holding slide as the dash ends, or
  pressing it within `GRAVE_STEP_SLIDE_GRACE` after, keeps the dash's velocity
  (`GRAVE_STEP_SLIDE_CARRY` of it) as the slide's starting speed; slide friction, the slope pull
  and the speed drag take over from there, and a jump carries it into a hop chain. Without
  slide the dash ends at the old speed. On flat ground: 40 m/s at the dash's end, ~36 after 1 s,
  ~33 after 2 s of sliding; a Grave Step slide on every cooldown between strafed hops holds
  ~35-40 m/s.
- **No speed cap** (owner decision, section 15.0): speed gets harder to gain the faster you
  already are. In the air and while sliding, horizontal speed v loses `SPEED_DRAG` × v² per
  second, so the drag is mild at 16-20 m/s, a perfectly strafed hop chain on flat ground settles
  near 28 m/s (where one hop's loss equals `AIR_STRAFE_GAIN`), and faster speeds bleed away over
  seconds (60 to 40 m/s in ~5.6 s, to 30 in ~11 s). Running on the ground has no drag; ground
  friction already holds it to `RUN_SPEED`.
- **No fall damage.** Height is always good for the player.
- **Walls are not ground** (owner decision, section 15.0): past grade 0.8 (39°) ground blends into a
  wall, fully one at 0.95. On a wall the necromancer slides whatever is held (gravity always wins,
  nothing holds him), cannot jump, re-jump or coyote-jump, and rising speed above `RISE_SOFT_CAP`
  bleeds off as in the air. Momentum carries him up as far as that allows, off the lip if it is low
  enough, and back down otherwise. Rideable faces are built under grade 0.55.
- **Speed bonus:** some weapons and tomes scale with current speed (pillar 1 made into a build).

### Movement variables (all `TUNING`, first prototype values)

| Variable | Value | Unit | What it is |
|---|---|---|---|
| `RUN_SPEED` | 7.0 | m/s | Top ground speed from running alone, before bonuses. |
| `RUN_ACCEL` | 60 | m/s² | How fast the necromancer reaches `RUN_SPEED` on the ground. |
| `GROUND_FRICTION` | 10 | 1/s | Rate at which speed above the input direction is lost while running. |
| `JUMP_SPEED` | 8.5 | m/s | Upward speed at the start of a jump (about 1.8 m apex with `GRAVITY`). |
| `GRAVITY` | 20 | m/s² | Downward acceleration in the air. |
| `AIR_ACCEL` | 18 | m/s² | Steering strength in the air; low enough that momentum matters. |
| `AIR_STRAFE_GAIN` | 1.0 | m/s per clean hop | Most speed one well-strafed hop can add; 0 disables air strafing. |
| `COYOTE_TIME` | 0.10 | s | Grace period after leaving a ledge in which a jump still works. |
| `HOP_WINDOW` | 0.12 | s | Jump held or pressed this long before landing re-jumps with no friction applied. |
| `SLIDE_FRICTION` | 1.5 | m/s² | Speed loss while sliding: a constant deceleration (M0 change from 0.6 1/s drag, section 15.0). |
| `SLIDE_SLOPE_GAIN` | 1.0 | × gravity along slope | How much of the downhill pull a slide turns into speed. |
| `SLIDE_MIN_SPEED` | 4.0 | m/s | Below this a slide ends and the necromancer stands up. |
| `SPEED_DRAG` | 0.0015 | 1/m | Speed-squared drag in the air and while sliding: horizontal speed v loses `SPEED_DRAG` × v² per second (replaces the soft cap, section 15.0). |
| `RISE_SOFT_CAP` | 12 | m/s | Upward speed above which the vertical soft cap acts. Horizontal speed and falling are never capped. |
| `RISE_OVERSPEED_DECAY` | 8 | 1/s | Rate at which rising speed above `RISE_SOFT_CAP` bleeds off; a 40 m/s crest launch tops out near 9.5 m, not 40 m. |
| `GRAVE_STEP_DISTANCE` | 6 | m | Length of the Grave Step dash. |
| `GRAVE_STEP_IFRAMES` | 0.2 | s | Invulnerable time during the dash (N1 value). |
| `GRAVE_STEP_COOLDOWN` | 5 | s | Time between dashes (N1 value). |
| `GRAVE_STEP_SLIDE_CARRY` | 1.0 | × dash speed | Share of the dash's 40 m/s a slide keeps when the dash ends into it (section 15.0). |
| `GRAVE_STEP_SLIDE_GRACE` | 0.1 | s | Slide pressed this long after the dash still takes its speed. |
| `PICKUP_RADIUS` | 3.0 | m | Distance at which crystals and gold fly to the player, before tomes. |
| `PLAYER_MAX_HP` | 100 | HP | Starting health of the default character. |

---

## 4. The Ghost Host

Owner decision: the army is **ghosts that track with the player, not physical bodies**. A ghost
has no position of its own in the world. It has a **post** relative to the necromancer and is
drawn there, so the host keeps up at any speed, over any cliff, through any jump, with no
leash, recall or pathfinding.

- **The Bone Ring, as a formation of ghosts.** Posts sit on a ring around the necromancer:
  melee classes on the ring, ranged and support classes inside and slightly above. The ring
  turns with the direction of travel and trails the necromancer by `GHOST_FOLLOW_LAG`, so it
  streams behind at speed and settles when the player slows. The lag is drawing only.
- **How ghosts attack.** Each class attacks on its own timer. Ranged ghosts fire from their post.
  Melee ghosts **strike**: the ghost flies from its post to an enemy within `STRIKE_RANGE` of the
  necromancer, hits, and snaps back. Range is always measured from the necromancer, so where the
  player goes is where the army hits. Exceptions (§15.0 "Skeleton Warrior rework", "Skeleton
  Archer and Bone Hounds rework"): the Skeleton Warrior never leaves its post; it slashes a cone in
  front of itself, reaching from the post. The Bone Hounds pounce from their posts (reach from the
  post) on a fixed arc out and back; the Skeleton Archer fires from its post at range from the
  necromancer.
- **Ghosts are not bodies.** They do not block enemies, are not pushed, and **cannot be hurt**
  (owner decision). The necromancer is the only thing the enemy can kill.
  Defence is movement, max HP, Orb Shield and the Mender.
- **Ghosts per class.** Each class level adds ghosts up to the class's cap; the host is capped at
  `ARMY_CAP`.
- **Dread Rally:** for `RALLY_TIME` every ghost attacks faster and harder, and the ring pushes
  enemies back once.
- **Grave mounds** on the map add a temporary extra ghost of a random owned class.

| Variable | Value | Unit | What it is |
|---|---|---|---|
| `ARMY_CAP` | 40 | ghosts | Most permanent ghosts at once across all classes. |
| `RING_RADIUS_MIN` / `_MAX` | 1.5 / 4.0 | m | Ring radius for the smallest and the largest host. |
| `GHOST_FOLLOW_LAG` | 0.15 | s | How far behind the necromancer's motion a ghost is drawn (visual smoothing only). |
| `STRIKE_RANGE` | 8 | m | Distance from the necromancer within which melee ghosts pick targets, before the Strike Range tome. |
| `STRIKE_TRAVEL_TIME` | 0.12 | s | Time a melee ghost takes to reach its target; the hit lands at the end. |
| `RANGED_RANGE` | 18 | m | Distance from the necromancer within which ranged ghosts pick targets. |
| `RALLY_TIME` | 8 | s | Duration of Dread Rally's surge (N1 value). |
| `RALLY_BONUS` | 1.4 | × | Ghost damage and attack speed during Dread Rally (N1 value). |
| `MOUND_GHOST_LIFE` | 30 | s | Lifetime of a grave mound's temporary ghost. |

---

## 5. Weapons: Spells and Summon Classes

Owner decision: **one weapon per shape.** A **weapon** fills one of the 4 weapon slots and is
either a spell (fires from the necromancer) or a summon class (ghosts in the host). N1's whole
roster was sorted by what the attack physically does; each shape keeps one weapon, and the
others that did the same thing are folded into it. The folded weapons may return later as
**skins or alternate versions** of the kept one (owner idea, not yet decided: section 15.1). Every weapon has levels 1 to `WEAPON_MAX_LEVEL` and acts on its own.

### Spells: 17 shapes kept

| Shape | Kept spell | What it does | Evolution (N1) | Same shape in N1, folded in |
|---|---|---|---|---|
| Homing bolt | **Shadow Bolt** | Bolts seek the nearest or strongest enemy. | Void Barrage | Soul Caster, Paris's Arrow, Pack Leap |
| Orbit | **Orb Shield** | Orbs circle you, hit on contact and catch shots. | Eclipse Ward | Forbidden Verse, Night Swarm, Scrap Swarm, Black Sun |
| Emanating blast | **Shadow Blast** | A burst around you that wounds and slows. | Abyssal Detonation | Revelation, Barrow Grasp |
| Piercing line | **Bone Spear** | Spears at the nearest enemy within 1 rad of your direction of travel, through everything; damage scales with your speed. | Ossuary Lance | Gungnir, Hearse Run, Stampede, Wild Hunt |
| Slash | **Flaming Sword** | A wide arc in front of you cuts every enemy in it. | Sword at the Gate | Moonfang |
| Lightning | **Soul Chains** | Arcs from enemy to enemy, slowing each. | Chains of the Damned | Stolen Thunder, Valkyrie Spear |
| Sweeping beam | **Death Ray** | A laser sweeps a full circle around you. | Event Horizon | Burning Eye |
| Sky strike | **Meteor Call** | A telegraphed meteor falls on the densest pack. | Extinction Event | Brimstone, Fall from Grace, Cannonade, Anchor Drop, Feather's Verdict |
| Lingering cloud | **Plague Cloud** | Settles on packed enemies and rots them. | Pestilence | Root and Rot, River Styx |
| Aura | **Wither** | A decay field around you that shreds armour. | Necrotic Blight | Hex Circle |
| Drain tether | **Soul Siphon** | Tethers the strongest enemies and heals you. | Soul Rapture | none |
| Kill burst | **Corpse Explosion** | Fresh corpses near you detonate. | Grave Eruption | Bone Beetles |
| Pushing wave | **Undertow** | A wave rolls out ahead and shoves enemies back. | Maelstrom | none |
| Trail | **Bone Mines** | Mines dropped behind you as you move. | Killing Ground | none |
| Bouncer | **Wheel of Eyes** | A burning wheel rolls out and rebounds off terrain. | Ophanim | Chain Shot |
| Wall | **Bone Wall** | A wall of spikes that holds enemies and tears them. | Charnel Bastion | none |
| Launch | **Hero's Fist** | Punches the strongest enemy flying through the rest. | Doomsday | Tractor Beam |

**Unique in N1 but left out, because the shape depends on physical bodies or on standing still**
(open question 15.1): raising the slain (Raise Dead; also Death Mark, Call of the Drowned, Linen
Bind), taking control of an enemy (Hollow Puppet, Temptation; the Bound Succubus class below
covers it), decoys (Hundred Shadows, Glamour: enemies here only ever chase the necromancer) and
the planted buff (Banner of the Dead: rewards not moving).

### Summon classes: 13 shapes kept

Ghosts block nothing, so N1's many blockers all collapse into "melee striker" or "stomp".

| Shape | Kept class | What its ghosts do | Evolution (N1) | Same shape in N1, folded in |
|---|---|---|---|---|
| Melee striker | **Skeleton Warrior** | A small squad (1-4) that holds its posts and slashes every enemy in the arc in front of it (§15.0 "Skeleton Warrior rework"). | Death Knight | Draugr Thane, Blood Spawn, Ushabti Sentinel, Myrmidon Shades, Archfiend |
| Ranged shot | **Skeleton Archer** | A small squad (1-3) that turns and looses one heavy arrow at the nearest enemy (§15.0 "Skeleton Archer and Bone Hounds rework"). | Gravebow | Grave Drone, Iron Revenant |
| Burst caster | **Skeleton Mage** | A small squad (1-3) on the inner ring that lobs a slow orb bursting over the densest pack (§15.0 "Five more summon classes"). | Lich | Corpse Catapult |
| Ground stomp | **Corpse Abomination** | One or two big ghosts that leap from their posts onto a pack and stomp: a ring that staggers (§15.0 "Five more summon classes"). | Bone Colossus | Bone Golem, Bound Oni, Ossuary Oak |
| Dash-through | **Grave Rogue** | A small squad (1-3) that dashes a fixed lane from its post through a line of enemies and back; bleeds (§15.0 "Five more summon classes"). | Shadow Reaper | Bonehorn, Bound Ophan, Fallen Hero |
| Aerial dive | **Crypt Gargoyle** | A small squad (1-3) circling on a fixed orbit overhead that dives on a marked pack and climbs back (§15.0 "Five more summon classes"). | Cathedral Horror | Fallen Seraph |
| Freeze | **Frost Wraith** | A small squad (1-3) that chills enemies near its posts, then locks a pack in ice (bosses only slowed) (§15.0 "Five more summon classes"). | Winter Revenant | none |
| Pack | **Bone Hounds** | A small pack (2-5) that pounces from its posts and bites everything where it lands; scales with speed (§15.0 "Skeleton Archer and Bone Hounds rework"). | Hellhound | none |
| Wail | **Banshee** | A wave that slows enemies and weakens their hits. | Keening Lady | none |
| Grab | **Spawn of the Deep** | Tentacles seize enemies and hold them fast. | Leviathan | Ghost Saucer |
| Bomber | **Powder Wraith** | Flies into a pack, bursts, re-forms at the ring. | Magazine Lord | none |
| Charm | **Bound Succubus** | Charmed enemies fight for you for a while. | Lilim Matriarch | none |
| Healer | **Grave Mender** | Heals the necromancer. | Profane Bishop | Crypt Warder |

Each evolution keeps N1's rule (weapon maxed + its paired tome maxed, from a coffin). With 30
weapons and 12 tomes, several weapons share a tome; the pairings are set in the prototype.

- A level-up offers 3 cards from: a new weapon (if a slot is free), a new tome (if a slot is
  free), or +1 level of something held.
- **Upgrade rarity:** each upgrade card rolls a rarity (common / rare / epic / legendary) that
  multiplies its stat gain. Luck raises the odds.
- **Reroll / Banish / Skip** charges, bought in the Ossuary, as in the genre.

| Variable | Value | Unit | What it is |
|---|---|---|---|
| `WEAPON_SLOTS` | 4 | slots | Spells plus summon classes a run can hold. |
| `TOME_SLOTS` | 4 | slots | Tomes a run can hold. |
| `WEAPON_MAX_LEVEL` | 50 (was 8) | level | Top level of a weapon (section 15.0 "Levels to 50 and 99"); Lv 8 (`WEAPON_TABLE_LEVEL`) is the end of the hand-written table. |
| `TOME_MAX_LEVEL` | 99 (was 5) | level | Top level of a tome; Lv 5 (`TOME_TABLE_LEVEL`) is the last full step. |
| `CARDS_PER_LEVEL` | 3 | cards | Choices shown on a level-up. |
| `RARITY_MULT` | 1 / 1.5 / 2 / 3 | × | Stat gain of a common / rare / epic / legendary upgrade. |
| `RARITY_ODDS` | 70 / 22 / 7 / 1 | % | Base chance of each rarity before Luck. |

---

## 6. Tomes, Relics, Evolutions and Synergies

- **Tomes** are N1's passives: 4 slots, 99 levels (section 15.0 "Levels to 50 and 99"; the full step for 5, a smaller one after), 12 plain stat lines (Damage, Attack Speed, Area,
  Duration, Max HP, Move Speed, Pickup Radius, Luck, XP Gain, Ghost Count, Strike Range, Curse = more
  enemies for more reward).
- **Relics** come from coffins and bosses, have a rarity, and **stack without limit**. They are
  where builds break: "every 5th hop fires a free Shadow Bolt volley", "strikes chain once", "+1%
  damage per m/s of speed", "coffins cost 20% less". Version 1 target: 40 relics.
- **Evolutions:** ~~a weapon at `WEAPON_MAX_LEVEL` whose paired tome is at `TOME_MAX_LEVEL` evolves
  from the next coffin~~ (replaced, section 15.0 "Evolutions: Ready and Mastered": Ready at weapon Lv 8 + tome
  Lv 5 evolves at an Evolution Altar or from a coffin; Mastered at Lv 15 + tome Lv 10 brings a gold Evolve
  card). Recipes are discovered: the evolved form is never named before it is reached, and the Codex shows
  it once found; cards show the levels and the paired tome. One evolution per weapon (section 5).
- **Synergies:** army synergies switch on at class Lv 2 of each required class and are hinted on
  cards, as in N1. Version 1 ships three: Warriors + Mages, Archers + Hounds, Abomination + Gargoyle (built: §15.0 "Army synergies").

Coffins cost gold, and each one opened in a run raises the price of the next
(`COFFIN_BASE_COST`, `COFFIN_COST_GROWTH`), so gold relics and coffin routes are a real choice.

| Variable | Value | Unit | What it is |
|---|---|---|---|
| `COFFIN_BASE_COST` | 30 | gold | Price of the first coffin in a run. |
| `COFFIN_COST_GROWTH` | 1.25 | × per coffin | Price multiplier after each coffin opened. |
| `RELIC_RARITY_ODDS` | 60 / 28 / 10 / 2 | % | Chance of a common / rare / epic / legendary relic before Luck. |

---

## 7. Enemies and Bosses

The enemy is the **Crimson Covenant** again (open question 15.1 on the story reason).

- **Fodder** (Zealot, Footman): walks at the player, dies in crowds. The swarm.
- **Ranged** (Crossbowman, Acolyte): advances while firing slow, visible shots the player can
  jump or slide under.
- **Fliers** (Censer Angel): ignores terrain, dives. Melee strikes reach them only when they dive; the reason to own an Archer or Gargoyle.
- **Heavies** (Templar, Shieldbearer): slow, charge in a telegraphed straight line.
- **Elites**: a random kind with a modifier (fast, shielded, splitting), marked with a gold
  outline, always drops gold and a chance at a relic.
- **Minibosses**: one roams each depth from 4:00 elapsed; killing it drops a free coffin.
- **Depth bosses**: behind the Boss Gate. Sir Alaric (depth 1), Marshal Vael (depth 2),
  Grand Inquisitor Seraphine (depth 3), each rebuilt for 3D with attacks you dodge by moving
  (shockwaves to jump, beams to slide under, arena hazards).

### Stage bosses (section 15.0 "Marshal Vael and Seraphine")

Each boss asks something different of a player moving at speed; every attack has a ground mark long
enough to read at speed and a movement answer.

- **Sir Alaric, the Gravebreaker** (stage 1): a duellist. Divine Charge (a lane, then a dash: step out
  sideways), Hammerfall (a shockwave ring along the ground: jump it), Call to Arms (a guard), Wrath below half HP.
- **Marshal Vael, the Crimson Bulwark** (stage 2): a commander who holds his ground at mid range behind his
  troops (he never backs away). *Arrow Storm*: five long lanes along his line to the necromancer appear one
  after another across it and land 1.4 s after each shows: cross the sweep (ahead of its far edge, or back
  through a lane that already landed), running away along it does nothing. *Phalanx*: a line of footmen and
  Shielded Footmen forms between them: go round or through a gap. *Holy Standard*: planted for 6 s, he stands
  still, the enemies near him close much faster and he takes ×1.5 damage: outrun the pack or punish him.
  *Last Stand* below half HP: crossed storms from both sides, a fresh Phalanx, and Templar Charges: three
  Templars appear round the necromancer and charge through his spot down marked lanes.
- **Grand Inquisitor Seraphine, Voice of the Dawn** (stage 3, the run's last): light and zones in three
  phases (66% / 33% HP). *Lance of Dawn*: 1 / 2 / 3 beams from her feet, shown 1.4 s with an outline on the
  side they will turn to, then burning 3 s as they turn round her at the shins: step out, then hop the beam
  or outrun it close in. *Judgment*: 20 m round the necromancer is marked to burn except three small
  soul-teal safe discs: reach one, or leave the judged ground (a hop does not help). *Blink*: her destination
  shows 1.2 s, then she appears there with a nova ring (jump it); from phase 2 two Radiant Inquisitors come
  with her. *The Last Light* (phase 3): a ring of holy fire round where she stood closes from 45 to 16 m and
  burns grounded feet outside it; her blinks stay inside.

Enemies always advance. They follow a flow field over the terrain (section 13), climb any slope
the player can walk, and drop off ledges after the player. Cliffs buy seconds, not safety.
Nothing stands between them and the necromancer: the host kills, it does not block.

Scaling: enemy HP and damage grow with run time and depth; spawn rate grows with time, depth and
the Curse stat.

---

## 8. Maps, Depths and the Run Clock

- A **map** is a biome with generated terrain: a seeded heightmap (hills, ridges, pits, ramps
  placed so slide lines exist), biome props, and points of interest scattered by rule.
- A **run** is **Act I of the first game: three stages one after another** (owner decision, section
  15.0 "Act I in one run"): the Desecrated Graveyard (Sir Alaric), the Crimson March (Marshal Vael), the
  Sanctum of Judgment (Grand Inquisitor Seraphine). Each stage is a fresh generated map from its own
  `StageData` row, harder, with the whole build carried over. Killing the stage's boss opens a
  **portal** at the Boss Gate; walking in takes the run to the next stage (the clock reset, the enemies
  cleared, 25% of max HP healed, the lying crystals and gold collected). Stage 3's portal is the victory.
- **The clock:** each depth has a `DEPTH_TIME` countdown. The **Boss Gate** stands somewhere on the
  map from the start and can be opened at any time: earlier is a weaker build against the same
  boss, later is less time before 0:00. Killing the boss opens the descent.
- **The Reckoning** (N1's rule, kept): at a stage's 0:00 the map floods with escalating,
  near-unbeatable enemies, on every stage; a player who has not killed the boss must do it under the
  Reckoning, and going through the portal escapes it.
- **Victory** = stage 3's portal taken. **Defeat** = dying before that. Soul Ash is banked either
  way.

### Points of interest

| Name | What it does |
|---|---|
| **Soul Font** (shrine) | Stand in its circle for `FONT_CHARGE_TIME` while the swarm closes in; pick 1 of 3 small permanent stat boosts for the run. |
| **Challenge Cairn** | Touch to spawn an elite pack; kill it for a relic. |
| **Pact Altar** | The Profane Pact: accept a stacking difficulty curse for more gold, XP and Soul Ash. |
| **Coin Jar** | Clay jars in small clusters; pass through one to break it and spill a few gold coins. |
| **Curse Skull** | A small skull on a plinth: activate it for one curse stack for the rest of the run (harder, more numerous enemies; more XP and gold). |
| **Coffin** | Costs gold; gives a relic, or an evolution if one is Ready. The miniboss and each stage boss drop a free one (section 15.0). |
| **Evolution Altar** | 1-2 per stage; with a Ready weapon, start a challenge (elite waves, stay inside its ring for 25 s); win: a Ready weapon evolves (section 15.0). |
| **Grave Mound** | Run over it: a free temporary ghost. |
| **Soul Bell** | Pulls every crystal on the map to the player. |
| **The Ferryman** (merchant) | Sells 3 relics and a heal for gold, once per depth. |
| **Rib Vault** | A bone ramp or launch pad: the map's hand-placed speed lines. |
| **Boss Gate** | Starts the depth's boss fight. |

### Version 1 maps

1. **The Desecrated Graveyard**: rolling hills, crypts to run across, open graves as pits. The
   teaching map: gentle slopes, wide lines.
2. **The Crimson March**: a war road through ridges and siege works. Steeper, with trenches,
   palisades and more ranged enemies.

| Variable | Value | Unit | What it is |
|---|---|---|---|
| `DEPTH_TIME` | 600 | s | Countdown of one depth (10:00). |
| `DEPTHS_PER_RUN` | 3 | depths | Depths in a full run of a map. |
| `MAP_SIZE` | ~503 | m (disc diameter at the rim's top) | Playable extent of a depth: a 436 m floor and a bowl rim (section 15.0, Dec 4, 2026; was a 300 m square). ~60 s across at running speed, ~11-15 s at 30-40 m/s. |
| `FONT_CHARGE_TIME` | 8 | s | Time the player must stay in a Soul Font to claim it. |
| `FONTS_PER_DEPTH` | 12 | count | Soul Fonts generated on a depth (8 × 1.5 for the larger map, section 15.0). |
| `COFFINS_PER_DEPTH` | 18 | count | Coffins generated on a depth, not all affordable (12 × 1.5). |
| `MINIBOSS_AT` | 240 | s elapsed | When a depth's miniboss starts to roam. |
| `hp_mult` (StageData) | 1 / 2.5 / 6 | × | Enemy and boss HP multiplier on stage 1 / 2 / 3 (was `DEPTH_HP_MULT`). |
| `ALIVE_CAP` | 600 | enemies | Most enemies alive at once on desktop (section 13 for other platforms). |

---

## 9. Progression (meta)

- **Soul Ash**: earned by every run (kills, bosses, depth reached, Pact stacks), kept on death.
- **The Ossuary** (shop): unlocks characters, weapons, tomes and relics into the card pool, buys
  Reroll / Banish / Skip charges and a small set of flat upgrades. Unlocked pool entries can be
  toggled off, so a player can shape what a run offers.
- **Quests**: about 60 small goals ("reach 20 m/s", "clear depth 2 with no spells", "open 15
  coffins in one run") that unlock specific items, so there is always a named next thing.
- **Characters**: one starting weapon and **one innate passive** each (N1 rule). Version 1: the
  Gravecaller (Shadow Bolt, no innate, the baseline), the Bone Oracle (Bone Spear; more damage
  with speed), the Wither Witch (Plague Cloud; longer trail), the Houndmaster (Bone Hounds; one extra
  hound per class level).
- **Codex**: carried over in spirit; fills in as runs meet things.
- **Leaderboards / daily seed**: open question (15.1). Seeded determinism makes a daily seed cheap.

---

## 10. UI and HUD

N1's UI rules carry over unchanged: cut corners, Jersey 10 and Jacquard 24 at the fixed sizes,
one-word buttons, input chips from the current bindings, colour with meaning (gold = evolution /
coffin / victory, crimson = danger, soul-teal = affordable / new, violet base), short motion.

HUD in a run: HP and XP bars, the depth clock, gold, weapon and tome slots with levels, Grave Step
and Dread Rally, a **speedometer** (the pillar on screen), a compass strip with the nearest
unvisited points of interest and the Boss Gate, and the full map on a held key.

---

## 11. Art Direction

Owner decision: **billboards for now.**

- Every unit, pickup and effect is a **2D pixel sprite facing the camera** in a 3D world. N1's
  sprites, walk strips, icons and palette are reused directly; new units are made with N1's
  sprite tools.
- **Ghosts** are the N1 summon sprites drawn translucent in soul-teal with an additive glow, so
  the host reads as spectral and never hides the enemies behind it.
- The **world** is 3D: the terrain mesh with tiled pixel textures (N1's floor tiles), simple
  low-poly props (crypts, ramps, walls) with pixel textures. Trees, graves and small props are
  billboards too.
- Rendered at a low internal resolution and scaled up with nearest-neighbour so sprite pixels
  and world pixels match. Fog in the biome colour hides the terrain edge and the far swarm.
- Sprites have one facing (mirrored left / right by screen-space movement). Bosses may get a
  back view later if they read badly from behind.

---

## 12. Audio

Reuse N1's sample set and song pipeline (`tools/audio/`). New: movement sounds that rise with
speed (wind, cloak, the host's whispering), a hop-chain pitch ladder, and positional audio for
off-screen threats (fliers, charging heavies).

---

## 13. Technical Architecture and Performance Budgets

- **Engine:** Godot 4 (latest stable at project start), GDScript with static typing,
  GL Compatibility renderer so a Web build stays possible.
- **N1 conventions kept:** every variable documented with units; tunables only in
  `scripts/data/*.gd`, tagged `# GDD §N` or `# TUNING`; one path per modifier concern; pooling
  with generation counters; deterministic per seed (no wall-clock, no unseeded RNG, no instance
  IDs in gameplay); headless `--autotest` with summary lines from day one.
- **Player physics is simulated, in the game's own code.** The world is a heightmap plus simple
  box, ramp and cylinder props, so "where is the ground and what is its slope" is a function
  call. The necromancer's momentum simulation (section 3) steps against that at the fixed tick.
  It is not the engine's physics, because that differs between machines and Web; this keeps runs
  deterministic and lets the bot play.
- **Enemies** use a spatial hash on the ground plane plus the height sample. **Ghosts** need
  neither: a ghost is a post offset and a timer.
- **Enemy pathing:** one flow field toward the player on a coarse grid over the heightmap,
  rebuilt a few times a second. No per-unit navigation.
- **Rendering:** one `MultiMeshInstance3D` of camera-facing quads per sprite sheet, with the
  animation frame chosen per instance in the shader. Enemies, ghosts, pickups and shots all go
  through it.
- **Simulation and view are separate**: the simulation ticks at a fixed 60 Hz on plain data; the
  3D scene only reads it. That keeps the autotest headless and co-op possible later.
- **Code reuse from N1:** the data-driven pattern, `CombatResolver`-style single damage path,
  meta save, UI kit, input hints, audio pipeline and the autotest harness are ported. Gameplay
  code is rewritten for 3D.

| Budget | Value | What it is |
|---|---|---|
| Desktop frame rate | 60 fps | With `ALIVE_CAP` 600 enemies, `ARMY_CAP` 40 ghosts, 300 shots. |
| Web desktop | 60 fps | Alive cap 400. |
| Simulation tick | under 4 ms | At the desktop caps, so the autotest runs at ×8 or better. |
| Draw calls | under 150 | One per sprite sheet, one terrain, batched props and effects. |

---

## 14. Development Roadmap

| Milestone | Content | Question it answers |
|---|---|---|
| **M0 Movement toy** | Grey-box heightmap with ramps, the momentum simulation, a ring of 10 Warrior ghosts (N1 sprites), Shadow Bolt, sprite fodder, the bot. | Are hopping and ramp slides fun? Does a host that only strikes near you feel like an army? |
| **M1 Vertical slice** | Graveyard depth 1: map generation, 3 spells, 3 classes, 6 tomes, 15 relics, Soul Fonts, coffins, the Boss Gate, Sir Alaric, level-ups, the autotest. | Is one depth a good 10 minutes? |
| **M2 Full run** | 3 depths, all 30 weapons and 12 tomes, 40 relics, evolutions, every point of interest, both maps, three bosses, the Reckoning. | Do builds break in a good way? |
| **M3 Meta** | Soul Ash, the Ossuary, quests, 4 characters, the Codex, saves. | Is there a reason for run 20? |
| **M4 Polish and release** | Art and audio pass, balance, settings, the desktop and desktop Web exports. | |

Later, not in version 1: more maps and factions from N1's acts, co-op, leaderboards, phones,
3D models, more characters and skins.

---

## 15. Resolved Decisions and Open Questions

### 15.0 Resolved Decisions (overrides everything above)

| Date | Decision | Source |
|---|---|---|
| Nov 29, 2026 | The game is **Necropathy 2**, a 3D horde survivor with momentum movement in the style of the genre's 3D entries. | Owner request. |
| Nov 29, 2026 | **Billboard art for now**: 2D pixel sprites in a 3D world (section 11). | Owner answer. |
| Nov 29, 2026 | **Desktop and desktop Web first.** No phones or touch in version 1. | Owner answer. |
| Nov 29, 2026 | **The player is physically simulated**: bunny-hopping and gaining speed by sliding on ramps must come from the movement simulation (section 3). | Owner answer. |
| Nov 29, 2026 | ~~Summon classes are the only weapons.~~ **Reversed the same day: spells stay, and the roster shrinks** (N1's is too large for this genre). | Owner answer. |
| Nov 29, 2026 | **One weapon per shape**: each attack shape exists once (one blast, one slash, one lightning, ...). Sorted from N1's full roster: 17 spells + 13 classes (section 5). | Owner answer. |
| Nov 29, 2026 | **Ghosts cannot be hurt.** Only the necromancer has health; the Mender heals the necromancer and the Warder folds into it. | Owner answer. |
| Nov 29, 2026 | **The shape list in section 5 is approved** (the 30 kept weapons, the groupings, the four shapes left out). | Owner answer. |
| Nov 29, 2026 | **Summons are ghosts that track with the player**, not physical bodies, so they keep up no matter what (section 4). | Owner answer. |
| Nov 30, 2026 | **Grave Step momentum carries into a slide**: a dash that ends with slide held (or pressed within 0.1 s) keeps its velocity (`GRAVE_STEP_SLIDE_CARRY` = 1.0, full) as the slide's start; the existing friction, slope pull and soft-cap decay bleed it off, so it is a speed technique, not an exploit (one dash-slide on flat: 40 → 16.6 m/s in 2 s; used every 5 s cooldown with hops: peaks ~31 m/s at 0.5 s, ~16 between). Plus view-only speed effects (FOV, pull-back, streaks, near-ground detail, clutter). | Owner request ("the momentum from grave step should be conserved when trying to slide. I need a greater sense of speed here"). |
| Nov 29, 2026 | **Slide friction is a constant deceleration** (1.5 m/s²), not a share of speed (0.6 1/s): a proportional drag capped a 17° slide near 9 m/s, barely above `RUN_SPEED`; now slopes build speed up to the soft cap and a flat slide from 10 m/s lasts about 4 s. | M0 prototype tuning. |
| Nov 30, 2026 | **Overspeed decay lowered** from 1.5 to 0.75 1/s: speed above the soft cap (a Grave Step slide, a ramp) lasts twice as long. The value 0.75 is a first pick. | Owner request. |
| Nov 30, 2026 | **Soft speed cap removed.** `SOFT_SPEED_CAP` and `OVERSPEED_DECAY` are gone: there is no speed ceiling and nothing pulls the player back toward a set number. A speed-squared drag (`SPEED_DRAG` 0.0015 1/m, in the air and while sliding) makes speed harder to gain the faster you are, so the limit is a curve out of the physics: a perfect strafed hop chain settles near 28 m/s, Grave Step slides on every cooldown hold ~35-40, and 60 m/s bleeds to 40 in ~5.6 s. | Owner decision. |
| Nov 30, 2026 | **A soft cap on rising speed only.** Launching off a crest at speed threw the necromancer far too high. Upward speed above 12 m/s now decays quickly; horizontal speed stays uncapped. Values are first picks. | Owner request. |
| Nov 30, 2026 | **M0 movement accepted by the owner.** The movement values and the motor's behaviour are frozen for M1 (`movement_data.gd`, `necro_motor.gd`); the Move Speed stat multiplies `RUN_SPEED` only. | Owner ("I'm happy with it now. Let's continue with adding the other content"). |
| Nov 30, 2026 | **M1 foundation: the run.** One depth with the 10:00 clock; death ends the run with a plain results panel (time, level, kills, gold) and Restart on the next seed; at 0:00 a placeholder Reckoning floods the map with 8× footmen until the boss work replaces it; `Sim.clear_depth()` is the "boss dead" hook. The Gravecaller's Shadow Bolt is the starting weapon; the Skeleton Warrior is a card. | M1 foundation (TUNING). |
| Nov 30, 2026 | **M1 foundation: rarity and cards.** Rarity multiplies a card's float gains (damage, interval, a tome's percentage); integer gains (ghosts, shots per cast) are never multiplied. A new weapon card has no rarity; a new tome card and every +1 card roll one. Luck multiplies every non-common rarity weight by (1 + Luck). An offer that runs short is filled with a gold card (+25) and a heal card (30 HP). Offers queue (several level-ups at once), and other systems may queue their own cards (Soul Fonts). | M1 foundation (TUNING). |
| Nov 30, 2026 | **M1 foundation: one stat path.** Every modifier goes through `RunStats.add(stat, flat, pct, mult)`; a stat is (base + Σflat) × (1 + Σpct) × Πmult. All twelve §6 tome lines exist as rows (M1 asked for 6; rows cost nothing). Curse multiplies spawn rates and gold drop chance by (1 + Curse). Ghost Count adds ghosts to every class (rounded down). Strike Range multiplies every class's reach. First-guess tome pairings: Shadow Bolt with Haste (Attack Speed), Skeleton Warrior with Command (Strike Range). | M1 foundation (TUNING). |
| Nov 30, 2026 | **M1 foundation: first numbers** (all TUNING): XP for level L → L+1 is 4 + 3(L-1) + 0.15(L-1)²; Shadow Bolt 25 damage every 0.7 s (M0 0.8 s); the Warrior starts with 5 ghosts at 20 damage every 1.0 s (M0: 10 ghosts at 14 every 1.1 s); Covenant Recruit 20 HP (M0 30) and 8 HP/s contact (M0 12), Crimson Footman 80 HP / 3.8 m/s, Purifier 22 HP / 6 m/s; enemy HP +15% and contact damage +8% per minute. Soul crystals and gold drop on every kill (gold by chance), lie until the Pickup Radius reaches them, then fly in; a full pool merges new drops into old ones so nothing is lost. The bot with Shadow Bolt and Warriors survives the 10:00 in about half the seeds, at level 31-37. | M1 foundation (TUNING). |
| Nov 30, 2026 | **M1 weapons: Bone Spear, Shadow Blast, Skeleton Archer, Bone Hounds** (all TUNING). **Bone Spear** throws straight, piercing spears at the nearest enemy within 1.0 rad of the direction of travel (velocity, or facing when still) and waits while none is there; a spear flying purely along the travel direction hit almost nothing (190 damage in 2.5 min of the autotest), so it aims, but never turns. Its damage and the Hounds' gain a share per m/s of the necromancer's speed (`speed_scale`, 3% and 2%), the §5 "scales with your speed". **Shadow Blast** hits everything in a 4.5 m radius (× Area) and slows it 30% for 1.2 s (× Duration); slows never stack, and the visible ring is cosmetic shots with no hit radius. **Skeleton Archer** is the built-in ranged role (18 m, `RANGED_RANGE`), arrows gain pierce at Lv 5. **Bone Hounds** start with 6 cheap ghosts, all strike one shared prey and bite +12% per other hound mid-strike on it (up to 4, 6 at Lv 8). | M1 content (TUNING). |
| Nov 30, 2026 | **M1 evolutions.** One row per weapon in `evolution_data.gd`; the recipe is §5's (weapon Lv 8 + its paired tome Lv 5), the tome named by the weapon row. Evolving replaces the name, icon and sprite and applies fixed gains and multipliers (never × rarity), so it is always stronger: Void Barrage (+2 bolts, pierce 2, ×1.3 damage, ×0.75 interval), Death Knight (+2 ghosts, ×1.5 damage, 50% cleave in 2 m), Ossuary Lance (+1 spear, 2 behind, +6 pierce, ×1.4), Abyssal Detonation (pull 2.5 m but not inside 35% of the radius, a second detonation at 80% after 0.4 s, ×1.6 damage, ×1.25 radius), Gravebow (+1 ghost, +3 pierce, ×1.5), Hellhound (+2 ghosts, +2 pack, 35% scorch in 1.5 m, ×1.4, ×0.8 interval). Tome pairings: Bone Spear with the Shade (Move Speed), Shadow Blast with Reach (Area), Archer with Ruin (Damage), Hounds with the Legion (Ghost Count). `Arsenal.eligible_evolutions()` / `evolve()` are the hooks for coffins; until they exist the autotest's `--evolve-at=T` evolves whatever is eligible. | M1 content (TUNING). |
| Nov 30, 2026 | **M1 map generation.** A depth's layout comes from the run seed through the Sim's one RNG (`MapGen`, numbers in `map_data.gd`) and lives in `Ground` (still the one height path; the terrain mesh and clutter are built from it): the WorldData hill waves with seeded phases, one ordinary ramp whose top is 35-60 m from the start (far first ramps pulled the bot away from its kills), 3 long **slide lines** (52-64 m tall, 145-175 m long, steepest grade ~0.45-0.65) and the other ordinary ramps (14-20 m, the M0 range), kept inside the map, clear of the start and apart. Movement is unchanged. Measured with a straight slide from the top (horizontal speed): M0-size ramps 22-26 m/s from a 15 m/s entry and 40-42 from a dash-slide entry; the lines 34-38 and 44-48. Taller lines (60-72 m) added only ~1 m/s, so the drag curve, not the map, is the limit. | M1 map (TUNING). |
| Nov 30, 2026 | **M1 points of interest.** Placed by `MapGen` on gentle ground off the ramps, 18 m apart: the **Boss Gate** (one, at least 95 m from the start; Interact opens it and sets `Sim.boss_requested`; it stays standing), 8 **Soul Fonts**, 12 **coffins** (GDD §8 counts) and 10 **grave mounds**. A Soul Font is woken with Interact, then charges while the necromancer stands in its 4 m circle for `FONT_CHARGE_TIME` 8 s (it pauses, not resets, outside: momentum players loop back), then offers 3 of 9 small stat boosts as "stat" cards with a rolled rarity. A coffin costs 30 gold × 1.25 per coffin opened (GDD §6) and gives a relic; the evolution check goes first at one marked call site once evolutions exist. A grave mound is run over: +1 Ghost Count (one more ghost per summon class held) for 45 s × Duration, through `RunStats.add()` and taken back the same way. | M1 map (TUNING). |
| Nov 30, 2026 | **M1 relics: 15**, rarity odds 60 / 28 / 10 / 2 % (Luck raises the rarer ones as for cards), unlimited stacking (each copy applies again). Stat relics go through `RunStats.add()` (Tallow Candle, War Drum, Bone Abacus, Grave Lantern, Leaden Shroud, Shade Cloak, Seer's Eye, Martyr's Nail, Hollow Crown ×1.15 Damage, Bone Flute +1 Ghost Count, Deathlord's Seal ×1.1 Damage and Attack Speed); triggered ones through the single paths: Mourner's Bell (coffins 20% cheaper per copy, GDD §6), Lich's Phylactery (0.5 HP/s through `Sim.heal()`), Fallen Halo (+1% Damage per m/s of speed per copy, GDD §6, in whole 1 m/s steps through `RunStats.add()`), Black Banner (above 15 m/s, a 4 m soul nova of 30 damage every 2 s through `Sim.damage_area()`). | M1 relics (TUNING). |
| Nov 30, 2026 | **The bot and the map.** The bot goes to the nearest ramp (not a fixed order) and never sets out for a slide line; after 1:30 and above half HP it visits the nearest Soul Font or affordable coffin within 130 m (before farming if within 45 m), loops inside a woken font, takes grave mounds within 30 m, and heads for the Boss Gate with 3:00 left. Its survival on generated maps is noisy (seeds 1-4, 7: 2 of 5 survive the 10:00; the foundation bot on the fixed map also swings with the RNG stream); bot only, no game numbers changed for it. | M1 map (TUNING). |

| Nov 30, 2026 | **M1 enemies: hostile shots and the kinds' kit.** Enemy projectiles have their own pool (`HostileShots`), apart from the necromancer's `Shots`; a bolt flies straight at where the necromancer was (no lead), so speed dodges it, and hits a vertical body capsule that is 1.8 m tall standing or in the air and 0.8 m sliding, so a chest-high bolt passes over a slide. Ghosts are never hit and block nothing. One behaviour, `CovenantKit`, serves every kind that does more than walk, driven by its row's `shot` / `charge` / `slam` / `split` keys; attacks scale like the kind's contact damage (run time, the Reckoning). Telegraphs: an aim line while a ranged kind winds up, a crimson lane that fills before a charge, a disc before a slam, a gold shockwave ring that runs along the ground and only hits feet on the ground (jump it). | M1 enemies (TUNING). |
| Nov 30, 2026 | **M1 enemies: the new kinds** (all TUNING): the Covenant Crossbowman (ranged: 30 HP, one 14 m/s bolt for 5 every 3.5 s within 24 m after a 0.8 s aim) from 3:00, the Templar Knight (heavy: 160 HP, a 0.9 s lane then a 20 m charge at 20 m/s for 12) from 5:00; **elites** as their own rows, a kind with a modifier and a gold outline baked into the sprite: the Shielded Footman (4× HP) from 3:30 and the Splitting Purifier (fast, bursts into 4 Purifiers) from 5:30, both always drop gold; relic drops wait for relics. **The miniboss** is the Cathedral Guardian (N1's), one at 4:00 elapsed, 1500 HP, charge (14) and slam (12); its big gold and XP drop stands in for the free coffin until coffins exist. The HUD shows its bar while no boss lives. To make room, the late recruit stream ends at 6/s (was 7) and the footman stream at 1.7/s (was 2.0). The foundation bot's survival stays rough: over seeds 1-8 it dies before 7:00 in 3 (was 2) and reaches 0:00 in 2 (was 4); contact with recruits and footmen still does most of the damage. | M1 enemies (TUNING). |
| Nov 30, 2026 | **Sir Alaric for 3D** (depth 1's boss, 22,000 HP): he arrives 22 m from the necromancer the tick the Boss Gate sets `Sim.boss_requested`, with **fixed HP** (no run-time growth: the same boss whenever the gate opens; × the depth's HP multiplier). His kit from N1: Divine Charge (a 1 s lane, then a 32 m dash at 26 m/s for 20; step out sideways), Hammerfall (a 0.9 s windup, then a shockwave ring out to 26 m for 15; jump it), Call to Arms (6 footmen, 2 crossbowmen and a Templar around him every 22 s, the first after 8 s), his melee (20 HP/s within his reach), and Wrath below 50% HP (N1's phase 2: cooldowns ×0.65, walk ×1.3, an immediate Call). **While he lives the spawn timeline is held** (the fight is a duel with his guard; the clock still runs and the Reckoning still comes at 0:00). Judgment of the Dead and Consecrated Ground are left out: ghosts cannot be hurt, and the slam ring already makes the ground the threat. His death calls `Sim.clear_depth()`; a boss death and a level-up in the same tick no longer reopen the card screen. With the gate opened at 7:00 the foundation bot (Lv 25-36, the two foundation weapons) killed him in 29-99 s in 5 of the 7 fights it lived to start (seeds 1-4, two spawn tunings); the two losses left him at 6% and 42%. | M1 enemies (TUNING). |
| Nov 30, 2026 | **The Reckoning** (replaces the placeholder): at 0:00 Inquisitors of the End (N1's name; 300 HP, fans of 3 bolts) and footmen spawn at 1 + 0.1·s and 6 + 0.3·s per second (s = seconds past 0:00), ×1.5 HP and damage at 0:00 growing ×4 a minute, and the Inquisitors walk 0.15 m/s faster every second (8 m/s up to 30, past a perfect hop chain). The bot, arriving worn down, lasts about 15 s. The default autotest plays up to 4:00 past 0:00 so it reaches the Reckoning. | M1 enemies (TUNING). || Nov 30, 2026 | **M1 integration: where evolutions and relics come from.** A coffin first evolves the first weapon ready to evolve (slot order; GDD §5: evolutions come from coffins) and then gives no relic; with none ready it gives a relic. The Cathedral Guardian's kill gives the same reward free (`Coffin.grant_reward()`, from `Sim.damage_enemy()`), replacing its 40-gold stand-in (now 8 gold; its 80 XP stays). Elites give a relic on death with a 15% chance (`RelicData.ELITE_RELIC_CHANCE`, TUNING). The HUD line under the clock names the reward ("Relic: …" or "Evolved: …"). A Soul Font's 4 m circle is drawn on the ground in soul-teal and fills as it charges (`HazardMarks`). The stuck check now counts a charge's dash as travel (Sir Alaric's lane, charge and slam back to back read as a stuck unit). The Boss Gate marker stays below the HUD's top bars (it covered the HP bar when the gate was off screen). | M1 integration (TUNING). |
| Nov 30, 2026 | **New-weapon cards keep their weight** (owner decision): one pool entry per weapon not held while a slot is free, as built; do not lower it. | Owner. |
| Nov 30, 2026 | **Do not tune the game to the bot** (owner decision: "It's not too hard, your bot is just not good"). The M1 enemies' two compensating cuts are reverted (late recruit stream back to 7/s, footman stream back to 2.0/s). The bot's survival rate is a crash check, not a balance target. The bot was improved instead: it commits to a build (fills its weapon slots, takes only its weapons' paired tomes unless a tome slot is spare, then levels its weapons, highest first, and their paired tomes), buys coffins whenever it has the gold (any distance once a weapon can evolve; from 30% HP), and keeps hopping instead of running on point-of-interest trips while enemies are close. `--weapons` / `--tomes` now also keep every other new weapon / tome off the offers (offers fill with upgrades, then gold and heal), so the bot never has to take an unlisted one. | Owner; bot and autotest only. |
| Nov 30, 2026 | **M1 integration: card offer counts** (autotest `cards_offered:` line, default bot, all six weapons, seeds 7 / 1 / 2 / 3): new weapon 4 / 3 / 3 / 4, weapon +1 23 / 19 / 18 / 16, new tome 20 / 15 / 25 / 11, tome +1 10 / 11 / 11 / 17 over 21 / 17 / 20 / 17 offers (dead at 5:38 / 4:23 / 5:12 / 3:50). New-weapon cards are not what crowds upgrades out: they leave the pool once the slots are full (after ~4 offers). The new tomes are: while a tome slot is free every unheld tome (up to 12) is one pool entry beside at most 4 weapon upgrades, so a picker that holds out for its paired tomes sees ~1 new tome per card drawn. The deeper limit is size: four weapons to Lv 8 plus four paired tomes to Lv 5 is ~52 level-ups, more than a 10:00 run gives, so an evolution needs one weapon focused. With two weapons and two tomes (`--weapons=shadow_bolt,skeleton_warrior --tomes=attack_speed,strike_range`) the first weapon reaches Lv 8 at 3:22-4:50 and seed 3 evolved the Warrior into the Death Knight from the miniboss at 4:14. Weights unchanged (owner); reported for a decision. | M1 integration (measurement). |
| Nov 30, 2026 | **The necromancer is drawn between sim ticks** (owner report: walking jiggles everywhere). The sim steps at 60 Hz but frames fall anywhere between steps, so the sprite, drawn at its tick position, jittered against the frame-smooth camera. `Main` now draws it (and aims the camera and the ghost ring) at `view_pos`, its position between the last two ticks by `Engine.get_physics_interpolation_fraction()`. View only: the sim never reads it. Enemies, shots and pickups are still drawn at tick positions. The jiggle had been blamed on three same-day attempts to stop the climbing of sheer ramp backs (a hard block, a smooth climb cap, friction by angle), all reverted before this fix. |
| Dec 1, 2026 | **Steep ground brakes uphill speed, unless you carry speed** (owner: "Going up sheer walls is a bit too op. You can launch yourself across the map with it"; "increase the friction based on the wall angle rather than make it a hard stop"; then, with the jiggle found elsewhere: "go back to the friction on the sheer walls build. let's make it pretty permissive, just avoid some of those launches unless you're at max speed"). On ground steeper than `STEEP_GRADE` 0.8 (39°; slide slopes peak at 0.45-0.65) `NecroMotor` brakes the uphill part of the ground speed at `STEEP_FRICTION` 150 1/s per squared unit of grade past the limit, and the brake fades linearly with horizontal speed to nothing at `STEEP_FREE_SPEED` 32 m/s: a walk crawls up a sheer back, a hop chain is slowed, a dash-slide near top speed goes up and launches as before. Down and along are never braked; the air, Grave Step and the map are unchanged. |
| Dec 1, 2026 | **3D models will replace the billboards; first batch of six, second pass** (owner: "I think we are going to need 3D models after all. Can you start making a few in blender?"; this reverses "billboard art for now"; after seeing the first renders: "Keep working on these models a bit"). Models, for the owner to judge the LOOK: the Necromancer (2,350 triangles; deep rimmed hood, folded robe with an uneven hem, a cloth cape, spellbook and belt tails on the back, a gnarled staff), the Skeleton Warrior (2,930; plain bone, notched sword, battered shield; its soul-teal translucent ghost look is a shader, not baked), the Covenant Recruit (1,260; kettle helm, gambeson, crimson tabard with the gold cross, round shield, spear; the cheap one), Sir Alaric (2,570; layered pauldrons, folded ragged cape, two-handed warhammer across the body), a gravestone (316) and the coffin (488). Built by procedural `bpy` scripts in `tools/models/` (lathes, bevelled boxes, extruded profiles; rebuild: `tools/models/README.md`), exported to `assets/models/*.glb`, previews (front, back, side, a true-scale line-up and a small game-view line-up) in `docs/models/`. Style and budget: low-poly flat-shaded, chunky silhouettes, a few flat materials and no textures (emission only on the staff orb and coffin gem), real scale (necromancer ~1.9 m to the hood point, Alaric ~3.0 m to the helm), feet at the origin, facing -Z, one mesh node per body part with its origin at the joint so they can be rigged later (no rig or animation yet); limits 500-2,500 triangles for characters (the skeleton and Alaric run a little over 2,500, Alaric is allowed 4,000) and the recruit aims near 1,200 because hundreds are on screen. **The models are not in the game yet**: the view still draws billboards; nothing under `scripts/sim` or the movement was touched. **Characters switch to the Tripo route (owner: "Lets go for it", Dec 1, 2026); the scripted props stay.** The scripted character models above were judged too generic, so each character is now made from a smooth hand-painted concept image (the OpenAI image API, redrawn from the 2D sprite, about $0.06 each; pixel art fed to Tripo directly gave a stair-stepped, muddy model) fed to ONE Tripo image-to-model generation (v3.5, 40 credits), then reduced in Blender (`tools/models/reduce_tripo.py`: weld, collapse-decimate, textures to 512 px or less, feet on the origin, facing -Z). Built: `necromancer_tripo2` (4,482 triangles; the first pixel-art-fed `necromancer_tripo` is kept only for comparison), `skeleton_warrior_tripo` (3,614), `covenant_recruit_tripo` (1,513, 256 px textures), `sir_alaric_tripo` (5,985, 3 m); raw downloads (about 40-80 MB, 1.2-1.9 M triangles) live untracked in `art_source/tripo/`. Each is ONE fused skinned-ready mesh, so the scripted part-per-joint models are not replaced for anything that needs separate parts; the gravestone and coffin stay scripted. **Animation-ready (owner: "Look approved. Keep going")**: all four characters are rigged by Tripo (`animate_rig`, biped, v3.0, 25 credits each; `animations/rig-check` is free) and given one in-place `preset:walk` (`animate_retarget`, 10 credits each): `necromancer_rigged.glb`, `skeleton_warrior_rigged.glb`, `covenant_recruit_rigged.glb`, `sir_alaric_rigged.glb` in `assets/models/` (the earlier root-motion `necromancer_tripo_rigged.glb` is gone). Each is one skinned mesh with a 53-bone skeleton (twist, share and face bones folded into their parents; fingers kept because the weapon is skinned to them) and one action named `walk`: one full cycle, 56 frames at 24 fps (2.333 s), last key = first, no root drift, loops. Contact sheets `docs/models/<name>_walk.png`. **Footman** (`footman_rigged.glb`: concept from the sprite in the Recruit's style, Tripo generation 40 + rig 25 + walk 10 credits, 1,487 triangles, 256 px, 1.8 m, `walk`) and a **slash** for the Skeleton Warrior (`skeleton_warrior_rigged.glb` now holds `walk` and `slash`: Tripo's only sword preset `preset:slash` is a two-handed overhead chop, trimmed to 4.0 s with the hit at 1.25 s, not looping). Tools: `tripo_rig.py`, `reduce_tripo_rigged.py`, `render_walk_sheet.py`. Still not in the game. |
| Dec 1, 2026 | **Four figures are rigged 3D models in the game** (owner: "we are going to need 3D models after all"; their look is approved). View only, the simulation is untouched (same-seed autotest summaries unchanged). The necromancer (`necromancer_rigged.glb`) and Sir Alaric (`sir_alaric_rigged.glb`) are real skinned instances with their AnimationPlayer; the Covenant Recruit (`covenant_recruit_rigged.glb`) and the Skeleton Warrior's ghosts (`skeleton_warrior_rigged.glb`, the Death Knight evolution too: same model) are **baked crowds**: at startup the `walk` is posed 12 times and each pose skinned once on the CPU into a static mesh, one MultiMesh per pose (12 draw calls for any crowd size, no skeletons); each instance picks its frame from view time and a fixed golden-ratio phase per slot (no RNG). Every other kind, weapon, shot, pickup and object stays a billboard. Facing: the necromancer turns to his last direction of motion; recruits face the necromancer (they always advance); Alaric faces his own motion (a charge runs past) else the necromancer; ghosts face the necromancer's way, or their target mid-strike; all turns smoothed at 12/s. Walk rate = ground speed / 4.5 m/s, at most ×2.5; the necromancer holds his pose standing, in the air and sliding. **Ghost material**: unshaded soul-teal (`GHOST_TINT`), translucent, brighter and more opaque at the silhouette (a view-angle rim), writing depth so only the front surface shows (an additive mesh adds its far side and reads as noise). Models keep their true heights (scale ×1: necromancer 2.0 m, warrior 1.85, recruit 2.0, Alaric 3.0; Alaric's billboard was ~4.3 m). No lighting change was needed. Sir Alaric's import has LOD generation off (`sir_alaric_rigged.glb.import`, tracked) to silence the importer's non-finite-normal warning. Numbers in `scripts/data/model_data.gd`. | Owner request; technique and numbers TUNING. |
| Dec 1, 2026 | **Sir Alaric stands twice the necromancer's height** (owner: "Give him a much exaggerated scale, maybe 2x what the necromancer is"). His 3.0 m model is drawn at ×1.333 = 4.0 m (`ModelData.BOSS_SCALE`, applied to skinned enemy models in `world_models.gd`). View only: his hit radius and reach stay the simulation's, same-seed summaries unchanged. |
| Dec 1, 2026 | **Skeleton Warrior rework** (owner: "I also don't really like how the warriors work, looks very rough the way they just fly at the enemy, any way we can reduce the # of warriors, and just have them do a slash attack infront of themselves?"). The warriors no longer fly at enemies: each holds its post on the Bone Ring (still a post and a timer, not a body; unhurtable, blocks nothing) and, when its timer is up and an enemy body is within `range` (× Strike Range) of its post, turns to the nearest one and slashes a cone of half-angle `arc` in front of itself: every enemy in the cone is hit once through `Sim.damage_enemy()` (`SkeletonWarrior.in_cone()`, checked by the self-check). With no enemy in reach it waits. Fewer warriors, harder hits: 1 ghost at Lv 1, 2 at Lv 3, 3 at Lv 6, 4 at Lv 8 (was 5 → 13); 40 damage every 0.8 s, reach 2.6 m, arc ±0.9 rad (52°); Lv 2 +8 dmg, Lv 4 +0.4 m reach, Lv 5 -0.1 s, Lv 7 +0.2 rad arc, Lv 8 +8 dmg. Estimated DPS with 2 enemies per slash 100 / 240 / 274 / 640 at Lv 1 / 4 / 5 / 8 against the old 100 / 216 / 240 / 520 with every ghost busy (one enemy alone takes half). The Death Knight now adds +1 knight, +0.6 m reach, +0.3 rad arc, ×1.5 damage (its cleave is gone: the slash already hits the whole arc): ~1200-1800 DPS on a pack of 2-3, like the old knight with its cleave. The slash is recorded on the ghost (`GhostHost.slash_tick` / `slash_yaw`) for the view only: the model snaps to face the slash, lunges 0.35 m and twists ±0.6 rad over 0.25 s, keeps facing it 0.6 s, and a soul-teal crescent (paler for the Death Knight) sweeps across the real cone for 0.2 s (`WorldFx`, numbers in `fx_data.gd`). Same-seed summaries change only for runs that take the Warrior; a `--weapons=shadow_bolt` run prints the same summary as before. | Owner request; numbers TUNING. |
| Dec 1, 2026 | **Cheap combat effects** (owner: "Can we do some effects for the spells on the cheap?"). View only: every effect is an instance of one additive, unshaded MultiMesh (`WorldFx`, `shaders/fx.gdshader`: soft dot, ring, swept crescent and streak drawn procedurally from the UV, no textures, reads no screen), one draw call, written as one float buffer per frame. **Impact bursts** (0.15 s, 0.35 → 0.85 m) where any hit lands, **death puffs** (a pale wisp that rises, 0.35 s), **trails** behind every necromancer shot that can hit (0.08 s of its flight, never longer than it has flown), a **Shadow Blast ground ring** that grows to the real radius (laid on the highest ground under its rim) with a centre flash, a **cast flash** at the staff and the warrior's slash crescents. Colours per weapon in `fx_data.gd` (Shadow Bolt violet, Bone Spear bone, Shadow Blast violet, Archer teal, Warrior / Hounds soul-teal); an evolution recolours (Void Barrage magenta, Ossuary Lance gold, Abyssal Detonation magenta, Gravebow violet, Death Knight blue, Hellhound fire) and scales its bursts, trails and flashes ×1.5; Abyssal Detonation's second detonation gets its own ring. Events come from `FxEvents`, an append-only list the sim fills only when a view attached one (`Sim.fx`, null in the autotest and the self-check; capped at 512 until drained) and never reads; the pool holds 320 effects, the newest replacing the oldest; effect timing is view time, no RNG. Same-seed summaries unchanged. Cost under xvfb + llvmpipe (software GL, 1280×720, ~300 enemies): ~0.2 ms of script per frame, 104 vs 93 ms per frame with / without. Left out: a hit flash on the necromancer, enemy-shot effects, Bone Hound flight trails. | Owner request; look and numbers TUNING. |
| Dec 1, 2026 | **Debug menu** (owner: "Need a debug menu as well for testing"). In every build (desktop and the live Web build): F1 or backquote (neither bound by the game) opens a plain overlay built from standard Controls; while it is open the run is paused (Main does not step the sim; no change to the run states) and the mouse is free, recaptured on close if it was captured. Tabs, built from the data tables so new content appears by itself: weapons (take / +1, force-evolve through `Arsenal.evolve(force)`, evolve all eligible through the recipe), tomes (+1 through `Arsenal.add_tome`), relics (`Relics.grant`), run (+1 / +10 levels through the level-up queue, heal, god mode, +100 gold, skip 1:00, Reckoning now, Boss Gate, restart on a typed seed), enemies (spawn 1 / 10 / 50 of any kind on a golden-angle spiral 7-11 m out through `Spawner.spawn_at`, Sir Alaric's row opens the Boss Gate so his own kit brings him; kill all through `Sim.damage_enemy`, sweeping again for split children; stop / resume the timeline) and view (combat effects, 3D models / billboards); readouts FPS, frame time, enemies, shots, effects, seed. Every action is one `DebugCheats` call between ticks; god mode (`Sim.god`, checked only in `damage_player()`) and stop spawning (`Sim.spawns_off`, checked only in `Spawner.step()`, the timeline; the Reckoning and boss calls still spawn) default off and the autotest never sets them. Any cheat sets `Sim.cheated` and the HUD shows an orange DEBUG tag (nothing is saved yet, so no record needs protecting). Same-seed summaries unchanged. Numbers in `debug_data.gd`. | Owner request; numbers TUNING. |
| Dec 1, 2026 | **The Crimson Footman is a model; the bought slash animation is not used** (owner: "Can we keep working on this?"). The Footman (`footman_rigged.glb`, 1.8 m) is drawn as a baked crowd like the recruit, one row in `ModelData.ENEMY_MODELS`; the Shielded Footman elite stays a billboard. Tripo's only sword preset (`slash`, now a second action in `skeleton_warrior_rigged.glb`) is a slow two-handed overhead chop (hit at 1.25 s), which does not fit the 0.8 s slash, so the warriors keep the procedural lunge and twist. View only. |
| Dec 2, 2026 | **Models reused for the elite and the evolution; standing figures settle** (owner approved the list: "Yep go ahead and do all this"). The Shielded Footman elite is drawn with the Footman's model ×1.2, gold-tinted with a gold edge glow (the billboard's gold outline, GDD §7); the Death Knight with the Skeleton Warrior's model ×1.25 in cold blue instead of soul-teal (its slash was already blue). Both share their base form's baked crowd through per-instance scale, colour and custom data (`ModelData.ENEMY_MODELS` rows are now [path, mode, scale, tint, rim], which also replaced `BOSS_SCALE`: Sir Alaric stays 4.0 m; `GHOST_MODELS` rows carry the evolved scale and colour). Enemy crowds draw with `shaders/crowd_model.gdshader`, the imported material's look rebuilt as a shader so instances can glow. A skinned figure that stops (the necromancer, Sir Alaric) finishes its step into the walk's feet-together pose (the closest foot bones, found once per model) and breathes (0.8% swell, 0.006 rad lean, 3.2 s); a baked ghost that stands holds that frame instead of freezing mid-stride. View only, same-seed summaries unchanged. |
| Dec 2, 2026 | **Reactions on the models** (owner approved the list: "Yep go ahead and do all this"). All view only and made from the sim's plain data between frames (no new sim records): an enemy model whose HP dropped flashes white for 0.09 s (crowd custom data; emission on Sir Alaric); a model enemy whose slot empties leaves a corpse that flashes, tips backward away from the necromancer (~80° in the first 55% of 0.45 s), sinks 0.5 m, shrinks 25% and fades with a dither (pooled, 64 at once, oldest dropped; `shaders/crowd_corpse.gdshader` over the feet-together frame's mesh, elites keep their gold); Sir Alaric sinks 2.5 m and fades over 1.6 s as his own instance. A recruit or footman inside the sim's contact reach (+0.15 m) jabs at the necromancer: a 0.3 m lunge and 0.3 rad lean every 0.55 s, phase spread per slot. When `damage_taken` rises the necromancer flashes red (0.18 s, at most every 0.35 s so steady contact pulses) and the HUD's edge pulses red (`HurtVignette`, a gradient texture with alpha, no screen read). Enemy bolts get a crimson trail and a gold burst where they end, through WorldFx. Numbers in `FxData`. Same-seed summaries unchanged. |
| Dec 2, 2026 | **Crowd level of detail** (owner approved the list: "Yep go ahead and do all this"). Each baked enemy crowd (recruits, footmen and the elite) also bakes a far version of all 12 poses, and an instance beyond 25 m of the camera (`ModelData.LOD_DISTANCE`) draws from it. Godot 4.3's simplifiers do not help here: the imported skinned meshes have no LODs, `ImporterMesh.generate_lods` makes none and the deprecated `SurfaceTool.generate_lod` stops at ~90% because Tripo's meshes are many open patches whose edges it locks. So `CrowdLod` clusters vertices on a 4 cm grid (`LOD_CELL`) from the rest pose: triangles with two corners in one cube (or repeating another's cubes) go, each kept vertex keeps its own UV, normal and tangent and moves to its cube's centroid in each pose. Footman 1,487 → 428 triangles (29%), Recruit 1,526 → 490 (32%); no visible difference even at ~12 m. Measured under xvfb + llvmpipe (software GL, CPU-bound) at 1280×720 with 260 enemies 12-60 m ahead and the sim paused: 508k → 273k primitives per frame, 132 → 100 ms per frame; 12 more draw calls per crowd model. View only, same-seed summaries unchanged. |
| Dec 2, 2026 | **Props in the game** (coordinator brief after the props were built). The scripted props replace their billboards: gravestones (round or broken by the cell hash; the cross), standing stones and dead trees (a or b) at the clutter's own hashed spots, one MultiMesh per model and 50 m square (`ModelData.PROP_CHUNK`) with `visibility_range_end` 100 m (`PROP_RANGE`, fog leaves ~30% there), yaw from the cell hash, set on the lowest ground under the footprint; the Soul Font, coffins, grave mounds and the Boss Gate where their billboards were, with the same states (a used object vanishes; the font's ring and prompts unchanged), the gate's door turned toward the necromancer's start; soul crystals bob and turn, gold coins stand on edge and spin (view time; one sprite per kind before, so no tint by value). Glow parts are toned to 0.35 of their authored emission (at 1.0 the crystal was a flat teal blob) and the coin gets a faint gold glow (brown otherwise). Grass, skulls and bones stay billboards. The debug menu's models switch covers the props. The reported LOD-generation import warning did not reproduce when each prop was reimported on its own, so the `.glb.import` files keep `generate_lods=true`. View only, same-seed summaries unchanged. |
| Dec 2, 2026 | **Skeleton Archer and Bone Hounds rework** (owner, after the Skeleton Warrior rework: "I like how we did the slash from the warriors"; then approved giving the other summons the same treatment, "fewer of them, clearer attacks"). Both stay posts and timers, never bodies (unhurtable, block nothing). **Skeleton Archer:** 1 archer at Lv 1, 2 at Lv 3, 3 at Lv 8 (was 3 → 7), 4 as the Gravebow (+1, +3 pierce, ×1.4 damage, was ×1.5); each turns to the nearest enemy within 18 m (× Strike Range) of the necromancer (`SkeletonArcher.pick()`, self-checked) and looses one heavy arrow (a real shot through `Shots`, 34 damage every 1.1 s; Lv 2 +5, Lv 3 +1 archer, Lv 4 pierce 1, Lv 5 +5, Lv 6 -0.1 s, Lv 7 +7, Lv 8 +1 archer). The shot is recorded on the ghost (`GhostHost.slash_tick` / `slash_yaw`, as the slash) for the view: the archer faces it and recoils 0.25 m. Measured DPS old → new (necromancer still, tough enemies walking in): Lv 1 43 → 46, Lv 3 67 → 80, Lv 5 80 → 90, Lv 8 ~185 → ~190, Gravebow ~290 → ~290. **Bone Hounds:** 2 hounds at Lv 1, 3 at Lv 3, 4 at Lv 6, 5 at Lv 8 (was 6 → 14); each, from its post, pounces on the nearest enemy within 5 m (× Strike Range) of the post that no other hound is leaping at: a fixed arc to where that enemy was (`travel` 0.25 s out, 0.25 s back; `GhostHost.pounce_tick` / `pounce_at`), one bite on every enemy within `bite_radius` 1.0 m (× Area) of the landing (`BoneHounds.bite_targets()`, self-checked) through `Sim.damage_enemy()`; 22 damage every 0.9 s, still × the speed gain; Lv 2 +4, Lv 4 +0.3 m bite, Lv 5 -0.1 s, Lv 7 +6. The pack bonus (`pack_bonus`, `pack_cap`) is gone: the bite's area replaces an invisible bonus. **Hellhound:** the pack stays at 5 and each landing burns a wider patch (+0.8 m bite, ×1.4 damage, ×0.8 interval; was +2 hounds, +2 pack, 35% cleave in 1.5 m). Measured DPS old → new on a lone enemy / in a crowd: Lv 1 42 → 44 / 76, Lv 5 112 → 87 / 161, Lv 8 204 → 149 / 287, Hellhound ~620 → 269 / 927. The view draws the hound along the arc and a ring at the landing (the blast ring, Hellhound fire). `SummonClass.cleave()` is gone (no class used it). Same-seed summaries change only for runs that take the Archer or the Hounds; a `--weapons=shadow_bolt` run prints the same summary. | Owner request; numbers TUNING. |
| Dec 2, 2026 | **Evolutions within reach** (lead's brief: an evolution needs its weapon at Lv 8 and its tome at Lv 5, a full build needs ~51 level-ups, new-tome cards crowd out upgrades, so in a 10:00 run players rarely evolved; the owner earlier: new weapons were offered too rarely, and the game is "not too hard", so neither is touched). Measured first (autotest `--god --seconds=600`, the default bot, seeds 1-4, after the Archer / Hounds rework): levels at 5:00 / 7:00 / 10:00 of 21 / 28 / 29, 19 / 22 / 27, 23 / 29 / 32, 21 / 29 / 30; levels 28 → 30 took about three minutes; no recipe met by 10:00 in any seed (one weapon reached Lv 8, at 9:50). Two levers, each a named value in `run_data.gd`: **(a)** once a weapon is Lv 5+, its own +1 card and its paired tome's card (new, or +1 below Lv 5) enter the offer's draw 4 times each instead of once (`PAIR_TOME_FROM_LEVEL` 5, `PAIR_TOME_COPIES` 4, `PAIR_BOOSTS_WEAPON` true; a drawn card takes all its copies out, so an offer never shows a card twice; copies 1 is the old draw exactly). The tome alone was not enough: weapons stalled at Lv 5-7. **(b)** a gentler second half: `XP_STEP_SQUARED` 0.15 → 0.05 (level 20 → 21 needs 79 XP, was 115; level 30 → 31 133, was 217). Evolution thresholds unchanged. After (same runs): levels 26 / 34 / 35, 21 / 27 / 27, 27 / 34 / 34, 24 / 31 / 31 (the bot opens the Boss Gate near 7:40 and stops farming, so its 10:00 numbers stall); first recipe met at 5:13 and 5:44 in two seeds (both evolved by coffin or miniboss within 25 s), the other two seeds one tome level short. A committed player (`--weapons=<one class>`: Shadow Bolt and one weapon) met the first recipe at 5:19 / 5:20 / 5:26 / 3:57 (was 6:18 / 6:47 / 6:45 / 8:07) and a second by 5:45-6:49 in two of four. New-weapon cards offered unchanged (4 / 3 / 3 / 4 against 5 / 3 / 3 / 4). A full four-weapon, four-tome build (~51 level-ups) still cannot be maxed in ~35-40 levels. The autotest gains `--god` (`Sim.god`, to measure a whole run) and a `pacing:` line. All same-seed summaries change (the draw and the XP curve). | Lead's brief; numbers TUNING, easy to revert. |
| Dec 3, 2026 | **Orb Shield and Soul Chains** (owner: "How about we just add a bit more content"; the lead's brief: two weapons of shapes no weapon has, each "one clear, readable motion" like the warriors' slash and the hounds' pounce, billboards for now). Taken from §5's planned spells (orbit and lightning: they play most unlike the six and each other, one sweeping around the necromancer, one leaping out). **Orb Shield**: 2 orbs (3 at Lv 3, 4 at Lv 6, 5 at Lv 8) on a ring 1.4 m (× Area) around the necromancer, 1.4 m up, turning at 3.2 rad/s (4.0 from Lv 7); each orb hits every enemy body it touches (ground-plane reach 0.75 m × Area + the body, height within 1.6 m) for 14 (Lv 2 +4, Lv 5 +5, Lv 8 +5), one enemy at most every 0.5 s ÷ Attack Speed, and catches enemy bolts it touches (§5 "catch shots"). A first try (a 1.8 m ring, 0.55 m orbs, at the body centre) missed every enemy hugging the necromancer and hid the orbs inside the models (seen in a staged screenshot), hence the tighter ring, bigger orbs and chest height. Paper DPS with 3 / 4 / 4 / 5 enemies in its band: Lv 1 ~43, Lv 4 ~110, Lv 5 ~141, Lv 8 ~280 (Shadow Bolt on one target 36 / 123 / 353). Paired with the Tome of Flesh (a defensive build). **Eclipse Ward**: +2 orbs, +0.25 m reach, ×1.5 damage, ×1.25 spin, and a caught bolt bursts for 1.5 × the orb's damage in 2 m (× Area): ~500 DPS with 6 in the band. **Soul Chains**: every 1.3 s (1.1 from Lv 5) soul lightning leaps from the staff to the nearest enemy within 14 m, then to the nearest unstruck one within 4 m (× Area; +1 m at Lv 4), up to 3 enemies (4 at Lv 3, 5 at Lv 6, 7 at Lv 8), each hit for 22 (Lv 2 +5, Lv 7 +7, Lv 8 +6) and slowed 25% for 1 s (× Duration; slows never stack per weapon: Shadow Blast's slow bookkeeping moved unchanged into a shared `SlowList`, its summaries identical). Paper DPS with the chain full: Lv 1 ~51 (17 alone), Lv 5 ~98, Lv 8 ~255. Paired with the Tome of Lingering. **Chains of the Damned**: +3 enemies, +1.5 m leaps, +15% slow, ×1.4 damage, ×0.8 interval: ~636 on a pack of 10. Look: the orbs are N1's orb sprites drawn around the necromancer's drawn position (`Weapon.bodies()`, a small view hook) with a glow and an orbit streak; a chain link is one jagged procedural bolt (a fifth shape in the effects shader, 0.18 s, re-jagged once), violet, grave green when evolved and ×1.5 wide. | Owner request; numbers TUNING. |
| Dec 3, 2026 | **Radiant Inquisitor and Banner Bearer** (the lead's brief: two kinds that ask something new of the movement; enemies always advance). **Radiant Inquisitor** (N1's Sanctum kind and sprite; 45 HP, 3.8 m/s): within 16 m it slows to 30% and raises its censer for 1.1 s while a crimson disc fills on the ground where the necromancer stood (with an aim line to it), then that spot burns as holy ground for 6 s: 2.4 m, 14 HP/s (scaled like contact damage) to feet on the ground inside it (less than 0.5 m up), every 5 s, at most 12 zones of the kind at once. A hop clears it, Grave Step's i-frames pass through, a slide burns: it rewards hop chains through a crowded map. Gold disc with a rim, fading out over its last quarter; the ignition flashes the blast ring. On the timeline from 2:30, 0.05 → 0.22 a second. **Banner Bearer** (N1's Crimson March kind and sprite; 120 HP, 3.6 m/s): every other enemy within 7 m of it (not bosses, not other bearers) takes an extra step toward the necromancer each tick of 40% of its own walk speed, so a pack around a banner closes 1.4× faster until the bearer dies (outrun it, or cut the bearer down); an enemy standing still (aiming, winding up) stays still. A dashed crimson circle on the ground shows the aura and a crimson ring pulses every 2 s. On the timeline from 4:30, 0.025 → 0.07 a second, plus 2 with the 5:30 footman wave and 3 with the 9:00 one. Both are added on top of the existing waves (none thinned). No elites of them yet. | Lead's brief; numbers TUNING. |
| Dec 3, 2026 | **Movement relics** (four new relics, 19 in all; the lead's brief: effects that change how a run plays, not flat stats). **Leaper's Skull** (rare): every 5th chained hop of the run fires 4 homing soul bolts per copy at the nearest enemies (25 damage × Damage, Shadow Bolt's flight; §6's own example). **Shroud of the Step** (common): each Grave Step leaves a 40-damage (per copy, × Damage) soul burst, 3.5 m (× Area), where it began. **Sled of Ribs** (rare): sliding at 12 m/s or faster cuts every enemy within 1.4 m (× Area) of the necromancer for 25 per copy (× Damage), each enemy at most every 0.5 s. **Gravedigger's Lodestone** (epic): ×3 Pickup Radius while sliding (+2 per extra copy), through `RunStats.add()` on and off. They read the motor's counters and flags (hops, Grave Steps, sliding) and never change the motor; icons are N1's (pack leap, grave step, sharpened bones, magnet). Adding them to the rarity pools changes which relics every seed rolls. | Lead's brief; numbers TUNING. |
| Dec 3, 2026 | **Summaries after the content batch.** Every seed's autotest summary changes: the new weapons are in the card pool, the two kinds are on the timeline (their spawns draw from the one RNG, so every later roll moves) and the relic pools grew. A run forced to old content (`--weapons=shadow_bolt --tomes=attack_speed`, seed 1) differs only through the new kinds and relic pools: it still clears (Sir Alaric killed at 455.9 s, was 456.6), 29 Radiant Inquisitors and 7 Banner Bearers spawned (no inquisitor came within its throw: the evolved bolt kills them first), different relics. New autotest lines: `orb_shield:`, `soul_chains:`, `holy_ground:`, `banners:` and the movement relics in `relics:`. | Measurement. |
| Dec 3, 2026 | **Save, title screen, Arsenal and unlocks** (owner: "I'd like a menu as well where you can turn off certain weapons ... The original weapons shouldn't be able to be turned off, but ones you unlock via achievements will."; "I think this is probably the last pass for original weapons. I think 8 weapons total is enough for the pool to not be diluted down enough that people only get what they want."; on relics and tomes: "Yes give some unlock conditions for sure, but let's do this more sparingly."; "Yes show the unlock conditions in the arsenal."). The eight weapons (the six of M1, Orb Shield, Soul Chains) are the **originals**: always offered, never switchable; every weapon added later is unlockable and switchable once unlocked (none exists yet; the self-check proves it with a test row). **Locks, sparingly** (`unlock_data.gd`, each met in one normal run): Leaper's Skull ← evolve any weapon, Sled of Ribs ← kill 1,000 enemies, Gravedigger's Lodestone ← reach level 30, Tome of the Pact ← defeat Sir Alaric, Tome of Fate ← survive 1:00 of the Reckoning (neither tome pairs with a weapon's evolution). **One path**: `Unlocks.offerable(Sim.blocked, id)` in the card draw and the relic roll; `Sim.blocked` is plain data set from the save before the run, never read from disk mid-run, so the same seed with the same set plays the same run; the autotest and the self-check use an empty set (everything offered; seeds 1-3 print the same summaries as before plus one `unlocks:` line). **Save**: one class (`SaveGame`) owns a versioned ConfigFile in `user://` (achievements, best counters, weapon switches); a missing, corrupt or other-version file gives the defaults. **Earning**: checked after every tick and at the run's end; a banner in the run, the list on the results panel; a run with any debug cheat earns and records nothing; the debug menu gains Unlock all and Reset save (with a confirm). **Title screen**: Play, Arsenal and the seed field; `?bot`, `-- --bot`, the autotest and Restart go straight into a run; the results panel gains Title (back to the title screen) beside Restart. **Arsenal**: Weapons, Tomes and Relics tabs; "Original" (no switch), a switch for unlocked extras, a dark silhouette with the condition and progress for locked items; switches are for weapons only. | Owner decisions; conditions and numbers TUNING. |
| Dec 3, 2026 | **Sound** (owner: "keep going"; the game was silent). View only (`Sfx`, `sound_data.gd`); nothing under `scripts/sim/` changed and no FxEvents kind was needed (the rest is read from the sim's plain data), so same-seed summaries are unchanged; the autotest and self-check never make it. N1's Kenney-built samples and three N1 songs are copied unchanged (sources in the README). Buses Master / Music / SFX by `set_bus_count()`, never `add_bus()` (N1's Web mute). 24 pooled voices, per-sound cooldown, voice cap and priority (N1's scheme), random take and ±pitch from the view's own RNG; distance attenuation from the necromancer (60 m cull), no panning. Events: casts, hits per weapon, deaths, blasts / bites / bursts, chain links; detected: slashes, arrows, hops with a hop-chain pitch ladder (§12, +4% a hop up to +40%), hard landings (> 9 m/s fall), Grave Step, crystals, gold, level-up, damage taken, the boss's arrival, new charge lanes / slam discs, the Reckoning, death, the clear; UI hover / click / back on every Button and Slider. **Wind** (§12 "movement sounds that rise with speed"): a generated filtered-noise loop, -34 → -6 dB and pitch ×0.6 → ×1.8 from 6 to 30 m/s horizontal, +4 dB in a Grave Step; a **slide scrape** loop while sliding. Music: title "Barrow Frost" (quiet), run "Where the Bells Rot" (N1's graveyard), crossfade to "The Crimson March" while Sir Alaric lives or the Reckoning runs; 9 dB duck under cards, the debug menu and Settings. On the Web nothing plays before the first click or key. All values first picks chosen without listening. | Owner ("keep going"), lead's brief. |
| Dec 3, 2026 | **Settings screen.** On the title screen and, in a run, from the debug menu's View tab (there is no pause menu). Master / Music / SFX volume, mouse sensitivity ×0.25-×3 (default ×1 = `MOUSE_SENSITIVITY`), invert look (mouse and stick), resting FOV 60-85° (default 70 = `CAM_FOV`; the speed widening and Grave Step kick stay on top), fullscreen (desktop restores it at launch; the Web follows the browser's state and never restores it), combat effects and 3D models (moved out of the debug menu). Saved by `SaveGame` in its own versioned `[settings]` section, read even if the rest of the file is another version; defaults on a missing / corrupt / other-version section, a wrong type gives its default, numbers are clamped. Reset save keeps the settings. Self-check item 21. | Owner ("keep going"), lead's brief. |
| Dec 3, 2026 | **Attack and idle animations in the game** (coordinator brief, after the authored `idle` / `attack` clips of commit f3a8b53). View only; same-seed summaries unchanged. **Skinned** (necromancer, Sir Alaric): an AnimationTree replaces the frozen feet-together pose and breathing sway: idle standing, walk moving (rate from ground speed, held in the air and sliding), cross-faded over 0.12 s. The necromancer's cast is a one-shot filtered to his upper body (Waist and below it), so his legs keep walking; it plays on a spell cast at most once per 0.45 s (casts in between are not shown). Sir Alaric's whole-body slam starts when his Hammerfall windup has 0.708 s left (read from his kit's slam timer; it seeks into the clip if less is left), so the hammer lands on the sim's hit; his charge keeps the walk; his continuous melee has no telegraph and no clip. **Baked crowds**: 8 attack frames (first to last pose) and 4 idle frames beside the 12 walk frames, with the far LOD for enemies; a model without a clip skips that set. Warrior ghosts are timed from the ghost's attack timer (`GhostHost.timer`): the wind-up plays over its last 0.208 s and the follow-through after the slash, so the hit frame lands on the slash tick; when the timer runs out with no enemy in reach the wind-up is cut short; a winding-up ghost faces its last slash's direction, and snaps to the slash. The warrior model's procedural lunge and twist are dropped (the billboards keep the lunge); the crescent stays. Recruits / footmen touching the necromancer play their attack every 0.55 s from first contact (lunge and lean dropped); a stopped crowd enemy idles. Draw calls in a busy scene 111 → 121. Every clip looked right in in-game screenshots, so no procedural version was kept. | Coordinator brief. |
| Dec 3, 2026 | **The necromancer has a slide pose** (owner: "We'll need a slide as well"). A scripted, looping `slide` action in `necromancer_rigged.glb` (1.0 s; hips drop 0.46 m, one leg out, torso leaning back, staff trailing at the left; the model origin stays on the ground). The view blends it over idle / walk while he slides on the ground (`ModelData.SLIDE_ANIM`, the "slide_mix" node in `WorldModels._tree()`, cross-fade `ANIM_BLEND`); the cast still plays on his upper body. In the air he still holds the walk pose. View only: same-seed summaries unchanged. |
| Dec 4, 2026 | **A circular, larger map** (owner: "I think it can be a bit larger, we're moving pretty fast most of the time so I'd like to hit the walls less. Also, maybe a circular map instead of a square one might help with this."). The 300 m square (90,000 m²) is a disc: a 436 m floor inside a rim that curves up like a skate bowl's edge (a 30 m transition, then grade 4) to 40 m at ~503 m across (~196,000 m², ~2.2×; it grew from a planned 410 m floor so the features fit). Arriving fast carries the necromancer up the rim and back in; the clamp at its top is a safety net that no measured ride reaches. Everything that used the square follows the disc (`Ground.clamp_inside()` / `clamp_floor()`): enemy spawns (on the floor), Sir Alaric's arrival and guard, charges, the bot's goals, the motor, the clutter, the mesh. Points of interest ×1.5 (`MapData.POI_DENSITY_SCALE`: 12 fonts, 18 coffins, 15 mounds) for the same density on the gentle floor; the Boss Gate at least 140 m out. The map is a `StageData` row (size, rim, feature counts, ground colours), so later stages bring their own (owner: stages 2 and 3, one after another in one run). The terrain mesh covers only the disc (119k triangles at the M0's 2 m quads; 45k before) and takes its normals from its samples, so it builds faster than before (~0.5-0.8 s with the clutter, 0.88 s before); the enemy spatial hash wraps (its per-tick cost had tripled with the map). | Owner request; sizes TUNING. |
| Dec 4, 2026 | **Terrain worth riding** (owner: "I want the map to look more finished? Right now its just a bunch of ramps. Let's add some half pipes and cool slides to go off of"). One pure height function per kind (`Features`): **half-pipes** running down a descent between curved walls (5-7 m; transition radius 7 m, upper part steep) and ending in a kicker, **quarter-pipes** (9.5-11 m, a deck and a gentle back), dug **bowls** with a berm and an exit lane (nothing is trapped), **roller lines** on a descent, **gaps** (kicker, pit, landing), a landmark **hill**, the **slide lines** (now 26-30 m tall so their backs stay rideable, ending in a kicker) and the ordinary **ramps** (10-15 m, backs at least 1.5 × height / 0.55). MapGen places the landmarks first, then the flow kinds in chains, each entry 14-34 m past the last one's exit and turned by at most 0.7 rad, around flat arenas at the start and the Boss Gate (the hills flattened to a quarter there). Speed comes from the physics alone: measured with a slide and no other input, a ramp 12 → 16 m/s, a line 12 → 19 (0.8 s of air off its kicker), a half-pipe 12 → 12 straight and 14 → 17 carving, rollers 12 → 13.5 (a shallower 4-6 m descent lost speed: there is no pumping), the hill 6 → 17, a gap cleared at 22 m/s (1.2 s air), a quarter-pipe sends 13-15 m/s back out and 25+ m/s over its lip. 16-18 of the row's 19 features fit on most seeds. Not built: overhangs, real crypts or graves as obstacles. | Owner request; shapes TUNING. |
| Dec 4, 2026 | **Walls are not ground** (owner: "Right now, walls can just be jumped up and boosted up at max speed, I'd like to keep the boosting but not the ability to stand on the wall or jump up it repeatedly to get to the top. Figure out a way to fix this"). Ground steeper than `WALL_GRADE_LO` 0.8 (39°, where the steep brake began) blends into a wall, fully one at `WALL_GRADE_HI` 0.95 (43.5°). On a wall the motor moves as a slide whatever is held (slide friction and gravity along the slope; the run keeps only (1 − blend)² of its say, so standing holds only to a grade of ~0.88), the steep brake fades out, no jump or landing re-jump works past a blend of 0.5 (no hop-chain credit) and no coyote jump after a wall, and rising speed above `RISE_SOFT_CAP` bleeds off at `RISE_OVERSPEED_DECAY` as in the air (only the uphill part of the speed is cut). So momentum still carries the necromancer up a face, off its lip if the lip is low, and back down otherwise; a standstill slides down (−20 m in 2 s on a 56° face), holding jump and forward gains nothing, a 20 m/s ride up a full wall rises 9 m and returns, the rim stops 48 m/s at ~24 m of its 40. The blend is smooth in position, so nothing flips tick to tick: the self-check counts no sawtooth in the speed over rides up and back, and the rendered half-pipe ride looked smooth. Every rideable face is built under `MapData.RIDE_GRADE` 0.55, and on grades up to 0.75 the motor's traces (run, hop, slide, Grave Step) are bit-identical to before. | Owner request; numbers TUNING. |
| Dec 4, 2026 | **Act I in one run** (owner: "work on a stage 2 and 3 map. The intention is to have the three stages happen one after another, so each act essentially is played out at one time."; on the flow: "Killing the boss opens a portal"; "10 minute clock is fine"; "Yeah, let's start with Act 1, if it looks good we'll iterate the others"; "Reckoning stays after each stage timer ticks down. going through the portal escapes it"). A run is the three `StageData` rows in order: the Desecrated Graveyard, the Crimson March, the Sanctum of Judgment. Each stage's map comes from the run seed and the stage number alone (`Sim._map_rng()`), with its own 10:00 clock (`Sim.stage_t()`), spawn timeline and Reckoning. The boss's death opens a **portal** at the Boss Gate (a 120 m soul-teal column of light and a ring, `PortalBeacon`; the HUD's gate marker turns into a teal "PORTAL n m"); walking into it (3.5 m) collects every crystal and coin still lying, heals 25% of max HP (`PORTAL_HEAL`) and takes the run on with the whole build (level, XP, weapons, tomes, relics, gold, stats) and run tallies kept; the enemies, shots, pickups, timeline, Reckoning and boss start over. Stage 3's portal is the victory ("Victory" results with the stage reached). **Difficulty by stage, one path** (`stage_data.gd`): enemy and boss HP ×1 / ×2.5 / ×6 (GDD §8's `DEPTH_HP_MULT`, moved into the rows), all damage to the necromancer ×1 / ×1.3 / ×1.6 (in `Sim.damage_player()`), spawn rates ×1 / ×1.15 / ×1.3, and the spawn timeline read 0 / 2:00 / 3:30 further on (`timeline_shift`: the later mix from the start, elites and the miniboss sooner, waves before the shift skipped, the last rates held to 0:00); the Curse stacks on top through its own path. First steps, not tuned to the bot. **Bosses** are a data id per stage (`boss`); Marshal Vael and Seraphine are not built yet, so stages 2 and 3 use Sir Alaric's row and kit renamed "Marshal Vael (placeholder)" / "Grand Inquisitor Seraphine (placeholder)" (`EnemyData` "vael", "seraphine"), with the stage's HP. **Stage maps** are rows for MapGen (feature counts, `shapes` overrides, `hill_scale`, ground / feature / sky colours as the hook for the later atmosphere pass, the clutter set): the Crimson March in trampled earth and crimson clay with three long slide lines, three long, shallower trenches (half-pipes), rollers, ramps, quarter-pipes and gaps, and N1's stakes, crimson standard, barricade and brazier as clutter; the Sanctum in pale and gilded stone, a fifth of the hills, a great bowl (22-26 m floor, 7-8 m deep), wide crisp ramps and quarter-pipes, gaps, and N1's crypt pillar, gargoyle and bronze brazier. Stairs and terraces would be walls in a heightfield (section 15.0 "Walls are not ground"), so wide ramps stand in for them. Unlocks are per run as before ("Defeat Sir Alaric" counts any stage boss, and Sir Alaric always comes first; "Survive 1:00 of the Reckoning" on any stage). The autotest plays stage 1 unless `--stages=N`; `--stage=N` starts on stage N with a mid-run build; one `stage:` line per stage. The debug menu has "Open portal" and "Next stage". A `--stages=3 --god` bot run on seed 1 cleared all three stages. | Owner request; multipliers and maps TUNING. |
| Dec 4, 2026 | **Curse Skulls** (owner: "Little skulls you can activate to increase difficulty/curse"). 10 per depth (about the coffins' count; a fixed count until the map has an area-based density helper), placed by `PoiGen` after `MapGen` from **its own seeded stream** through `MapGen._spot()`'s rules, so the older objects keep their positions and the sim's RNG is untouched. E adds one stack to `Sim.curses` for the rest of the run, no cap but the skulls on the map; stacks add: per stack enemy HP +12% and contact damage +8% (enemies spawned **after** it, the boss and the Reckoning's included; those already alive keep their stats), the spawn timeline's rate +10% (added to 1 + the Curse stat), XP and gold collected +15% (`Sim.collect()`, gold keeps its fraction). Read in `Spawner.spawn_at()` / `step()` and `Sim.collect()` only. The used skull stays with crimson eyes; a crimson pulse and a low knell on use; HUD: a lit skull ×N under the gold. The bot ignores skulls; `--curses=N` activates N (60 s, then every 45 s). Same-seed summaries change only by the `objects=` count and the new `curses:` line. | PoiData (TUNING). |
| Dec 4, 2026 | **Coin Jars** (owner: "jars with coins in them"). `PoiGen` places them last, from its own seeded stream: 20 clusters (centres through `MapGen._spot()`, spaced from every other object but not from each other) of 2-4 jars within 2.5 m, about 60 a map. Plain parallel arrays (`CoinJars`, `Sim.jars`), not MapObjects: no Interact, no prompt, they block nothing. A jar breaks when the necromancer's feet pass within 0.9 m of it along this tick's path (last tick's position to this one's, so a 40 m/s Grave Step cannot skip one) no higher than 0.7 m above its base: walking, sliding, Grave-Stepping or landing on it; a hop clean over it misses. His attacks do **not** break jars (they are not enemies and `Sim.damage_enemy()` works on swarm slots only; not nearly free, so skipped). A broken jar spills its gold as ordinary 1-gold pickups scattered up to 0.9 m by the sim's RNG (the magnet, sound and the curse's step work as usual), with a clay-coloured shard burst and a crack. Gold: 1 / 2 / 3 at 70 / 20 / 10 %, a rich jar (2 %) holds 8: about 80-120 gold on a map against ~110-150 that kills drop over a full run, so a player who breaks every jar roughly doubles his gold and a typical run adds a fifth to a third; the bot does not seek them (it broke 0-5 per run). Same-seed summaries change by the new `jars:` line and, once a jar breaks, everything after (its scatter draws from the sim's RNG); the older objects keep their positions. | PoiData (TUNING). |
| Dec 4, 2026 | **Atmosphere and a finished world** (owner: "I want the map to look more finished?"; "Some fog and effects would be nice as well"). View only (`atmosphere_data.gd` keyed by stage id, `Atmosphere`, `shaders/terrain`, `sky`, `motes`, `mist`); nothing under `scripts/sim/` changed and both same-seed summaries (`--seed=1`, `--seed=1 --stages=3 --god`) are identical. **Fog:** the Environment's depth fog (`FOG_MODE_DEPTH`, which the Compatibility renderer supports in 4.3; no volumetric fog there), clear to 55 m (enemies, telegraphs and pickups within ~60 m are untouched), full at 270-300 m, so the far rim melts into the sky's horizon, which is the fog colour exactly; additive effects, ghosts, motes and the portal beacon take no fog (they would add the fog colour as a grey quad). **Sky:** a sky shader per stage: horizon (fog colour) → mid → zenith, a moon or sun disc with a halo, stars, cloud / smoke bands (a projected layer, no seam), light shafts; only the gradient in the radiance pass (ambient comes from a colour, nothing reflects the sky). **Light:** a low moon or sun per stage (24-26° up) so half-pipes and ridges read, and its ambient; a directional shadow map (2048 px, 45 m) on desktop Full only. **Ground:** per stage tones by slope (rideable faces a worn tint; from grade 0.65 to `WALL_GRADE_HI` the wall colour, so a wall reads as a wall), the rim's tone, stepped large-scale noise made per vertex (brightness, patches of a second tone, the coarse checker fading out in patches, fainter checker per stage), hollows (a vertex below the average of the heights 10 m away, measured when the mesh is built) darker with a pale drifting mist that glows a little. **Mist sheets** (Full): up to 360 soft flat quads stacked three deep over the deepest hollows inside the rim (bowls, the half-pipes' feet), fading near the camera and edge-on. **Motes** (Full): 200-260 per stage in a 36 m box around the camera, placed on the GPU from fixed random numbers and TIME (one draw call, no CPU per frame), stretched along the camera's velocity into streaks at speed: soul-teal wisps (Graveyard), embers and ash (March), light motes and dust (Sanctum). **Arrival:** each stage starts with a 1.6 s fade from its fog colour and its name as a gold title card (it replaces the HUD's name under the clock). **Setting** "Atmosphere: full" (default on; off = Low: fog, sky and light only). Billboard clutter casts no shadow (a map-wide layer would redraw every quad into the shadow map, and a camera-facing quad's shadow turns with the camera). Costs (xvfb + Mesa llvmpipe, 1280×720, bot run, wall-clock frame times; software rendering, so pessimistic and fill-bound): empty scene 75 ms before → 81-83 ms Low → 107-116 ms Full, draw calls 84 → 83 → 113; 250 enemies 124-126 → 129-134 → 155-167 ms, draw calls 124 → 123 → 168; almost all of Full's cost is the shadow map (the motes and mist were within noise; 4096 px cost ~25 ms more). The Web build (headless Chromium, SwiftShader) loads and plays with no console errors; it has no shadow map even on Full (`SHADOWS_WEB`, unmeasured on a real GPU). Not built: worn paths along the flow lines (the generator keeps no chain order), real light shafts in the world, moving cloud shadows. | Owner request; numbers TUNING. |
| Dec 4, 2026 | **Marshal Vael and Seraphine** (owner: "Yeah, let's start with Act 1, if it looks good we'll iterate the others"; replaces the placeholders of "Act I in one run"). Both bosses are built (section 7 "Stage bosses"). **One boss interface**: `BossKit` (`enemies/boss_kit.gd`, extends `CovenantKit`) holds what every stage boss shares: arrival on `Sim.boss_requested` on its own stage, fixed HP = its row's base `hp` × the stage's `hp_mult` (base rows are before the multiplier, nothing is counted twice; damage numbers are before the stage's `damage_mult`, applied once in `Sim.damage_player()`), the held spawn timeline, its melee, `stage_log`, `clear_depth()` on death, the HUD bar, and **strikes**: telegraphed ground hits (`lane`, `disc`, `judge`, `wall`) with a warning, a one-time hit or a burn, a turn (beams), a radius change (the closing ring) and a jump clearance, all through static hit tests (self-checked) and `Sim.damage_player()`. `AlaricKit` now extends it (behaviour unchanged); `Sim.stage_boss()`, `BossBot` and the autotest's `boss:` line read `BossKit` (each boss adds its counts). **Numbers** (`boss_data.gd`, all TUNING): Vael 22,000 HP (55,000 on the March; Sir Alaric's base), Arrow Storm every 8 s (5 lanes 5 m wide, 5.6 m apart, 60 m long, 1.4 s warning, 0.35 s between lanes, 14 damage), Phalanx every 26 s (7 soldiers, 3 of them Shielded, 1 s mark), Holy Standard every 22 s (6 s, 12 m aura, +70% enemy speed, ×1.5 damage taken through a new `EnemyBehavior.damage_taken_mult()` read once in `Sim.damage_enemy()`), Last Stand at 50% (cooldowns ×0.7, a second sweep 0.9 s later from the other side, Templar Charges every 12 s: 3 Templars 15 m out, 1.5 s lanes, their own charge forced through `CovenantKit.force_charge()`). Seraphine 30,000 HP (180,000 in the Sanctum, the longest fight), phases at 66% / 33% (cooldowns ×1 / 0.8 / 0.65), beams every 9 s (34 m, 2 m wide, 1.4 s warning, 3 s burn turning 0.6 rad/s, 18 damage, clear 0.6 m), Judgment every 15 s (20 m, 3 safe discs of 2.8 m at 6-11 m, 2.6 / 2.3 / 2.0 s, 30 damage), Blink every 11 s (12 m from the necromancer, 1.2 s mark, a nova ring from her row's `slam`: 20 damage, jump it), the Last Light ring 45 → 16 m at 1.2 m/s, 30 HP/s outside. A `--stages=3 --god` bot run (seed 1) kills Sir Alaric in 72 s, Vael in 80 s, Seraphine in 91 s; not tuned to the bot. **Spawns** are held during both fights like Sir Alaric's (their adds are their own); this also fixes a bug: every boss kit used to set `Spawner.held`, so the placeholders' empty kits released the hold during Sir Alaric's fight too, and only the stage's own boss sets it now. Likewise `BossBot` fought the first boss kit in the list, so it never fought the placeholders; it now reads `Sim.stage_boss()` and also steps out of any strike mark (nearest uncovered point, or a safe disc). A boss standing still on purpose (Vael holding his ground or planted, Seraphine casting) sets its stuck-check travel to INF for that window. **Look**: N1's `vael.png` and `seraphine.png` as billboards (4.3 m and 4.7 m tall); new marks in `HazardMarks`: a burning beam (gold with a pale core), a Judgment (a darkening crimson disc with soul-teal safe discs), the closing ring (a gold band, a faint burn beyond); flashes and sounds per strike tag (`FxData.WEAPON_COLORS`, `SoundData.BLAST_SOUNDS`, existing samples); a Judgment plays the telegraph sound. Unlocks unchanged ("Defeat Sir Alaric" still counts any stage boss, and he always comes first). | Owner request; numbers TUNING. |
| Dec 4, 2026 | **Levels to 50 and 99** (owner: "Make it so the items and tomes can keep leveling up to 50 for weapons and 99 for tomes. Let's find a new way to do evolutions"; a run is now three 10:00 stages and reaches well past level 100). `WEAPON_MAX_LEVEL` 8 → 50, `TOME_MAX_LEVEL` 5 → 99. Levels 2-8 (weapons) and 2-5 (tomes) are unchanged. Past Lv 8 a weapon takes its row's `beyond` list as a cycle (mostly flat damage steps, a small interval step, one reach / radius / pierce step, one count step), each step held to the row's `beyond_limit` (counts small: 5 bolts, 5 warriors, 4 spears, 4 archers, 6 hounds, 6 orbs, 9 chain links; intervals no lower than 0.5 / 0.6 / 0.8 / 1.5 / 0.8 / 0.65 / 0.35 / 0.9 s); a step on a stat at its limit gives the damage step instead, so no card is empty. On paper (common cards, the Damage stat 1): Shadow Bolt 353 / 634 / 950 / 1250 DPS at Lv 8 / 20 / 35 / 50 on one target, Skeleton Warrior 320 / 583 / 887 / 1217 per enemy in the arc, Bone Spear 150 / 272 / 391 / 537, Shadow Blast 33 / 54 / 84 / 119 per enemy (radius 6.1 → 7.3 m), Skeleton Archer 153 / 277 / 413 / 562, Bone Hounds 200 / 352 / 537 / 743 per enemy bitten, Orb Shield 56 / 84 / 131 / 188 per enemy in the band, Soul Chains 255 / 418 / 683 / 933 with the chain full: Lv 50 is ×3.4-3.8 of Lv 8, about linear. Evolved weapons keep their base row's cycle. Past Lv 5 a tome gives its row's `beyond` share of its step (Damage, Attack Speed, Area, Duration, XP Gain, Strike Range 15%; Max HP 25%; Pickup Radius, Luck, Curse 20%; Ghost Count 10%), and every stat has a ceiling (`StatData.CAP`, applied once in `RunStats.add()` to every source). Common-card values at Lv 5 / 25 / 50 / 99: Damage ×1.5 / 1.8 / 2.18 / 2.91; Attack Speed ×1.4 / 1.64 / 1.94 / 2.5 (cap 2.5); Area and Duration ×1.5 / 1.8 / 2.18 / 2.91 (cap 3); Max HP 200 / 300 / 425 / 670 (no cap); Move Speed ×1.25 (the Tome of the Shade stops at Lv 5: the owner-accepted movement goes no further than before); Pickup Radius 6.75 / 9.75 / 13.5 / 20 m (cap 20); Luck 0.75 / 1.35 / 2.1 / 3.57 (cap 4); XP Gain ×1.5 / 1.8 / 2.18 / 2.91 (cap 3); Ghost Count +5 / +7 / +8 / +8 (cap 8, from Lv 35); Strike Range ×1.5 / 1.8 / 2.18 / 2.5 (cap 2.5); Curse 0.5 / 0.9 / 1.4 / 2.0 (cap 2). Rarity multiplies these gains as before. A tome at its top level or whose stat sits at its cap is not offered. The card shows the exact gain of the next level (`Weapon.next_gains()`); the HUD slots show two-digit levels; the debug menu has +10 for weapons and tomes. The bot's level bonus for a weapon upgrade stops at Lv 8 (so a high weapon never outranks a new weapon). Enemy numbers, stage multipliers and the XP curve are untouched (owner: never tune to the bot); rebalancing for the stronger late builds is a later pass from playtests. Runs that stay below the old caps are unchanged (seed 1's default summary identical). | Owner request; steps and caps TUNING. |
| Dec 4, 2026 | **Evolutions: Ready and Mastered** (owner: "Let's find a new way to do evolutions"; on the lead's options A, a gold "Evolve" card at a milestone, and C, an evolution altar with a challenge wave: "Lets go with a mix of A and C. Maybe a free coffin on miniboss and boss kills?"). Two tiers, three routes, one function (`Arsenal.evolve()`). **Ready** = weapon Lv 8 + its paired tome Lv 5 (the old recipe, `EVO_READY_*`): a **coffin** evolves the first Ready weapon (else a relic), and an **Evolution Altar** (`EvoAltar`, `ALTARS_PER_DEPTH` 2 per stage, placed by PoiGen after the Coin Jars so nothing older moves; N1's sacred altar as its billboard; a 90 m gold column of light, bright while it can be used): pressing E with a Ready weapon starts a challenge of `ALTAR_CHALLENGE_TIME` 25 s, three waves (0 / 8 / 16 s) of 8 enemies (+3 per stage after the first) in turn from the Shielded Footman, Splitting Purifier, Templar, Shielded Footman, Splitting Purifier, Footman at ×1.2 HP and damage on top of the usual scaling by stage time, stage and curse, 20 m out on a golden-angle spiral (no RNG), marked with gold rings; a gold ring wall at 27 m; 4 s outside it in a row fails (the altar goes cold 90 s, nothing evolves, the enemies stay); lasting it out evolves one Ready weapon (the only one at once, else a card screen of Evolve cards for the Ready ones), then the altar rests 30 s and can be used again. One challenge at a time. HUD: a gold "ALTAR n m" marker on the nearest usable altar while a weapon is Ready, a countdown under the clock (crimson "BACK TO THE ALTAR" with the seconds left when outside), a won / failed banner and sound. **Mastered** = weapon Lv 15 + paired tome Lv 10 (`EVO_MASTERED_*`; the Tome of the Shade, which stops at Lv 5, counts at Lv 5): a gold **Evolve** card for it is guaranteed on every level-up offer until taken (one per offer, the first Mastered weapon in slot order; it takes a card slot); the route that needs no map object. **Free coffins**: the miniboss's death drops a free coffin where it fell (replacing its direct evolution), and each stage boss's death one 7 m beside the portal toward the map's start; free coffins cost nothing and do not raise the next coffin's price. The pairing boost ("Evolutions within reach") now stops once the weapon is Mastered or evolved (else, with 50 / 99 caps, it would crowd every offer for the rest of the run). Card hints: upgrade cards of a weapon and of its paired tome show the progress ("Evolution: Lv 6/8 + Tome of Haste 3/5, then an altar or a coffin"; then "Ready: an altar or a coffin evolves it. Evolve card at Lv 9/15 + Tome of Haste 5/10"); section 6 keeps recipes discovered, so the evolved form's name shows only on the Evolve card itself. The HUD's weapon level turns gold when Ready. The bot takes an Evolve card when offered (it is always forced onto the offer), raises a held weapon's paired tome ahead of weapon upgrades until the weapon could be Mastered, opens free coffins at any distance (the boss's before the portal), and with a Ready weapon and no coffin it can pay for starts the nearest usable altar within 130 m and loops inside the ring. Autotest: `--altar-at=T` forces a challenge each stage (the necromancer put down at the altar), an `altars:` line, the `evolutions:` line names the route and the stage time, `pacing:` adds levels at stage ends, top weapon / tome levels and Mastered times, `cards_offered:` an `evolve` count. | Owner request; thresholds and challenge numbers TUNING. |
| Dec 5, 2026 | **Six more spells** (owner: "start adding all the content that we decided on at the beginning"; section 5's shapes): **Flaming Sword** → Sword at the Gate (slash: HIS big flaming swing ahead of his facing on a 1.4 s beat, forehand / backhand, a burning arc left behind from Lv 4; evolved it also cuts behind), **Death Ray** → Event Horizon (a beam turning a full circle in 1 s, each enemy struck once a turn, 11-14 m; evolved two turns a cast), **Meteor Call** → Extinction Event (a 1 s circle on the densest pack, led toward him, then one hit; evolved a ring of four smaller strikes), **Plague Cloud** → Pestilence (clouds on packs ticking every 0.5 s; evolved, rot that leaps enemy to enemy, 24 at most), **Wither** → Necrotic Blight (an aura ticking every 0.5 s; its "shreds armour" is a **vulnerable** multiplier: enemies inside take +15-30% from every other weapon, read once per hit in `Sim.damage_enemy()`, never stored or stacked, +80% at most; evolved wider, +45%, slows), **Soul Siphon** → Soul Rapture (tethers on the strongest enemies in range, broken out of range, healing a share of the drain held to 2-4 HP/s, 6 evolved, an integer so rarity never raises it). Paired tomes: Ruin, Insight, Reach, Lingering, Flesh, Hunger (never a locked tome). All six are unlockable: kill 500 / level 15 / 0:30 of the Reckoning / evolve two / 200 gold (a new `gold` counter) / two stage bosses in one run. Damage balanced on paper against the eight originals (row comments), never against the bot. | Owner request (M2 content wave); values TUNING. |
| Dec 5, 2026 | **Five more summon classes** (owner: "start adding all the content that we decided on at the beginning"), each rebuilt in the reworked style of the Warrior, Archer and Hounds (§15.0 "Skeleton Warrior rework", "Skeleton Archer and Bone Hounds rework"): a small squad on posts, one readable attack on a timer, any travel a fixed path out and back, never a free body (unhurtable, blocks nothing). **Skeleton Mage** (inner ring, 1 → 3, Lich +1): lobs an orb at the densest pack within 16 m of the necromancer (`GhostAim.densest()`, claimed packs passed over while others are in reach), the aim led toward him by the centre enemy's walk over the 0.6 s flight (`SkeletonMage.lead_point()`), bursting for 36 on every body within 2.0 m (× Area); per enemy in the burst Lv 1 / 8: 18 / 110 DPS (×3.4 by Lv 50). **Corpse Abomination** (ring, 1 → 2): leaps from its post onto the densest pack within 6 m (the hounds' out-and-back arc, 0.3 s each way, 2.2 m high) and stomps 60 on every body within 2.2 m, staggering 60% for 0.8 s × Duration (`CorpseAbomination.stomp()`); 23 / 91 per enemy in the ring (a first 0.4 s leap landed on empty ground in the all-weapons evolved fight: 0.3 s). **Grave Rogue** (ring, 1 → 3): dashes a straight lane from its post through the nearest enemy to 6 m out and back (0.15 s each way, flat), cutting 30 on every body within 0.7 m of the lane (`GraveRogue.in_lane()`) plus a bleed of 60% of the cut over 3 s, paid in 0.5 s pulses through `Sim.damage_enemy()` (`BleedList`); 32 / 216 per enemy on the lane, cut and bleed. **Crypt Gargoyle** (1 → 3): circles 3.5 m above the necromancer on a 3 m orbit turning 0.9 rad/s (`SummonClass.ghost_pos()`, a new overridable hook the view draws idle ghosts at) and dives on the densest pack within 14 m (0.45 s down, a ring on the mark, 0.45 s back), 50 on every body within 1.8 m in 3D (so it alone would reach fliers at height; none exist yet); 21 / 123. **Frost Wraith** (ring, 1 → 3): chills every body within 2.4 m of its post 30% (refreshed every 0.25 s) and every 3 s locks the densest pack within 5 m of its post in ice, 24 damage and a 95% slow for 1.2 s × Duration (a boss or the miniboss at most 35%: `GhostAim.slow_share()`; the abomination's stagger is capped at 30% the same way); 8 / 44 per enemy frozen, a control class. **Evolutions:** Lich (+1 caster, +0.6 m burst, ×1.5), Bone Colossus (+0.8 m ring, 80% for 1.5 s, ×1.6), Shadow Reaper (+2 m lane, +0.3 m width, bleed 100%, ×1.4), Cathedral Horror (+1 m dive that staggers 50% for 0.6 s, ×1.6, ×0.85 interval), Winter Revenant (+0.6 m chill and ice, ×1.5, and an enemy that dies frozen shatters for the freeze hit on every body within 2 m, at most 6 a tick). **Pairs:** Tome of Insight (Mage, N1's Lich paired with an XP passive), Flesh (Abomination), Fate (Rogue), Hunger (Gargoyle), Lingering (Wraith). **Unlocks:** level 12 (Mage), 600 kills (Abomination), two evolutions (Rogue), two stage bosses (Gargoyle), 0:20 of the Reckoning (Wraith), all in one run. Art: N1's summon sprites and icons, unchanged. Same-seed summaries change for every run whose offers include them (all unlocked in the autotest). | Owner request; numbers TUNING. |
| Dec 5, 2026 | **Army synergies** (GDD §6): a synergy is on while both of its classes are held at Lv 2 or higher (`synergy_data.gd` rows, `Synergies.is_active()`), with one place a bonus applies (`Synergies.mult()`, read by `Weapon.hit_damage()` for damage and `Weapon.attack_interval()` for the interval). **Steel and Sorcery** (Skeleton Warrior + Skeleton Mage): +15% damage to both. **Hunting Party** (Skeleton Archer + Bone Hounds): both attack 12% sooner (interval ×0.88). **Earth and Sky** (Corpse Abomination + Crypt Gargoyle): +20% damage to both. Hinted, never secret: a class's cards carry a soul-teal line naming its synergy, partner and level (or "Synergy active"), and the HUD lists the active ones above the weapon slots. Modest on purpose: each is worth about one weapon level. | Owner request (GDD §6 version 1 scope); numbers TUNING. |
| Dec 5, 2026 | **Meta: Soul Ash, quests, the Ossuary, characters, the Codex** (M3 row of §14; owner: "start adding all the content that we decided on at the beginning"). Everything is meta / view / save; a run receives only plain data fixed at its start (`Loadout.build()`: character, starting weapon, stat modifiers through `RunStats.add()`, innate id, charges; plus `Sim.blocked`), so the autotest (the Gravecaller, nothing bought, everything unlocked, never the save) prints today's summaries plus one `meta:` line. **Soul Ash** (`meta_data.gd`): 0.04 per kill, 60 per stage boss, 15 per miniboss, 50 per stage cleared, 150 for a victory, then +5% per curse stack (the Pact's reward); banked at the run's end, kept on death, none for a cheated run; breakdown on the results panel. **Quests** (65): the five achievement locks unchanged plus 60 rows (`quest_data.gd`) from the first hour to the long term, read from one counter set (`Quests.counters()`, a superset of `Unlocks.counters()`, which stays as it was) in one run or over all runs (`scope: life`, the save's totals); rewards Soul Ash (~6,300 in all), a character, or an item; every lock row (including the weapon rows other content adds) is a quest automatically. No new item locks (owner: unlock conditions "more sparingly"). Banner in the run, list and progress on the results panel, a Quests screen with a filter. **Ossuary**: six flat upgrades × 5 levels (Max HP, Damage, Attack Speed, XP Gain, Pickup Radius, Luck; no movement stat, no gold stat since none exists) and Reroll / Banish / Skip × 3 levels, prices ×1.5 / ×1.8 per level, 23,298 Soul Ash for all (~17 good runs plus the quests; set on paper, not on the bot), Refund all with a confirm. Charges act only on rolled level-up offers: Reroll redraws with the sim's RNG, Banish removes a new weapon or tome from this run's pool and redraws for free, Skip passes; the bot uses none. **Characters** (`character_data.gd`, the innate hook `Innates`): Gravecaller (baseline), Bone Oracle (Bone Spear; +1% damage per m/s above 10, max +30%; -10 Max HP; quest: 35 m/s), Wither Witch (Plague Cloud with a Soul Chains fallback while it is not in WeaponData; +25% Duration; quest: 3 curses in a run), Houndmaster (Bone Hounds; +1 hound, not one per class level as §9 had it, which would outgrow the class; +10% Strike Range; quest: Bone Hounds Lv 8). The necromancer model tinted until models exist; portraits from N1. **Codex**: weapons, evolutions (undiscovered until obtained, no recipe shown), tomes, relics, enemy kinds with kills, bosses, points of interest; from the data tables; recorded at a run's end. **Save v2** migrates v1 (unlocks, bests, switches, settings kept). Debug: +1000 Soul Ash, Complete all quests (no Soul Ash paid; like Unlock all, neither marks the save). | Owner brief; numbers TUNING. |

### 15.1 Open Questions for the owner

2. **Folded weapons as skins or alternate versions** (owner idea, "maybe"). Two ways to do it:
   a **skin** is cosmetic only (the Draugr Thane's sprite on the Warrior; the cheap one, N1's
   skin rule), an **alternate version** is the same shape with one changed rule (the Thane's
   strikes slow), unlocked in the Ossuary and chosen before the run. Recommended: skins first,
   since the sprites exist; alternate versions only where the changed rule is worth a choice.
3. **Story.** Sequel after the First Spring, a prequel, or no stated link? It decides whether the
   Crimson Covenant is the right first enemy, and why the army is ghosts now.
4. ~~**Run shape.**~~ Resolved (section 15.0, Dec 4, 2026 "Act I in one run"): the three Act I stages × 10:00 one after another.
5. **Leaderboards and a daily seed** in version 1?
6. **Co-op** is out of version 1 in this draft. Agree?
7. **Engine version**: stay on Godot 4.3 like N1, or move to the newest 4.x?
