extends CharacterBody2D
@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $hitbox
@onready var hurtbox: Area2D = $hurtbox
@onready var prejump: Timer = $prejump
@onready var predive: Timer = $predive
@onready var boxcontroller: AnimationPlayer = $boxcontroller
@onready var pingas: Label = $"../pingas"
@onready var pingas_2: Label = $"../pingas2"

#movement stats
const slowwalk_speed = 80.0
const walk_speed = 175.0
const run_speed = 375.0
const run_accel = 35
const hop_power = -300.0
const jump_power = -485.0
var walk_strength : String
var face_left: bool = false

#variables for the player's state
var can_move: bool = true
var can_jump: bool = true
var jumpstate: bool = false
var attacking: bool = false
var divekicking: bool = false
var dive_angle: String
var crouching: bool = false
var run: bool = false
var can_run: bool = true

func _ready() -> void:
	face_left = false

func _physics_process(delta: float) -> void:
	GlobalVariables.player_position = position
	#default jump and gravity stuff
	if not is_on_floor():
		velocity += get_gravity() * delta
		if velocity.y < 0 and !attacking:
			anim_sprite.play("jump_up")
		elif velocity.y > 0 and !attacking:
			anim_sprite.play("jump_down")
	if Input.is_action_just_pressed("jump") and is_on_floor() and can_jump:
		jumpstate = true
		anim_sprite.play("crouch")
		prejump.start(.05)

	#get input directions, plus detect if the run button is held
	var direction = Input.get_axis("left_input", "right_input")
	var vert_direction = Input.get_axis("up_input", "down_input")
	pingas.text = str("direction", direction)
	pingas_2.text = str("vert_direction",vert_direction)
	
	#activate movement skill, default is run
	if Input.is_action_pressed("move_skill") and can_run:
		run = true
	else:
		run = false
	
	#set the walk speed of the player depending on how strong the axis input is
	if direction <= 0.4 and direction >= 0 and !run:
		walk_strength = "r_slow"
	if direction > 0.4 and !run:
		walk_strength = "r_walk"
	if direction >= -0.4 and direction <= 0 and !run:
		walk_strength = "l_slow"
	if direction < -0.4 and !run:
		walk_strength = "l_walk"
	if direction > 0 and run:
		walk_strength = "r_run"
	if direction < 0 and run:
		walk_strength = "l_run"
	
	#when a direction is held, move the player
	if direction and can_move:
		match walk_strength:
			"r_slow":
				velocity.x = 1 * slowwalk_speed
				if !attacking:
					face_left = false
				slow_walk()
			"r_walk":
				velocity.x = 1 * walk_speed
				if !attacking:
					face_left = false
				walk_normal()
			"l_slow":
				velocity.x = -1 * slowwalk_speed
				if !attacking:
					face_left = true
				slow_walk()
			"l_walk":
				velocity.x = -1 * walk_speed
				if !attacking:
					face_left = true
				walk_normal()
			"r_run":
				velocity.x = move_toward(velocity.x, run_speed, run_accel)
				run_anim()
				if velocity.x > 0:
					face_left = false
			"l_run":
				velocity.x = move_toward(velocity.x, -1 * run_speed, run_accel)
				run_anim()
				if velocity.x < 0:
					face_left = true
	else:
		velocity.x = move_toward(velocity.x, 0, walk_speed)
		idle()
	
	#flip the anim sprite depending on whether or not face left is true.
	if face_left:
		anim_sprite.flip_h = true
	else:
		anim_sprite.flip_h = false
	
	#if the player is on the ground and the down direction is held to a certain strength, make the player crouch
	if vert_direction and is_on_floor() and !run and !attacking:
		if vert_direction > 0.70:
			crouching = true
			crouch_anim()
			velocity.x = 0
		else:
			crouching = false
	
	#code to control attacking
	if Input.is_action_just_pressed("attack") and !attacking and !jumpstate and !divekicking:
		attacking = true
		#basic attack code, do the simple attack with no special inputs
		if is_on_floor() and !crouching and !run:
			match face_left:
				true:
					can_run = false
					slash_l()
				false:
					can_run = false
					slash_r()
		elif is_on_floor() and crouching:
			match face_left:
				true:
					can_run = false
					slash_crouch_l()
				false:
					can_run = false
					slash_crouch_r()
		#dash slash
		elif is_on_floor() and run:
			match face_left:
				true:
					can_run = false
					dash_slash_l()
					velocity.x = lerp(velocity.x, velocity.x - 15, 45)
				false:
					can_run = false
					dash_slash_r()
					velocity.x = lerp(velocity.x, velocity.x + 15, 45)
		elif !is_on_floor() and vert_direction < 0.7:
			##these animations need to be replaced with aerial versions later
			match face_left:
				true:
					can_run = false
					slash_l()
				false:
					can_run = false
					slash_r()
		#if vert_direction is at the minimum angle for a divekick, it will override the default attack
		if !is_on_floor() and vert_direction > 0.5:
			divekicking = true
			can_move = false
			velocity.y = -500
			print("divekicking")
			#read the values of direction and vert_direction to determine the divekick angle, then start the divekick
			if direction > 0 and vert_direction > 0.5 and vert_direction < 0.7:
				divekick_r_far()
				anim_sprite.flip_h = false
				print("right far")
				await get_tree().create_timer(0.2).timeout
				velocity = Vector2(800, 200)
			elif direction > 0 and vert_direction > 0.7 and vert_direction < 0.9:
				divekick_r_mid()
				anim_sprite.flip_h = false
				print("right mid")
				await get_tree().create_timer(0.2).timeout
				velocity = Vector2(600, 600)
			elif !anim_sprite.flip_h and vert_direction > 0.9:
				divekick_r_close()
				print("right close")
				await get_tree().create_timer(0.2).timeout
				velocity = Vector2(200, 800)
			elif direction < 0 and vert_direction < .5 and vert_direction > .7:
				divekick_l_far()
				anim_sprite.flip_h = true
				print("left far")
				await get_tree().create_timer(0.2).timeout
				velocity = Vector2(-800, 200)
			elif direction < 0 and vert_direction < .7 and vert_direction > .9:
				divekick_l_mid()
				anim_sprite.flip_h = true
				print("left mid")
				await get_tree().create_timer(0.2).timeout
				velocity = Vector2(-600, 600)
			elif anim_sprite.flip_h and vert_direction < .9:
				divekick_l_close()
				print("left close")
				await get_tree().create_timer(0.2).timeout
				velocity = Vector2(-200, 800)
		
	
	#prevent x-axis movement while doing the basic attack
	if is_on_floor() and attacking and !divekicking:
		can_move = false
		can_jump = false
	
	#return to normal when landing from a divekick
	if is_on_floor() and attacking and divekicking:
		can_move = true
		attacking = false
		divekicking = false
		can_run = true
		can_jump = true
		crouching = false
		boxcontroller.play("RESET")
	
	move_and_slide()

#controls jump height after the prejump timer is done
func _on_prejump_timeout() -> void:
	match Input.is_action_pressed("jump"):
		true:
			velocity.y = jump_power
			jumpstate = false
		false:
			velocity.y = hop_power
			jumpstate = false

#return the player to their normal state after finishing specific animations
func _on_boxcontroller_animation_finished(anim_name: StringName) -> void:
	match anim_name:
		"slash_l":
			can_move = true
			attacking = false
			can_run = true
			can_jump = true
			crouching = false
		"slash_r":
			can_move = true
			attacking = false
			can_run = true
			can_jump = true
			crouching = false
		"slash_crouch_l":
			can_move = true
			attacking = false
			can_run = true
			can_jump = true
			crouching = false
		"slash_crouch_r":
			can_move = true
			attacking = false
			can_run = true
			can_jump = true
			crouching = false
		"slash_dash_l":
			can_move = true
			attacking = false
			can_run = true
			can_jump = true
			crouching = false
		"slash_dash_r":
			can_move = true
			attacking = false
			can_run = true
			can_jump = true
			crouching = false

#------------------------------------------------------------------------------------------------------
#functions to control animations
func idle() -> void:
	if is_on_floor() and !jumpstate and !attacking:
		anim_sprite.play("idle")
func slow_walk() -> void:
	if is_on_floor() and !jumpstate and !attacking:
		anim_sprite.play("walk_slow")
func walk_normal() -> void:
	if is_on_floor() and !jumpstate and !attacking:
		anim_sprite.play("walk")
func run_anim() -> void:
	if is_on_floor():
		anim_sprite.play("run")
	else:
		anim_sprite.play("dash")
func crouch_anim() -> void:
	if is_on_floor() and !run and !attacking:
		anim_sprite.play("crouch")
func slash_l() -> void:
	boxcontroller.play("slash_l")
func slash_r() -> void:
	boxcontroller.play("slash_r")
func slash_crouch_l() -> void:
	boxcontroller.play("slash_crouch_l")
func slash_crouch_r() -> void:
	boxcontroller.play("slash_crouch_r")
func divekick_l_far() -> void:
	boxcontroller.play("divekick_l_far")
func divekick_l_mid() -> void:
	boxcontroller.play("divekick_l_mid")
func divekick_l_close() -> void:
	boxcontroller.play("divekick_l_close")
func divekick_r_far() -> void:
	boxcontroller.play("divekick_r_far")
func divekick_r_mid() -> void:
	boxcontroller.play("divekick_r_mid")
func divekick_r_close() -> void:
	boxcontroller.play("divekick_r_close")
func dash_slash_l() -> void:
	boxcontroller.play("slash_dash_l")
func dash_slash_r() -> void:
	boxcontroller.play("slash_dash_r")
