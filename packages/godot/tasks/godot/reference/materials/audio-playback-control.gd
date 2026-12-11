extends Panel

@onready var play_button: Button = get_node("%PlayButton")
@onready var player: AudioStreamPlayer = get_node("%Player")

func _ready() -> void:
	play_button.pressed.connect(on_play_pressed)
	get_tree().paused = false
	print("Paused: " + str(get_tree().paused))

func on_play_pressed() -> void:
	player.play()
