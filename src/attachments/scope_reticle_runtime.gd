extends "res://addons/cabra.lat_shooters/src/world/scope_reticle_3d.gd"
## Runtime wiring for scope scenes: build the physical reticle on ready.
## The reticle geometry/layer/parallax logic lives in the addon class (0435c12).

func _ready() -> void:
	build()
