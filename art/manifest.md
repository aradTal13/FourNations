# Art manifest

Every SpriteCook asset is recorded here the moment it is downloaded, so nothing is
generated twice. `sha12` is the first 12 hex chars of the file's SHA-256.
Scripted art (everything made by `tools/make_art.py`) is not listed; rerun the script
to regenerate it.

## SpriteCook budget
Start: 40 credits (free tier). Approved must-have budget: 32.

| # | File | asset_id | sha12 | Model | Credits | Notes |
|---|---|---|---|---|---|---|
| 1 | art/characters/player/player_front_src.png | e96f2c99-c59a-4be1-bac4-04086ca6e2b7 | bd57fbc7e0d8 | gpt-image-2 medium (generate_character, topdown) | 9 | Player base, front idle. Style anchor for all later calls. 104x104 source. |
| 2 | art/characters/player/player_back_src.png | c3d61c4a-c10c-416e-9368-794814f29147 | 7bfdce549792 | gpt-image-2 low, reference #1 | 2 | Player back view. 200x200 source. |
| 3 | art/characters/player/player_side_src.png | 10fcabd1-b7dc-4027-948a-9b5cc2a163c3 | 56347da53636 | gpt-image-2 low, reference #1 | 2 | Player side view, facing right (left = mirrored). 118x118 source. |
| 4 | art/characters/soldier/swordsman_front_src.png | e99f02db-fdb7-409b-9eb2-86dd6fb5188e | 20a96598f946 | gpt-image-2 medium, style guide #1 | 9 | Enemy soldier base (swordsman), front. 88x88 source. |
| 5 | art/characters/soldier/swordsman_back_src.png | ebf2df45-95af-451a-8ce7-b472eabf2d10 | 3c04d87eab0b | gpt-image-2 low, reference #4 | 2 | Soldier back view. 88x88 source. |
| 6 | art/characters/soldier/swordsman_side_src.png | 619d1693-276c-4ee8-bde2-c9f064d48524 | 49902057a841 | gpt-image-2 low, reference #4 | 2 | Soldier side view, facing right. 78x78 source. |
| 7 | art/characters/soldier/archer_front_src.png | 077dd58c-cff3-4e76-a968-76f92f7c5874 | 2cfe089a01f4 | gpt-image-2 low, edit of #4 | 2 | Archer front (hood, bow, quiver). 212x212 source. |
| 8 | art/characters/soldier/archer_back_src.png | c18d22c5-af7a-46b2-b890-678b69dbff6c | 9f13d73283ce | gpt-image-2 low, edit of #5, style guide #7 | 2 | Archer back view. 90x90 source. |
| 9 | art/characters/soldier/archer_side_src.png | 36accf72-0fee-4459-a449-a226661dea43 | 2dffffb2ac3c | gpt-image-2 low, edit of #6, style guide #7 | 2 | Archer side view, facing right. 110x110 source. |

Spent: 32 of 40. No retries were needed.
Credits remaining: 8 (unspent; the arena tileset nice-to-have was not generated, see below).

## Scripted instead of SpriteCook
- Arena walls and floor: `tools/art_arena.py`, in SpriteCook's 15-piece dual-grid layout, so a
  SpriteCook tileset can replace `art/arena/walls.png` later without code changes.
- All character animation frames: built by `tools/art_chars.py` from the still views above.
