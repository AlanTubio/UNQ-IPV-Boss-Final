extends PlayerState

@export var jumps_limit: int = 2
@export var jump_buffer_time: float = 0.12

@onready var wall_timer: Timer = $WallTimer
@onready var jump_sound: AudioStreamPlayer2D = $Jump
@onready var idle_sound: AudioStreamPlayer2D = $Idle

var jumps: int = 0
var jump_buffer_timer: float = 0.0
var can_wall_jump: bool = false
var has_used_wall_jump: bool = false
var resume_after_dash: bool = false

var _wall_jump_tween: Tween


func enter() -> void:
	if resume_after_dash and not character.is_on_floor():
		resume_after_dash = false
		if character.velocity.y > 0:
			character._play_animation(&"fall")
		else:
			character._play_animation(&"jump")
		return


	resume_after_dash = false
	jumps = 1
	has_used_wall_jump = false
	can_wall_jump = false
	jump_sound.play()
	character.velocity.y = - character.jump_speed
	character._play_animation(&"jump")


func exit() -> void:
	can_wall_jump = false
	jump_buffer_timer = 0.0
	if wall_timer and not wall_timer.is_stopped():
		wall_timer.stop()


func handle_input(event: InputEvent) -> void:
	if (
		event.is_action_pressed(&"dash") &&
		character.h_movement_direction != 0
	):
		resume_after_dash = true
		finished.emit(&"dash")
	elif event.is_action_pressed(&"jump"):
		if can_wall_jump:
			_perform_wall_jump()
		elif jumps < jumps_limit:
			jump_sound.play()
			jumps += 1
			character.velocity.y = - character.jump_speed
			character._play_animation(&"jump")
		else:
			jump_buffer_timer = jump_buffer_time


func update(delta: float) -> void:
	jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)
	character._handle_weapon_actions(delta)
	character._handle_move_input(delta)
	if character.h_movement_direction == 0:
		character._handle_deacceleration(delta)
	character._apply_movement(delta)
	if character.is_on_floor():
		idle_sound.play()
		jumps = 0
		has_used_wall_jump = false
		if character.h_movement_direction == 0:
			finished.emit(&"idle")
		else:
			finished.emit(&"walk")
	else:
		if character.velocity.y > 0:
			character._play_animation(&"fall")
		else:
			character._play_animation(&"jump")


# En este callback manejamos impactos y eventos de pared
func handle_event(event: StringName, ...values: Array) -> void:
	match event:
		&"wall_hit":
			if not character.is_on_floor() and not has_used_wall_jump:
				var push_dir: float = - sign(character.body_pivot.scale.x)
				if push_dir == 0:
					push_dir = -1.0
				character.apply_knockback(Vector2(push_dir, 0.0), 800.0)

				if jump_buffer_timer > 0.0:
					jump_buffer_timer = 0.0
					_perform_wall_jump()
				else:
					can_wall_jump = true
					wall_timer.start()
					_start_wall_jump_feedback()
		&"hit", &"healed":
			character.sum_hp(values.front())
		&"hp_changed":
			if values.front() == 0:
				finished.emit(&"dead")


func _perform_wall_jump() -> void:
	jump_sound.play()
	can_wall_jump = false
	has_used_wall_jump = true
	if not wall_timer.is_stopped():
		wall_timer.stop()
	character.velocity.y = - character.jump_speed
	character._play_animation(&"jump")
	_stop_wall_jump_feedback()

func _on_animation_finished(_anim_name: StringName) -> void:
	return


func _on_wall_timer_timeout() -> void:
	can_wall_jump = false
	_stop_wall_jump_feedback()


func _start_wall_jump_feedback() -> void:
	if _wall_jump_tween:
		_wall_jump_tween.kill()
	character.body_pivot.modulate = Color.BLACK
	_wall_jump_tween = character.create_tween()
	_wall_jump_tween.tween_property(
		character.body_pivot,
		"modulate",
		Color.WHITE,
		wall_timer.wait_time
	)


func _stop_wall_jump_feedback() -> void:
	if _wall_jump_tween:
		_wall_jump_tween.kill()
		_wall_jump_tween = null
	character.body_pivot.modulate = Color.WHITE
