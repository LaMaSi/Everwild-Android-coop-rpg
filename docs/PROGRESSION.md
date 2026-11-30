# Levelling and progression (game design)

Status: designer's proposal. The numbers are placeholders in `data/rules.json`,
`data/weapons.json` and `scripts/character/character_stats.gd`. What is already built is
marked **(built)**.

## What should make the game feel like an adventure

1. **Danger you can read and beat.** Enemies warn before they hit; a hit costs something.
   **(built: the slime squashes, then jumps)**
2. **Reasons to go further.** Each island is a step out from the start: stronger enemies,
   better loot, new biomes. The world map fills in as you discover exits.
3. **Tangible rewards.** Numbers go up, but items and places are what you remember.
4. **A character who becomes yours.** Attributes, feats, flaws, weapon choice and (later)
   skills each change how you play, not just how big your numbers are.
5. **Shared in co-op.** Experience is shared; levels, loot and inventories stay personal.

## Levels and experience (built)

- Levels 1 to 10 for now (cap in `rules.json`).
- Experience needed to go from level n to n+1: `20 + 10 x (n - 1)`
  (level 1 to 2 takes 20, 2 to 3 takes 30, and so on).
- Slime: 7 experience. About three slimes per early level.
- Level-up: **+2 attribute points to spend** (spend them on the character sheet), **+4 maximum
  life**, **+2 maximum mana**, and a full heal.
- At the cap, experience stops counting.
- Later sources of experience: quests, discovering a new island or location (a one-time
  reward, so exploring pays), and bosses.

## Attributes (built: strength and constitution already do something)

- Constitution: maximum life (5 per point).
- Strength: weapon damage (the short sword adds 0.5 per point).
- Intelligence: maximum mana (5 per point); spell strength later.
- Dexterity, wisdom, charisma: planned effects as described in the design notes (dodge and
  crit, magic resistance and support magic, prices and persuasion).
- Cap of 10 per attribute for now.

## Feats and flaws over time (planned)

- Every 3rd level, choose a new feat from the feat table (no new flaws).
- Optionally, at some level milestone, the chance to buy off one flaw.

## Weapons and gear (first step built)

- A weapon has damage, reach, swing arc, speed and a strength scaling. **(built: short sword)**
- Planned weapon families, each favoring an attribute: swords and axes (strength), daggers and
  bows (dexterity), staves and wands (intelligence).
- Rarity: common, uncommon, rare; higher rarity means better numbers and, at the top, a
  special effect. Armor scales with constitution or dexterity, as designed.

## Skills (planned)

- Learned by use, not by a tree: each weapon family has two active skills that unlock after
  enough kills with it (for example a dash slash for swords). This fits the "swing a
  weapon" feel and needs no skill-point menu.
- Spells follow the same idea for staves, powered by mana.

## Pacing across the world (planned)

- Each island has a recommended level range. The start island is levels 1 to 2, the next ring
  3 to 5, and so on. Snow islands start a little higher than grass.
- Experience from an enemy is reduced when you are much higher level than it, so you cannot
  farm the start island forever.

## Death (placeholder built)

- A screen says you died; you get up at the island's start with full life.
- Planned: lose a share of gold, never items; respawn at the last inn or town. In co-op the
  surviving player can revive you (ghost mechanic from the original brief).

## The next features, in order

1. **Multiplayer connection** (you asked for this next): host announces itself, guest joins.
2. **Loot and inventory**: enemies drop gold and items; an inventory and equipment screen; a
   second weapon to find and equip. This completes the reward loop (fight, gain, get
   stronger) and is needed by shops and quests.
3. **First settlement**: real buildings on the island, a few villagers, a shop menu, and a
   first quest ("clear the slimes near the town").
4. **A dungeon** with its own map, a mini-boss and a guaranteed rare drop.
5. **The bandit raid event** defending the settlement.

Why loot and inventory before the settlement: a town and a quest only matter once there is
something to buy, sell and equip, and loot is the smallest step that turns "I killed slimes"
into "I am stronger and have something new".
