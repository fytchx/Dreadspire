extends Node2D
class_name Projectile

const SPEED := 900.0
const HIT_RADIUS := 34.0
const LIFETIME := 1.4

var target: Node2D = null
var direction: Vector2 = Vector2.RIGHT
var damage: float = 0.0
var school: int = CombatMath.DamageSchool.FIRE
var is_crit: bool = false
var _life: float = LIFETIME
var _streak: Line2D
var _head: Polygon2D
var _built_school: int = -1

func _ready() -> void:
	_ensure_visuals()

func _ensure_visuals() -> void:
	if _head != null and _built_school == school:
		return
	if _head != null:
		_head.queue_free()
		_streak.queue_free()
	_built_school = school
	_streak = Line2D.new()
	_streak.width = 5.0
	_streak.default_color = CombatMath.get_school_color(school)
	_streak.add_point(Vector2(-26, 0))
	_streak.add_point(Vector2.ZERO)
	add_child(_streak)

	_head = Polygon2D.new()
	_head.polygon = PackedVector2Array([Vector2(-7, -6), Vector2(9, 0), Vector2(-7, 6)])
	_head.color = CombatMath.get_school_color(school)
	add_child(_head)

func launch(from: Vector2, to_target: Node2D, shot_damage: float, shot_school: int, crit: bool) -> void:
	global_position = from
	target = to_target
	damage = shot_damage
	school = shot_school
	is_crit = crit
	if is_instance_valid(target):
		direction = (target.global_position + Vector2(0, -24) - from).normalized()

func _physics_process(delta: float) -> void:
	_ensure_visuals()
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return

	if is_instance_valid(target) and target.is_inside_tree():
		direction = (target.global_position + Vector2(0, -24) - global_position).normalized()

	global_position += direction * SPEED * delta
	rotation = direction.angle()

	if not is_instance_valid(target):
		queue_free()
		return

	if global_position.distance_to(target.global_position + Vector2(0, -24)) <= HIT_RADIUS:
		_hit()

func _hit() -> void:
	var arena: Node = get_parent()
	if target.has_method("receive_damage"):
		target.receive_damage(damage, school, false)
	if arena and arena.has_method("spawn_floating_text"):
		var col: Color = CombatMath.get_school_color(school)
		var text: String = "-%d" % int(damage)
		if is_crit:
			text = "%s!" % text
			col = Color(1.0, 0.86, 0.25)
		arena.spawn_floating_text(target.global_position + Vector2(0, -70), text, col)
	queue_free()
