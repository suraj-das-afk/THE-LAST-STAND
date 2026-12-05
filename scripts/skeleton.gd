
extends CharacterBody2D

# =====================================================
# APEX LAST STAND - SKELETON ENEMY
# Godot 4.7
# Weapon Progression + Combat Feedback 2.1
# =====================================================


# =====================================================
# 1. ENEMY SETTINGS
# =====================================================

@export_group("Enemy Settings")

@export var max_health: int = 100
@export var move_speed: float = 25.0
@export var detection_range: float = 70.0
@export var attack_range: float = 20.0


# =====================================================
# 2. ENEMY WEAPON PROGRESSION
# =====================================================

@export_group("Enemy Weapon")

@export var weapon_name: String = "Skeleton Blade"

@export_range(0, 5, 1)
var weapon_upgrade_level: int = 0

@export var weapon_base_damage: int = 2
@export var damage_per_upgrade: int = 2
@export var maximum_weapon_damage: int = 12

@export_range(0.0, 1.0, 0.01)
var critical_chance: float = 0.05

@export_range(1.0, 5.0, 0.1)
var critical_multiplier: float = 2.0


func get_weapon_damage() -> int:
	var damage: int = (
		weapon_base_damage
		+ weapon_upgrade_level * damage_per_upgrade
	)

	return mini(damage, maximum_weapon_damage)


func get_attack_damage() -> int:
	var damage: int = get_weapon_damage()

	if randf() < critical_chance:
		damage = roundi(damage * critical_multiplier)

	return damage


# =====================================================
# 3. ATTACK SETTINGS
# =====================================================

@export_group("Combat")

@export var attack_cooldown: float = 1.5
@export var attack_hit_delay: float = 0.30
@export var knockback_force: float = 90.0


# =====================================================
# 4. DEATH AND REWARDS
# =====================================================

@export_group("Death")

@export var death_remove_delay: float = 1.0
@export var xp_reward: int = 25


# =====================================================
# 5. ENEMY STATE
# =====================================================

var current_health: int = 100

var player: Node2D = null

var is_attacking: bool = false
var is_hurt: bool = false
var is_dead: bool = false

var facing_left: bool = false

var attack_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO


# =====================================================
# 6. NODE REFERENCES
# =====================================================

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


# =====================================================
# 7. INITIALIZATION
# =====================================================

func _ready() -> void:
	current_health = max_health

	add_to_group("enemies")

	animated_sprite.animation_finished.connect(
		_on_animation_finished
	)

	play_animation("idle")


# =====================================================
# 8. FIND PLAYER
# =====================================================

func find_player() -> void:
	if player != null and is_instance_valid(player):
		return

	player = get_tree().get_first_node_in_group("player") as Node2D


# =====================================================
# 9. MAIN ENEMY AI
# =====================================================

func _physics_process(delta: float) -> void:

	if is_dead:
		velocity = Vector2.ZERO
		return

	find_player()

	if attack_timer > 0.0:
		attack_timer -= delta

	if is_hurt:
		knockback_velocity = knockback_velocity.move_toward(
			Vector2.ZERO,
			350.0 * delta
		)

		velocity = knockback_velocity
		move_and_slide()
		return

	if is_attacking:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if player == null:
		velocity = Vector2.ZERO
		play_animation("idle")
		return

	var distance: float = global_position.distance_to(
		player.global_position
	)

	if distance > detection_range:
		velocity = Vector2.ZERO
		play_animation("idle")
		move_and_slide()
		return

	update_facing_direction()

	if distance <= attack_range:
		velocity = Vector2.ZERO

		if attack_timer <= 0.0:
			attack()

		move_and_slide()
		return

	var direction: Vector2 = global_position.direction_to(
		player.global_position
	)

	velocity = direction * move_speed

	play_animation("walk")
	move_and_slide()


# =====================================================
# 10. FACE PLAYER
# =====================================================

func update_facing_direction() -> void:
	if player == null:
		return

	var difference: float = (
		player.global_position.x - global_position.x
	)

	if difference < 0.0:
		facing_left = true
	elif difference > 0.0:
		facing_left = false

	animated_sprite.flip_h = facing_left


# =====================================================
# 11. ANIMATION SYSTEM
# =====================================================

func play_animation(animation_name: String) -> void:
	animated_sprite.flip_h = facing_left

	if animated_sprite.animation != animation_name:
		animated_sprite.play(animation_name)


# =====================================================
# 12. ENEMY ATTACK
# =====================================================

func attack() -> void:
	if is_dead or is_hurt or is_attacking:
		return

	is_attacking = true
	attack_timer = attack_cooldown

	velocity = Vector2.ZERO

	play_animation("attack")

	apply_attack_damage()


# =====================================================
# 13. APPLY WEAPON DAMAGE TO PLAYER
# =====================================================


func apply_attack_damage() -> void:

	await get_tree().create_timer(attack_hit_delay).timeout

	if not is_inside_tree():
		return

	if is_dead or is_hurt or not is_attacking:
		return

	find_player()

	if player == null or not is_instance_valid(player):
		return

	var distance := global_position.distance_to(
		player.global_position
	)

	if distance > attack_range + 8.0:
		return

	if not player.has_method("take_damage"):
		return

	var damage := get_weapon_damage()

	var is_critical := randf() < critical_chance

	if is_critical:
		damage = roundi(
			float(damage) * critical_multiplier
		)

	# Player handles its own damage number and particles.
	player.take_damage(damage)

	# Critical hit feedback.
	if is_critical:
		CombatFeedback.shake_camera(
			CombatFeedback.critical_shake_strength
		)

	print(
		weapon_name,
		" dealt ",
		damage,
		" damage to Player!",
		" CRITICAL!" if is_critical else ""
	)


# =====================================================
# 14. RECEIVE DAMAGE FROM PLAYER
# =====================================================

func take_damage(
	amount: int = 25,
	is_critical: bool = false
) -> void:

	if is_dead or is_hurt:
		return

	current_health -= maxi(amount, 0)

	current_health = clampi(
		current_health,
		0,
		max_health
	)

	print(
		"Skeleton HP: ",
		current_health,
		" / ",
		max_health
	)

	# Damage number above this Skeleton.
	CombatFeedback.show_damage(
		amount,
		global_position + Vector2(0, -22),
		"critical" if is_critical else "enemy"
	)

	CombatFeedback.spawn_hit_particles(
		global_position,
		Color("#ffdc45") if is_critical else Color.WHITE
	)

	if current_health <= 0:
		die()
		return

	is_attacking = false

	if player != null and is_instance_valid(player):

		var direction: Vector2 = (
			global_position - player.global_position
		).normalized()

		if direction == Vector2.ZERO:
			direction = Vector2.RIGHT

		knockback_velocity = direction * knockback_force

	else:
		knockback_velocity = Vector2.ZERO

	is_hurt = true
	play_animation("hurt")


# =====================================================
# 15. ENEMY DEATH
# =====================================================

func die() -> void:

	if is_dead:
		return

	is_dead = true
	is_attacking = false
	is_hurt = false

	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO

	collision_layer = 0
	collision_mask = 0

	remove_from_group("enemies")

	# Award XP once.
	CombatFeedback.show_xp(
		xp_reward,
		global_position + Vector2(0, -25)
	)

	CombatFeedback.spawn_death_particles(
		global_position
	)

	CombatFeedback.shake_camera(
		CombatFeedback.critical_shake_strength
	)

	play_animation("death")

	print("SKELETON DEFEATED!")

	remove_after_death()


# =====================================================
# 16. REMOVE DEAD ENEMY
# =====================================================

func remove_after_death() -> void:

	await get_tree().create_timer(
		death_remove_delay
	).timeout

	if is_inside_tree():
		queue_free()


# =====================================================
# 17. ANIMATION COMPLETION
# =====================================================

func _on_animation_finished() -> void:

	var finished_animation: String = animated_sprite.animation

	match finished_animation:

		"attack":
			is_attacking = false

			if not is_dead and not is_hurt:
				play_animation("idle")

		"hurt":
			is_hurt = false

			if not is_dead:
				play_animation("idle")

		"death":
			pass
