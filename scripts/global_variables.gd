extends Node

#variables to control the camera
@onready var camera_position: Vector2
var cameralock: bool = false
var lock_pos = Vector2()

#variables relating to the player
@onready var player_position: Vector2
