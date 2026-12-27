class_name SoundTuning
extends Resource
## The dials for sound. Volumes are in decibels: 6 more sounds clearly louder, 60 less is silence.

@export_range(-40.0, 6.0) var music := -2.0
@export_range(-40.0, 6.0) var world_sounds := 0.0
@export_range(-40.0, 6.0) var footsteps := -10.0
@export_range(-40.0, 6.0) var chimes := -12.0
@export_range(0.5, 12.0) var blend_seconds := 4.0   ## how long the music takes to become the next place's
