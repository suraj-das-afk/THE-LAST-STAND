
extends Node2D

# APEX LAST STAND - CRISP PIXEL COMBAT TEXT

const GLYPHS := {
	"A": ["010", "101", "111", "101", "101"],
	"B": ["110", "101", "110", "101", "110"],
	"C": ["011", "100", "100", "100", "011"],
	"D": ["110", "101", "101", "101", "110"],
	"E": ["111", "100", "110", "100", "111"],
	"F": ["111", "100", "110", "100", "100"],
	"G": ["011", "100", "101", "101", "011"],
	"H": ["101", "101", "111", "101", "101"],
	"I": ["111", "010", "010", "010", "111"],
	"J": ["001", "001", "001", "101", "010"],
	"K": ["101", "101", "110", "101", "101"],
	"L": ["100", "100", "100", "100", "111"],
	"M": ["101", "111", "111", "101", "101"],
	"N": ["101", "111", "111", "111", "101"],
	"O": ["010", "101", "101", "101", "010"],
	"P": ["110", "101", "110", "100", "100"],
	"Q": ["010", "101", "101", "111", "011"],
	"R": ["110", "101", "110", "101", "101"],
	"S": ["011", "100", "010", "001", "110"],
	"T": ["111", "010", "010", "010", "010"],
	"U": ["101", "101", "101", "101", "111"],
	"V": ["101", "101", "101", "101", "010"],
	"W": ["101", "101", "111", "111", "101"],
	"X": ["101", "101", "010", "101", "101"],
	"Y": ["101", "101", "010", "010", "010"],
	"Z": ["111", "001", "010", "100", "111"],
	"0": ["111", "101", "101", "101", "111"],
	"1": ["010", "110", "010", "010", "111"],
	"2": ["110", "001", "010", "100", "111"],
	"3": ["110", "001", "010", "001", "110"],
	"4": ["101", "101", "111", "001", "001"],
	"5": ["111", "100", "110", "001", "110"],
	"6": ["011", "100", "110", "101", "010"],
	"7": ["111", "001", "010", "010", "010"],
	"8": ["010", "101", "010", "101", "010"],
	"9": ["010", "101", "011", "001", "110"],
	"+": ["000", "010", "111", "010", "000"],
	"-": ["000", "000", "111", "000", "000"],
	"!": ["010", "010", "010", "000", "010"],
	" ": ["000", "000", "000", "000", "000"]
}

var message: String = "-10"
var text_color: Color = Color.WHITE
var pixel_scale: int = 2
var lifetime: float = 0.62
var rise_pixels: float = 18.0

var age: float = 0.0
var start_position: Vector2 = Vector2.ZERO
var initialized: bool = false


func initialize(
	new_message: String,
	new_color: Color,
	new_position: Vector2,
	new_scale: int,
	new_lifetime: float,
	new_rise: float
) -> void:
	message = new_message
	text_color = new_color
	pixel_scale = maxi(1, new_scale)
	lifetime = maxf(0.05, new_lifetime)
	rise_pixels = new_rise

	position = new_position.round()
	start_position = position
	initialized = true


func _ready() -> void:
	z_index = 100
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	if not initialized:
		start_position = position.round()

	queue_redraw()


func _process(delta: float) -> void:
	age += delta

	if age >= lifetime:
		queue_free()
		return

	var progress := age / lifetime

	position = (
		start_position
		+ Vector2(0, -rise_pixels * progress)
	).round()

	queue_redraw()


func _draw() -> void:
	var scale_value := maxi(1, pixel_scale)
	var char_advance := 4 * scale_value

	var total_width := maxi(
		0,
		message.length() * char_advance - scale_value
	)

	var cursor_x := -int(total_width / 2)

	var fade := 1.0

	if age > lifetime * 0.55:
		fade = 1.0 - (
			(age - lifetime * 0.55)
			/ (lifetime * 0.45)
		)

	var color := text_color
	color.a *= clampf(fade, 0.0, 1.0)

	for character in message.to_upper():

		var glyph: Array = GLYPHS.get(
			character,
			GLYPHS[" "]
		)

		for row in range(5):
			var pattern: String = glyph[row]

			for column in range(3):

				if pattern.substr(column, 1) != "1":
					continue

				var pixel_rect := Rect2(
					Vector2(
						cursor_x + column * scale_value,
						row * scale_value
					),
					Vector2(scale_value, scale_value)
				)

				draw_rect(
					pixel_rect,
					Color(0, 0, 0, color.a)
				)

				draw_rect(
					pixel_rect,
					color
				)

		cursor_x += char_advance
