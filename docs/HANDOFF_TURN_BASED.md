# Everwild, turn-based version: hand-off

For the person (or Claude session) starting the new turn-based repository. It says what the
original real-time game (branch `ccr-6b1c1dbb-fym2du`, last build v0.29) already decided and
built, what to keep, what to change, and what to leave out. It leaves out everything that
only exists because the original game is real-time.

Nothing in the original was ever played by more than the owner and a few test sessions; the
numbers below are placeholders to tune, not balanced values.

---

## 1. The game in one paragraph

A small, two-player cooperative fantasy RPG for Android phones. 2D top-down pixel art. The
world is a **graph of islands** (grass, snow and desert biomes), each with villages, a dungeon
or bandit camp, plants to pick and enemies. Players create a character (attributes, feats,
flaws, a personal ambition), travel between islands by **docks**, take small tasks from
villagers, trade, and slowly push back a **corruption** that spreads across the islands. Two
players on the same Wi-Fi: the host's phone holds the world, each player's character stays on
their own phone. It should feel like inhabiting a world together, not like a sequence of
fights. Tone: lighthearted with a shadow, never edgy (decided by the owner).

## 2. Working style and constraints (for whoever builds it)

- **Owner:** non-technical, delegates technical decisions, playtests on a phone and sends
  screenshots. Wants the reasoning explained, not only code. Do not end every message with a
  question. Verify claims before stating them. Always give the build number and the run link,
  and say what to test. Be honest about what is verified: a green CI build means it compiles
  and the smoke tests pass, nothing more.
- **No local Godot.** Builds happen in GitHub Actions (Godot 4.3, headless import, smoke tests,
  Android debug export). The CI fails on any output line containing `ERROR:`, `SCRIPT ERROR` or
  `Parse Error`, so code must not print engine errors in headless mode (for example, never parse
  invalid JSON on purpose; skip sockets when `DisplayServer.get_name() == "headless"`).
- **Version number** = the GitHub run number (stamped into `data/build_info.json`, APK named
  `everwild-v0.N.apk`). `[skip ci]` in a commit message skips a build.
- **Signing:** a debug keystore is committed in `signing/` so a new build installs over the old
  one without uninstalling. Keep it. The new game needs its **own package id and app name** (the
  original uses `com.everwild.coop` / "Everwild") so both can be installed together.
- **GDScript pitfalls met so far:** `:=` cannot infer a type from an untyped Variant (write
  `var x: int = ...`); Godot reports only one parse error per script per run, so expect several
  fix rounds after large edits; validate the workflow YAML before pushing (a `: ` inside a step
  name broke it once).
- **Android needs:** ETC2/ASTC texture import enabled; internet and Wi-Fi permissions are in
  `export_presets.cfg`; pixel snapping and nearest filtering are on in `project.godot`.
- **Target hardware:** modest Android phones. Portrait 360 x 720 base resolution, canvas_items
  stretch with expand.
- The owner prefers the design to be discussed **one topic at a time**, with a recommendation
  each time and no decision treated as final until approved.

## 3. What to keep

### 3.1 Character creation (keep almost as it is)

Screen: name, choose one of 11 icons, two colour swatches (each icon has two recolourable
regions via mask images), six attributes, feats and flaws bought with a shared point budget,
and an ambition. Then a review step. Everything balance-related is in `data/rules.json` and
`data/feats.json`.

- **Budget:** 15 points to start. Attributes start at 1 (cost 1 per point, max 8 at creation,
  cap 10 later). Feats cost points (minor 2, strong 3, very strong 4); flaws give points back
  (minor 1, moderate 2, major 3). At most 2 feats and 3 flaws.
- **Attributes** (text from the data file):
  - Constitution: health and endurance (events, poison, alcohol); some armour scales with it.
  - Strength: physical power; most weapons scale with it.
  - Dexterity: dodge rate and crit rate; some weapons and armour scale with it.
  - Intelligence: magical power, MP, strength of magical attacks.
  - Wisdom: resistance to magic; strengthens support/debuff magic and summons.
  - Charisma: reputation, buying and selling prices, convincing people, performing.
- **Levels:** max 10 for now. XP to level up from level n = 20 + 10 x (n - 1). +2 attribute points
  per level (spent on the character sheet with +/- and a Confirm button).
  Life = 20 + 5 x CON + 4 x (level - 1). Mana = 10 + 5 x INT + 2 x (level - 1).
- **Saved as** one JSON file per character (name, sprite id, colours, stats, feats, flaws,
  ambition and its step, level, xp, points, gold, items, weapons, quests). Characters are
  **not tied to a world**; they carry their own inventory between worlds.
- **Recolouring system:** `assets/sprites/masks/<id>.png`: red = region A, green = region B. A
  chosen swatch repaints the region while keeping the sprite's shading. Palette in
  `data/palette.json`, icons in `data/sprites.json`. Code: `scripts/character/character_sprites.gd`.

**Feats and flaws.** Effects were never implemented (shown as text only). Many were written for
real-time play. Suggested handling in a turn-based game:

| Feat / flaw | Original text | Turn-based suggestion |
| --- | --- | --- |
| Quick Reflexes (minor feat) | Slightly reduces dodge cooldown | Adapt: small bonus to turn order / initiative |
| Keen Aim | Slightly more ranged accuracy or damage | Keep (hit chance or damage) |
| Herbalist | More from herb gathering | Keep (exploration) |
| Monster Slayer | Slightly more damage to monsters | Keep |
| Night Owl | Better visibility in darkness | Adapt: dark dungeon rooms show more tiles |
| Merchant's Instinct | Slightly better shop prices | Keep |
| Hardy Constitution | Slightly more max health | Keep |
| Iron Will | Shorter negative status effects | Keep (fits turn counts well) |
| Born Warrior (strong) | More melee damage | Keep |
| Arcane Affinity | Lower spell mana cost | Keep |
| Treasure Hunter | More loot chance | Keep |
| Pathfinder | Faster movement outside combat | Adapt: more movement points or fewer encounters |
| Duelist | More damage against a single enemy | Keep |
| Battle Hardened | Less damage taken below 50% health | Keep |
| Scholar | Extra knowledge in dialogue and item text | Keep |
| Lucky Star | Small chance to avoid an attack | Keep (dodge chance) |
| Guardian Spirit (very strong) | Less damage to a nearby ally | Keep: a co-op feat; "nearby" becomes "adjacent on the grid" or "the partner" |
| Natural Leader | Small combat bonus to a nearby ally | Keep (co-op) |
| Survivor | More recovery from healing items | Keep |
| Natural Craftsman | Cheaper equipment repair | Keep only if durability exists |
| Clumsy (minor flaw) | Slightly longer dodge cooldown | Adapt: small initiative or dodge penalty |
| Poor Eyesight | Less ranged accuracy | Keep |
| Weak Stomach | Food heals a bit less | Keep |
| Slow Learner | Gains XP slightly slower | Keep |
| Frailty (moderate) | Less max health | Keep |
| Hot-Headed | More damage taken below 50% | Keep |
| Greedy | Pays more when buying | Keep |
| Restless | Recovers less health when resting | Keep |
| Cowardly | Less damage dealt below 50% health | Keep |
| Bad Reputation (major) | Negative standing with a faction or settlement | Keep (needs factions) |
| Debt | Starts with a debt to repay | Keep (a story hook) |
| Outlawed | Hostile relationship with an authority | Keep (needs factions) |
| Marked by Misfortune | Takes more damage from enemies | Keep |

### 3.2 Ambitions (keep; this is the personal-goal system)

Chosen at character creation (data: `data/ambitions.json`). Each is a short chain of milestones
finished through quests tagged with that ambition and step. Finishing one never ends the game;
the character may then pick another (not built yet). Only step 1 of each has a quest so far.

| Ambition | Description (as in the game) | Milestones |
| --- | --- | --- |
| Renowned Knight | Earn a name worth singing about, and keep the meadows free of bouncing nuisances. | Earn the town's trust; Face a fierce beast; Receive a title |
| Travelling Trader | Turn a handful of coins into a fortune, one fair deal at a time. | Make a first profit; Open a stall; Own a wagon |
| Find Lost Kin | Someone dear sailed off years ago. Somewhere across the islands there are clues. | Find a first clue; Follow the trail; Bring them home |
| Break a Curse | An old curse clings to you like a bad smell. There must be a way to lift it. | Learn what it is; Find the cure; Lift the curse |
| Hidden Lore | The old tomes whisper about the Everwild. You mean to read every one of them. | Follow the rumours; Find the first tome; Understand the Everwild |
| Answer the Wild | Something stirs under your skin when the moon is bright. Better to learn what it is. | Restless nights; Meet the wild; Make peace with it |

Ideas not yet built: the curse ambition removes one of the chosen flaws; "Answer the Wild" unlocks
the werewolf look; guild ranks for the knight and trader.

### 3.3 The world: islands, biomes, villages (keep the content, change how you walk it)

World = fixed list of islands plus a **sea chart** (positions) deciding which islands a dock can
reach. Island shapes come from the world seed; everything else is the fixed list in
`scripts/world/world_gen.gd`. Islands are generated once and saved as seed plus changes (killed
enemies, chopped trees, picked plants, merchant, map fog) in the world record.

| Island | Biome | Size | Sea position | Places |
| --- | --- | --- | --- | --- |
| Greenhaven | grass | small 48x48 tiles | (0, 0) | village (house, shop) |
| Frostmere | snow | medium 80x80 | (3, -1) | village (house, inn), dungeon "Ice Vault" |
| Longmeadow | grass | large 128x128 | (1, 3) | village (house, inn, shop), "Bandit Camp", dungeon "Old Mine" |
| Whitecap | snow | small 48x48 | (4, 2) | bandit "Raider Hideout" |
| Dunehaven | desert | medium 80x80 | (6, 0.5) | village (house, shop), dungeon "Sunken Temple" |

- **Docks:** every dock of an island offers all islands within a sea distance of 4.0 ("nearby"),
  up to 3 docks per island; you choose where to go. You arrive at the dock of the target island
  that faces where you came from. In co-op **both players always go together**: one proposes,
  the other accepts or the trip is cancelled for both.
- **Biomes** (`scripts/world/biomes.gd`): grass (round trees and pines, rocks, herb / mushroom /
  berries), snow (snow-capped trees and pines, frostbloom / frost cap / winterberry), desert
  (beige sand, two kinds of cactus, sandstone, aloe / prickly pear). Each also has ground
  decoration, logs, stumps and a building colour set (red roofs, snowy roofs, adobe).
- **Locations:** villages are a row of enterable buildings on the overworld (the roof hides the
  room until you step in). Decision by the owner: **big cities get their own screens, like
  dungeons**; small villages stay on the overworld. Dungeons, bandit camps and cities are not built.
- **Merchant event:** a travelling merchant sometimes camps near where you arrive (tent, campfire,
  crates, wagon) for a while, selling a long sword; buys plants and spare weapons.
- Planned (from `docs/WORLD_VARIETY.md`): paths, landmarks, island moods, recommended level ranges,
  fully random island lists.

### 3.4 Enemies and their stats (placeholders)

| Enemy | Where | Life | Damage | XP | Coins | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| Slime | everywhere | 6 | 2 | 7 | 2-4 | Squashes (warning), then jumps |
| Frost slime | snow islands (about half) | 9 | 3 | 11 | 2-4 + 2 | Light blue recolour |
| Scorpion | desert only | 8 | 3 | 13 | 2-4 + 3 | Faster than a slime; shakes its tail, then dashes |

Planned: chieftain / mini-boss at each stronghold, bandits, dungeon monsters. Art is one still
picture per enemy (32x32), no animation frames.

### 3.5 Items, weapons, spells, shops (data files; keep and rebalance)

- **Weapons** (`data/weapons.json`): Short Sword (damage 3, strength scale 0.5, price 12) and
  Long Sword (damage 5, strength scale 0.7, price 30; sold by the travelling merchant). Damage =
  damage + strength x scale. Real-time fields (reach, arc, swing time, cooldown, knockback,
  pivot) are to be replaced by turn-based ones (range in tiles, action cost, speed).
- **Spell** (`data/spells.json`): Spark, mana 4, damage 3 + 0.8 x INT. Real-time fields (speed,
  range in pixels, cooldown) to be replaced.
- **Items** (`data/items.json`): plants (herb +10 life, red mushroom +5 life +3 mana, wild berries
  +8 mana, frostbloom +10 life, frost cap +4 life +4 mana, winterberries +8 mana, aloe +12 life,
  prickly pear +4 life +4 mana), shop goods (bread +6 life, healing draught +25 life, mana tonic
  +15 mana). Each has a sell price; shop goods also a buy price.
- **Shops** (`data/shops.json`): travelling merchant (weapons), village store (shop goods),
  inn ("Hearty stew", 8 coins, restores all life and mana).
- **Money:** coins drop from enemies and quests; sinks planned: gear, potions, guild fees, camp
  upgrades, paid resurrection, death penalty (a share of coins).

### 3.6 Tasks from NPCs (keep the system and the content)

`data/quests.json`, `data/npcs.json`, `scripts/character/quests.gd`. Quest types: kill (a type),
collect (items handed in), visit (an island), talk (a person). Rewards: coins, XP, items. A
quest can belong to an ambition step. Quests are **personal** (stored on the character); kills in
co-op count for both players.

- Task givers live in the village houses: **Mira the Herbalist** (Greenhaven), **Old Brun**
  (Frostmere), **Captain Pell** (Longmeadow), **Salim the Caravaneer** (Dunehaven). Shopkeeper
  **Pip** and innkeeper **Hilda** run the shop and inn of any village.
- Ordinary tasks: Herbs for Tea, Slime Trouble, Frost Bites, Mushroom Stew, Scouting Frostmere,
  Tidy the Meadow, Scorpion Trouble, Aloe for Burns. Ambition step-one tasks: one per ambition
  (A Bad Feeling, Earn the Town's Trust, A First Profit, Dusty Rumours, Restless Nights, A First
  Clue). All text is in the data files, in a lighthearted voice.

## 4. Game design goals (keep; this is the point of the game)

Source: the original brief plus `docs/GOALS.md`. Four layers of goals, none forced:

1. **Bounties and discoveries:** small tasks from people; map percentage per island, first-visit
   XP, small secrets.
2. **Personal ambitions:** chosen at creation, milestone chains, a title and a lasting perk at the
   end, then pick another.
3. **One optional central conflict per world,** drawn from a list (also gives replay value):
   spreading **corruption** (decided as the first), an awakening dragon, political tension, a
   returning magical order. Corruption design: islands get more corrupted if ignored; this makes
   enemies tougher, plants wither, merchants rarer; a source in each stronghold can be destroyed;
   cleaning the last one resolves the conflict (a story beat, reward, title); then the world
   continues (calmer islands, harder optional bosses, new tensions).
4. **Factions and reputation:** two or three at first (council, trading company, forest circle);
   reputation unlocks shops, ranks and quest lines; guild ranks carry some ambitions.

Other brief points to carry over:
- Exploration and roleplaying are as important as combat; direction without pressure.
- A persistent world: regions generated once and saved; towns, quests and standings persist.
- Roleplay activity: taverns (order your character's favourite food), shops, guilds, local
  history, personal ambitions.
- Handcrafted lore plus procedural worlds (the lore is not written yet).
- Death: a **ghost** mechanic (the dead player keeps playing as a ghost that can reveal hidden
  things, trigger special mechanisms, distract enemies; revival by item, shrine, ritual or paid
  service) and a world **difficulty preset** (forgiving, standard, hardcore) chosen at world
  creation. Not designed in detail.
- Achievements later; they reward exploration and accomplishment, not a score.
- Transformations (vampirism, lycanthropy) as possible character paths.
- Build order proposed in `docs/GOALS.md`: quest system and NPCs (done) -> ambitions (done) ->
  discovery rewards -> strongholds with a mini-boss and island status -> factions -> corruption as
  world state -> ghost and revive -> money sinks and achievements.

## 5. Co-op ideas (keep the ideas; the transport has to change)

From the brief (section 7):
- Two players, each on their own phone, same local Wi-Fi only. The host's phone holds the world
  (islands, quests, world progress); each character stays on its owner's phone with its own
  inventory and is shown to the host when joining.
- Cooperation should be central. Wanted: **combat combinations** (one knocks an enemy over, the
  other follows up; freeze/stun then burst; expose a weakness then exploit it; distract and flank),
  **environmental cooperation** (hold a mechanism while the other passes; block a projectile;
  move heavy objects together; simultaneous interactions), **boss mechanics that need both
  players**, not just double hit points.
- Neither character may depend completely on the other.
- Inspirations: Pokemon double battles (two actions combined), Slay the Spire co-op (discussing
  decisions), Baldur's Gate 3 (tactics and roleplay), Smash (one player creates the opening, the
  other exploits it), Streets of Rogue (systemic chaos), Daggerfall (factions, guilds), Caves of Qud.
- Decided in this project: two players only; both always on the same island; a trip must be
  accepted by both, "not now" cancels it for both; XP and coins from kills go to both; quests and
  inventories stay personal.

What exists and is reusable: LAN discovery (host announces over UDP every second, the guest lists
hosts or types a code), connection with Godot's ENet and RPC, a build-version check (same build on
both phones), the host-runs-everything model, the join flow in the menus. What was built for
real-time and must be rethought: position snapshots at 10 per second, remote-player interpolation,
enemy puppets, hit forwarding. For turn-based, the natural replacement is a small number of
reliable messages ("player X chose action Y", "the host resolved the turn: these changes").

## 6. Art, interface and tools (keep)

- **Pixel art rules:** one art pixel = 2 x 2 screen units; characters are 16 x 16 art pixels (32
  units); outline in a dark tone of the object's own colour; everything generated from Python
  scripts in `tools/` (Pillow, numpy), so styles stay consistent. Run with `python3 tools/<script>.py
  assets`.
- **Assets kept:** `assets/sprites/` (11 selectable characters with masks, a merchant, slime, frost
  slime, scorpion), `assets/world/` (trees, pines, cacti, rocks, logs, stumps, plants, decor,
  houses, docks, merchant camp), `assets/weapons/`, `assets/ui/` (leather and parchment textures,
  icons, coin).
- **Fonts:** Ferrum (the "Everwild" title; check its terms before sharing beyond private use),
  DPComic (headlines, by codeman38; pixel font, snapped sizes) and Orange Kid (body text, CC0). See
  `CREDITS.md`.
- **UI look:** dark leather, gold trim, parchment panels (`scripts/ui/ui_theme.gd`). Portrait
  layout: world area on top, a strip with LP and MP bars and an XP bar, a menu strip (Items, Map,
  Quests, Status, Skills, "...") and a control panel at the bottom. Panels slide over the world
  area. Main menu: Host world, Join world, in-game menu for changing character or world; several
  worlds and characters, with delete and confirmation.
- Unchanged ideas: level-up confetti, XP bar turns green when points are unspent, status button
  glow, pending attribute points with +/-/Confirm and a leave prompt, floating pickup popups.

## 7. What to leave out (real-time only)

Do not carry these over; they are the real-time game's engine, not its design:

- Movement and input: the virtual d-pad, multi-touch handling, CharacterBody2D movement, pixel
  snapping of moving sprites, camera follow and shifting for panels, collision layers.
- Real-time combat: swings with pivot, arc and trail, attack and spell cooldowns, cooldown wedges,
  dodge roll and invulnerability frames, spell bolt projectiles, knockback, hit-stop and screen
  shake, mana regeneration per second, per-second respawn timers, player and enemy "windup / jump
  / recover" state machines and detection radii.
- Real-time networking: position snapshots, interpolation, hit forwarding, "players always on the
  same screen" synchronisation of moving entities.
- Real-time presentation: y-sorted moving entities, the roof-fade trigger based on player
  position (the idea of hidden interiors can stay; the trigger changes).
- Anything in `scripts/world/player.gd`, `slime.gd`, `spell_bolt.gd`, `scripts/net/net_slime.gd`,
  `remote_player.gd`, `scripts/ui/dpad.gd`, `touch_area.gd`, `action_button.gd`.

## 8. Code map for the copy

Copy the whole repository first (history included), then prune. Suggested handling:

| Path | Verdict |
| --- | --- |
| `data/*.json` | Keep all; replace the real-time fields in weapons and spells |
| `assets/**`, `tools/**`, `CREDITS.md`, `signing/` | Keep (change nothing but the app name/icon) |
| `docs/DESIGN.md`, `GOALS.md`, `PROGRESSION.md`, `WORLD_VARIETY.md`, `ROADMAP.md` | Keep as history, then rewrite for turn-based |
| `scripts/character/*` (stats, sprites, store, quests, game data, session) | Keep; stats formulas to rebalance |
| `scripts/ui/character_creation.gd`, `main_menu.gd`, `ui_theme.gd`, `gradient_bar.gd`, `badge_arrow.gd`, `title_art.gd`, `world_label.gd`, `island_map.gd` | Keep |
| `scripts/data/json_dir_store.gd`, `scripts/world/world_store.gd`, `world_gen.gd`, `biomes.gd` | Keep (the world data model) |
| `scripts/world/island.gd` | Keep the generation (land, props, villages, docks, state, fog); remove spawning and ticking enemies |
| `scripts/world/building.gd`, `furniture.gd`, `npc.gd`, `plant.gd`, `prop.gd`, `location.gd`, `exit_gate.gd`, `merchant_camp.gd` | Keep as scenery; remove or adapt their real-time triggers |
| `scripts/net/lan_discovery.gd`, `coop.gd` | Keep the connection; rewrite the messages for turns |
| `scripts/main.gd` (about 2000 lines) | Adapt: keep menus, panels, shop, inn, quests, inventory, dialogue; replace the movement and combat parts |
| `scripts/world/player.gd`, `slime.gd`, `spell_bolt.gd`, `scripts/net/net_slime.gd`, `remote_player.gd`, `scripts/ui/dpad.gd`, `touch_area.gd`, `action_button.gd` | Drop |
| `scenes/*.tscn`, `scripts/smoke_*.gd`, `.github/workflows/build-android.yml`, `export_presets.cfg`, `project.godot` | Keep; update the smoke tests; change the package id and app name |

## 9. Open decisions for the turn-based design (not decided; recommendations)

Discuss one at a time with the owner.

1. **Shape of play.** Options: (A) everything on a tile grid, time passes only when you act (like
   a roguelike); (B) a node map of locations with battle screens (like a card or JRPG game);
   (C) free-walking exploration on the overworld with grid-based tactical battles that open when an
   enemy is met. Recommendation: C for the overworld, because the islands, villages and docks
   already exist as tile maps; battles on a small grid cut from the surrounding tiles.
2. **Turn structure in co-op.** Options: strict alternation of players; both players plan
   simultaneously, then actions resolve in an order (Pokemon double battles, Slay the Spire co-op);
   initiative order mixing players and enemies. Recommendation: both plan at the same time on their
   own phones, then the host resolves, with combo bonuses depending on the order of the two
   actions. It makes the "one sets up, the other exploits" idea the heart of combat.
3. **Action economy.** Points per turn (move, act), or one action per turn with a few abilities, and
   how mana and cooldowns (counted in turns) work. Recommendation: two points per turn, since
   attributes (DEX for initiative, STR for melee, INT for spells) already map to it.
4. **Where combat starts.** Visible enemies on the overworld that start a battle on contact, or
   random encounters. Recommendation: visible enemies (it keeps the world readable and the
   "tougher island" feeling).
5. **Dungeons and cities** as separate screens (decided in principle); turn-based dungeon rooms
   with traps and two-person doors fit the co-op goals.
6. **Death and the ghost** in a turn-based setting (can a ghost take a turn and which actions).
7. **Corruption** as a world state that rises by the number of turns or days spent away.
8. **Content scale** for a first playable (suggestion: the five islands, one dungeon with a
   mini-boss, the first quests, the corruption with one resolved source).

## 10. A short history, to avoid repeating mistakes

- Real-time combat with a virtual d-pad, dodge, a spell bolt, touch layout and cooldown feedback
  were built, playtested and tuned over about 29 builds. The owner then chose a turn-based
  direction.
- The first fonts were thin and unreadable at phone size; the fix was a sturdier font plus larger
  sizes. Test every text style on a real phone screenshot.
- Names in the world overlapped; fixed by showing them only when close. Plan for label clutter early.
- Updating an app needed an uninstall until a fixed debug keystore was committed.
- Build 17 failed on a type-inference error; most failures were parse errors found only after
  pushing. Keep scripts small and typed to make them easier to fix.
