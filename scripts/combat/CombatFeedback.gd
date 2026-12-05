
extends Node

# APEX LAST STAND - COMBAT FEEDBACK 2.2
# Autoload name: CombatFeedback

const HIT_BURST_SCRIPT = preload("res://scripts/combat/HitBurst.gd")
const PIXEL_TEXT_SCRIPT = preload("res://scripts/combat/FloatingPixelText.gd")

@export_group("Pixel Floating Text")
@export_range(1, 4, 1) var pixel_text_scale: int = 1
@export var popup_duration: float = 0.62
@export var popup_rise: float = 18.0

@export_group("Combo")
@export var combo_reset_time: float = 1.5

@export_group("Camera Shake")
@export var normal_shake_strength: float = 1.5
@export var player_shake_strength: float = 3.0
@export var critical_shake_strength: float = 4.0
@export var shake_duration: float = 0.12

var combo_count: int = 0
var combo_timer: float = 0.0

var shake_timer: float = 0.0
var shake_strength: float = 0.0

var active_camera: Camera2D = null
var original_camera_offset: Vector2 = Vector2.ZERO


func _process(delta: float) -> void:

	if combo_timer > 0.0:
		combo_timer -= delta

		if combo_timer <= 0.0:
			reset_combo()

	if shake_timer > 0.0:

		shake_timer -= delta

		if is_instance_valid(active_camera):
			active_camera.offset = (
				original_camera_offset
				+ Vector2(
					randf_range(-shake_strength, shake_strength),
					randf_range(-shake_strength, shake_strength)
				)
			)

		if shake_timer <= 0.0:
			stop_shake()


# =====================================================
# WORLD-SPACE PIXEL TEXT
# =====================================================

func _spawn_pixel_text(
	message: String,
	world_position: Vector2,
	color: Color,
	duration: float = -1.0,
	rise: float = -1.0,
	scale_override: int = -1
) -> void:

	var scene := get_tree().current_scene

	if scene == null:
		return

	var popup = PIXEL_TEXT_SCRIPT.new()

	var final_scale := (
		pixel_text_scale
		if scale_override < 0
		else scale_override
	)

	var final_duration := (
		popup_duration
		if duration < 0.0
		else duration
	)

	var final_rise := (
		popup_rise
		if rise < 0.0
		else rise
	)

	# IMPORTANT:
	# Set the correct position BEFORE adding the node.
	# This prevents the popup from starting at (0, 0).

	popup.initialize(
		message,
		color,
		world_position.round(),
		final_scale,
		final_duration,
		final_rise
	)

	scene.add_child(popup)


# =====================================================
# DAMAGE NUMBERS
# =====================================================

func show_damage(
	amount: int,
	world_position: Vector2,
	damage_type: String = "enemy"
) -> void:

	var label_color := Color.WHITE
	var message := "-" + str(amount)
	var scale_value := pixel_text_scale

	match damage_type:

		"player":
			label_color = Color("#ff5555")
			shake_camera(player_shake_strength)

		"critical":
			label_color = Color("#ffdc45")
			message = "CRIT -" + str(amount)
			scale_value = pixel_text_scale + 0.5
			shake_camera(critical_shake_strength)

		_:
			label_color = Color.WHITE
			shake_camera(normal_shake_strength)

	_spawn_pixel_text(
		message,
		world_position,
		label_color,
		-1.0,
		-1.0,
		scale_value
	)


# =====================================================
# COMBO
# =====================================================

func register_combo_hit(world_position: Vector2) -> void:

	combo_count += 1
	combo_timer = combo_reset_time

	if combo_count >= 2:

		var combo_message := str(combo_count) + " HIT!"

		if combo_count >= 10:
			combo_message = str(combo_count) + " COMBO!"

		_spawn_pixel_text(
			combo_message,
			world_position + Vector2(0, -16),
			Color("#ffd84a"),
			0.7,
			14.0,
			pixel_text_scale
		)


func reset_combo() -> void:
	combo_count = 0
	combo_timer = 0.0


# =====================================================
# XP REWARD
# =====================================================

func show_xp(
	amount: int,
	world_position: Vector2
) -> void:

	_spawn_pixel_text(
		"+" + str(amount) + " XP",
		world_position + Vector2(0, -18),
		Color("#64ff91"),
		0.8,
		22.0,
		pixel_text_scale
	)


# =====================================================
# CAMERA SHAKE
# =====================================================

func shake_camera(strength: float = -1.0) -> void:

	var camera := get_viewport().get_camera_2d()

	if camera == null:
		return

	if shake_timer <= 0.0 or camera != active_camera:

		active_camera = camera
		original_camera_offset = camera.offset

	var requested_strength := (
		normal_shake_strength
		if strength < 0.0
		else strength
	)

	shake_strength = maxf(
		shake_strength,
		requested_strength
	)

	shake_timer = maxf(
		shake_timer,
		shake_duration
	)


func stop_shake() -> void:

	if is_instance_valid(active_camera):
		active_camera.offset = original_camera_offset

	active_camera = null
	shake_timer = 0.0
	shake_strength = 0.0


# =====================================================
# HIT PARTICLES
# =====================================================

func spawn_hit_particles(
	world_position: Vector2,
	particle_color: Color = Color.WHITE
) -> void:

	var scene := get_tree().current_scene

	if scene == null:
		return

	var burst = HIT_BURST_SCRIPT.new()

	burst.particle_color = particle_color
	burst.particle_count = 7
	burst.particle_speed = 38.0

	scene.add_child(burst)
	burst.global_position = world_position


func spawn_death_particles(world_position: Vector2) -> void:

	var scene := get_tree().current_scene

	if scene == null:
		return

	var burst = HIT_BURST_SCRIPT.new()

	burst.particle_color = Color("#b8b8b8")
	burst.particle_count = 14
	burst.particle_speed = 55.0

	scene.add_child(burst)
	burst.global_position = world_position
