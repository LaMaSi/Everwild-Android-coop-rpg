# Everwild v2.1: design draft (for discussion, nothing here is final)

v2.1 = v2 after a second round of hard criticism: smaller first slice, the beat grid cut, crafting
that transforms real objects, losses that are visible and delayed, and a moment-to-moment layer
(section 6b) so that walking around an island is itself interesting.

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
- **Securing gains** [you, softened after criticism]: what you carry is unsecured until it is home
  or in an **outpost** you built in the field. If a player falls, their haul is **dropped as a
  bundle** where it happened (marked on the map, the partner can carry it back), it is never
  deleted. The world getting worse (more corruption, a village hurt) is the main price of
  failing, not losing items. A cap on what one trip can lose. A dropped connection never costs
  anything: the character rests safely at the last camp and the host keeps going.
- **Commitment** [you]: some paths cannot be undone (burn the bridge, free the spirit, side
  with a faction). They come with a clear warning.

## 4. Home base [proposal]

- **Choose where to live.** Each island offers home plots with different tags (a marsh plot is
  wet and has reeds, a ruin plot has old stone and oil). Your character's preferences (section
  5) make some plots feel like home: the Daggerfall pleasure of finding where your character
  would want to live.
- **Fallout-4-style crafting, with stories.** No punching trees; loot is the economy. But loot
  stays specific: an oily rope, an ember coal, a heron feather, each with tags. At the bench
  you **transform** objects ("oily rope + flint = a fuse"; "lantern + heron feather = a lantern
  that calms animals") instead of spending a generic currency, so what you craft visibly
  changes what you can do on the next island. Recipes are found by trying things (the
  experimenter's discoveries become blueprints), and blueprints are what the builder mass-produces.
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

## 6b. What you actually do on an island (moment to moment) [proposal after criticism]

Without this the adventure is a commute between two menus. Three ideas:

- **Small problems that ask for a tool from home:** a thorn wall that burns, a frozen dock that
  needs warmth, a sleeping creature that hates light, a river that a heavy log can bridge. Each
  island has a few, and solving them is why you crafted what you carried.
- **An island pulse:** each island has one visible clock the whole island obeys (the tide
  rising, a storm front, a slow corruption bloom, a sleeping giant waking). One glance shows
  the pressure, and "push on or go back" becomes a real, shared choice.
- **The Haul:** big loot is physical. Each player carries one big thing at a time (a cask, a
  sleeping creature, an ember lantern); it slows you and carries tags (a wet cask douses things;
  an ember lantern lights fuses). The partner protects the carrier, and handing over or
  throwing is part of the play. Small things go in a pouch.
- **Footprints:** each expedition leaves permanent marks the next one uses (a rope you tied, a
  bridge you burned, a trap you set). The first visit is scouting, the second a planned run, and
  "I know this place" is something you can see.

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
- **Looking around.** Facing and separate aiming exist, and the **lantern** is a tool: its beam
  lights where you look, some creatures hate light, some are drawn to it, and what is behind
  you is dim and noisy. The light is a tool tag, not a rule for everything (first person: see
  section 9).
- **Plan together without turns.** Enemy attacks are simply **telegraphed on the ground** (a
  marked area that fills). The shared action economy you like comes from **relays**: an
  ability that follows your partner's within about a second triggers a combo (soak then
  shock, expose then smash, push then ignite). No global beat grid (cut after criticism: too
  hard to read and sync on two phones).
- **Danger is shared, safety can be split on purpose.** On expeditions both players are always on
  the same island. In safe spaces (the home and the village) they can split, but only for a
  short time and with a reason: the builder's bench needs a rare find the runner brings back,
  the runner's next trip needs a tool the builder makes, and the experimenter's Test Yard
  discoveries become the builder's blueprints. They meet and the game gives a "while you were
  away" summary. Splitting only happens in the home island's safe spaces, never during an
  expedition, which keeps the host phone's load small.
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

## 11. First slice and how it is tested [proposal, much smaller than v2]

One home plot, **one workbench that transforms one object**, one small island with **two
tool-gated puzzles** and one wandering monster, and one return trip where the world has
visibly changed because of what you did. Six tags, ten rules, one relay combo. Pass test: in
20 minutes the two players do something nobody planned, one says "I made that at home and it
mattered out there", and both say "do that again". Automated tests in the cloud build: burn a
whole map and check it ends, check every gate can be solved, check saves load and that a lost
connection is safe. Everything else (pacts, outposts, corruption, the Codex) is expansion
after the slice works.

## 12. Open questions

1. Is permanence plus rebuild the right size, or should a village be able to be lost forever?
2. How much should the home matter during the expedition (remote crafting while the partner
   is away, or only when both are home)?
3. Is dropping the haul as a bundle (never deleted) too soft, or the right amount of risk?
4. Who is the first enemy and what is the first Contract?
5. What is the personal "feeling at home" moment you want in the first hour?
