
extends Node2D

var display_text: String = ""
var display_color: Color = Color.WHITE
var font_size: int = 9
var rise_distance: float = 22.0
var duration: float = 0.55

var elapsed: float = 0.0
var start_position: Vector2 = Vector2.ZERO


func setup(
	text_value: String,
	color_value: Color,
	size_value: int = 9,
	rise_value: float = 22.0,
	duration_value: float = 0.55
) -> void:
	display_text = text_value
	display_color = color_value
	font_size = size_value
	rise_distance = rise_value
	duration = duration_value


func _ready() -> void:
	start_position = position
	z_index = 100
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	elapsed += delta

	var progress := clampf(elapsed / duration, 0.0, 1.0)

	position = (start_position + Vector2(0, -rise_distance * progress)).round()

	queue_redraw()

	if elapsed >= duration:
		queue_free()


func _draw() -> void:
	var font := ThemeDB.fallback_font

	if font == null:
		return

	var alpha := 1.0 - clampf(elapsed / duration, 0.0, 1.0)
	var color := display_color
	color.a = alpha

	var text_width := font.get_string_size(
		display_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size
	).x

	var text_position := Vector2(
		-round(text_width / 2.0),
		0
	)

	draw_string(
		font,
		text_position + Vector2(1, 1),
		display_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		Color(0, 0, 0, alpha)
	)

	draw_string(
		font,
		text_position,
		display_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		color
	)
