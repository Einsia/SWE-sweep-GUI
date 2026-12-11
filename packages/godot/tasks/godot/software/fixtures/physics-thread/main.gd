extends Node3D

var done := false
@onready var body := $Body

func _thread_func() -> void:
	PhysicsServer3D.body_get_state(body, PhysicsServer3D.BODY_STATE_SLEEPING)

func _physics_process(_delta: float) -> void:
	if done: return
	var thread := Thread.new()
	thread.start(_thread_func)
	thread.wait_to_finish()
	print("Successfully joined thread!")
	done = true
