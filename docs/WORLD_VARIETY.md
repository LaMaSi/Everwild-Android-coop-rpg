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
