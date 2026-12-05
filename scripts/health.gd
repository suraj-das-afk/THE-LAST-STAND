
extends Node2D

# ==========================================
# APEX LAST STAND - ENEMY HEALTH SYSTEM
# ==========================================

@export_group("Health")
@export var max_health: int = 100
@export var damage_per_hit: int = 25

var current_health: int = 100
var is_dead: bool = false

@onready var enemy_sprite: AnimatedSprite2D = $"../AnimatedSprite2D"


func _ready() -> void:
	current_health = max_health
	queue_redraw()

	enemy_sprite.animation_finished.connect(
		_on_animation_finished
	)


# ==========================================
# TAKE DAMAGE
# ==========================================

func take_damage(amount: int = 25) -> void:

	if is_dead:
		return

	current_health -= amount
	current_health = max(current_health, 0)

	queue_redraw()

	print("Skeleton HP: ", current_health)

	if current_health <= 0:
		die()
	else:
		enemy_sprite.play("hurt")


# ==========================================
# DEATH
# ==========================================

func die() -> void:

	if is_dead:
		return

	is_dead = true

	enemy_sprite.play("death")


func _on_animation_finished() -> void:

	if is_dead and enemy_sprite.animation == "death":
		get_parent().queue_free()


# ==========================================
# HEALTH BAR
# ==========================================

func _draw() -> void:

	var bar_width = 32.0
	var bar_height = 5.0

	var bar_position = Vector2(-16, -32)

	# Background
	draw_rect(
		Rect2(bar_position, Vector2(bar_width, bar_height)),
		Color(0.15, 0.05, 0.05)
	)

	# Health
	var health_percent = float(current_health) / float(max_health)

	draw_rect(
		Rect2(
			bar_position,
			Vector2(bar_width * health_percent, bar_height)
		),
		Color(0.2, 0.9, 0.2)
	)

	# Border
	draw_rect(
		Rect2(bar_position, Vector2(bar_width, bar_height)),
		Color.WHITE,
		false,
		1.0
	)
