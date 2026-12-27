# Where this came from

GDTuner 1.2.0 by Jojogurt, from https://github.com/Jojogurt/gdtuner at commit 557ab3f (31 March 2026). MIT, see LICENSE. GDScript only, and it uses no network.

One change from the original: in `ui_tunable.gd` the loop variable `style_name` has a type, because Godot 4.8 refuses to load the file without it.

Two things outside this folder make it work here: `src/ui/tuning_tabs.gd`, which shows it this game's numbers, and `sensors/enable_accelerometer` in `project.godot`, which the shake needs since Godot turned that sensor off by default.
