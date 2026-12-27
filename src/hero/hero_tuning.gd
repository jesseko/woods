class_name HeroTuning
extends Resource
## The dials for the one you play.

@export_range(0.5, 6.0) var walk := 2.3
@export_range(1.0, 12.0) var run := 5.4
@export_range(1.0, 30.0) var quickness := 9.0      ## how fast they reach that speed
@export_range(1.0, 30.0) var turning := 11.0
@export_range(0.0, 4.0) var lantern := 1.0
@export_range(1.0, 15.0) var lantern_reach := 5.5
