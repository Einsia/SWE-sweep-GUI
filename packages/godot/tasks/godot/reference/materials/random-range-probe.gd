extends SceneTree

func _init() -> void:
	seed(1)
	print("TARGET_A=", randi_range(0, 3_000_000_000))
	seed(1)
	print("TARGET_B=", randi_range(5_000_000_000, 5_000_000_010))
	seed(1)
	print("CONTROL_A=", randi_range(0, 10))
	seed(1)
	print("CONTROL_B=", randi_range(2_000_000_000, 2_000_000_010))
	quit()
