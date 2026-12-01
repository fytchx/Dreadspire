extends Node
class_name PlatformNavigator

const GRAVITY := 1150.0
const JUMP_VELOCITY := -720.0  # apex ~220px: clears the 179px climb to the lowest platform with margin
const CLIMB_REACH := 200.0     # largest rise a single planned jump will attempt
const CLIMB_MIN_RISE := 40.0
const EDGE_INSET := 28.0       # aim this far inside a platform's edge so we land on it
const MAX_HOP_GAP := 140.0     # max sideways distance covered by one climb jump
const MOVE_SPEED := 235.0

var drop_through_timer: float = 0.0
var stuck_timer: float = 0.0
var last_x: float = 0.0
var air_steer_x: float = INF   # x to hold while airborne after a planned climb jump

# Horizontal extent of the surface the body is standing on (floor or a platform).
func _support_extents(body: CharacterBody2D) -> Vector2:
	var feet_y: float = body.global_position.y
	for p in body.get_tree().get_nodes_in_group("platforms"):
		var cs: CollisionShape2D = p.get_node_or_null("CollisionShape2D")
		if cs == null or not (cs.shape is RectangleShape2D):
			continue
		var size: Vector2 = cs.shape.size
		var top: float = p.global_position.y + cs.position.y - size.y * 0.5
		var cx: float = p.global_position.x + cs.position.x
		if absf(top - feet_y) <= 6.0 and absf(body.global_position.x - cx) <= size.x * 0.5:
			return Vector2(cx - size.x * 0.5 + 10.0, cx + size.x * 0.5 - 10.0)
	return Vector2(58.0, 662.0) # arena floor

# Horizontal extent of the surface the body is standing on (floor or a platform).
func _support_extent(body: CharacterBody2D) -> Vector2:
	var feet_y: float = body.global_position.y
	for p in body.get_tree().get_nodes_in_group("platforms"):
		var cs: CollisionShape2D = p.get_node_or_null("CollisionShape2D")
		if cs == null or not (cs.shape is RectangleShape2D):
			continue
		var size: Vector2 = cs.shape.size
		var top: float = p.global_position.y + cs.position.y - size.y * 0.5
		var cx: float = p.global_position.x + cs.position.x
		if absf(top - feet_y) < 6.0 and absf(body.global_position.x - cx) <= size.x * 0.5:
			return Vector2(cx - size.x * 0.5 + 10.0, cx + size.x * 0.5 - 10.0)
	return Vector2(60.0, 660.0) # arena floor

# Finds a one-way platform worth climbing to on the way to target_pos.
# Launches from the hero's current surface (edge allowed, so diagonal hops work).
# Returns {"x": jump_x, "land_x": x_to_steer_to_in_air, "top": top_y} or {}.
func _plan_climb(body: CharacterBody2D, target_pos: Vector2) -> Dictionary:
	var feet_y: float = body.global_position.y
	var support: Vector2 = _support_extent(body)
	var best: Dictionary = {}
	var best_score: float = INF
	for p in body.get_tree().get_nodes_in_group("platforms"):
		var cs: CollisionShape2D = p.get_node_or_null("CollisionShape2D")
		if cs == null or not (cs.shape is RectangleShape2D):
			continue
		var size: Vector2 = cs.shape.size
		var top: float = p.global_position.y + cs.position.y - size.y * 0.5
		var rise: float = feet_y - top
		if rise < CLIMB_MIN_RISE or rise > CLIMB_REACH:
			continue
		if top < target_pos.y - 80.0:
			continue # would overshoot the target's height
		var cx: float = p.global_position.x + cs.position.x
		if absf(cx - target_pos.x) > absf(body.global_position.x - target_pos.x) + 100.0:
			continue # this climb walks away from the target, not toward it
		var half: float = maxf(size.x * 0.5 - EDGE_INSET, 0.0)
		var land_x: float = clampf(body.global_position.x, cx - half, cx + half)
		var jump_x: float = clampf(land_x, support.x, support.y)
		if absf(jump_x - land_x) > MAX_HOP_GAP:
			continue # too far sideways to make it in one jump
		var score: float = absf(top - target_pos.y) * 2.0 + absf(jump_x - body.global_position.x)
		if score < best_score:
			best_score = score
			best = {"x": jump_x, "land_x": land_x, "top": top}
	return best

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

	if body.is_on_floor():
		air_steer_x = INF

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

	# Planned climb: walk under a reachable platform, then jump straight up onto it
	var dist: float = body.global_position.distance_to(target_pos)
	if body.is_on_floor() and not hold_elevation and dy < -75.0 and dist > desired_range:
		var plan: Dictionary = _plan_climb(body, target_pos)
		if not plan.is_empty():
			var cdx: float = float(plan["x"]) - body.global_position.x
			if absf(cdx) > 8.0:
				move_dir = signf(cdx)
			else:
				move_dir = 0.0
				body.velocity.y = JUMP_VELOCITY
				air_steer_x = float(plan["land_x"])
	elif not body.is_on_floor() and air_steer_x != INF:
		# Airborne after a climb jump: hold position over the platform
		var adx: float = air_steer_x - body.global_position.x
		move_dir = signf(adx) if absf(adx) > 10.0 else 0.0

	body.velocity.x = move_dir * MOVE_SPEED

	# Vertical platforming decisions
	if body.is_on_floor() and not hold_elevation:
		# Target is on a lower platform -> drop through one-way layer 2
		if dy > 75.0 and body.global_position.y < 720.0:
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
