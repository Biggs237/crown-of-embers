# Crown of Embers credits and asset log

Every asset in the game, where it came from, and its license. Nothing here costs money and nothing needs attribution to be used commercially. Attribution is given anyway.

## Third-party assets

| Asset | Used for | Source | License |
|---|---|---|---|
| Kenney "Tiny Town" (tilemap_packed.png) | Grass, trees, flowers, paths, rooftops and walls, fences (recolored) | https://kenney.nl/assets/tiny-town | CC0 1.0 (public domain). License.txt kept in `project/assets/vendor/kenney-tiny-town/` |
| Kenney "Tiny Dungeon" (tilemap_packed.png) | Stone walls, chests, all 14 character sprites: hero, king, townsfolk (recolored) | https://kenney.nl/assets/tiny-dungeon | CC0 1.0 (public domain). License.txt kept in `project/assets/vendor/kenney-tiny-dungeon/` |
| Press Start 2P font (PressStart2P-Regular.ttf) | All in-game text | Cody "CodeMan38" Boisclair, via https://github.com/google/fonts (ofl/pressstart2p) | SIL Open Font License 1.1. OFL.txt ships next to the font and inside the APK |

The Kenney sheets are only read by `tools/gen_art.py`; the game ships the recolored atlases it writes, not the original sheets.

## Original assets made for this game

| Asset | Files | How it was made |
|---|---|---|
| Tile atlas (44 tiles) | `assets/tiles/tiles.png` | `tools/gen_art.py`: Kenney tiles remapped to an NES-style palette, plus original water, mountains, hills, castle, barrow, carpet, throne, counters, doors, stairs, stone bridge and dark-floor tiles |
| Character atlas (14 sprites) | `assets/tiles/chars.png` | Kenney Tiny Dungeon characters recolored in `tools/gen_art.py`; the king's crown is drawn on |
| Monster portraits (7 plus 2 palette-swap tests) | `assets/monsters/*.png` | Original pixel art drawn pixel by pixel in `tools/gen_art.py` |
| Battle backdrops, D-pad, A/B buttons, title crest, app icon | `assets/ui/*.png`, `icon.png` | Original, `tools/gen_art.py` |
| Music: town, overworld, battle, boss, dungeon, ending | `assets/audio/music/*.ogg` | Original compositions, synthesized square/triangle/noise in `tools/gen_music.py` |
| Jingles: victory, level up, inn, save, item, death | `assets/audio/music/jingle_*.ogg` | Original, `tools/gen_music.py` |
| 21 sound effects | `assets/audio/sfx/*.ogg` | Original, `tools/gen_music.py` |
| Story, dialogue, monster and item names | `scripts/logic/text.gd`, `scripts/logic/data.gd` | Original writing |

## Not used (by rule)

No ElevenLabs free-plan audio, no Mixamo, no paid packs, no assets with unclear licenses, no AI voice.
