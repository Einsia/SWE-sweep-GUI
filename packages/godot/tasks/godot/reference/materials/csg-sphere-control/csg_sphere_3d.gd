extends CSGSphere3D

var _time := 0.0
func _process(delta: float) -> void:
	_time += delta
	position.y = sin(_time)
	position.x = -cos(_time)
