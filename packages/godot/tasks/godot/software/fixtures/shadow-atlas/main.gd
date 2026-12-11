extends Node3D

const LIGHTS: int = 6
const BOXES: int = 60

var _box: MeshInstance3D


func _ready() -> void:
	_build()


func _build() -> void:
	var camera: Camera3D = Camera3D.new()
	camera.position = Vector3(0.0, 1.6, 3.4)
	camera.fov = 75.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.0, 0.0))

	var grey: StandardMaterial3D = StandardMaterial3D.new()
	grey.albedo_color = Color(0.6, 0.6, 0.6)
	for wall: Array in [[Vector3(0, -0.1, 0), Vector3(8, 0.2, 8)], [Vector3(0, 3.1, 0), Vector3(8, 0.2, 8)],
			[Vector3(-4.1, 1.5, 0), Vector3(0.2, 3, 8)], [Vector3(4.1, 1.5, 0), Vector3(0.2, 3, 8)],
			[Vector3(0, 1.5, -4.1), Vector3(8, 3, 0.2)], [Vector3(0, 1.5, 4.1), Vector3(8, 3, 0.2)]]:
		_add_box(wall[0] as Vector3, wall[1] as Vector3, grey)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in range(BOXES):
		var size: Vector3 = Vector3(rng.randf_range(0.15, 0.4), rng.randf_range(0.15, 0.9), rng.randf_range(0.15, 0.4))
		var made: MeshInstance3D = _add_box(Vector3(rng.randf_range(-3.2, 3.2), size.y * 0.5, rng.randf_range(-3.2, 2.2)), size, grey)
		if i == 0:
			_box = made

	for i: int in range(LIGHTS):
		var light: OmniLight3D = OmniLight3D.new()
		light.shadow_enabled = true
		light.omni_range = 9.0
		light.light_energy = 0.6
		light.position = Vector3(-2.5 + 2.5 * float(i % 3), 2.6, -1.5 + 2.5 * float(i / 3))
		add_child(light)


func _add_box(at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var shape: BoxMesh = BoxMesh.new()
	shape.size = size
	shape.material = material
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = shape
	made.position = at
	add_child(made)
	return made
