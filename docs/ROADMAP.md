# Roadmap: from here to the described game

Where the game stands against the original brief, and what to build next.

## Status against the brief

| Part of the brief | State |
|---|---|
| Android build, cloud APK, updates over the old app | Done |
| Pixel art style, consistent pixel size | Done (placeholder art) |
| Character creation (name, 11 icons, colours, 6 attributes, feats and flaws, review) | Done |
| Levels, experience, attribute points, status screen | Done (feats at levels and skills still to come) |
| Real-time melee combat, first enemy (slime), weapon swing, death screen | Done (basic) |
| Dodge, spells, ranged | Buttons exist, no function yet |
| World as islands, two biomes, exits with loading screens, locations | Done (locations are placeholders you cannot enter) |
| Islands saved as seed plus changes | Seed only. Killed enemies and chopped trees come back |
| Hosting and joining worlds, several characters and worlds | Join over Wi-Fi added (unverified) |
| Two-player co-op over Wi-Fi | First version: see each other, fight slimes together, travel together (unverified) |
| Inventory, equipment, loot, gold | Not started |
| NPCs, dialogue, shops, taverns, quests | Not started |
| Settlements with visible interiors | Planned |
| Dungeon with a boss | Not started |
| Factions, guilds, reputation, story, transformations | Not started |
| Co-op mechanics (combos, puzzles, revive, boss mechanics) | Not started |

## Next features, in order

1. **Quick wins that finish the solo combat loop.**
   - Dodge roll (the button is there) and one simple spell using mana.
   - **Save island changes** (killed enemies, chopped trees, looted chests) so the world is
     actually persistent. This is small and everything later builds on it.
2. **The multiplayer connection.** Host announces itself on the Wi-Fi, the guest picks it from a
   list (typed code as the fallback), both characters walk the same island and fight together,
   and the exit prompt works. Doing this before loot means inventories and drops are designed
   with two players and a host in mind from the start.
3. **Loot, gold and inventory.** Drops from enemies and trees, an items screen, equipping a
   second weapon. Completes the fight, gain, get stronger loop.
4. **The first settlement.** Real buildings with visible interiors, villagers, a shop, a
   tavern where you can sit, a bed, and a first quest.
5. **The first dungeon.** Generated rooms, a mini-boss and a guaranteed rare drop. With the
   settlement, this is the brief's "first complete playable adventure".
6. **Co-op mechanics.** Revive and ghost, combo attacks, two-person doors and plates, a boss
   that needs both players.
7. **Depth and variety.** Ground dressing you can harvest, points of interest, wildlife, feats at
   levels, skills by use, more biomes and enemies, then factions, reputation and the story.

## Why this order

The solo loop (1) is small and unblocks everything. Co-op (2) is the game's reason to exist, so
it should shape the later systems and be tested early. Loot, the settlement and the dungeon
(3 to 5) then turn the walking-and-fighting prototype into an adventure with a goal. Co-op
mechanics (6) need the combat, items and dungeon to exist before they can be designed well.

## Added in v0.19 (unverified until CI + playtest)
- Dodge roll, Spark spell with MP use and regeneration.
- Island changes (killed slimes, felled trees, picked plants, uncovered map) are saved in the world.
- Snowy trees with snow on top of each leaf sphere, needle trees, rock/log/decor variants.
- Map panel showing only the parts of the island you have seen.
- Inventory with coin counter, weapons (Equip) and items (Use); coins from slimes.
- Short sword (starting) and Long sword (reach, slower swing).
- Travelling merchant event: camp with tent, campfire, crates and wagon; sells the Long sword.
- Harvestable plants (Interact) that respawn.

## v0.20 changes (unverified until CI + playtest)
- Inventory is a grid of icon slots with a detail line and Equip/Use.
- Pickup popups (coin/plant icon + text rising and fading); coin counter moved away from the screen corner.
- Long sword: same hilt as the short sword, longer blade, faster swing than before; merchant is solid.
- Stumps stay after reload; players continue where they were (also when switching character in a world).

## v0.21 changes (unverified until CI + playtest)
- Docks offer a choice of nearby islands (sea chart positions + range in world_gen.gd); you arrive at the bridge facing where you came from.
- Frost slime (light blue, stronger, +2 coins) on snow islands.
- Cooldown wedge on the action buttons; screen shake, hit-stop and a pop of specks when slimes die.
- HUD keeps clear of notches/rounded corners (display safe area).
- Merchant buys plants and spare weapons; readable world labels; smaller inventory grid.

## v0.22: joining a world (first version, unverified until tested on two phones)
- Host: choosing "Host world" starts a server on the phone and announces it on the Wi-Fi once a second (UDP broadcast); the in-game menu shows the phone's address as a code.
- Guest: "Join world" lists the worlds heard on the Wi-Fi (or type the code), sends its character to the host and shows the host's world.
- The host runs everything. The guest sees the host and the slimes (sent 10 times a second), sends its own position and hits.
- Experience and coins from a kill go to both players. Trees, plants and the merchant of a guest are local only: they do not change the host's world yet.
- A bridge used by the host offers the guest to follow ("Follow" / "Not now" + a Follow button). A guest using a bridge asks the host.
- Both phones must run the same build (the host refuses otherwise).

## v0.24 changes to co-op (unverified)
- Rule: two players only, always on the same island. A trip is proposed by one player and must be accepted by the other; "Not now" cancels it for both.
- Trees chopped and plants picked by either player now happen on both phones (the host keeps the saved state).
- The other player's weapon is shown in their hand and their swing is animated (no damage; the real hit happens on their phone).
- The guest's phone remembers the last host's code.

## v0.25: ambitions and tasks from NPCs (unverified)
- Character creation: choose one personal ambition (data/ambitions.json). Shown on the Status panel.
- A task giver stands in front of each town (data/npcs.json). Interact to talk; accept tasks, see them in the Quests panel and under the coin counter, hand them in for coins and XP.
- Task types: kill (slimes, frost slimes), collect, visit, talk. Ambition tasks appear only for matching characters and move the ambition forward (only step one exists so far).
- Tasks are personal (stored on the character); kills in co-op count for both players.

## v0.26: desert biome and the scorpion (unverified)
- New biome "desert" (beige sand): cacti (choppable, two kinds), sandstone, dry logs, adobe houses, aloe and prickly pear to pick.
- New island Dunehaven (medium, town with a task giver, a dungeon entrance). Reached from Frostmere and Whitecap.
- Scorpion: lives only in the desert, faster than a slime, 8 life, hits for 3, 13 XP, +3 coins. Tasks can target scorpions.
- Islands are still the fixed list in world_gen.gd (names, biomes, sizes, places, sea positions); only the shape of each island comes from the world seed.

## v0.27: villages with enterable buildings (unverified)
- Decision: villages are on the overworld with enterable buildings (roof hides the room until you step in); big cities will get their own screens like dungeons (not built yet).
- Villages (Greenhaven, Frostmere, Longmeadow, Dunehaven) are a row of buildings: house (the task giver lives there), shop (Village store: bread, draughts, tonics) and inn (a hearty meal restores everything for 8 coins).
- Buildings are drawn from rectangles (no new art files): floor, walls, furniture, roof by biome. Roof fades when you are inside; the front wall gets lower.
- People: role "tasks", "shop" or "inn" (data in data/npcs.json "keepers" and data/shops.json).

## v0.28: docks and tidier names (unverified)
- Exits are docks now: a wooden pier reaching into the water with posts and a rowing boat (four pictures, the pier points toward open water). Labels say "Dock".
- Names in the world fade in when you are close (people 90 units, docks 150, places 240) so they no longer pile up. Names of people inside buildings sit under the roof.

## v0.29: new body font (unverified)
- Body text is now Orange Kid (CC0): sturdier and easier to read than Return of Ganon. Body sizes are 15% larger; headlines (DPComic) keep their crisp, snapped sizes. Return of Ganon UI was removed.
