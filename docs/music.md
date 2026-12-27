# woods: music and sounds

All of it is composed and synthesized by the scripts in `scripts/`. No samples, no recordings, nobody else's melody.
Nobody has listened to it yet: it was checked by measuring only.

**Final set as of 11:21 UTC, 27 Dec.** File names and lengths will not change if it is improved later.
To hear it outside the game: `listen/` has five mp3s, first `0_walk_through_the_woods.mp3`, a mock-up of walking through all the places.

## 1. The score (`score/*.ogg`): use this for the world
One piece in 23 layers. **84 BPM, 4/4, 48 bars, D minor, 137.14 s (6,048,000 samples at 44.1 kHz).** Every layer is exactly
that long and loops at the file ends (import with loop on, offset 0). Start all of them together and never stop them; a
place is a mix, so walking between places is only volume changes. `manifest.json` has the mix for each place id, in dB.
A layer not listed for a place is silent (-60 dB or lower).

In Godot 4.8: one `AudioStreamSynchronized` with all the layers (`set_sync_stream`, `set_sync_stream_volume`), and
fade each layer's volume towards the place mix over 3 to 5 seconds. Suggested bus level for music: -2 dB.

| layer | what it is |
|---|---|
| air | warm pad with tape air, under everything |
| low | long, soft sub bass |
| pulse | muffled heartbeat kick, a rim on beat 3 |
| shaker_walk | shaker, small hats, twigs. Raise it by up to 4 dB while the player runs, drop 8 dB when they stand still |
| hub_drums, hub_theme | frame drums far and near; hummed theme and handpan |
| crossing_arps | plucked runs that travel from left to right |
| market_beat, market_keys, market_bass, market_guitar | dusty swung beat with bottles; electric piano; upright bass; nylon guitar |
| lotus_choir, lotus_drum | choir; one big slow drum with bowls |
| blossom_chords, blossom_voice, blossom_beat | wide pulsing chords; cut-up sung phrases; full half-time beat |
| bloom_bells, bloom_perc | bouncing kalimba and bells; hand drums and snaps |
| pond_glass | glass tones and backwards bowls, no drums |
| tree_piano, tree_strings | the theme on felt piano; strings that swell |
| moon_drone | one low drone, a breathy call, knocks on wood |
| ball_musicbox | a music box waltz: three beats against the four, both meet again at the loop |

The drums thin out in bars 33 to 39 and build back by bar 48, so standing still in one place does not feel like a short loop.

Crowd size can push the drums too: the beat layers (`hub_drums`, `market_beat`, `blossom_beat`, `bloom_perc`) sound fine from -12 to 0 dB.

## 2. The sounds (`sfx/`)
Loops (ogg, stereo, loop on, offset 0). They have different lengths on purpose, so they never line up. Suggested volumes assume the score at -2 dB.

| file | where | volume |
|---|---|---|
| wind_pines_loop | everywhere, 2D | 0 dB |
| snow_ticks_loop | everywhere, 2D, very quiet detail | 0 dB |
| crowd_calm_loop | hub, crossing, lotus, blossom, bloom. Volume by crowd density near the player | -14 to -3 dB |
| crowd_market_loop | market, with cups, tools and a griddle | -4 dB |
| crowd_hush_loop | tree, moon: seated people whispering | 0 dB |
| crowd_hum_loop | lotus, tree: a whole crowd humming one chord, in key | -10 dB |
| water_loop | pond, star well | -2 dB |
| underwater_loop | near the star well, or under water | -4 dB |
| fire_loop | each fire, 3D, about 12 m range | -3 dB |
| light_threads_loop | falling light: blossom columns, ball, star well. In key | -2 dB |
| machine_hum_loop | market machine house, 3D | -3 dB |

One-shots: `step_snow_1..8`, `step_board_1..8`, `step_stone_1..8`, `step_water_1..8` (wav, mono; vary pitch by 6% and volume by 2 dB; player at -10 dB),
`chime_01..10` (low to high: A4 C5 D5 F5 G5 A5 C6 D6 F6 G6, always in key with the score; use when light passes between people, -12 dB),
`light_pass_1..4` (whoosh that crosses left to right or back), `place_swell_1..3` (deep swell on entering a place, -8 dB; peak lands about 1.8 s in),
`crowd_applause_soft` (gloved hands, lotus stage), `cloth_1..4` (dancers' gowns), `owl_far_1..2` (rare, every 60 to 120 s).

## 3. Stand-alone tracks (`music/<track>/`)
Four longer pieces, six layers each (`bed keys melody bass perc beat`), same length within a track, loop at the ends. For a title
screen, a mini world of its own, or just listening. Lantern Market 84 BPM, Petal Current 112, The Ring 70 (12/8), Under the Lake 63.

## Changing things
`scripts/lib.py` instruments and effects; `score.py` the score's notes; `mixdown.py` levels and place mixes; `sfx.py` sounds; `tracks.py` the four tracks.
Run `python3 score.py [layer]`, then `python3 mixdown.py`; `build_music.py` for the four tracks, `listen.py` for the mp3s, `check.py` for seams and peaks. Working files go to /tmp/w, so render everything once in a fresh session. Needs numpy, scipy, numba, soundfile, pyloudnorm and ffmpeg.
