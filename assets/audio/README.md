# Audio assets

Final `.ogg` banks adapted into the `AudioManager` catalog IDs.
All selected clips are **CC0** (public domain dedication). Attribution is optional but credited below.

## Layout

| Folder | Purpose |
|--------|---------|
| `music/` | Looping beds: `menu`, `lobby`, `match_calm`, `match_danger`, `podium` |
| `ui/` | Clicks / confirm / countdown tick |
| `sfx/player/` | Jump, land, footsteps, slide, climb, sprint |
| `sfx/abilities/` | Grapple, dash, bomb |
| `sfx/tag/` | Got IT / passed / heartbeat |
| `sfx/world/` | Void fall, player explode |
| `stingers/` | Life lost, win, lose |

Music looping is enabled at runtime in `autoloads/audio_manager.gd` (`AudioStreamOggVorbis.loop`).

## Sources (CC0)

| Pack / track | Author | Used for |
|--------------|--------|----------|
| [Interface Sounds](https://opengameart.org/content/interface-sounds) | Kenney | UI click/back/confirm/tick, tag_passed, heartbeat |
| [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) | Kenney | footstep, slide, climb |
| [Sci-fi Sounds](https://opengameart.org/content/sci-fi-sounds) | Kenney | land, grapple, dash, bomb, explode |
| [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles) | Kenney | win / lose stingers |
| [63 Digital sound effects](https://opengameart.org/content/63-digital-sound-effects-lasers-phasers-space-etc) | Kenney | void_fall |
| [Sound effects Pack 2](https://opengameart.org/content/sound-effects-pack-2) | phoenix1291 | jump, double_jump, tag_got, life_lost |
| [Sound effects for platformer](https://opengameart.org/content/sound-effects-for-platformer) | Listener | sprint |
| [Two Simple Game Music Loops](https://opengameart.org/content/two-simple-game-music-loops) | qubodup | menu, match_calm |
| [SpacyLoop](https://opengameart.org/content/spacyloop) | ElectronicFreaker | lobby |
| [Empacotatron](https://opengameart.org/content/empacotatron) | Fupi | match_danger |
| [Racing Game Menu](https://opengameart.org/content/racing-game-menu) | MintoDog | podium |

Scratch downloads / originals (not shipped in the game build) live under `_audio_src/` (gitignored).
