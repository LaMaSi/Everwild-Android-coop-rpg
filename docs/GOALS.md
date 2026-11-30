# Everwild: goals and progression (proposal, revised against the original brief)

Source: the original design brief (sections 10 to 12): an optional overarching story on top
of an open-ended world, personal goals for each character, factions and reputation, and
achievements later. An earlier draft of this note had a linear "collect shards, open the
gate, the end" arc. That contradicts the brief ("optional", "should not demand attention",
"the adventure continues afterwards"), so this version replaces it.

## Principles from the brief

- Direction without pressure: goals are always there, never forced.
- Exploration and roleplaying count as much as fighting.
- Finishing the big conflict does not end the world.
- Each character has their own ambitions; co-op shares the world, not the character.

## Layer 1: bounties and discoveries (the moment-to-moment "why")

Small tasks from NPCs and boards: kill, collect, visit, deliver, talk. Discovery rewards:
map percentage per island, first-visit XP, small secrets. These use the same quest system as
everything below, so it is the first thing to build.

## Layer 2: personal ambitions (the heart of the brief)

A character picks an ambition at creation (or later at an NPC). Each is a short chain of 3 to
5 milestones built from the same quest pieces, and finishing it gives a title and a lasting
perk, never an end screen. Then the character may pick another.

| Ambition | Milestones (examples) |
| --- | --- |
| Renowned knight | earn standing with a guild, defeat a named beast, win a tournament, receive a title |
| Trader | earn coins by selling goods, buy a wagon, open a stall in a town |
| Find a lost relative | gather clues on three islands, follow them to a person, bring them home |
| Break a curse | the curse is one of the character's chosen flaws; the ambition removes it |
| Forbidden magic | find three tomes, survive a trial, learn a spell |
| Embrace a transformation | find the source, accept it, gain a form (the werewolf look already exists) |
| Guild leader | rise through guild ranks |

This ties character creation (flaws, feats, backgrounds) directly to play.

## Layer 3: the central conflict (optional, resolvable, then the world goes on)

Each world is given one conflict from a list (also gives replay value): a spreading
**corruption**, an awakening **dragon**, **political tension** between factions, or a
returning **magical order**. Worked example, the corruption:
- Islands have a corruption level that slowly rises where nobody is paying attention.
- It makes enemies tougher, plants wither, merchants rarer. Ignoring it is allowed.
- Each island has a source in its stronghold; destroying it cleans the island for good.
- Cleaning the last source resolves the conflict (a story beat, a reward, a title).
- Afterwards the world stays: calmer islands, harder optional bosses, new tensions.

## Layer 4: factions, guilds and reputation

2 or 3 factions at first (for example a town council, a trading company, a forest circle).
Reputation changes with quests and choices and unlocks shops, ranks, and quest lines. Guild
ranks are what several ambitions are built on.

## Co-op goals

Revive and ghost (the ghost can see hidden things while waiting), two-person doors and
plates, boss mechanics that need both players, a shared quest board where the reward goes to
both. Neither character depends on the other (brief, section 7).

## Death and difficulty

Per the brief: a ghost mechanic and a world difficulty preset (forgiving, standard,
hardcore) chosen when the world is created. Not designed in detail yet.

## Money and sinks

Gear, potions, services, guild fees, camp upgrades (tent, cabin, house with storage), paid
resurrection. Without sinks coins mean nothing.

## What lives where (co-op)

- Host's world: island state, conflict state, faction standings, cleared strongholds.
- Each character: ambitions, inventory, coins, attributes, personal reputation notes.

## Suggested build order

1. **Quest system and NPCs**: `data/quests.json` (kill, collect, visit, deliver, talk), a
   dialogue box, a quest giver near each town marker, an objective line, the Quests panel.
2. **Ambitions**: pick one in character creation; two or three complete chains to start.
3. **Discovery rewards**: map percentage, first visit XP.
4. **Strongholds and a mini-boss**; island status shown on the map.
5. **Factions and reputation** with a shop and a rank for each.
6. **The first conflict (corruption)** as world state.
7. **Ghost and revive**, then the death difficulty preset.
8. **Money sinks**, then achievements.
