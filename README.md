# Woods

A night forest you can walk through: ten small worlds in one landscape, about five thousand people living in it,
and music that changes with where you stand. There is no game in it yet. It is the backdrop, to see whether the
place itself is worth a game.

Made with Godot 4.8, GDScript only. The look comes from the pictures in `references/world-building`.

## Run it on a Mac

```
cd ~/code/woods && git fetch && git switch world-demo && git pull
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

The middle line is needed the first time and after each pull that brings new files.

## Keys

| Key | What it does |
|---|---|
| Arrows or WASD, Shift | walk, run |
| E (hold) | hold up your light: small lights fly to you and people come along |
| C | next camera: above and fixed, above and turning with you, behind you |
| drag, wheel | look round, nearer or further |
| Space | hop. At the edge of the Star Well: dive into the lake under it, and again to come back |
| X, F | sit down, dance |
| 1 to 9, 0 | jump to a place |
| F12 | dials for light, mist, crowd, cameras, sound |
| G | less picture detail if it runs slowly |
| H, Esc | hide the words, quit |

A game pad works too.

## Where things are

- `docs/plan.md`: what the pictures are made of, how the look is done, what the people do, what comes next
- `src/world/places/`: one file for each small world
- `src/crowd/`: the people
- `src/look/`, `shaders/`: light, mist, dots
- `docs/music.md`: the score and the sounds
- `tools/gen/`: Python that makes the people, the trees and their movements. `python3 people.py OUT`, then `tools/pack_to_res.gd`
- `tests/crowd_test.tscn`: lets the crowd live for three minutes and checks that it behaved
- `src/dev/film.gd`: plays the demo by itself for filming

The pictures in `references` are kept with Git LFS. Nothing else is.
