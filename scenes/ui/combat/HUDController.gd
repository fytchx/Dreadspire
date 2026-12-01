extends Control
class_name HUDController

signal open_loadout_requested
signal restart_run_requested

@onready var hp_fill: ColorRect = $BottomPanel/GlobesRow/HealthGlobe/HPFill
@onready var hp_label: Label = $BottomPanel/GlobesRow/HealthGlobe/HPLabel
@onready var res_fill: ColorRect = $BottomPanel/GlobesRow/ResourceGlobe/ResFill
@onready var res_label: Label = $BottomPanel/GlobesRow/ResourceGlobe/ResLabel

@onready var skill_buttons: Array[Button] = [
	$BottomPanel/HotbarRow/SkillBtn0,
	$BottomPanel/HotbarRow/SkillBtn1,
	$BottomPanel/HotbarRow/SkillBtn2,
	$BottomPanel/HotbarRow/SkillBtn3
]

@onready var hp_flask_btn: Button = $BottomPanel/FlaskRow/HealthFlaskBtn
@onready var res_flask_btn: Button = $BottomPanel/FlaskRow/ResourceFlaskBtn
@onready var satchel_label: Label = $BottomPanel/FlaskRow/SatchelLabel

@onready var tactic_aggro_btn: Button = $BottomPanel/TacticRow/AggroBtn
@onready var tactic_kite_btn: Button = $BottomPanel/TacticRow/KiteBtn
@onready var tactic_def_btn: Button = $BottomPanel/TacticRow/DefBtn
@onready var tactic_avoid_btn: Button = $BottomPanel/TacticRow/AvoidBtn
@onready var tactic_extract_btn: Button = $BottomPanel/TacticRow/ExtractBtn

@onready var speed_slow_btn: Button = $BottomPanel/ChronoRow/SlowBtn
@onready var speed_norm_btn: Button = $BottomPanel/ChronoRow/NormBtn
@onready var speed_fast_btn: Button = $BottomPanel/ChronoRow/FastBtn
@onready var freeze_btn: Button = $BottomPanel/ChronoRow/FreezeBtn

@onready var banner_label: Label = $TopBanner/BannerLabel
@onready var stats_label: Label = $TopBanner/StatsLabel
@onready var outcome_panel: PanelContainer = $OutcomePanel
@onready var outcome_title: Label = $OutcomePanel/VBox/OutcomeTitle
@onready var outcome_body: Label = $OutcomePanel/VBox/OutcomeBody
@onready var outcome_btn: Button = $OutcomePanel/VBox/RestartBtn

var hero_ref: HeroAI = null

func _ready() -> void:
	tactic_aggro_btn.pressed.connect(func(): GameState.set_tactic(GameState.Tactic.AGGRO))
	tactic_kite_btn.pressed.connect(func(): GameState.set_tactic(GameState.Tactic.KITE))
	tactic_def_btn.pressed.connect(func(): GameState.set_tactic(GameState.Tactic.DEF))
	tactic_avoid_btn.pressed.connect(func(): GameState.set_tactic(GameState.Tactic.AVOID))
	tactic_extract_btn.pressed.connect(func(): GameState.set_tactic(GameState.Tactic.EXTRACT))

	speed_slow_btn.pressed.connect(func(): GameState.set_game_speed(0.25))
	speed_norm_btn.pressed.connect(func(): GameState.set_game_speed(1.0))
	speed_fast_btn.pressed.connect(func(): GameState.set_game_speed(2.0))
	freeze_btn.pressed.connect(func(): open_loadout_requested.emit())

	hp_flask_btn.pressed.connect(_on_hp_flask)
	res_flask_btn.pressed.connect(_on_res_flask)
	outcome_btn.pressed.connect(func(): restart_run_requested.emit())

	GameState.flasks_updated.connect(_refresh_flasks)
	GameState.loadout_updated.connect(_refresh_header_and_skills)
	GameState.tactic_changed.connect(_refresh_tactic_highlight)
	GameState.speed_changed.connect(_refresh_speed_highlight)
	LootManager.satchel_updated.connect(_refresh_satchel)

	outcome_panel.visible = false
	_refresh_flasks()
	_refresh_satchel()
	_refresh_header_and_skills()
	_refresh_tactic_highlight(GameState.current_tactic)
	_refresh_speed_highlight(GameState.current_speed)

func bind_hero(hero: HeroAI) -> void:
	hero_ref = hero
	hero.health_changed.connect(_on_hp_changed)
	hero.resource_changed.connect(_on_res_changed)

func _process(_delta: float) -> void:
	if hero_ref == null or not is_instance_valid(hero_ref):
		return
	var kit: Array[Dictionary] = hero_ref.skill_exec.get_spec_kit(GameState.selected_spec)
	var cds: Array[float] = hero_ref.skill_exec.cooldowns
	for i in range(4):
		if i < kit.size():
			var sname: String = kit[i]["name"]
			if cds[i] > 0.05:
				skill_buttons[i].text = "%s
%.1fs" % [sname, cds[i]]
				skill_buttons[i].modulate = Color(0.55, 0.55, 0.60)
			else:
				skill_buttons[i].text = "%s
READY" % sname
				skill_buttons[i].modulate = Color(1.0, 1.0, 1.0)

func _on_hp_changed(cur: float, maximum: float) -> void:
	var ratio: float = clampf(cur / maxf(maximum, 1.0), 0.0, 1.0)
	hp_fill.size.y = 84.0 * ratio
	hp_fill.position.y = 84.0 - hp_fill.size.y
	hp_label.text = "HP
%d/%d" % [int(cur), int(maximum)]

func _on_res_changed(cur: float, maximum: float, is_rage: bool) -> void:
	var ratio: float = clampf(cur / maxf(maximum, 1.0), 0.0, 1.0)
	res_fill.size.y = 84.0 * ratio
	res_fill.position.y = 84.0 - res_fill.size.y
	res_fill.color = Color(0.85, 0.36, 0.12) if is_rage else Color(0.18, 0.48, 0.92)
	res_label.text = "%s
%d/%d" % ["RAGE" if is_rage else "MANA", int(cur), int(maximum)]

func _on_hp_flask() -> void:
	if hero_ref and is_instance_valid(hero_ref):
		hero_ref.use_health_flask()

func _on_res_flask() -> void:
	if hero_ref and is_instance_valid(hero_ref):
		hero_ref.use_resource_flask()

func _refresh_flasks() -> void:
	hp_flask_btn.text = "HP Flask (%d/3)" % GameState.health_flasks
	res_flask_btn.text = "Res Flask (%d/5)" % GameState.resource_flasks

func _refresh_satchel() -> void:
	satchel_label.text = "Satchel: %d | Stash: %d" % [LootManager.run_satchel.size(), LootManager.shared_stash.size()]

func _refresh_header_and_skills() -> void:
	var stats: Dictionary = GameState.get_total_stats()
	stats_label.text = "Lv.%d %s (%s) | Fire Res: %d%% | Armor: %d" % [
		GameState.hero_level,
		GameState.selected_class,
		GameState.selected_spec,
		int(float(stats["fire_res"]) * 100.0),
		int(stats["armor"])
	]

func _refresh_tactic_highlight(tactic: int) -> void:
	var buttons: Dictionary = {
		GameState.Tactic.AGGRO: tactic_aggro_btn,
		GameState.Tactic.KITE: tactic_kite_btn,
		GameState.Tactic.DEF: tactic_def_btn,
		GameState.Tactic.AVOID: tactic_avoid_btn,
		GameState.Tactic.EXTRACT: tactic_extract_btn
	}
	for t in buttons.keys():
		var b: Button = buttons[t]
		var active: bool = (t == tactic)
		b.text = ("\u25B6 " if active else "") + String(GameState.TACTIC_NAMES[t])
		b.modulate = Color(1.0, 0.88, 0.5) if active else Color(0.72, 0.72, 0.80)

func _refresh_speed_highlight(spd: float) -> void:
	speed_slow_btn.modulate = Color(0.45, 0.90, 1.0) if is_equal_approx(spd, 0.25) else Color(0.75, 0.75, 0.8)
	speed_norm_btn.modulate = Color(1.0, 0.90, 0.45) if is_equal_approx(spd, 1.0) else Color(0.75, 0.75, 0.8)
	speed_fast_btn.modulate = Color(1.0, 0.55, 0.35) if is_equal_approx(spd, 2.0) else Color(0.75, 0.75, 0.8)

func set_wave_banner(_w: int, _t: int, title: String) -> void:
	banner_label.text = title

func show_outcome(victory: bool, item_count: int) -> void:
	outcome_panel.visible = true
	if victory:
		outcome_title.text = "EXTRACTION SUCCESSFUL!"
		outcome_title.modulate = Color(0.45, 1.0, 0.55)
		outcome_body.text = "Astral Tether secured %d item(s) into your Shared Stash + 25 Shards.
Your XP, Level, and Transmog unlocks are safe." % item_count
	else:
		outcome_title.text = "ASTRAL TETHER SNAPPED!"
		outcome_title.modulate = Color(1.0, 0.35, 0.35)
		outcome_body.text = "Your champion fell in Wing 2 and forfeited %d unextracted item(s) in the Run Satchel.
Equipped Gear, XP, and Shared Stash remain intact." % item_count
