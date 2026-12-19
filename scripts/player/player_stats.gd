class_name PlayerStats
extends Resource
## Tunable player numbers. Edit a .tres of this to rebalance without code changes.

@export var max_health: float = 100.0
@export var move_speed: float = 340.0
@export var acceleration: float = 1800.0
@export var friction: float = 2200.0
@export var dash_speed: float = 760.0
@export var dash_time: float = 0.15   ## ~115 px: a short Hades-style burst
@export var dash_cooldown: float = 0.8
@export var hit_invuln_time: float = 0.6
@export var attack_damage: float = 20.0  ## placeholder until Phase 2 weapons
@export var attack_range: float = 90.0
@export var attack_arc_deg: float = 100.0
@export var attack_recovery: float = 0.35
