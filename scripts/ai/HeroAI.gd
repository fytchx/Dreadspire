extends CharacterBody2D
class_name HeroAI

@onready var visuals: PaperDollVisuals = $PaperDollVisuals
@onready var navigator: PlatformNavigator = $PlatformNavigator
@onready var skill_exec: SkillExecutor = $SkillExecutor
