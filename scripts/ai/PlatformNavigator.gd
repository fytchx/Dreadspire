extends Node
class_name PlatformNavigator

const GRAVITY := 1150.0
const JUMP_VELOCITY := -620.0
const MOVE_SPEED := 235.0

var drop_through_timer: float = 0.0
var stuck_timer: float = 0.0
var last_x: float = 0.0

func step_navigation(
	body: CharacterBody2D,
	target_pos: Vector2,
	desired_range: float,
	kite_away: bool,
	hold_elevation: bool,
	delta: float
) -> Dictionary:
	# Apply gravity
	if not body.is_on_floor():
		body.velocity.y += GRAVITY * delta

	# Handle one-way platform drop-through window
	if drop_through_timer > 0.0:
		drop_through_timer -= delta
		if drop_through_timer <= 0.0:
			body.set_collision_mask_value(2, true)

	var dx: float = target_pos.x - body.global_position.x
	var dy: float = target_pos.y - body.global_position.y
	var abs_dx: float = absf(dx)
	var move_dir: float = 0.0

	if kite_away and abs_dx < desired_range * 0.75:
		move_dir = -signf(dx) if abs_dx > 4.0 else -1.0
	elif abs_dx > desired_range:
		move_dir = signf(dx)

	# Keep within arena horizontal bounds (40..680)
	if body.global_position.x < 55.0 and move_dir < 0.0:
		move_dir = 1.0
	elif body.global_position.x > 665.0 and move_dir > 0.0:
		move_dir = -1.0

	body.velocity.x = move_dir * MOVE_SPEED

	# Vertical platforming decisions
	if body.is_on_floor() and not hold_elevation:
		# Target is on a higher platform
		if dy < -75.0 and abs_dx < 260.0:
			body.velocity.y = JUMP_VELOCITY
		# Target is on a lower platform -> drop through one-way layer 2
		elif dy > 75.0 and body.global_position.y < 720.0:
			drop_through_timer = 0.24
			body.set_collision_mask_value(2, false)

	# Unstick logic if walking into a wall or ledge
	if abs_dx > desired_range and absf(body.global_position.x - last_x) < 1.5 and body.is_on_floor():
		stuck_timer += delta
		if stuck_timer > 0.45:
			body.velocity.y = JUMP_VELOCITY
			stuck_timer = 0.0
	else:
		stuck_timer = 0.0

	last_x = body.global_position.x
	body.move_and_slide()

	return {
		"is_moving": absf(body.velocity.x) > 10.0,
		"facing": signf(dx) if abs_dx > 5.0 else (signf(body.velocity.x) if absf(body.velocity.x) > 5.0 else 1.0)
	}
