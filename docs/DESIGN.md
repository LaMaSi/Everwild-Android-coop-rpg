# Everwild: design decisions so far

Working notes, updated as decisions are made. "Decided" means the designers approved it;
"Proposed" means it is a technical recommendation that can still change.

## Decided

- Top-down 2D fantasy RPG, Godot 4 + GDScript, Android first. Private APK installs only.
- Single-player and the world come first. Two-player local Wi-Fi co-op comes later.
- Portrait layout: the world fills the top of the screen; a persistent toolbar sits below it
  and never overlays the world. The toolbar holds a d-pad (left) and buttons for inventory,
  world map and quest log. Menu panels open over the world area only.
- The world is split into **chunks**: bounded, scrollable areas (not huge). Each phone's
  camera is centered on its own player. In co-op, both players must leave a chunk
  before the chunk changes.
- Chunks are generated once when first entered, then saved (persistent world).
- Combat: simple top-down weapon swing first. Dodge and spells later. Not needed in the
  first build.
- Death: placeholder overlay for now. Some resource loss is planned later.
- Appearance: a choice of simple sprites (adventurer, long hair, wizard, demon,
  werewolf so far), with the equipped weapon visible. Colour selection for clothes later.
  No armor or shoes.
- Character creation: name, icon, four stats (strength, vitality, intelligence, agility),
  and feats and flaws bought with a shared pool of **15 points**. Flaws return points,
  at most **3 flaws** per character. All feats and flaws are permanent stat modifiers.
  First entries: Charming (cost 3, shop prices 10% better) and its opposite flaw.
  The designers will provide the full list later.
- The first world is a small hand-built example, stored in the same format that
  procedural generation will use later.

## Proposed (technical)

- Single-player is a host simulation with one local player attached. The player only
  receives "move commands"; it never reads touch input itself. This keeps co-op an
  addition, not a rewrite.
- Placeholder art is fine; art is kept separate from game logic so it can be swapped.
- Builds happen in the cloud (GitHub Actions) and produce a downloadable debug APK.
- Data (feats, rules, later items and quests) lives in JSON files under `data/`.
- Renderer: Godot's compatibility renderer, for modest phones.

## Open

- Exact chunk size cap, and how very large towns are divided into districts.
- Stat effects and point costs (placeholders in `data/`).
- Death rules (solo and co-op).
- The first world's layout and content.
- Where tiles and environment art come from.
