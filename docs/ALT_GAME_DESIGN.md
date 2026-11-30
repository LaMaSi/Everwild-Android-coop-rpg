# Everwild Alt: game design (handover document)

Status: agreed with the designer on 2026-11-30 in a Q&A. This document **replaces** the
gameplay described in `DESIGN.md`, `GOALS.md`, `PROGRESSION.md` and `WORLD_VARIETY.md` for
the alternate game. Those older files describe the original Everwild (real-time combat,
island hopping) and are kept only for reference and for the parts listed under "Kept".
Where this file and an older one disagree, this file wins.

"Decided" means the designer chose it. "Proposal" means a recommendation that still
needs the designer's confirmation. "Placeholder" means: build something simple now, the
designer will refine it later.

---

## 1. The vision

A **cozy fantasy co-op RPG for two people sitting next to each other**, each on their own
Android phone, on the same Wi-Fi. The game's job is to spark interaction **in real life**:
discussing strategy, roleplaying their characters, arguing about a choice, planning
together. It behaves a little like a game master at a table.

Design principles:
- **Talk over reflexes.** Nothing that matters needs fast fingers. All fighting is turn based.
- **Short waits are fine.** Reading a description or letting the partner act first in a
  battle is not "waiting" in a bad sense. Long idle times are.
- **Cooperation is central**, but neither character depends completely on the other.
- **Each phone may know different things**, so players have to tell each other.
- **Cozy, with real but gentle stakes.** Losing costs something, never everything.
- **Modest phones:** small areas, few objects, cheap effects.

## 2. Kept from the original, dropped, reshaped

Kept (reuse as they are):
- All pixel art in `assets/` and the generators in `tools/` (characters with recolour masks,
  biomes, props, buildings, docks, weapons, UI, fonts), `scripts/ui/ui_theme.gd`.
- Character creation: name, sprite, two colour swatches, six attributes, feats and flaws
  bought with a point budget, a personal ambition (`scripts/ui/character_creation.gd`,
  `data/feats.json`, `data/rules.json`, `data/ambitions.json`, `scripts/character/`).
- LAN co-op (`scripts/net/`): host and guest over Wi-Fi, UDP announce plus ENet, the host
  runs the world, each character stays on its owner's phone, shared XP, trips need both
  players.
- Main menu, worlds and characters saved separately, last world resumed on launch.

Dropped:
- Real-time combat entirely: weapon swings, dodge, real-time spells, the real-time slime
  and scorpion behaviour, contact damage, knockback. **No fighting happens in real time.**
- The open island graph with walkable wilderness and exits as the way to explore.

Reshaped:
- Islands and biomes become **regions** with a **city** each; the biome art becomes city
  styles, scene pictures and battle backdrops.
- The town/building generator (`building.gd`, settlement code) builds the walkable cities.
- Island exits become **city gates and docks** that start an expedition.
- The slime becomes the first turn-based test enemy (section 8).

## 3. Core loop

1. **City (real time, free movement, no fights, about 5 to 10 minutes).** Each player walks
   around on their own: takes jobs, shops, eats at the tavern, hears rumours, visits their
   home. Players may split up and do different things that help the shared trip.
2. **The gate.** Both players must be at the gate (or dock) and confirm to leave. (The
   existing "trips need both players" logic.)
3. **Expedition (shared, turn based, about 15 to 30 minutes).** A **route map** of nodes:
   story scenes, battles, camps, discoveries, and a destination (another city, a job's
   goal, a dungeon's end).
4. **Arrival or return.** Rewards, story results, and **the city changes** because of what
   the players did (a shop reopens, a bridge is repaired, a new district or route opens).
   The city reacting to expeditions is what keeps the city from becoming "a menu with legs".

## 4. The world: cities, regions and travel (decided)

- The world has **several cities**, each in its own region with its own biome (grass, snow,
  desert art already exists), its own people, services, jobs, prices, rumours and local
  problem.
- **Exploration happens through travel.** Moving between cities is an expedition on a
  branching route map. New places are found on the way and stay on the **world map**:
  ruins, a hermit, a hidden grove, a shrine. They can be revisited and remember what
  happened there.
- Tavern rumours and job boards reveal new routes and places, so the city feeds
  exploration and exploration feeds the city.
- Regions and routes are **generated once per world and saved** (seed plus changes);
  leaving never rerolls them.
- Proposal: crossings between islands use the dock art (a ship trip is an expedition with
  sea scenes). Walkable outskirts around a city are not planned for now.

## 5. Cities (real-time mode)

- Top-down walking with the existing d-pad and the existing player and camera code.
  Only the Interact button is needed; attack, spell and dodge buttons are removed here.
- Cities are built from the existing settlement generator: streets, buildings with doors,
  wandering NPCs. Walking to a door and pressing Interact opens a menu (no interior maps).
- Large cities are split into a few **districts** with a short loading screen between them,
  to stay light on phones.
- Services (decided): shops (gear, potions, food, selling), healer, inn, **tavern**
  (rumours, jobs, meals that give an expedition buff, chatting with regulars; tavern games
  later), **job board / guild** (requests that unlock expeditions and routes).
- Both players move independently; the guest sees the host moving (existing co-op code).

### Homes and ownership (decided)

- **Tavern room:** rent a room temporarily (per night). Cheap, small storage.
- **Houses:** each character can buy their own house in a city. Roleplay matters here:
  adventurers do not have to share a house; they can **invite each other over**.
  Players may also buy a **shared** house together.
- The world lives on the host's phone, so every house is stored in the world with its
  **owner character id** (or two ids for a shared house). Only owners (and invited guests)
  can enter, store items and decorate.
- Open (technical): items stored in a house belong to the world on the host's phone, so the
  guest only reaches them when playing in that world. Acceptable for now; say so in game.
- A house is decorated with trophies from expeditions. Building up a home or a guild hall
  is one of the long-term goals (section 12).

## 6. Expeditions and the route map

- The route map shows nodes connected by paths, like a small branching board. Players move
  together along it, node by node. At a fork, choosing the path is an **Agreement**
  decision (section 7).
- Node types, each with a visible icon: **Story scene**, **Battle**, **Camp**,
  **Discovery** (a place that is saved to the world map), **Destination**.
- **Players choose how much to fight (decided):** battle nodes are shown on the map, so
  players can pick a calmer or a more dangerous path. Battles give more XP and loot.
- Some nodes may be unknown ("?") until a rumour or a character's perception reveals them.
- Expeditions start at a city gate or dock and end at another city or back home.

## 7. Story scenes and decision types (decided)

A scene shows a pixel-art picture built from existing biome and prop art, a short text
(2 to 4 lines; reading is fine, walls of text are not) and choices. **Every decision shows
its type on screen** with its own icon and colour:

### Agreement (shared outcome, both must agree)
- Used when the outcome must be the same for both and both must know it in advance.
  Example: what to do with a captured bandit (free him, take him to the city guard, or
  kill him).
- Before confirming, each option shows **what will happen** (consequences in plain words).
- Each player picks. If both pick the same option, it happens.
- **If they pick different options (decided): a charisma tiebreak.** Both characters roll
  charisma (plus bonuses from feats and flaws); the winner's option happens. The game shows
  a short description of **the character convincing the other**, written for that option,
  for example: *"Mira crouches next to Bram. 'If we let him go, he warns the others. We
  bring him to the guard.' Bram sighs and nods."* Proposal: players may still change their
  pick after seeing the partner's choice, before both press confirm.

### Individual (each player decides for themselves)
- Used when each character can act differently and the outcome is personal.
  Example: a cursed-looking statue: one touches it, the other does not; only the one who
  touched it is cursed (or blessed).
- Proposal: the partner sees **what** you did ("Mira touched the statue"), but the result
  appears only on your own phone, so you choose whether to tell.

### Team (combined into a combo outcome)
- Each player picks their own action (options depend on attributes, feats, flaws, items,
  ambition); the **two picks combine** into one outcome.
  Example, bandits on a bridge: intimidate + sneak around = a flanking surprise;
  bribe + intimidate = they take the gold and still distrust you.
- Every Team decision has a table of combinations. If a pair is not listed, each action
  resolves on its own.
- Flaws can **open** options as well as close them (a cowardly character may get "run and
  lure them away").

### Different eyes (asymmetric information)
- Scene text can contain lines only one player sees, based on attributes, feats, flaws or
  the character's sprite/background: the wizard sees runes, the high-dexterity rogue sees a
  raised floor tile. Players have to tell each other.
- Tavern rumours are shown only to the player who heard them.
- Proposal (later): short **split scenes** where the party separates briefly and each player
  plays their own part at the same time, calling clues across the couch.

### Data
Scenes, choices, outcomes, combo tables, convincing texts and private lines live in JSON
files under `data/` (for example `data/scenes/*.json`), so the designer can write and
change them without touching code. Reusable scene templates plus hand-written special
events keep the writing work manageable.

## 8. Battles (decided unless marked)

### Layout
- Each side has a **front row and a back row, 3 spaces each** (2 x 3). May be tweaked.
- Melee attacks reach the enemy front row (the back row only when the front row is empty).
  Ranged attacks and spells reach any space. Back-row characters are safer from melee.
- Battle backdrop: the region's biome art. Characters and enemies use the existing sprites.

### Turn order: team phase, any order
- Rounds alternate: **players' phase**, then **enemies' phase**.
- In the players' phase both players act **in any order they like**: whoever confirms
  first acts first. This lets them set up combos ("you freeze it, then I shatter it").
  Waiting a few seconds for the partner is fine.
- In the enemies' phase every enemy acts in a fixed order.

### Basic actions (every character)
- **Attack** with the equipped weapon.
- **Defend:** take less damage until your next turn (it does **not** protect the partner).
- **Item:** use something from your own inventory, on yourself or your partner.
- **Skill / spell:** special actions (see below).
- **Move:** move to another free space (also between rows).
- **Flee:** try to escape the battle. Proposal: both players must flee for the party to
  escape; fleeing is not possible in boss battles.
- **Protect is a skill, not a basic action** (decided): it lets a character take hits for the
  partner.

### Skills and spells (placeholder: refine later)
Skills come from **all** of these sources (decided):
- Weapons: each weapon family gives 2 to 3 skills.
- Feats: some feats add a skill (for example Protect).
- Levels: every few levels the character chooses a new skill.
- Teachers: some skills are learned or bought from trainers in specific cities (a reason
  to travel).
- Team moves: unlocked by the bond between the two characters (see camp talk).
Start with a few simple placeholder skills; the designer will design the lists later.

### Combos (the heart of co-op battles)
- Statuses set up by one player and exploited by the other: freeze then shatter, knock down
  then pounce, mark a weak spot then strike it, distract then flank.
- **Team moves:** when both players choose matching actions in the same phase, a named
  combined move happens (inspired by the double techs in Chrono Trigger). Placeholder list.
- **Boss mechanics need both players** (for example one holds the boss's attention while
  the other breaks its shield), not just more hit points.

### Enemy intents: visible with skill (decided: both of these)
Every enemy decides its next action in advance (its **intent**: what it will do and to whom,
for example "Jump: 4 damage to Mira").
- **Bestiary:** after defeating an enemy kind a few times (placeholder: 3), its intents are
  shown to **both** players from then on.
- **Wisdom and feats:** a character with enough wisdom, or a feat such as Monster Lore,
  sees intents of enemy kinds earlier, **on their own phone only**, and has to tell the
  partner.
- Without either, the enemy's pose still hints at what comes (the slime squashing down).

## 9. The first test enemies: slimes (decided: both)

Numbers are placeholders and belong in a data file (for example `data/enemies.json`).

### Green slime (teaches intents, Defend and combos)
- Life 8, front row, 5 XP, 2 to 4 coins, 30 % chance of **slime jelly** (a cooking
  ingredient for tavern meals).
- Pattern, repeating:
  1. **Squash** (intent: "gathering strength"): no damage. Its sprite squashes down.
  2. **Jump:** 4 damage to one hero, chosen when it squashes and shown in the intent.
     It can reach any row (it jumps).
  3. **Rest:** no action; it takes 50 % more damage this round (a window to burst it).
- Interrupts: if the slime is stunned, knocked down or frozen while squashed, the jump is
  cancelled and the pattern restarts. A defending target takes half damage.
- What it teaches: read the intent, defend or move, use the rest window, and set up an
  interrupt combo.

### Mother slime (teaches choosing the right moves)
- Life 20, front row, 15 XP, 6 to 10 coins, jelly guaranteed.
- Action each round: **Engulf**, 3 damage to one front-row hero (back row if the front is
  empty).
- **Split:** when a single hit deals 6 or more damage, it splits off a green slime into a free
  enemy space (no split if all spaces are full). Its own life goes down as normal.
- A **frozen** mother slime does not split, and shatter-type follow-ups work on it: a
  natural freeze-then-burst combo.
- What it teaches: big hits are not always best; small hits, freezing, or filling the
  enemy spaces first are alternatives to talk about.

Other existing enemy art (frost slime, scorpion) can become later variants.

## 10. Defeat, ghosts and difficulty

- **One hero falls:** they keep playing as a **ghost**. Ghost actions (placeholder): reveal a
  hidden thing (a weak spot, a secret path in a scene), distract an enemy (it targets the
  ghost's space for a round but cannot hurt it), trigger special mechanisms in scenes.
  Revived at the next camp or shrine, with a revival item, or at a paid healer in a city.
- **Both heroes fall (standard difficulty, decided):** they wake up in the last city they
  visited. Each loses about **20 % of carried coins** and **all expedition loot not yet
  brought home**. Gear, levels, skills and the world state stay.
- Difficulty is a world setting chosen at creation. Proposal: **forgiving** (both fall:
  the battle restarts, nothing is lost), **standard** (above), **hardcore** (open; for
  example permanent loss of carried items).

## 11. Camps and camp talk (decided)

- Camp nodes heal and revive ghosts, and let players use items and cook.
- At a camp a **roleplay question** appears, for example *"What does your character miss
  most about home?"*, with **three possible answers and an option to type your own**.
  Each player answers for their own character.
- Answers are saved in the character's info (a journal or personality section on the
  character sheet) and stay on the owner's phone with the character.
- Proposal: answering grows the **bond** between the two characters, which unlocks team
  moves.
- Open (maybe later): a dynamic personality system that changes with the answers. Store
  answers in a form that makes this possible later (question id plus chosen answer id or
  custom text).

## 12. Goals and progression

Three layers (decided):
1. **The characters' own chapters (the core of the game).** Each character follows their
   personal ambition (`data/ambitions.json`: Renowned Knight, Travelling Trader, Find Lost
   Kin, Break a Curse, Hidden Lore, Answer the Wild) as a chain of story chapters spread
   over cities and expeditions. Finishing one gives a title and a lasting perk, never an
   end screen; then a new ambition can be chosen. Players may ignore the main plot
   completely.
2. **Long-term goals players set for themselves**, for example building up a home or
   founding a guild hall or inn that becomes famous; houses, reputation, a bestiary.
3. **The overarching plot (optional): a fading land.** A gentle grey blight affects the
   cities. Each city has its own problem; solving them heals the world step by step. It
   never rushes the players, and the world goes on after it is solved.

Progression (placeholder): levels and XP from `rules.json` (shared XP in co-op), attribute
points on level up, gear from shops and expeditions, skills from the sources in section 8.
Attributes keep their meanings from `rules.json`; charisma now also decides Agreement
tiebreaks and Team options.

## 13. Co-op and networking notes

- The host's phone runs the world: cities, routes, scene resolution, battles, enemy AI,
  houses and ownership. Each character (stats, inventory, coins, journal, camp answers)
  stays on its owner's phone and is sent to the host when joining.
- Turn-based play needs only event messages ("player chose X", "round result"), not
  constant position snapshots. Position syncing is still needed in cities (existing code).
- Private information (perception lines, rumours, individual results, intents seen through
  wisdom) is sent only to the phone that should see it.
- Single player stays possible: the host simulation with one player attached. Agreement
  and Team decisions then use only one pick. (Proposal; the game is designed for two.)

## 14. Open questions (ask the designer before building these)

- Exact numbers: hero life, damage, XP, prices (all placeholders).
- The skill and team-move lists; which feats grant skills.
- The ghost's exact actions; the hardcore difficulty.
- How many cities at first, their names and themes, and the first city's layout.
- What an expedition between two cities looks like in length and node count.
- Whether individual results are hidden from the partner (proposal in section 7).
- Bond: does it exist as a number, and what does it unlock?
- Cooking: how meals are made and what buffs they give.
- Tavern games (dice, cards) and whether they matter.

## 15. Suggested build order (proposal)

1. **Battle prototype:** a turn-based battle screen (2 x 3 rows, basic actions, team phase,
   enemy phase, intents) against the green slime, in single player.
2. **Battle in co-op** over LAN; then the mother slime, the bestiary and wisdom intents.
3. **Scene system:** data-driven scenes with Agreement, Individual and Team decisions,
   the charisma tiebreak and private lines.
4. **Route map expedition** from a city gate: scenes, battles, camps, a destination; defeat
   and ghosts.
5. **First city** rebuilt from the settlement generator (tavern, job board, shop, inn);
   remove the real-time combat code and buttons.
6. **Camp talk** and the character journal.
7. **Second city** and travel between them; the world map with discoveries.
8. **Homes**, ambitions as chapters, then the blight plot.

## 16. Practical notes for the next session

- Work only on branch `alt-game`. Never push to another branch (the original game lives on
  `ccr-6b1c1dbb-fym2du` and must not change). No pull requests.
- This build is a separate app: package `com.everwild.alt`, app name **Everwild Alt**,
  purple and orange icon (`icon.svg`). Keep the committed debug keystore in `signing/` so
  updates install over older alt builds. User data lives under `app_userdata/Everwild Alt`
  (the CI workflow deletes that folder between smoke tests).
- No local Godot: GitHub Actions is the test. Push, watch the run with `gh api` REST calls
  (GraphQL is blocked), read failed logs, fix, repeat until green. The APK is
  `everwild-v0.N.apk`, where N is the shared GitHub run number (alt and original share the
  counter, so numbers can skip).
- CI smoke tests fail on any line containing `ERROR:`, `SCRIPT ERROR` or `Parse Error`. Do
  not print engine errors in headless mode (no sockets when `DisplayServer.get_name() ==
  "headless"`, no parsing of invalid JSON on purpose). The smoke scenes
  (`scenes/smoke_ui.tscn`, `scenes/smoke_islands.tscn`) will need updating as islands and
  real-time combat are replaced.
- Static typing pitfall: `:=` cannot infer from untyped Variant expressions; write
  `var x: int = ...`.
- The designer is non-technical, playtests on their phone and sends screenshots. Explain
  reasoning in plain words, keep replies short, ask one important question at a time with a
  recommendation, verify claims, and always report the build number, the run link and what
  to test. A green build only means it compiles and the smoke tests pass.
