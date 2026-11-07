extends Control
class_name RellenoDeBarra
## Relleno de una barra horizontal con el último píxel parcialmente transparente.
## Así la barra avanza de forma suave aunque cada píxel represente varios segundos.

@export var fill_color := Color(0.443, 0.89, 1.0, 0.863)

## Proporción llena de la barra (0.0 a 1.0).
var ratio := 1.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var filled_pixels := size.x * ratio
	var whole_pixels := floorf(filled_pixels)
	var fraction := filled_pixels - whole_pixels

	# Parte completamente llena.
	draw_rect(Rect2(0.0, 0.0, whole_pixels, size.y), fill_color)

	# Último píxel: su opacidad es proporcional a lo que le falta para llenarse.
	if fraction > 0.0 and whole_pixels < size.x:
		var edge_color := fill_color
		edge_color.a *= fraction
		draw_rect(Rect2(whole_pixels, 0.0, 1.0, size.y), edge_color)
