class_name CameraTuning
extends Resource
## The dials for the three cameras. C changes between them while you play.

@export_group("From above")
@export_range(15.0, 120.0) var above_distance := 41.0
@export_range(15.0, 80.0) var above_tilt := 31.0       ## degrees down
@export_range(10.0, 70.0) var above_lens := 32.0       ## degrees wide: small is flat, like a drawing
@export_range(0.0, 360.0) var above_turn := 45.0
@export_range(0.0, 15.0) var above_lead := 4.5       ## how far below the middle of the screen you stand
@export_group("From above, turning")
@export_range(0.0, 3.0) var turn_with_you := 0.55      ## how eagerly it swings round behind you
@export_group("Behind you")
@export_range(1.5, 14.0) var behind_distance := 5.6
@export_range(0.5, 6.0) var behind_height := 1.9
@export_range(20.0, 100.0) var behind_lens := 58.0
@export_range(0.0, 5.0) var behind_follow := 1.5       ## how eagerly it swings round behind you
@export_group("All")
@export_range(0.5, 20.0) var ease := 5.0
