class_name CrowdTuning
extends Resource
## The dials for people who walk about.

@export_group("Walking")
@export_range(0.3, 3.0) var walk_speed := 1.15       ## metres a second
@export_range(0.0, 3.0) var give_way := 1.0          ## how strongly people step round each other
@export_range(0.2, 1.5) var personal_space := 0.62
@export_range(0.0, 1.0) var keep_right := 0.6        ## two-way streams sort themselves into lanes
@export_group("Stopping")
@export_range(2.0, 60.0) var stay_seconds := 16.0
@export_range(0.0, 1.0) var catch_mood := 0.35       ## chance of copying a neighbour who claps, dances or lifts their arms
@export_group("Lights")
@export_range(0.5, 12.0) var pass_light_every := 3.0 ## seconds between a light leaving one person for another
@export_range(3.0, 30.0) var pass_light_reach := 13.0
@export_range(1, 24) var follow_you := 9             ## how many will walk with you while you hold your light up
