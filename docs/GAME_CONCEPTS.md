# Everwild: possible games (concept sheet, for discussion)

Built on `docs/DESIGN_V2_DRAFT.md`. Decisions taken by the owner since then:

- **No corpse-runs.** Failing costs a **small, certain, previewed, unrecoverable loss** (a
  capped amount: for example the big thing you were carrying and one pouch item), and the world
  pays the rest. You wake up at your last camp. A dropped connection costs nothing.
- **A village can be lost for good.** The loss becomes a place (a ruin you can walk through, with
  survivors who may come to live at your home), not a reset.
- **Feeling at home** means moments like: a neighbour greets you by name, the first meal at your
  own fire, the first thing you built that someone else uses. Every concept below must deliver them.

## What every concept shares

Two adventurers, one home, a shared danger world; tags and a small rulebook (fire burns grass,
wet conducts, and so on); powers with visible prices; the legible unknown; builder and
experimenter tastes both fully served; one-handed phone play; pixel art. The concepts differ in
**the one verb that everything is built around**, because a game needs one thing the hands love
doing, and in how the home and the world are staged.

---

## A. MARGINALIA: "you write in the margins of the world"

**Fantasy.** You are apprentices of a vanished Mapmaker. The Everwild is a living atlas; each
island is a page. You carry a quill and **write Notes** in the margins, and the world obeys them.

**The verb: annotate.** Tap a thing or an area and pick a Note from a thumb radial. A Note adds
or removes a tag for a while and costs ink: *Dry, Wet, Heavy, Light, Warm, Sleeping, Sturdy,
Slick*. The rulebook then reacts: Warm on a frozen dock thaws it; Wet on the thorn wall and
Warm on the same wall makes steam; Heavy on a log makes a bridge that holds. Two players can
write on the same object, so the partner's Note combines with yours (a "duet" gives bigger effects).

**Home: the Scriptorium.** Bench to mix inks from monster and plant finds, bind Notes into
Scrolls (presets), a **Blank Page** sandbox that resets (the experimenter's yard), and the Atlas
table where the two of you plan the next trip and draw docks and paths onto the chart (building
is writing). People you help move in and leave their own marginal notes on your walls.

**World and consequences.** The corruption is an ink blot spreading across pages. A village that
is lost becomes a torn page: it cannot be restored, but its ink bleeds into neighbouring pages
(its survivors, its recipes). Rebuilding is rewriting.

**The unknown.** Each island has hidden marginal notes left by the Mapmaker (riddles, free
Notes, warnings), found by shining your lantern across a wall to make faint ink show. Each page
has a house style (a whim): on this island Wet conducts but does not put out fire.

**Loss.** Ink smudges: a capped amount of ink and the Haul you were carrying.

**Why it could be great.** One verb, instantly understood, one-handed, different every time
because the world is the puzzle; the metaphor ties building, experimenting, rebuilding, the
corruption and the parchment look of the existing UI into one idea.
**Risk.** The annotate interface must be very fast and clear; tags and rules need careful
data work; the art needs a visible "ink" layer.

## B. DRIFTHOUSE: "the home that sails"

**Fantasy.** Your home is a rickety boat-house that you move across a sea of islands.

**The verb: sail together.** Travel is no longer a menu. One of you steers, the other handles
sails and the pump; currents, storms and shoals are small cooperative skill moments.

**Loop.** Moor at a plot (its tags decide your comforts: a marsh mooring is damp but full of
reeds), go ashore on foot to explore, come back before the weather turns. When the **storm
front** arrives the house must cast off, so the island pulse is the weather; what is not
aboard is left behind (the small unrecoverable loss).

**Home.** The house grows room by room, shown as a cutaway you walk through. Passengers move in
and bring a quirk (cook, smith, kid); each has a favour chain. "Feeling at home" is literal.

**Emergence.** The house is flammable at sea, cargo has tags, passengers have drives; a
monster boarding at night is an event. **Unknown:** currents you discover as routes on the chart.

**Why it could be great.** It makes the world structure (the chart) and the home the same
thing, and gives co-op a playable travel layer. **Risk.** Boats, steering and a sea simulation are
new tech; moored time and exploring time have to feel as good as each other.

## C. HEARTHKEEPERS: "light is territory"

**Fantasy.** A cold dark is spreading across the islands. Where a fire burns, it is home.

**The verb: carry the flame.** Each of you carries a living flame (a lantern with a fuel
tag: oil is bright and fast, resin slow and warm, ember-moss strange). Planting a **hearth**
claims a circle of safety that protects people and slowly pushes the dark back.

**Loop.** Expeditions push the light outward and bring fuel and people home; the dark advances
at night, so each hearth is a promise you have to keep. Home is simply your biggest hearth.
**Unknown:** what is in the dark. **Loss:** a hearth that goes out is lost for good; a fallen
adventurer loses their flame's fuel.

**Co-op.** One tends and builds hearths, one scouts; pass the torch between you.
**Why.** It gives a clear moment-to-moment pressure and an obvious map of progress.
**Risk.** Darker tone; the combat and defence side may swallow the roleplay.

## D. FREIGHT & FIRE: "everything you carry is real"

**Fantasy.** Two couriers on a long road between islands.

**The verb: pack.** Your cart or boat is a small grid of physical goods, each with tags
(oil, ice, fish, fireflies, gunpowder, a crate that hums), and they interact: oil near a spark,
ice melting in the sun, fish going off. Contracts are deliveries with conditions ("keep the ice
cold all the way to Dunehaven").

**Loop.** Take a contract, pack and plan, cross the hazards, deliver, spend the money on a
better cart and a better home. **Loss:** cargo that burns or spoils is gone.
**Unknown:** mystery cargo. **Builder:** cart layouts, depot. **Experimenter:** cargo
alchemy, finding what happens when you pack two things together.

**Why.** One-handed packing is natural on a phone. **Risk.** Less "adventurer", more
courier; needs a lot of varied goods to stay surprising.

## E. HEARTHHOLD: "the town you started"

**Fantasy.** You are founders of a tiny settlement, Fallout-4-style.

**The verb: place and protect.** You place buildings and stations, people arrive because of
your deeds, each with preferences; raids and fires happen through the same rulebook; the
settlement remembers what you did.

**Loop.** Expeditions bring back people, parts and stories; the settlement grows and changes;
what it becomes is what you chose. **Loss:** a building or a neighbour.
**Why.** The strongest "I built a place that others live in" feeling. **Risk.** Management
heavy and content heavy (many NPCs), and the adventure may turn into errands for the base.

---

## How they compare (for your criteria)

| | Decisions | Unknown | Emergence | Builder / experimenter | Home feeling | One-handed | Cost to build blind |
|---|---|---|---|---|---|---|---|
| A Marginalia | build + each puzzle | hidden notes, whims | very high | both love it | scriptorium, notes | very good | medium (UI, data) |
| B Drifthouse | where to moor, what to board | currents, passengers | high | pilot/steward vs scout | house grows | good | high (boats, sea) |
| C Hearthkeepers | where to plant | the dark | medium | tend vs scout | hearths | good | medium |
| D Freight & Fire | what to pack | mystery cargo | high | packing vs alchemy | depot | very good | medium |
| E Hearthhold | what to build | arrivals | medium | clear split | strong | medium | high (content) |

## Test the verb before committing to a game

A concept is its verb. Before building a whole game, build a **toy**: 30 minutes of play that
only tests the verb, with cheap art. For A: one island, four Notes, three puzzle objects.
For D: a cart grid with eight goods and a spark. For B: steering a boat around a rock together.
The test: do both players want to keep playing after the task is done?

---

## Critic's ranking and my recommendation (round 3)

Ranking for this owner and this build situation: **A Marginalia, B Drifthouse, C Hearthkeepers,
D Freight & Fire, E Hearthhold.** E is the literal Fallout-style settlement and the most work
for the least novelty; D is a courier puzzle, not "a life of two adventurers"; C is a defence
loop that serves the experimenter poorly.

**Recommended: Marginalia, with the page-turn from Drifthouse, and two optional layers later.**

- **Marginalia is the engine.** The player edits tags directly, so emergence is something the
  player writes, not just watches. It is one tap on one thing, so it is one-handed by nature.
- **The biggest danger is the "menu in disguise".** If annotating means tap, scroll a list of
  eight, pay ink, the real-time calm dies. Mitigation: the **quill loadout**. You ink three or
  four Notes into your quill at home (that is your build, and a real decision), and in the field
  you tap a target with the active Note and flick to swap. No list in the field.
- **A second danger is a dominant Note.** Every Note has a price that shows (Warm dries things
  out and makes you hungry; Wet draws creatures; Heavy slows you; Slick makes you slide too), and
  ink is limited, so the same Note every time is not free.
- **Page-turn (from Drifthouse).** Every island page has a visible clock: the ink dries, the page
  closes. What is not bound into your Scroll or carried out is left on the page. This is the
  island pulse and the small, previewed, unrecoverable loss in one mechanism, with no corpse-run.
  A lost village is a torn page: it cannot come back, but its survivors and recipes bleed onto
  other pages.
- **Later layers, not in the first slice:** **Tending** (you raise one living thing at home whose
  temperament depends on what you feed it and where you walk it; it greets you by name, so
  "feeling at home" becomes a relationship) and **Lending** (all power is on loan from people and
  places, with a condition and a due deed; a contracts system with a reason for permanent
  consequences).

### The 30-minute toy (to test the verb)
One flat room: a fire, three grass patches, a pond, a wooden door, a crate and one wandering
creature. Two players, three Notes (Dry, Wet, Warm) in a quill loadout, a small ink bar. Goal:
get both players and the crate out through the door. It works if the players improvise (wet the
grass to stop the fire, then dry it to burn the door). It does not work if they all solve it one
obvious way, or if opening the Note picker breaks the flow. Run it before building anything else.
If it fails, the fallback is Drifthouse's sailing verb.
