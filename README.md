# Living Universe — Living-World-Fresh

This is the **active GDevelop project** for Living Universe. All changes should be made here, not in the archived Living-World repository.

## Open the same project every time

1. Save and fully close GDevelop.
2. Run the saved `Update_Living_Universe.cmd` updater (available in `tools/`).
3. If the updater sees local changes, choose to stash/back them up first; they are **not automatically merged** into the latest game.
4. Open `Documents/Living Universe/Living-World-Fresh/living world meow - Fresh.json` with GDevelop. Do not select an old Recent Projects entry.
5. Preview the island or the town.

All 422 referenced game asset files are present in `assets/`.

## Current scenes

- **Game Scene** — original working 3D island, water, terrain, keyboard/touch controls, and animated Female Casual player. Press **T** to travel to Lower Ring.
- **Lower Ring - Slum Town** — separate first-pass competition settlement with imported 3D houses, inn, blacksmith, market stands, branching paths, a rough stone starter arena, trees, carts, benches, and 12 NPCs (5 simple walking patrols). Press **B** to return to the island.

### Player appearance

The animated player now has a larger model size (82 × 82 × 164 default) and a closer third-person camera (distance 470). Controls and behavior definitions remain connected. These changes have **not yet been preview-tested in GDevelop**; check movement, scale, camera, NPC animations, building orientation, and placement before expanding the town.

## Version safety

- Backup branch `backup/fresh-before-animated-player` preserves the original fresh island.
- Backup branch `backup/before-lower-ring-town-v1` preserves the working animated character version before the town expansion.
- Only `main` is the active development branch.

## Development rules

Keep one project folder. Prefer updating this repository to distributing full ZIP projects. Preserve known-working systems, test one feature batch in GDevelop, and use existing imported art assets rather than experimental substitute GLBs.
