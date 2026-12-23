extends CanvasLayer

## Segundos que tarda la marca de tiempo perdido en alcanzar al relleno.
const GHOST_FALL_DURATION := 0.35

@onready var progreso_regalo: TextureProgressBar = $ProgresoRegalo
@onready var barra_de_tiempo: TextureProgressBar = $BarraDeTiempo
@onready var relleno_de_tiempo: RellenoDeBarra = $BarraDeTiempo/Relleno
@onready var rompecabezas: Rompecabezas = $Rompecabezas
@onready var indicador_de_regalo: IndicadorDeRegalo = $IndicadorDeRegalo
@onready var minijuego_regalo: MinijuegoRegalo = $MinijuegoRegalo
@onready var susto: Susto = $Susto

var _progress_tween: Tween
var _has_initialized_progress := false

var _ghost_tween: Tween
var _ghost_active := false


func _ready() -> void:
	_preparar_regalos()
	_preparar_barra_de_tiempo()
	_preparar_rompecabezas()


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
	Partida.multiplicador_de_tiempo_cambiado.connect(_al_cambiar_multiplicador_de_tiempo)

	# Estado inicial, por si la señal ya se emitió antes de conectarnos.
	_al_cambiar_tiempo(Partida.time_left, Partida.max_time)


func _al_cambiar_tiempo(time_left: float, max_time: float) -> void:
	if max_time <= 0.0:
		return

	relleno_de_tiempo.ratio = time_left / max_time



# --- Marca de tiempo perdido ---

# Con el tiempo acelerado (susto) la marca queda donde estaba el relleno;
# al volver a la velocidad normal baja hasta alcanzarlo.
func _al_cambiar_multiplicador_de_tiempo(multiplier: float) -> void:
	if multiplier > 1.0:
		_fijar_marca_de_tiempo()
	else:
		_soltar_marca_de_tiempo()


func _fijar_marca_de_tiempo() -> void:
	if _ghost_active:
		return

	if is_instance_valid(_ghost_tween):
		_ghost_tween.kill()

	_ghost_active = true
	relleno_de_tiempo.ghost_ratio = relleno_de_tiempo.ratio


func _soltar_marca_de_tiempo() -> void:
	if not _ghost_active:
		return

	_ghost_active = false

	if is_instance_valid(_ghost_tween):
		_ghost_tween.kill()

	var start_ratio := relleno_de_tiempo.ghost_ratio

	_ghost_tween = create_tween()

	# Baja de golpe hacia el relleno actual (se lee en cada paso, porque sigue cambiando).
	_ghost_tween.tween_method(
		_bajar_marca.bind(start_ratio),
		0.0,
		1.0,
		GHOST_FALL_DURATION
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	_ghost_tween.tween_callback(_terminar_marca)


func _bajar_marca(progress: float, start_ratio: float) -> void:
	relleno_de_tiempo.ghost_ratio = lerpf(
		start_ratio, relleno_de_tiempo.ratio, progress
	)


func _terminar_marca() -> void:
	relleno_de_tiempo.ghost_ratio = 0.0



# --- Rompecabezas e indicador de regalo ---

func _preparar_rompecabezas() -> void:
	# Los cambios del rompecabezas y el indicador esperan a que estas pantallas se vayan.
	rompecabezas.pantallas_bloqueantes.append(minijuego_regalo)
	rompecabezas.pantallas_bloqueantes.append(susto)
	indicador_de_regalo.pantallas_bloqueantes.append(minijuego_regalo)
	indicador_de_regalo.pantallas_bloqueantes.append(susto)

	Partida.cantidad_de_piezas_cambiada.connect(rompecabezas.actualizar_piezas)
	minijuego_regalo.desafio_activo_cambiado.connect(_al_cambiar_desafio_activo)
	rompecabezas.celebracion_terminada.connect(indicador_de_regalo.activar)

	# Estado inicial, por si la señal ya se emitió antes de conectarnos.
	rompecabezas.establecer_piezas(Partida.pieces_collected, Partida.pieces_needed)

	# Antes del primer regalo el indicador guía al jugador sin desaparecer por tiempo.
	if Partida.gifts_collected == 0:
		indicador_de_regalo.iniciar_tutorial()



# Mientras dura el reto aparecen las cruces de error en esa zona del HUD,
# así que el rompecabezas se oculta y vuelve para los resultados.
func _al_cambiar_desafio_activo(is_active: bool) -> void:
	rompecabezas.mostrar(not is_active)
