# Art assets and style guide

The rules here keep every new asset matching the old ones. The older SpriteCook assets
(player, swordsman, archer) are listed in `art/manifest.md`, with their asset IDs and hashes.

## Style (locked)
- Tile size: **32x32**. Characters: 48x48 frames. Camera zoom 1 at 1280x720.
  (16x16 with 2x zoom would show only 640x360 of the 1200x640 arena, so we don't use it.)
- Look: modern hi-bit pixel art, dark outline, soft top light, nearest filtering.
- Top-down tilesets: SpriteCook `15-piece` dual-grid layout, `pixel`, `topdown`.
  Dual-grid lookup: see `arena/test_arena.gd` (`FRAME_BY_MASK`).
- Main style reference for every new generation: player front view
  `e96f2c99-c59a-4be1-bac4-04086ca6e2b7` (`art/characters/player/player_front_src.png`).
- `sha12` = first 12 hex characters of the file's SHA-256.

## SpriteCook assets

| File | asset_id | sha12 | Prompt and settings | Style reference | Credits | Status |
|---|---|---|---|---|---|---|
| art/tilesets/village/grass_dirt_32_raw.png | 340eef95-4cc0-4a5e-9aad-421e246ff77c | 963b1c28c799 | "grass and dirt path", theme "peaceful starting village, top-down action RPG"; pixel, topdown, 15-piece, tile 32, edges two_surfaces, model gemini-3.1-flash-lite-image | e96f2c99 (player front) | 8 | **Rejected for use.** See note 1. |
| art/tilesets/village/grass_dirt_32.png | (local edit of the row above) | - | White background turned transparent locally (pixels with R, G and B above 240). | - | 0 | Same problems as above. |

### Note 1: village tileset (2026-11-09)
The default tileset model costs 12 credits and only 8 were left, so this used the cheapest
model (Nano Banana 2 Lite, 8 credits). Problems found in `art/_preview/village_test_map.png`:
- It came back with a white background instead of transparency (fixed locally).
- The full "path" tile (mask 15) is a rounded square, so wide paths show seams in a grid.
- The right-edge pieces don't line up with the rest; paths get a misaligned strip.
- `two_surfaces` didn't really give two surfaces: it's grass edging on transparency with a
  dirt middle, so it needs a separate grass floor underneath.
Next try: the default model (12 credits), same prompt and style reference, or
`edit_asset_id` = 340eef95... to fix the edges.

Credits left after this: 0.

## Scripted from SpriteCook colours

`tools/art_village.py` (standard library only) takes the grass and dirt colours from the
SpriteCook sheet above and redraws the tiles so they join without seams. Rerun it to
regenerate: `python tools/art_village.py`. Preview: `art/_preview/village_path_preview.png`.

| File | sha12 | What it is | Status |
|---|---|---|---|
| art/tilesets/village/grass_floor_32.png | cf3017e0f30c | 4 grass floor variants (128x32), all seamless with each other; variants 2 and 3 have a flower | Use for the village floor |
| art/tilesets/village/path_32.png | 6a4dff07c08c | Dirt path, SpriteCook 15-piece dual-grid atlas (128x128), grass rim, transparent outside the path. Draw it on a second layer over the grass floor. Mask 0 = no tile. | Use for village paths |

The hashes change if you rerun the script after editing it.
