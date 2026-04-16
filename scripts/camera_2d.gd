extends Camera2D

func _ready() -> void:
	GlobalVariables.cameralock = false
	GlobalVariables.lock_pos = Vector2.ZERO

func _process(delta: float) -> void:
	GlobalVariables.camera_position = position
	if !GlobalVariables.cameralock:
		position.x = move_toward(position.x, GlobalVariables.player_position.x, 1152 * delta)
		position.y = move_toward(position.y, GlobalVariables.player_position.y - 40,  648 * delta)
