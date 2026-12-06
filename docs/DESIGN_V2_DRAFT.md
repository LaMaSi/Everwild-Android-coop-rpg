# Everwild v2: design draft (for discussion, nothing here is final)

Written after three experiments: the real-time prototype (works, but no game loop), the
turn-based alternate (too much text, a battle system that did not engage, town and quests felt
disconnected) and a long design conversation. Marked **[you]** where it is the owner's decision
and **[proposal]** where it is mine.

## 1. The fantasy

Two adventurers build a life together in a world that remembers what they do. Each night
there is a home to come back to; each day there is somewhere unknown to go. They should feel
more at home over time: they know people, they know the world, they own and build things.
Two real people with different tastes (one likes to build and craft, one likes to experiment
with tools and find strong combos) should both be fully served, and each should be able to
do their favourite thing while the other does theirs.

## 2. The pillars [proposal, built from your list]

1. **A life, not a quest log.** Home, neighbours, favours, property, preferences, food.
2. **Few rules, big consequences.** A small rulebook (tags and interactions) that everything
   obeys: fire burns grass, wet things conduct, monsters flee flames, a corruption spreads like
   a blight. It is the engine of emergence (section 6).
3. **Powers have prices.** Strong things cost something that shows in the world, so builds are
   real decisions and not additions.
4. **The legible unknown.** You can predict the kind of thing a place holds, not the details.
5. **Two different players, one team.** Different tastes, complementary tools, shared stakes.

## 3. The loop (the missing piece) [proposal]

```
HOME (prepare, no time pressure)
  craft, enchant, build, cook, test in the Test Yard, plan together, pick a Contract
        |
        v
EXPEDITION (together, real time, risk vs reward)
  travel by boat -> explore an island -> find loot (no gathering grind) -> choose:
  push on for better loot, or go back. Loot is UNSECURED until it reaches a safe place.
        |
        v
RETURN (secure the haul, report, get paid)
  unpack, scrap into components, talk to people, see what changed in the world
        |
        v
THE WORLD CHANGES (permanent; you can rebuild)
  fire took the village mill, the blight reached a dock, a stranger settled at your home
        |
        +--> back to HOME
```

- **Contracts** give each expedition a goal and stakes (from villagers, from the board, from a
  personal ambition). They tell you the kind of place you are going (a hint), not the details.
- **Securing gains** [you]: unsecured loot can be lost on death or if you abandon the island.
  You secure it by returning, or by **building an outpost** in the field (a camp, a crate, a
  waypoint) from what you found. That makes building matter on the expedition and lets the
  expedition reach further. Pushing on versus going home is the central risk decision.
- **Commitment** [you]: some paths cannot be undone (burn the bridge, free the spirit, side
  with a faction). They come with a clear warning.

## 4. Home base [proposal]

- **Choose where to live.** Each island offers home plots with different tags (a marsh plot is
  wet and has reeds, a ruin plot has old stone and oil). Your character's preferences (section
  5) make some plots feel like home: the Daggerfall pleasure of finding where your character
  would want to live.
- **Fallout-4-style crafting.** No punching trees. Everything you find breaks down (scrap) into
  components that you use to improve weapons and tools, enchant them, cook, and decorate and
  upgrade the home. Loot is the economy.
- **Both players use it differently.** The builder: placement mode (one-handed grid), work
  benches, defences, outposts, enchanting. The experimenter: the **Test Yard**, a consequence-free
  sandbox next to the home (dummies, burnable test grass, water, a reset button) to try tool
  combos before taking them out.
- **The home is safe by rule.** Nothing is lost there, fire does not spread there. The rest of the
  world is not safe and remembers.
- **Hanging out.** Sit by a campfire, eat different foods, throw things, stack things, give
  gifts. The home is where the players talk and where the roleplay lives.
- **Visitors and residents.** People you helped can move in or visit; each adds something
  (a trader, a smith, a cook) and a small story.

## 5. Characters [proposal]

- **Creation with Daggerfall-sized choices.** Feats and flaws that change how the whole game
  plays, not +5%: for example "Hexbound: cannot cast, but every item you craft has a free
  enchantment", "Born at Sea: boats are free, you are clumsy on mountains", "Fire-kissed: immune
  to fire, never warm". A background gives two starting parts and a trait; no fixed class.
- **Preferences** [you]: favourite food and biome, creatures you like or fear, how you speak.
  They give small comfort bonuses and change dialogue and where you feel at home. This is how
  you express who your character is.
- **Abilities come from choices, not a fixed ladder.** You accept **pacts** from spirits and
  places (a pact lends an element or verb and has a visible price on the world: "fire spreads
  faster on islands you hold"), you make spells and enchantments at the workshop from components
  you found, and your gear adds triggers ("when you throw something, it leaves a trail of
  oil"). Two characters of the same background end up with different toolkits.
- **Personal ambitions** (kept from before) give each character their own long goal.

## 6. The rulebook (chemistry and emergence) [proposal]

- **Six tags to start:** Flammable, Wet, Frozen, Conductive, Heavy, Blighted. At most ten
  rules: fire + grass spreads; wet puts fire out and carries lightning; frozen water can be
  crossed; blight spreads like fire and stops at firebreaks or cleansing; heavy things block or
  crush; and so on. Everything (tiles, objects, creatures, items, spells, weather) has tags and
  nothing is a special case.
- **Creatures and people have drives**, not scripts: cold creatures seek heat, hungry ones food,
  everything flees fire. A monster wandering into a village and burning something simply
  happens, and players can lure or defend.
- **Permanent consequences** [you]: buildings burn, docks fall, villages are damaged. Ruins can
  be rebuilt with materials and favours, which gives the builder real content and gives
  consequences weight without being punishing.
- **Weather, tides and the corruption** use the same rules, so they create windows and
  problems you can read (a storm soaks everything: lightning loves it).
- **Equipment triggers** ("when you X, Y") are a small grammar, and every effect must change
  the world, not just a number.

## 7. The unknown [proposal]

- **Island whims:** each island bends one rule in a small learnable way (water conducts but does
  not put out fire; fire needs oil to spread here). A symbol at the dock hints at it; you
  learn the exact rule by trying.
- **You carry the places you walk through** (wet from a marsh, oily from a ruin, frosted from snow),
  shown on your character. A trip between biomes becomes a set-up move.
- **Wild finds:** unknown items with clue colours; the exact twist shows on first use.
- **A Codex of the world:** places, creatures, recipes and combos you have discovered, with
  silhouettes of what you have not. Knowing something has practical value (knowing an island's
  whim in advance shows its rule at the dock).
- **Rumours are always true but vague.** No lies that look like bugs.

## 8. Play feel and co-op [proposal, some of it your decision]

- **Real time, calm and readable.** Free roaming inside each space [you], no visible tether.
- **Looking around.** Your character has a facing and a vision cone (a lantern beam): what you
  face you see clearly, the rest is dim; sound and tracks reveal what is behind you. Aiming is
  separate from walking. This gives the "look in different directions" you asked for without a
  first-person engine (see section 9).
- **Plan together without turns.** Enemies show their **intent and a countdown on a shared beat**
  (about one beat per second and a half), like Slay the Spire's intents. Abilities cost beats.
  Using an ability that follows your partner's within one or two beats triggers **relays**
  (soak then shock, expose then smash, push then ignite). That is the action economy you like,
  in real time and on one screen.
- **Danger is shared, safety can be split.** On expeditions both players are always on the same
  island. In safe spaces (the home island's home and village) they can split: one builds, one
  runs errands, and then they meet and report. The game gives a "while you were away" summary.
- **Trading.** Hand over or throw an item to the partner, a shared stash at home, personal packs
  on the road.
- **One-handed.** Movement on a floating thumb stick or tap-to-move; abilities in the thumb arc;
  drag from an ability to aim; everything else a tap. Two thumbs are optional.

## 9. First person? [proposal: not now]

Godot can do 3D, and Daggerfall used flat pictures in a 3D world. But it would replace the
whole art pipeline (floors, walls, trees, characters), the generators and the controls, which
a blind build cannot verify quickly. What the owner wants from it (looking in directions,
immersion) can be had in top-down by facing, vision cones, peeking and sound. A first-person
view for interiors (the home, a tavern) is a later experiment if it still sounds good.

## 10. Keep and replace

Keep: character creation (extended), the pixel art and generators, the fonts, the world data
(islands, biomes, villages), villages with roofs, docks, the quest and NPC systems, the LAN
co-op connection. Replace: combat and timing (beats, intents, relays), the economy
(components, crafting, outposts), progression (pacts instead of fixed abilities), the home.

## 11. First slice and how it is tested [proposal]

One home plot with a Test Yard, one small island with a village, a dungeon room, a dock to a
second tiny island; six tags, ten rules; three elements; one relay combo; one monster that
wanders into the village and burns something; one outpost; one corruption patch; one
contract. Pass test: in 20 minutes the two players do something nobody planned and both say
"do that again". Automated tests in the cloud build: burn a whole map and check it ends, check
every gate can be solved, check saves load.

## 12. Open questions

1. Is permanence plus rebuild the right size, or should a village be able to be lost forever?
2. How much should the home matter during the expedition (remote crafting while the partner
   is away, or only when both are home)?
3. How strong is the "lose unsecured loot" risk (all, half, only heavy things)?
4. Who is the first enemy and what is the first Contract?
