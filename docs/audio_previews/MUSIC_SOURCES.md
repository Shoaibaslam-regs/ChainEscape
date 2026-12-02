# Background music candidates (all CC0 / public domain)

Downloaded from OpenGameArt on 2026-11-25. Licence checked on each track's
own page (CC0 = free for any use, including commercial, no credit needed).

| # | Track | Author | Page |
|---|-------|--------|------|
| 1 | Cozy Puzzle In-Game 2 | MintoDog | https://opengameart.org/node/185146 |
| 2 | Calm Track (loop) | pmiller | https://opengameart.org/content/calm-track |
| 3 | Contemplation | Joth | https://opengameart.org/content/contemplation-0 |
| 4 | Heavenly Loop | isaiah658 | https://opengameart.org/content/heavenly-loop |
| 5 | November Snow | cynicmusic | https://opengameart.org/content/november-snow |
| 6 | Slow Stride (loop) | isaiah658 | https://opengameart.org/content/slow-stride |
| 7 | Bleu | Komiku (Loyalty Freak Music) | https://opengameart.org/content/bleu |
| 8 | Just you and me (guitar) | Pro Sensory | https://opengameart.org/content/just-you-and-me-guitar |

Credit is not required for CC0, but naming the composers in the game's
credits is a kind gesture.

# Arrow release sound candidates (CC0)

| Option | Source file | Pack | Page |
|--------|-------------|------|------|
| A, E | Bow.wav | Battle Sound Effects (multi-licensed, CC0 among them) | https://opengameart.org/content/battle-sound-effects |
| B | swish_2.wav | Battle Sound Effects | https://opengameart.org/content/battle-sound-effects |
| C, E | swish-7.wav | Swishes Sound Pack (CC0) | https://opengameart.org/content/swishes-sound-pack |
| D | swish-9.wav | Swishes Sound Pack (CC0) | https://opengameart.org/content/swishes-sound-pack |

**2026-11-26:** the game now ships November Snow as `assets/audio/music_november_snow.ogg`
(Ogg Vorbis, about 110 kbps, 4.7 MB), re-encoded from the original 320 kbps MP3 (14 MB,
still in git history) to make the app smaller. Same track, same CC0 licence.

# What ships in the game (checked 2026-11-27)

| File | Source | Licence |
|------|--------|---------|
| `assets/audio/music_november_snow.ogg` | "November Snow" by cynicmusic, OpenGameArt | CC0 |
| `assets/audio/exit.wav` | "swish-9", Swishes Sound Pack, OpenGameArt | CC0 |
| every other `assets/audio/*.wav` | synthesised for this game by `tools/generate_sounds.py` (re-running it rebuilds each file byte for byte, `lock_snap.wav` included) | original |
| `assets/fonts/Cairo-Variable.ttf` | Cairo, Google Fonts (`OFL.txt` alongside) | SIL Open Font License 1.1 |

Credits are not required for CC0 but are shown anyway at the bottom of Settings.
Keep screenshots of the two OpenGameArt pages showing CC0, as proof of the
licence at the time of download.

## Country flags

| What | Source | Licence |
|---|---|---|
| 249 country flags (`assets/flags/`, rasterised to 96 px) | [flag-icons](https://github.com/lipis/flag-icons) 7.2.3 by Panayiotis Lipiridis | MIT (licence in `assets/flags/LICENSE_flag-icons.txt`; credited in Settings) |
