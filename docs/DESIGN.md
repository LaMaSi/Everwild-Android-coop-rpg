# Everwild: design decisions so far

Working notes, updated as decisions are made. "Decided" means the designers approved it;
"Proposed" means it is a technical recommendation that can still change.

## Decided

- Top-down 2D fantasy RPG, Godot 4 + GDScript, Android first. Private APK installs only.
- Single-player and the world come first. Two-player local Wi-Fi co-op comes later.
- Portrait layout, top to bottom: the world; a strip with LP and MP bars; a strip of menu
  buttons (inventory, map, quests, character sheet, skills); and a control panel with the
  d-pad (left) and round action buttons (right): attack, spell, interact, dodge. None of
  this overlays the world. Menu panels open over the world area only.
- On-screen controls use real multi-touch, so moving and pressing an action button work
  at the same time.
- The world is a graph of **islands** of different sizes (small about 48x48 tiles, medium
  80x80, large 128x128), each with 1 to 6 exits, a biome (grassland, snowfield so far) and
  several locations (towns, bandit camps, dungeon entrances). Only the current island is
  loaded. Each phone's camera is centered on its own player.
- Using an exit (or leaving a dungeon) is a loading screen, not a seamless sea.
- In co-op, when one player uses an exit the other player gets a prompt asking whether to
  leave too, wherever they are. (Details still open: see the multiplayer questions.)
- Islands are generated once when first entered, then saved as seed plus changes.
- Multiplayer: two players on the same local network only. The host's phone holds the
  world (islands, quests, world progress). Each player's character (attributes, inventory,
  feats and flaws) stays on its owner's phone and is sent to the host when joining. Both
  players may roam the whole island independently. Declining the exit prompt just closes
  it: nothing changes for anyone.
- Combat: simple top-down weapon swing first. Dodge and spells later. Not needed in the
  first build.
- Death: placeholder overlay for now. Some resource loss is planned later.
- Appearance: a choice of simple sprites (adventurer, long hair, wizard, demon,
  werewolf so far), with the equipped weapon visible. Colour selection for clothes later.
  No armor or shoes.
- Character creation: name, icon, four attributes (strength, vitality, intelligence,
  agility; names and effects are still placeholders), and feats and flaws bought with a
  shared pool of **15 points**. Flaws return points, at most **3 flaws** per character.
  Feat costs: minor 2, strong 3, very strong 4. Flaw values: minor +1, moderate +2,
  major +3. All of these numbers live in `data/rules.json`; the feat and flaw table is
  in `data/feats.json`. Effects are text only for now. A review step precedes confirming.
- The first world is a small hand-built example, stored in the same format that
  procedural generation will use later.

- Main menu ("..." button in the game; also shown on first launch): Host world (choose or
  create a named world, then choose or create a character) and Join world (choose or create
  a character, then connect to a hosted world; the connection is not built yet). Several
  worlds and several characters can be saved; the same character can be used in different
  worlds. The last world and character are resumed on launch.

## Decided by the designer (open to veto)

- Fonts: Ferrum for the "Everwild" title on the main menu (over an abstract island scene
  drawn in code), DPComic for headlines, Return of Ganon for main text (with DPComic filling
  the few characters it lacks). Credits and licences are in `CREDITS.md`.

- Menu panels (Items, Map, Quests, Status, Skills) do not pause the game, because co-op
  cannot pause. They cover only the lower part of the world, have a see-through background,
  and the camera shifts so the player stays visible above them. Movement and attack stay
  available. The full-screen "..." menu is for leaving or switching the game, so the world
  stands still behind it while you use it in single player.
- The equipped weapon is drawn in the character's hand by the game (character sprites carry
  no weapons), and swings from a pivot a little in front of the character, with a short trail.
- Level-up feedback: the experience bar flashes and sparks, "LVL +x" rises over the character,
  and the Status button gets a gold border and arrow while attribute points are unspent.

- Settlements: towns, villages and bandit camps are built directly on the island as real
  buildings with streets and wandering people. Buildings are interaction points: walking to
  a door and pressing Interact opens a menu (shop, tavern, inn, home), not an interior map.
  This avoids many loading screens for few buildings. Only dungeons are separate maps.
  Events such as a bandit raid play out live when the player is on that island and are
  resolved in summary when the player is elsewhere.
- Multiplayer connection: the host's phone announces itself on the local Wi-Fi and the
  guest picks it from a list (automatic discovery). If discovery is blocked by the router, a
  typed code is the fallback. Security is not a concern for now (private APK, home Wi-Fi).
- First combat: the player's attack swings the equipped weapon in the facing direction. The
  slime is the first enemy: it warns (squashes), then jumps at the player. Defeating enemies
  gives experience. See `docs/PROGRESSION.md` for levelling and what comes next.

## Proposed (technical)

- Single-player is a host simulation with one local player attached. The player only
  receives "move commands"; it never reads touch input itself. This keeps co-op an
  addition, not a rewrite.
- Placeholder art is fine; art is kept separate from game logic so it can be swapped.
- Builds happen in the cloud (GitHub Actions) and produce a downloadable debug APK.
- Data (feats, rules, later items and quests) lives in JSON files under `data/`.
- Renderer: Godot's compatibility renderer, for modest phones.

## Open

- Exact chunk size cap, and how very large towns are divided into districts.
- Stat effects and point costs (placeholders in `data/`).
- Death rules (solo and co-op).
- The first world's layout and content.
- Where tiles and environment art come from.
