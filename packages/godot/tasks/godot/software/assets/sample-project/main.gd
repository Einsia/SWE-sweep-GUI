extends Node2D

func _ready() -> void:
    var output_path := OS.get_environment("EVIDENCE_DIR").path_join("godot-scene.txt")
    var file := FileAccess.open(output_path, FileAccess.WRITE)
    file.store_string("scene=Main\n")
    file.close()
    if DisplayServer.get_name() == "headless":
        get_tree().quit()
