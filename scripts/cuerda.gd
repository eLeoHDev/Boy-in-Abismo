
extends Area2D
class_name LlaveDeCuerda
## Mientras el jugador toca la llave, esta gira continuamente.
## Devuelve tiempo mientras el jugador está libre y el reloj no está al máximo.
## Al alejarse, termina la vuelta actual y vuelve al primer fotograma.


# --- Constantes ---

const GIRO := &"girar"


# --- Parámetros ---

## Segundos de tiempo recuperados por cada segundo real de «dar cuerda».
@export_range(1.0, 300.0, 1.0) var refill_rate := 40.0


# --- Nodos ---

@onready var visual: AnimatedSprite2D = $Visual


# --- Variables de estado ---

var _player: Jugador = null


func _ready() -> void:
	body_entered.connect(_al_entrar_cuerpo)
	body_exited.connect(_al_salir_cuerpo)

	# La animación debe terminar cada vuelta para poder decidir
	# si comienza otra o si la llave vuelve al estado de reposo.
	visual.animation_finished.connect(_al_terminar_vuelta)

	visual.stop()
	visual.frame = 0

	# Sin jugador encima no hay nada que procesar.
	set_process(false)


func _process(delta: float) -> void:
	if not _puede_dar_cuerda():
		return

	# Calculamos cuánto tiempo falta para llegar al máximo.
	var tiempo_disponible := Partida.max_time - Partida.time_left

	if tiempo_disponible <= 0.0:
		return

	# Recuperamos tiempo sin superar el límite.
	var tiempo_a_sumar: Variant = min(refill_rate * delta, tiempo_disponible)
	Partida.sumar_tiempo(tiempo_a_sumar)


# --- Condiciones ---

# Solo se da cuerda con el jugador libre y durante la partida.
# La animación, en cambio, depende únicamente del contacto.
func _puede_dar_cuerda() -> bool:
	return (
		is_instance_valid(_player)
		and Partida.state == Partida.GameState.PLAYING
		and _player.state == Jugador.PlayerState.FREE
	)


# --- Animación ---

# Inicia una vuelta completa desde el primer fotograma.
func _iniciar_vuelta() -> void:
	visual.frame = 0
	visual.play(GIRO)


# Se ejecuta al completar una vuelta.
func _al_terminar_vuelta() -> void:
	if is_instance_valid(_player):
		# El jugador sigue tocando la llave: comienza otra vuelta.
		_iniciar_vuelta()
	else:
		# El jugador se alejó: queda detenida en el primer fotograma.
		visual.stop()
		visual.frame = 0


# --- Detección del jugador ---

func _al_entrar_cuerpo(body: Node2D) -> void:
	if not body is Jugador:
		return

	_player = body

	# Comienza a girar si no hay una vuelta en curso.
	if not visual.is_playing():
		_iniciar_vuelta()

	set_process(true)


func _al_salir_cuerpo(body: Node2D) -> void:
	if body != _player:
		return

	_player = null

	# Dejamos que termine la vuelta actual.
	# No detenemos la animación aquí.
	set_process(false)
