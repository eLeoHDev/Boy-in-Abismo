extends Control
class_name Rompecabezas
## Rompecabezas del HUD: muestra cuántas piezas lleva el jugador.
## Se oculta mientras dura un reto de regalo (ahí van las cruces de error).
## Al completarse espera a que el minijuego y el susto se hayan ido, resalta el rompecabezas
## lleno, lo vacía y avisa con «celebracion_terminada».


# --- Señales ---

signal celebracion_terminada


# --- Parámetros ---

@export_range(0.0, 1.0, 0.05) var fade_duration := 0.15

@export_group("Celebración")
## Segundos que se ve el rompecabezas completo antes de destacarlo.
@export_range(0.0, 2.0, 0.05) var hold_duration := 0.3
@export_range(0.05, 2.0, 0.05) var glow_duration := 0.55
@export_range(1.0, 8.0, 0.1) var glow_max_scale := 2.5
@export var glow_tint := Color(1.0, 0.94, 0.75, 0.45)


# --- Nodos ---

@onready var piezas: Sprite2D = $Piezas
@onready var resplandor: Sprite2D = $Resplandor


# --- Variables de estado ---

## Nodos que, mientras estén visibles, retrasan la celebración (minijuego, susto).
var pantallas_bloqueantes: Array[CanvasItem] = []

var _needed := 4
var _is_celebrating := false
## Cantidad que se mostrará al terminar la celebración.
var _pending_count := 0
var _visibility_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# El resplandor es una copia del sprite: hereda su textura, grilla y posición.
	resplandor.texture = piezas.texture
	resplandor.hframes = piezas.hframes
	resplandor.vframes = piezas.vframes
	resplandor.position = piezas.position
	resplandor.visible = false


# --- Visibilidad ---

# Muestra u oculta el rompecabezas (se oculta durante un reto de regalo).
func mostrar(show_puzzle: bool) -> void:
	if is_instance_valid(_visibility_tween):
		_visibility_tween.kill()

	if show_puzzle:
		visible = true

	_visibility_tween = create_tween()
	_visibility_tween.tween_property(
		self, "modulate:a", 1.0 if show_puzzle else 0.0, fade_duration
	)

	if not show_puzzle:
		_visibility_tween.tween_callback(hide)


# Centro del sprite en coordenadas del canvas (destino del vuelo de la pieza).
func posicion_central_en_canvas() -> Vector2:
	return piezas.get_global_transform_with_canvas().origin


# --- Piezas ---

# Muestra la cantidad indicada (al empezar o al reiniciar la partida).
func establecer_piezas(count: int, needed: int) -> void:
	_needed = needed
	_mostrar_cuadro(count)


# Conectada a Partida: se llama cuando la pieza ya llegó al rompecabezas.
func actualizar_piezas(count: int, needed: int) -> void:
	_needed = needed

	# Durante la celebración el cambio se guarda para mostrarlo después.
	if _is_celebrating:
		_pending_count = count
		return

	_mostrar_cuadro(count)

	if count >= needed:
		_celebrar()


# Cuadro de la grilla que corresponde a una cantidad de piezas
# (0 = vacío, el último = completo).
func _mostrar_cuadro(count: int) -> void:
	var last_frame := piezas.hframes * piezas.vframes - 1
	var ratio := float(count) / float(maxi(_needed, 1))
	piezas.frame = clampi(roundi(ratio * last_frame), 0, last_frame)


# --- Celebración ---

# El mismo sprite sale semitransparente por detrás, crece hasta desaparecer
# y después el rompecabezas vuelve a mostrarse vacío.
func _celebrar() -> void:
	_is_celebrating = true
	_pending_count = 0

	await _esperar_pantalla_libre()
	await get_tree().create_timer(hold_duration).timeout

	resplandor.frame = piezas.frame
	resplandor.scale = Vector2.ONE
	resplandor.modulate = glow_tint
	resplandor.visible = true

	var tween := create_tween().set_parallel(true)

	tween.tween_property(
		resplandor, "scale", Vector2.ONE * glow_max_scale, glow_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(resplandor, "modulate:a", 0.0, glow_duration)

	await tween.finished

	resplandor.visible = false
	_mostrar_cuadro(_pending_count)

	_is_celebrating = false
	celebracion_terminada.emit()


func _esperar_pantalla_libre() -> void:
	while _hay_pantalla_bloqueante():
		await get_tree().process_frame


func _hay_pantalla_bloqueante() -> bool:
	for screen in pantallas_bloqueantes:
		if is_instance_valid(screen) and screen.visible:
			return true

	return false
