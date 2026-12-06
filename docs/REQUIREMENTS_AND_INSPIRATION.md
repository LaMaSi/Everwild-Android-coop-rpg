# Requirements and inspiration: a fresh start

Everything the owner has asked for, said they like, said they dislike, or decided, gathered in
one place from the original brief and the whole design conversation, so a new project can start
from it without the old prototypes. It contains **no design solutions of its own** except in
section 9, which is clearly marked as ideas on the table and is not binding.

Wording in quotes is the owner's own. "Decided" means the owner said so explicitly.

---

## 1. The vision

A small-scale fantasy RPG for **two players, each on their own phone**, whose fantasy is to
**simulate a life of two adventurers**. It should feel like inhabiting a fantasy world together,
not like a sequence of combat encounters.

- Players can **roleplay** their characters and have ways of **expressing their preferences**.
- Player characters are **different from each other**, with options to **complement each other
  and synergize**.
- Players **feel progression by feeling more and more at home in their world**:
  - they get to know other people and do favours for them;
  - they get to know the world and learn about their surroundings;
  - they own property or build a **homebase**.
- Moments that should exist (all confirmed as good examples): a neighbour greets you by name;
  the first meal at your own fire; the first thing you built that someone else uses.
- Long-term ambition (original brief): a cooperative fantasy sandbox RPG with a strong sense of
  place, character identity, discovery and shared adventure. Small enough to finish, with a clear
  expansion path.

## 2. The design challenge: two players, same games, different reasons

"Make a game that two people can enjoy together, who basically like the same kinds of games but
for different reasons."

**Both enjoy:** fantasy settings; RPG cornerstones (levelling up, learning new abilities); NPC
interactions (asking for quests, shopping); interacting with the world (pick something up, maybe
throw it, sit down, make a campfire, eat different kinds of food); trading resources and found
things between each other.

**One player likes to build and craft:** splitting up so one improves the home base while the
other does tasks, then coming back together to report the events; making spells and enchantments
to customise the tools their character specialises in.

**The other player likes to experiment:** getting different tools and seeing how they interact
with each other; using games as a tool to experiment without consequences and finding strong
combos.

Both must be fully served, and each should be able to do their favourite thing while the other
does theirs.

## 3. The two phases (decided)

- **Homebase / preparation:** the players take as much time as they want to prepare, customise
  and just hang out in a safe space.
- **Adventure:** the players overcome challenges with what they have and have to **secure gains
  at home**. They weigh **risk against reward**: keep going or return, or **commit to a certain
  path**.

## 4. What the experience must deliver (the three pillars the owner named)

**4.1 Interesting decisions.** Players make their own choices, **separately and together as a
team**. Choices can affect: the character build and abilities, the world or map, NPCs, and things
the owner cannot yet name ("that's why I need you to be the game designer"). Specifically
disliked: Hammerwatch, where "each starting class has a fixed set of very few abilities that they
will learn in a fixed order".

**4.2 The appeal of the unknown.** Especially for an exploration-centred game: surprising
elements are crucial. They should be somewhat surprising **to the owner too** (so the owner
cannot spell everything out). The surprise must **spark curiosity, not cause confusion or
disappointment**: "The player should be able to anticipate the outcome but also be curious to
try how exactly things will play out."

**4.3 Emergence.** Systems interact with each other. Examples given: monsters can enter a town
and cause trouble; a fire spell burns trees and grass. These are "only small examples". Systems
should also **enable combos in themselves**, for example characters can shoot projectiles and an
equipment piece has an effect like "every time you shoot a projectile, X happens".

## 5. Characters

- **Character creation with real consequences from the start** (Daggerfall): not just assigning
  stats; pick from various **feats and flaws** that can change the whole game, such as never
  being able to use magic.
- Kept from the original brief: name, appearance, background, a starting direction, starting
  equipment; individual character development; **independent inventories**; persistent progression.
- The existing creation screen (decided to keep): name, 11 icons with two recolourable regions,
  a 15-point budget (attributes at 1 to 8, feats cost points, flaws give points back, at most
  2 feats and 3 flaws), six attributes (Constitution, Strength, Dexterity, Intelligence, Wisdom,
  Charisma). The list of 32 feats and flaws exists in the old repository (`data/feats.json`),
  many written for real time and in need of rewriting.
- **Personal ambitions** (decided: pick **one at character creation**): examples used so far:
  Renowned Knight, Travelling Trader, Find Lost Kin, Break a Curse, Hidden Lore, Answer the Wild.
  The original brief adds: found a trading business, master a forbidden school of magic, lead a
  guild, embrace a supernatural transformation (vampirism, lycanthropy).
- Preferences and roleplay: characters should be able to express preferences (for example a
  favourite food ordered at a tavern; where they would want to live).
- Characters can be **built to complement each other**; each should stay useful alone.

## 6. The world

- A **persistent world** divided into small regions, generated when first entered and then saved;
  towns, quests, standings persist. Only the necessary regions are loaded.
- **Islands** (decided structure): a graph of islands reached by **docks** (not bridges: a wooden
  pier into the water, with a boat), each with a biome (grassland, snow, desert so far),
  settlements, a dungeon or bandit camp, and plants and creatures. A dock lets you choose among
  nearby islands.
- **Settlements (decided):** a mix. **Villages and buildings on the overworld**, whose interior is
  **covered by a roof until you enter it**. **Bigger cities get their own screens**, like dungeons.
  Dungeons are their own screens.
- **Consequences are influential and permanent (decided).** Players can choose to **build things
  back up**. A village **can be lost for good** (decided). The loss itself can become a place.
- Handcrafted lore plus procedural worlds (original brief): history, mythology, cultures,
  factions and guilds handcrafted; maps, settlements, wilderness, dungeons and encounters
  procedural. Different each time, same recognisable universe.
- **Free roaming in confined spaces** (a screen or an island), "as we had previously"; **no
  visible tether** between the two players.
- Variety and "mood of the island", landmarks, trails and ruins (see old `docs/WORLD_VARIETY.md`).

## 7. Co-op

- **Two players only**, same local Wi-Fi, each on their own phone. The **host's phone holds the
  world**; each character stays on its owner's phone and is sent to the host when joining. A
  connection screen with a list of hosts (automatic discovery) and a typed code as a fallback.
- **Cooperation should be central**, not two characters who happen to share a world. Wanted:
  combat combinations (one knocks an enemy up and the other follows; freeze or stun then burst;
  expose a weakness then exploit it; distract and flank); environmental cooperation (hold a
  mechanism while the other passes; block a projectile; move heavy objects together;
  simultaneous interactions); boss mechanics that need both players.
- "**Plan together**": the action economy and action synergies "make it very important to plan
  turns together", so you "feel like a team instead of just two people playing the game at the
  same time".
- Neither character may depend completely on the other; both stay useful alone or when separated.
- **Splitting up** to do different things (one at the home base, one on tasks) and **coming back
  to report** is explicitly wanted.
- **Trading** found things between the players.
- Earlier decision (about travel): a trip between islands needs both players to agree; one
  player's "not now" cancels it for both.

## 8. Platform, controls, presentation

- **Android phones**, private APK installs only. A modest phone is a target: small regions, few
  entities at once, cheap effects, no expensive lighting.
- **"Most things reachable with one hand."**
- **2D top-down pixel art**, about 32 px sprites; consistent and reusable; the existing generated
  art and fonts are liked and should be kept. A first-person view was asked about ("at least
  there is also the option to look in different directions"): looking around matters.
- **Immersion through visuals**: the turn-based prototype failed because "most things were just
  text without visuals".
- Game should be playable by one person first and for two; the first version small but complete.
- Tone (decided): a **balance of lighthearted and dark elements, but not too edgy**.

## 9. What the owner does NOT want (hard dislikes)

- **Time pressure.** "We definitely don't want time pressure." (No countdowns, no closing
  windows.)
- **Corpse-runs.** Instead: "smaller, but unrecoverable loss".
- Fixed classes with a few abilities learned in a fixed order.
- A game where you "push a button to walk and maybe attack sometimes": a real-time action game
  without a game loop is "too plain".
- A turn-based game that is mostly text, with a battle system that is not engaging and a "too
  strong ... disconnect between the town and the quest phase".
- A **clunky hybrid**: starting a battle when one player touches an enemy and the partner joins
  by walking there.
- A visible tether between the players.
- Something that reads as a **sandbox god-simulator (Sims, City)** rather than an adventure.
- Literal copies of the examples ("I know you like to take these very literal and just do what
  one example says"): build on the core principle of each. (A well-chosen combination of existing
  games is acceptable: "maybe that is the best option after all".)

## 10. Inspirations, and what to take from each (the principle, not the copy)

| Inspiration | What the owner likes about it |
| --- | --- |
| Fallout 4 | "the best combination of gameplay and crafting": no dedicated resource gathering ("punch trees for hours"); instead use what you found while exploring and looting to improve weapons or customise your base |
| Slay the Spire 2 and Baldur's Gate 3 | the action economy and action synergies make it important to plan together; you feel like a team |
| Daggerfall | character creation with many options and feats and flaws that change the whole game; many countries and cities, and the fun of travelling to find where your character would want to live; world lore, factions, guilds, reputation, services |
| Pokemon double battles | coordinating two characters and combining actions |
| Super Smash Bros. | one player creates the opportunity that the other exploits through combos |
| Streets of Rogue | systemic interactions, chaos, replayability |
| Caves of Qud | strong roleplaying possibilities despite simple graphics |
| Hammerwatch | disliked: fixed starting abilities in a fixed order (what not to do) |

## 11. Story and goals (original brief and later decisions)

- An **optional overarching story** on an open-ended world: a major conflict or mystery that gives
  direction **without constantly demanding attention**. It can eventually be resolved, but
  resolving it **does not end the world**; play continues.
- **First central conflict (decided): a spreading corruption.** (Others in the list: an awakening
  dragon, political tension, a returning magical order.)
- **Personal goals** for each character (the ambitions above); finishing one does not end the game.
- Factions, guilds and reputation; taverns, shops, local history; NPCs and factions reacting to
  player decisions.
- **Death:** a ghost mechanic (the dead player keeps playing as a ghost that can reveal hidden
  things, trigger special mechanisms, distract enemies; revival by item, shrine, ritual or paid
  service) was proposed in the brief. Superseded in part by the owner's later rule: **no
  corpse-runs; a small, certain, unrecoverable loss.** A world difficulty preset (forgiving,
  standard, hardcore) was proposed.
- Achievements later, rewarding exploration and accomplishment, not a score.

## 12. What was tried and learned

| Prototype | Verdict | Lesson |
| --- | --- | --- |
| Real-time top-down (29 builds) | "works in theory, but has no game loop yet": too plain | needs a loop and moment-to-moment interest, not only systems |
| Turn-based alternate (another repo) | "wasn't immersive enough": text-heavy, battles not engaging, town and quests disconnected | visuals and a live world matter; the home and the adventure must feel connected |
| Both | not "it" | the fix is probably in the loop and the one verb, not the timing model alone |

Smaller lessons: thin pixel fonts were unreadable on a phone (the fix was a sturdier font plus
larger text); labels in the world piled up (show them only when close); real-time position
syncing between two phones is fragile; designing for automated tests (rules in data tables)
lets a blind AI check systemic behaviour.

## 13. How we work (constraints on the build)

- The owner is **non-technical** and delegates technical decisions; playtests on a phone and
  sends screenshots. Wants the **reasoning explained**, not only code. Do not end every message
  with a question. Verify claims before stating them. Always give the build number and the run
  link, and say what to test. Be honest about what is verified.
- The game is built by an AI **without a way to run it**: builds happen in GitHub Actions
  (Godot 4.3, headless import, smoke tests, an Android debug APK). Prefer designs that can be
  checked by automated tests (rules in data tables, deterministic simulations).
- Each new project needs its own package id and app name so it can be installed next to others;
  a committed debug keystore lets updates install without uninstalling.
- Discuss design one topic at a time; recommendations are not decisions until the owner approves.

## 14. Assets and code from the old project worth reusing

Pixel-art generators and recolourable characters (`tools/`, `assets/`), fonts (Ferrum for the
title, DPComic for headlines, Orange Kid for text, CC0), UI theme (dark leather, gold, parchment),
island, biome, village and dock generation, quest and NPC data systems, the Wi-Fi host and guest
connection (UDP announcement plus ENet), character creation, the world and character save
formats. The old repository's `docs/HANDOFF_TURN_BASED.md` lists them file by file.

## 15. Ideas on the table (not binding; for the designer to challenge)

These came up while discussing; none is chosen. **All time-limited ideas (a closing page, a
tide clock) are withdrawn** because of the no-time-pressure rule.

- **A small rulebook of tags** (flammable, wet, frozen, conductive, heavy, blighted) so that
  everything interacts: fire burns grass, wet conducts, monsters flee flame; the corruption
  spreads by the same rules; permanent consequences and rebuilding follow from it.
- **Powers that cost something visible in the world** ("pacts"); abilities from choices, found
  parts and workshop-made spells, not a fixed ladder; gear with "when X happens, Y" triggers.
- **Specific objects instead of generic components**: loot stays as named things with tags that
  you transform at a bench, so crafting visibly changes the next trip.
- **Islands that bend one rule** (a hint at the dock, learned by trying), carrying the places
  you have walked through, a Codex of discoveries, footprints left for the next trip.
- **Pressure without a clock:** limited supplies (ink, fuel, carrying capacity), the world
  changing as you act, enemy pressure, and previewed stakes ("if you fall you lose X").
- **Carrying big things physically** instead of menus; relays (a partner's ability within about a
  second of yours triggers a combo); enemy attacks telegraphed on the ground.
- **Candidate verbs** for a one-verb game: annotate the world with property notes (a quill),
  use a toolkit (lantern, oil flask, hook), sail together, carry a flame, pack tagged cargo.
  Mockups of the first two were made for discussion.
- **A consequence-free test yard** at home for the experimenter, and a bench and base-building
  for the builder, with dependencies between them so splitting up has a reason.

## 16. Open questions

1. The one verb or loop that makes moment-to-moment play interesting (toolkit, quill, other).
2. How tightly the loop connects home and adventure without a clock.
3. How the "plan together" action economy works in real time without a global beat.
4. How strong the small loss is and what is lost.
5. How homebase and the village relate; what the builder does on the adventure.
6. What the first hour feels like.
