extends Control
class_name RellenoDeBarra
## Relleno de una barra horizontal, dibujado en píxeles enteros.
## Puede mostrar una marca más oscura detrás (p. ej. el tiempo perdido)
## y un resplandor alrededor, si tiene un hijo ColorRect llamado «Resplandor».


# --- Constantes ---

const GLOW_SHADER := preload("res://shaders/resplandor_de_barra.gdshader")


# --- Parámetros ---

@export var fill_color := Color(0.443, 0.89, 1.0, 0.863)

@export_group("Marca")
## Color de la marca que queda detrás del relleno.
@export var ghost_color := Color(0.2, 0.4, 0.55, 0.9)

@export_group("Resplandor")
@export var glow_color := Color(0.4, 0.75, 1.0)
@export_range(0.0, 2.0, 0.05) var glow_intensity := 0.8
## Hasta dónde llega el resplandor, en píxeles de la barra.
@export_range(1.0, 32.0, 0.5) var glow_radius := 6.0


# --- Nodos ---

@onready var resplandor: ColorRect = get_node_or_null("Resplandor")


# --- Variables de estado ---

## Proporción llena de la barra (0.0 a 1.0).
var ratio := 1.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		queue_redraw()
		_actualizar_resplandor()

## Posición de la marca (0.0 a 1.0). Solo se ve la parte que sobrepasa al relleno.
var ghost_ratio := 0.0:
	set(value):
		ghost_ratio = clampf(value, 0.0, 1.0)
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if resplandor != null:
		var glow_material := ShaderMaterial.new()
		glow_material.shader = GLOW_SHADER
		resplandor.material = glow_material
		resplandor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Se dibuja detrás del relleno.
		resplandor.show_behind_parent = true

	_actualizar_resplandor()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_actualizar_resplandor()


func _draw() -> void:
	var filled_pixels := roundf(size.x * ratio)
	var ghost_pixels := roundf(size.x * ghost_ratio)

	# La marca solo se dibuja donde ya no hay relleno, para no mezclar colores.
	if ghost_pixels > filled_pixels:
		draw_rect(
			Rect2(filled_pixels, 0.0, ghost_pixels - filled_pixels, size.y),
			ghost_color
		)

	draw_rect(Rect2(0.0, 0.0, filled_pixels, size.y), fill_color)


# --- Resplandor ---

# Acomoda el rectángulo del resplandor alrededor de la barra y le pasa sus datos.
func _actualizar_resplandor() -> void:
	# Antes de _ready() todavía no existe el nodo.
	if resplandor == null:
		return

	var glow_material := resplandor.material as ShaderMaterial
	if glow_material == null:
		return

	resplandor.position = Vector2.ONE * -glow_radius
	resplandor.size = size + Vector2.ONE * glow_radius * 2.0

	# El resplandor sigue el mismo píxel donde termina el relleno.
	var snapped_fill := roundf(size.x * ratio) / maxf(size.x, 1.0)

	glow_material.set_shader_parameter("bar_size", size)
	glow_material.set_shader_parameter("margin", glow_radius)
	glow_material.set_shader_parameter("radius", glow_radius)
	glow_material.set_shader_parameter("fill", snapped_fill)
	glow_material.set_shader_parameter("glow_color", glow_color)
	glow_material.set_shader_parameter("intensity", glow_intensity)
