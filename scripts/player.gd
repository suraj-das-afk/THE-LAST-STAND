
extends CharacterBody2D

# =====================================================
# APEX LAST STAND - COMPLETE PLAYER CONTROLLER
# Godot 4.7.2
# =====================================================


# =====================================================
# 1. MOVEMENT SETTINGS
# =====================================================

@export_group("Movement")

@export var walk_speed: float = 55.0
@export var sprint_speed: float = 80.0
@export var acceleration: float = 350.0
@export var deceleration: float = 700.0


# =====================================================
# 2. HEALTH SETTINGS
# =====================================================

@export_group("Health")

@export var max_health: int = 15
var current_health: int = 15


# =====================================================
# 3. COMBAT SETTINGS
# =====================================================

@export_group("Combat")

@export var roll_speed: float = 110.0

@export var attack_hit_delay: float = 0.10
@export var attack_hit_duration: float = 0.18

@export var hitbox_forward_offset: float = 17.0
@export var hitbox_vertical_offset: float = -8.0

# Weapon progression: level 0 is weakest; level 5 is fully upgraded.
@export_group("Weapon")
@export var weapon_name: String = "Starter Blade"
@export_range(0, 5, 1) var weapon_upgrade_level: int = 0
@export var weapon_critical_chance: float = 0.08
@export var weapon_critical_multiplier: float = 2.0

# Damage values for upgrade levels 0 through 5.
const WEAPON_DAMAGE_BY_LEVEL: Array[int] = [8, 12, 17, 23, 31, 40]


# =====================================================
# 4. AUDIO SETTINGS
# =====================================================

@export_group("Audio")

@export var walk_step_interval: float = 0.42
@export var run_step_interval: float = 0.30

@export var walk_pitch: float = 1.0
@export var run_pitch: float = 1.18

@export var master_sfx_volume: float = -15.0


# =====================================================
# 5. AUDIO FILES
# =====================================================

const FOOTSTEP_SOUNDS = [
	preload("res://audio/foley_footstep_gravel_1.wav"),
	preload("res://audio/foley_footstep_gravel_2.wav"),
	preload("res://audio/foley_footstep_gravel_3.wav"),
	preload("res://audio/foley_footstep_gravel_4.wav")
]

const ATTACK_SOUND = preload(
    "res://audio/punch.wav"
)

const ROLL_SOUND = preload(
    "res://audio/whoosh_2.wav"
)

const HURT_SOUND = preload(
    "res://audio/hurt.wav"
)

const DEATH_SOUND = preload(
    "res://audio/lose.wav"
)


# =====================================================
# 6. PLAYER VARIABLES
# =====================================================

var movement_direction: Vector2 = Vector2.ZERO
var last_move_direction: Vector2 = Vector2.RIGHT

var facing_left: bool = false

var is_sprinting: bool = false
var is_attacking: bool = false
var is_rolling: bool = false
var is_hurt: bool = false
var is_dead: bool = false

var footstep_timer: float = 0.0

var hit_targets: Array[Node] = []


# =====================================================
# 7. NODE REFERENCES
# =====================================================

@onready var animated_sprite: AnimatedSprite2D = (
	$AnimatedSprite2D
)

@onready var hitbox: Area2D = $Hitbox

@onready var attack_audio: AudioStreamPlayer2D = $attack
@onready var walk_audio: AudioStreamPlayer2D = $walk
@onready var run_audio: AudioStreamPlayer2D = $run
@onready var hurt_audio: AudioStreamPlayer2D = $hurt
@onready var death_audio: AudioStreamPlayer2D = $death
@onready var roll_audio: AudioStreamPlayer2D = $roll


# =====================================================
# 8. INITIALIZATION
# =====================================================

func _ready() -> void:

	randomize()

	current_health = max_health

	# Register player.
	add_to_group("player")

	# Connect animation signal.
	if not animated_sprite.animation_finished.is_connected(
		_on_animation_finished
	):
		animated_sprite.animation_finished.connect(
			_on_animation_finished
		)

	# Connect hitbox signals.
	if not hitbox.body_entered.is_connected(
		_on_hitbox_body_entered
	):
		hitbox.body_entered.connect(
			_on_hitbox_body_entered
		)

	if not hitbox.area_entered.is_connected(
		_on_hitbox_area_entered
	):
		hitbox.area_entered.connect(
			_on_hitbox_area_entered
		)

	# Disable hitbox at startup.
	hitbox.monitoring = false

	# Configure sounds.
	attack_audio.stream = ATTACK_SOUND
	roll_audio.stream = ROLL_SOUND
	hurt_audio.stream = HURT_SOUND
	death_audio.stream = DEATH_SOUND

	# Reduce audio volume.
	attack_audio.volume_db = master_sfx_volume
	roll_audio.volume_db = master_sfx_volume
	hurt_audio.volume_db = master_sfx_volume
	death_audio.volume_db = master_sfx_volume

	walk_audio.volume_db = master_sfx_volume - 12.0
	run_audio.volume_db = master_sfx_volume - 8.0

	play_animation("idle_right")

	update_hitbox_direction()


# =====================================================
# 9. MAIN MOVEMENT
# =====================================================

func _physics_process(delta: float) -> void:

	if is_dead:
		velocity = Vector2.ZERO
		stop_footsteps()
		return

	# Attack and hurt movement lock.
	if is_attacking or is_hurt:

		velocity = velocity.move_toward(
			Vector2.ZERO,
			deceleration * delta
		)

		stop_footsteps()

		move_and_slide()
		return

	# Roll movement.
	if is_rolling:

		stop_footsteps()

		move_and_slide()
		return

	# Read WASD input.
	movement_direction = Vector2.ZERO

	if Input.is_physical_key_pressed(KEY_W):
		movement_direction.y -= 1.0

	if Input.is_physical_key_pressed(KEY_S):
		movement_direction.y += 1.0

	if Input.is_physical_key_pressed(KEY_A):
		movement_direction.x -= 1.0

	if Input.is_physical_key_pressed(KEY_D):
		movement_direction.x += 1.0

	# Normalize diagonal movement.
	movement_direction = movement_direction.normalized()

	# Remember the last movement direction.
	if movement_direction != Vector2.ZERO:
		last_move_direction = movement_direction

	# Update left/right facing.
	if movement_direction.x < 0.0:
		facing_left = true

	elif movement_direction.x > 0.0:
		facing_left = false

	animated_sprite.flip_h = facing_left

	update_hitbox_direction()

	# Sprint.
	is_sprinting = (
		Input.is_physical_key_pressed(KEY_SHIFT)
		and movement_direction != Vector2.ZERO
	)

	var current_speed: float = walk_speed

	if is_sprinting:
		current_speed = sprint_speed

	# Smooth movement.
	var target_velocity: Vector2 = (
		movement_direction * current_speed
	)

	if movement_direction != Vector2.ZERO:

		velocity = velocity.move_toward(
			target_velocity,
			acceleration * delta
		)

	else:

		velocity = velocity.move_toward(
			Vector2.ZERO,
			deceleration * delta
		)

	# Apply movement.
	move_and_slide()

	update_movement_animation()

	update_footstep_audio(delta)


# =====================================================
# 10. ANIMATION SYSTEM
# =====================================================

func play_animation(animation_name: String) -> void:

	animated_sprite.flip_h = facing_left

	if animated_sprite.animation != animation_name:
		animated_sprite.play(animation_name)


func update_movement_animation() -> void:

	if is_dead or is_rolling or is_attacking or is_hurt:
		return

	if movement_direction == Vector2.ZERO:

		play_animation("idle_right")

	elif is_sprinting:

		play_animation("run_right")

	else:

		play_animation("walk_right")


# =====================================================
# 11. HITBOX DIRECTION
# =====================================================

func update_hitbox_direction() -> void:

	var direction: float = -1.0 if facing_left else 1.0

	hitbox.position = Vector2(
		hitbox_forward_offset * direction,
		hitbox_vertical_offset
	)


# =====================================================
# 12. HITBOX DETECTION
# =====================================================

func _on_hitbox_body_entered(body: Node2D) -> void:

	damage_enemy(body)


func _on_hitbox_area_entered(area: Area2D) -> void:

	damage_enemy(area)


func damage_enemy(target: Node) -> void:

	if not is_attacking:
		return

	var enemy: Node = target

	# Find enemy root.
	while enemy != null and not enemy.is_in_group("enemies"):

		enemy = enemy.get_parent()

	if enemy == null:
		return

	# Prevent repeated damage during one attack.
	if hit_targets.has(enemy):
		return

	hit_targets.append(enemy)

	if enemy.has_method("take_damage"):

		var damage_result := calculate_weapon_damage()
		var damage_amount: int = damage_result["amount"]
		var is_critical: bool = damage_result["critical"]

		enemy.take_damage(damage_amount, is_critical)

		CombatFeedback.register_combo_hit(
			enemy.global_position + Vector2(0, -18)
		)

		print(
			weapon_name, " Lv.", weapon_upgrade_level,
			" dealt ", damage_amount,
			" damage", " (CRITICAL)" if is_critical else ""
		)


# =====================================================
# WEAPON DAMAGE CALCULATION
# =====================================================

func calculate_weapon_damage() -> Dictionary:
	var level := clampi(weapon_upgrade_level, 0, WEAPON_DAMAGE_BY_LEVEL.size() - 1)
	var damage: int = WEAPON_DAMAGE_BY_LEVEL[level]
	var critical := randf() < clampf(weapon_critical_chance, 0.0, 1.0)

	if critical:
		damage = roundi(float(damage) * maxf(1.0, weapon_critical_multiplier))

	return {
		"amount": damage,
		"critical": critical
	}


# =====================================================
# 13. ATTACK - SPACE
# =====================================================

func attack() -> void:

	if is_dead or is_rolling or is_attacking or is_hurt:
		return

	is_attacking = true

	velocity = Vector2.ZERO

	stop_footsteps()

	hit_targets.clear()

	update_hitbox_direction()

	attack_audio.play()

	play_animation("attack_right")

	activate_attack_hitbox()


func activate_attack_hitbox() -> void:

	# Wait until the attack reaches its hit frame.
	await get_tree().create_timer(
		attack_hit_delay
	).timeout

	if not is_inside_tree() or not is_attacking:
		return

	# Activate hitbox.
	hitbox.set_deferred("monitoring", true)

	# Wait for physics detection to update.
	await get_tree().physics_frame

	if not is_inside_tree() or not is_attacking:
		return

	# Check bodies already inside the hitbox.
	for body in hitbox.get_overlapping_bodies():
		damage_enemy(body)

	# Check areas already inside the hitbox.
	for area in hitbox.get_overlapping_areas():
		damage_enemy(area)

	# Keep hitbox active briefly.
	await get_tree().create_timer(
		attack_hit_duration
	).timeout

	if not is_inside_tree():
		return

	# Disable hitbox.
	hitbox.set_deferred("monitoring", false)


# =====================================================
# 14. ROLL - Q
# =====================================================

func roll() -> void:

	if is_dead or is_rolling or is_attacking or is_hurt:
		return

	is_rolling = true

	stop_footsteps()

	var roll_direction: Vector2 = (
		last_move_direction.normalized()
	)

	if roll_direction == Vector2.ZERO:

		roll_direction = (
			Vector2.LEFT if facing_left else Vector2.RIGHT
		)

	velocity = roll_direction * roll_speed

	if roll_direction.x < 0.0:
		facing_left = true

	elif roll_direction.x > 0.0:
		facing_left = false

	animated_sprite.flip_h = facing_left

	update_hitbox_direction()

	roll_audio.play()

	play_animation("roll_right")


# =====================================================
# 15. FOOTSTEP AUDIO
# =====================================================

func update_footstep_audio(delta: float) -> void:

	if movement_direction == Vector2.ZERO:

		footstep_timer = 0.0

		stop_footsteps()
		return

	footstep_timer -= delta

	if footstep_timer <= 0.0:

		play_footstep()

		if is_sprinting:
			footstep_timer = run_step_interval
		else:
			footstep_timer = walk_step_interval


func play_footstep() -> void:

	var selected_sound: AudioStream = (
		FOOTSTEP_SOUNDS.pick_random()
	)

	if is_sprinting:

		walk_audio.stop()
		run_audio.stop()

		run_audio.stream = selected_sound

		run_audio.pitch_scale = randf_range(
			run_pitch - 0.06,
			run_pitch + 0.06
		)

		run_audio.play()

	else:

		run_audio.stop()
		walk_audio.stop()

		walk_audio.stream = selected_sound

		walk_audio.pitch_scale = randf_range(
			walk_pitch - 0.06,
			walk_pitch + 0.06
		)

		walk_audio.play()


func stop_footsteps() -> void:

	if walk_audio.playing:
		walk_audio.stop()

	if run_audio.playing:
		run_audio.stop()


# =====================================================
# 16. PLAYER DAMAGE
# =====================================================

func take_damage(amount: int = 1) -> void:

	if is_dead or is_hurt or is_rolling:
		return

	var actual_damage := maxi(amount, 1)
	current_health = maxi(current_health - actual_damage, 0)

	CombatFeedback.show_damage(
		actual_damage,
		global_position + Vector2(0, -15),
		"player"
	)
	CombatFeedback.spawn_hit_particles(
		global_position,
		Color("#ff5555")
	)
	CombatFeedback.shake_camera(
		CombatFeedback.player_shake_strength
	)

	print(
		"Player HP: ",
		current_health,
		" / ",
		max_health
	)
	if current_health <= 0:
		die()
		return
		
	is_hurt = true
	is_attacking = false
	hitbox.set_deferred("monitoring", false)
	hit_targets.clear()
	velocity = Vector2.ZERO
	stop_footsteps()
	attack_audio.stop()
	hurt_audio.play()
	play_animation("hurt_right")


# =====================================================
# 17. PLAYER DEATH
# =====================================================

func die() -> void:

	if is_dead:
		return

	is_dead = true

	is_attacking = false
	is_rolling = false
	is_hurt = false

	velocity = Vector2.ZERO

	hitbox.set_deferred("monitoring", false)

	hit_targets.clear()

	stop_footsteps()

	attack_audio.stop()
	roll_audio.stop()
	hurt_audio.stop()

	death_audio.play()

	CombatFeedback.spawn_death_particles(global_position)
	CombatFeedback.reset_combo()

	play_animation("death_right")

	print("PLAYER DEFEATED!")


# =====================================================
# 18. ANIMATION FINISHED
# =====================================================

func _on_animation_finished() -> void:

	var finished_animation: String = (
		animated_sprite.animation
	)

	match finished_animation:

		"attack_right":

			is_attacking = false

			hitbox.set_deferred("monitoring", false)

			hit_targets.clear()

			velocity = Vector2.ZERO

			update_movement_animation()

		"roll_right":

			is_rolling = false

			velocity = Vector2.ZERO

			update_movement_animation()

		"hurt_right":

			is_hurt = false

			velocity = Vector2.ZERO

			update_movement_animation()

		"death_right":

			is_dead = true
			velocity = Vector2.ZERO


# =====================================================
# 19. KEYBOARD INPUT
# =====================================================

func _unhandled_input(event: InputEvent) -> void:

	if is_dead:
		return

	if event is InputEventKey:

		if event.pressed and not event.echo:

			# SPACE = ATTACK
			if event.physical_keycode == KEY_SPACE:

				attack()

			# Q = ROLL
			elif event.physical_keycode == KEY_Q:

				roll()
