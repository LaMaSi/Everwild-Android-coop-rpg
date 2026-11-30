# Making the overworld feel alive (design plan)

Status: designer's plan, nothing here is built yet except slimes, trees, rocks and the exits.
It follows the earlier decision: settlements are built directly on the island, and their
buildings open menus instead of interior maps.

## The problem

Right now an island is grass or snow, trees, rocks and a few slimes. Walking across a large
island (about 30 seconds) can pass through long stretches where nothing happens. The goal is
something worth noticing every 8 to 12 seconds of walking, without filling the map with
heavy objects (the phone budget is about 600 nodes on the large island today).

## Five layers, from cheap to rich

1. **Terrain shape.** Ponds and ice lakes, ridges and cliffs, clearings, thick forest patches
   and open meadows (noise-driven, so every world differs). Terrain is what makes a place
   feel different before any object is placed. Cost: nearly free (tiles).
2. **Ground dressing.** Flowers, tall grass, mushrooms, pebbles, snowdrifts, bones, puddles,
   fallen logs. Drawn as tiles on a decoration layer, no collision, no nodes. Cost: very low.
3. **Landmarks.** A few tall or odd things you can see from far away: a lone giant tree, a
   standing-stone circle, a ruined tower, a crashed ship on the beach. They give the player
   something to walk toward. About 1 per 40x40 tiles.
4. **Points of interest (POIs)** you can use. Each one is a small, self-contained thing with
   a reward:
   - camp site (rest, small heal, sometimes a traveller who sells one item)
   - shrine (a temporary buff, or a riddle later)
   - ruins (a chest guarded by slimes)
   - herb patch / ore vein (gathering; makes the Herbalist feat meaningful)
   - fishing spot, well, abandoned house (a note, a small item)
   - cave mouth (entrance to a dungeon, later)
   - bandit camp (enemies plus a chest)
   Density: about 1 POI per 30x30 tiles, so small islands get 2 to 3, medium about 7, large
   about 16. No two of the same kind within 20 tiles of each other.
5. **Life and events.** Wildlife that does not attack (rabbits, deer, birds; wolves and ice
   foxes on snow islands), a travelling merchant who appears for a while, bandit patrols,
   weather and time of day later. Events are what make a return visit different.

## Structure that guides the player: paths

Generate a worn path (a ribbon of different ground tiles) between every exit and every
settlement and POI cluster. Paths tell the player "something is this way" and make the
island feel inhabited even where no building stands. They are a one-time generation cost.

## Biome identity

- **Grassland:** meadows with flowers, ponds, old stone ruins, fences, hay bales.
- **Snowfield:** frozen lakes, snowdrifts, frozen ruins, pine stands, a fisher's hut, tracks in
  the snow leading somewhere.
Each biome has its own decoration, landmark and POI tables in `biomes.gd` (the same file the
colours live in), so a new biome is mostly data.

## Settlements on the island (the plan for towns)

- Size by island: hamlet (3 to 4 buildings) on small islands, village (6 to 8) on medium,
  town (10 to 14) on large ones.
- Placement: find a flat, open area (the generator already knows which tiles are interior),
  carve a small plaza, run one main street, and place building footprints along it with
  gardens and fences. Connect the street to the nearest exit by a path.
- A building is a solid footprint with a door. Walking to the door and pressing Interact opens
  its menu: shop, tavern (food, rumours, rest), inn, smith, the villager's home (dialogue).
  No interior maps.
- Villagers wander short routes and stop at their building; only villagers near the player
  are simulated in full.
- Settlements are the safe, social hubs; bandits and the raid event give them stakes.

## Order of work

1. **Life and dressing:** decoration layer, ponds, forest patches, paths, wildlife that does
   not attack. (Small, makes every island look different.)
2. **Four POIs** with real rewards: chest ruins, camp site, herb patch, shrine.
3. **First settlement** with a shop menu and a quest giver.
4. **Landmarks and the cave mouth** (leads into the first dungeon).
5. **Events:** travelling merchant, bandit raid.

## Performance rules

- Ground dressing is tiles, not nodes. POIs and landmarks are single nodes. Wildlife sleeps
  when far from every player, like slimes.
- Keep a node budget per island (about 800) and measure it in the overlay at the top of the
  game screen.
- Everything is placed from the island's seed, so it is identical on every visit and only
  changes (a looted chest, a killed animal) need saving.

## Co-op

POIs and events are part of the host's world state. Rewards go to whoever uses them; shared
experience works as already designed.


## Update after playtest feedback

### Buildings: interiors you can see (decision)

Buildings are **not just menus**. Inside you see the NPCs, and you can sit on a chair or lie in
a bed. Two ways to build that, and the choice:

- **In-place interiors (chosen first).** A building on the island is a walled footprint of
  tiles with a door. Its roof is drawn over the top and fades out when the player walks in, so
  the room and everything in it is visible. No loading, the NPC schedule keeps running, and
  the island map stays one piece. A hamlet building is about 6x5 tiles inside (so a village
  takes more ground than the icons did).
  Cost: furniture pictures, a "sit" and "lie down" interaction (the character snaps to the
  seat or bed and plays a resting pose), roofs that fade, and NPC routines that include sitting
  and sleeping. About 15 to 20 nodes per building, which is affordable (a village of 8
  buildings is about 150 nodes).
- **Transition into an interior map (fallback).** Same furniture and NPCs, but in a small
  separate map entered through the door with a short fade. Choose this if in-place interiors
  turn out too heavy or fiddly. The interior contents and interactions are identical, so
  almost all the work carries over either way.

### Paths should not give everything away

Paths are partial, not a map:
- Only some exits and some points of interest are connected.
- Paths **fade out and break up** in places (patches of worn ground, a gap, a bend that
  vanishes into grass), with noise deciding where.
- A few **dead-end trails** lead nowhere, or to something small.
- Some points of interest (the best ones) have no path at all.
Rule of thumb: about 60 percent of a path's length is visible, and no more than half the
points of interest on an island are reachable by path.

### Ground dressing can be harvested later

Dressing (flowers, herbs, mushrooms, berries, reeds, snow lilies) is stored as a type per tile
and drawn on a tile layer, so it is nearly free. When the player comes within a few tiles of a
harvestable type, a small interactive object appears on it (the tile layer hides it); pressing
Interact gathers it and the tile changes (picked herb, stump). Harvested tiles are saved with the
island as changes to the seed, and regrow after a while. Uses: herbs for healing and the
Herbalist feat, mushrooms and berries for food, flowers for gifts and quests.

### Points of interest, refined

Each point of interest has a purpose, a risk, a reward and a way to be used again:

| Point of interest | What you do | Risk | Reward | Returns? |
|---|---|---|---|---|
| Camp site | Rest by the fire | None | Slow heal; a traveller sometimes sells one item | Yes |
| Shrine | Pray or leave an offering | A small cost | A temporary buff for the island | Once a day |
| Ruins | Clear the guards, open the chest | Slimes and later worse | A chest with a weapon, gold or a map piece | Once |
| Herb patch / ore vein | Gather by hand | None | Crafting and healing materials | Regrows |
| Abandoned house | Search, read a note | A trap now and then | A small item, a hint about another place | Once |
| Fishing spot / well | Interact | None | Food, a rare item, a rumour | Yes |
| Bandit camp | Fight | Medium | A chest, quest items, safer roads | Reappears later |
| Cave mouth | Enter | High | A dungeon | Yes |

### Life, refined

- **Wildlife** has moods: rabbits and birds flee, deer watch you and bolt, foxes follow at a
  distance, wolves hunt at night or in groups. They give the world movement without being a
  fight.
- **Travellers**: a merchant on a route between settlements (you find them at different
  places on different days), a lost villager who needs escorting, a wandering knight who
  trades rumours.
- **Patrols and camps**: bandit patrols walk between their camp and a road. Defeating a
  camp makes the nearby roads safer, which changes the island.
- **Mood of the island**: each island has a feel (quiet meadow, wind-swept coast, haunted
  frost) set by what it contains, so no two islands play alike.
