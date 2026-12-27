extends Node3D

var world := World.new()


func _ready() -> void:
	add_child(world)
	if Shooter.wanted():
		var shooter := Shooter.new()
		add_child(shooter)
		shooter.run(world)
