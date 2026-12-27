class_name LookTuning
extends Resource
## The dials for how the world looks. Press F12 while playing to try them.

@export_group("Light")
@export_range(0.0, 3.0) var lamp_strength := 1.3      ## every lamp at once
@export_range(0.0, 4.0) var night_light := 1.15        ## the faint blue light that is everywhere
@export_range(0.0, 1.0) var people_darkness := 0.68   ## how much people stay dark shapes
@export_range(0.0, 4.0) var people_edge_light := 1.5
@export_range(0.0, 1.0) var shadow_strength := 0.8
@export_group("Mist")
@export_range(0.0, 4.0) var mist := 1.0
@export_range(0.0, 4.0) var mist_from_above := 1.7    ## extra when the camera looks down, since it sees less of the air
@export_range(0.0, 4.0) var mist_near_ground := 1.0
@export_range(0.0, 4.0) var mist_high := 1.0
@export_range(0.0, 1.0) var mist_wisps := 0.7
@export_group("Lens")
@export_range(0.0, 3.0) var bloom := 1.0
@export_range(0.2, 3.0) var exposure := 1.0
@export_range(0.0, 1.5) var saturation := 1.0
@export_range(0.5, 2.0) var contrast := 1.0
@export_range(0.0, 1.5) var dark_border := 0.75
@export_range(0.0, 0.2) var grain := 0.035
@export_range(0.0, 1.0) var stipple := 0.18
@export_range(0.0, 3.0) var sparks := 1.0
