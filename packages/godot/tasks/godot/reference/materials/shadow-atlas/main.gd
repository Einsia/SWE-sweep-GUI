extends Node3D

const LIGHTS: int = 6
const BOXES: int = 60
const SETTLE_SECONDS: float = 3.0
const LATER_SECONDS: float = 7.0
const SAMPLE_FRAMES: int = 30

var _label: Label
var _box: MeshInstance3D
var _lines: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_build()
	await _measure("default quadrants 4/4/16/64")
	for quadrant: int in range(4):
		get_viewport().set_positional_shadow_atlas_quadrant_subdiv(quadrant, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
	await _measure("all quadrants 4/4/4/4")
	_label.text = "\n".join(_lines)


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

	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 18)
	_label.text = "measuring, about 25 seconds..."
	layer.add_child(_label)


func _add_box(at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var shape: BoxMesh = BoxMesh.new()
	shape.size = size
	shape.material = material
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = shape
	made.position = at
	add_child(made)
	return made


func _say(line: String) -> void:
	_lines.append(line)
	print(line)


func _sample() -> Vector2:
	var sum: Vector2 = Vector2.ZERO
	for i: int in range(SAMPLE_FRAMES):
		await get_tree().process_frame
		sum += Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	return sum / float(SAMPLE_FRAMES)


func _measure(what: String) -> void:
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	var before: Vector2 = await _sample()
	_box.position.x += 0.01
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	var after: Vector2 = await _sample()
	await get_tree().create_timer(LATER_SECONDS).timeout
	var later: Vector2 = await _sample()
	_say(what)
	_say("    before anything moved:           %4d draw calls, %6d primitives a frame" % [roundi(before.x), roundi(before.y)])
	_say("    %2d s after one box moved once:   %4d draw calls, %6d primitives a frame" % [roundi(SETTLE_SECONDS), roundi(after.x), roundi(after.y)])
	_say("    %2d s after:                      %4d draw calls, %6d primitives a frame" % [roundi(SETTLE_SECONDS + LATER_SECONDS), roundi(later.x), roundi(later.y)])
