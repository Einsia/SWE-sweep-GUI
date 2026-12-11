extends Node3D

var done := false
@onready var body: RigidBody3D = $Body

func _thread_func() -> void:
	print("WORKER_STARTED")
	if not OS.get_cmdline_user_args().has("--control"):
		PhysicsServer3D.body_get_state(body.get_rid(), PhysicsServer3D.BODY_STATE_SLEEPING)
	print("WORKER_RETURNED")

func _physics_process(_delta: float) -> void:
	if done:
		return
	done = true
	print("PHYSICS_STARTED")
	var thread := Thread.new()
	thread.start(_thread_func)
	thread.wait_to_finish()
	print("JOINED")
	get_tree().quit(0)
