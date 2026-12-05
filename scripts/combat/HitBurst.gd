
extends Node2D
class_name HitBurst

var particle_color: Color = Color.WHITE
var particle_count: int = 7
var particle_speed: float = 38.0

var particle_positions: Array[Vector2] = []
var particle_velocities: Array[Vector2] = []

var lifetime: float = 0.28
var elapsed: float = 0.0


func _ready() -> void:

	for i in range(particle_count):
		var angle := randf_range(0.0, TAU)
		var direction := Vector2.RIGHT.rotated(angle)

		particle_positions.append(Vector2.ZERO)
		particle_velocities.append(
			direction * randf_range(
				particle_speed * 0.5,
				particle_speed
			)
		)


func _process(delta: float) -> void:

	elapsed += delta

	if elapsed >= lifetime:
		queue_free()
		return

	for i in range(particle_positions.size()):
		particle_positions[i] += particle_velocities[i] * delta
		particle_velocities[i] = particle_velocities[i].move_toward(
			Vector2.ZERO,
			particle_speed * 2.0 * delta
		)

	queue_redraw()


func _draw() -> void:

	var alpha := 1.0 - (elapsed / lifetime)
	var draw_color := particle_color
	draw_color.a = alpha

	for particle_position in particle_positions:
		draw_rect(
			Rect2(particle_position.round(), Vector2(2, 2)),
			draw_color
		)
