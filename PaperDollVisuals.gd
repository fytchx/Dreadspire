extends Node2D
class_name PaperDollVisuals

@onready var cloak_poly: Polygon2D = $Cloak
@onready var legs_poly: Polygon2D = $Legs
@onready var chest_poly: Polygon2D = $Chest
@onready var head_poly: Polygon2D = $Head
@onready var main_hand_poly: Polygon2D = $MainHand
@onready var off_hand_poly: Polygon2D = $OffHand

var anim_time: float = 0.0
var is_moving: bool = false
var attack_swing_timer: float = 0.0

func _ready() -> void:
	GameState.loadout_updated.connect(refresh_appearance)
	refresh_appearance()

func refresh_appearance() -> void:
	if not is_inside_tree():
		return
	head_poly.color = GameState.get_effective_visual_color("Head")
	chest_poly.color = GameState.get_effective_visual_color("Chest")
	legs_poly.color = GameState.get_effective_visual_color("Legs")
	main_hand_poly.color = GameState.get_effective_visual_color("MainHand")
	off_hand_poly.color = GameState.get_effective_visual_color("OffHand")
	cloak_poly.color = GameState.get_effective_visual_color("Cloak")

func trigger_attack_swing() -> void:
	attack_swing_timer = 0.22

func update_animation(delta: float, moving: bool, facing_dir: float) -> void:
	is_moving = moving
	scale.x = 1.0 if facing_dir >= 0.0 else -1.0
	anim_time += delta * (10.0 if is_moving else 3.2)

	var bob: float = sin(anim_time) * (3.5 if is_moving else 1.5)
	chest_poly.position.y = bob
	head_poly.position.y = bob
	cloak_poly.rotation = sin(anim_time * 0.8) * (0.18 if is_moving else 0.05)
	legs_poly.scale.y = 1.0 + sin(anim_time * 2.0) * (0.08 if is_moving else 0.0)

	if attack_swing_timer > 0.0:
		attack_swing_timer -= delta
		main_hand_poly.rotation = lerpf(0.0, 1.35, 1.0 - (attack_swing_timer / 0.22))
	else:
		main_hand_poly.rotation = sin(anim_time) * 0.1
