# Everwild: goals and progression (proposal, not yet decided)

Why this exists: the game has fighting, loot and travel, but nothing that says "go there" or
"you did it". This note proposes goals at three time scales and an order to build them in.
Note: the repository's design notes do not mention "wishes". If the original handoff does,
fold it into the "Long arc" below (the Wish Shards are a placeholder for it).

## The loop we want

Explore an island -> fight and gather -> coins, XP, items -> get stronger (gear, attributes,
camp) -> the next island becomes possible -> a stronghold falls -> the world visibly improves.

## Three time scales

**1. A single outing (5 to 15 minutes): small, clear tasks**
- Bounties from a quest giver near each town: kill 5 frost slimes, bring 3 herbs, deliver a
  letter to another island, find a lost item. Rewards: coins, XP, sometimes an item.
- A short objective line on screen ("Frost slimes 2/5") and the Quests panel (the tab exists).
- Discovery: every island has a map percentage; first visit gives XP; 100% gives a reward.

**2. A play session (30 to 60 minutes): the stronghold of an island**
- Every island has one stronghold (dungeon, bandit camp). Clearing it means a mini-boss.
- A cleared island turns "safe": a calmer mood, the merchant camps there more often, the
  town thrives (a shop, then more shops), and the world map shows it as reclaimed.
- Island danger levels (already planned): bridges to harder islands are visible and marked
  "dangerous". This is a soft gate, never a locked door.

**3. The long arc (many sessions): one big objective**
- Placeholder story: the Everwild is shattered into islands. Each big stronghold guards a
  Wish Shard. With all shards the Gate of the Everwild opens; behind it is the final boss.
  After it, the two players make a wish that decides the epilogue.
- The last door needs both players (co-op mechanic), which gives co-op a reason to exist.
- Target length: about 8 islands, 6 to 10 hours for two players. Today there are 4 prototype
  islands.

## What is shared, what is personal (matters for co-op)

- **World goals live on the host**: cleared strongholds, shards, island status, the ending.
  Both players see the same progress.
- **Personal goals live on each character**: bounties, items, coins, attributes. Rewards for
  world goals are paid to both.

## Money needs somewhere to go (otherwise coins are pointless)

Weapons and armour from shops, potions, repairs of the camp (tent -> cabin -> house with
storage), and ferrymen/bridge tolls for far islands. Death costs a share of coins.

## Co-op goals

Revive the fallen partner (ghost), two-person doors and plates in dungeons, a shared bounty
board, and a small bonus for fighting side by side.

## Suggested build order

1. **Quest system**: data-driven quests in `data/quests.json` (kill, collect, visit, deliver),
   an objective line in the HUD, the Quests panel, rewards. Plus a quest giver NPC near the
   town marker (talk with Interact), so towns need no interiors yet.
2. **Island status and mini-boss**: a "chieftain" (big, tougher slime) at the stronghold,
   a cleared flag in the world state, a reclaimed marker on the map.
3. **Discovery rewards**: map percentage and first-visit XP.
4. **Wish Shards and the Gate**: one shard per stronghold, a locked gate, a final boss.
5. **Money sinks**: shop stock, camp upgrades, death penalty.
