extends CanvasLayer

@onready var progreso_regalo: TextureProgressBar = $ProgresoRegalo
@onready var barra_de_tiempo: TextureProgressBar = $BarraDeTiempo
@onready var relleno_de_tiempo: RellenoDeBarra = $BarraDeTiempo/Relleno

var _progress_tween: Tween
var _has_initialized_progress := false


func _ready() -> void:
	_preparar_regalos()
	_preparar_barra_de_tiempo()


# --- Regalos ---

func _preparar_regalos() -> void:
	progreso_regalo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progreso_regalo.step = 0.01

	Partida.cantidad_de_regalos_cambiada.connect(_al_cambiar_cantidad_de_regalos)

	# Estado inicial, por si la señal ya se emitió antes de conectarnos.
	_al_cambiar_cantidad_de_regalos(Partida.gifts_collected, Partida.gifts_total)


func _al_cambiar_cantidad_de_regalos(
	collected: int,
	total: int
) -> void:
	progreso_regalo.max_value = maxf(float(total), 1.0)

	if not _has_initialized_progress:
		progreso_regalo.value = float(collected)
		_has_initialized_progress = true
	else:
		if is_instance_valid(_progress_tween):
			if _progress_tween.is_running():
				_progress_tween.kill()

		_progress_tween = create_tween()

		_progress_tween.tween_property(
			progreso_regalo,
			"value",
			float(collected),
			0.45
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# --- Tiempo ---

func _preparar_barra_de_tiempo() -> void:
	barra_de_tiempo.mouse_filter = Control.MOUSE_FILTER_IGNORE

	Partida.tiempo_cambiado.connect(_al_cambiar_tiempo)

	# Estado inicial, por si la señal ya se emitió antes de conectarnos.
	_al_cambiar_tiempo(Partida.time_left, Partida.max_time)


func _al_cambiar_tiempo(time_left: float, max_time: float) -> void:
	if max_time <= 0.0:
		return

	relleno_de_tiempo.ratio = time_left / max_time
