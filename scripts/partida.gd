extends Node
## Estado general de la partida: reloj, estado y cuenta de regalos.
## Se registra como autoload con el nombre «Partida».
## Desde fuera, el tiempo solo se modifica con sumar_tiempo() y restar_tiempo().


# --- Señales ---

signal tiempo_cambiado(time_left: float, max_time: float)
signal tiempo_agotado
signal estado_cambiado(new_state: GameState)
signal cantidad_de_regalos_cambiada(collected: int, total: int)
signal todos_los_regalos_recogidos


# --- Estados ---

enum GameState { PLAYING, LOST, IN_HOUSE, WON }


# --- Variables de la partida ---

var state := GameState.PLAYING
var initialized := false

var max_time := 60.0 # provisional 300; se ajustará al probar el juego
var time_left := 60.0
## 1.0 = velocidad normal. Los sustos lo subirán para que el tiempo corra más rápido.
var time_multiplier := 1.0

var gifts_collected := 0
var gifts_total := 0


# --- Inicio de partida ---

# Comienza una partida desde cero (tiempo, estado y regalos).
func iniciar_partida(total: int) -> void:
	state = GameState.PLAYING
	time_left = max_time
	time_multiplier = 1.0

	gifts_collected = 0
	gifts_total = maxi(total, 0)
	initialized = true

	tiempo_cambiado.emit(time_left, max_time)
	estado_cambiado.emit(state)
	cantidad_de_regalos_cambiada.emit(gifts_collected, gifts_total)


# Inicia solamente si todavía no existe una partida.
func iniciar_si_hace_falta(total: int) -> void:
	if initialized:
		return

	iniciar_partida(total)


# --- Reloj ---

func _process(delta: float) -> void:
	# El tiempo solo corre mientras se juega (en la casa y en los finales se detiene).
	if not initialized or state != GameState.PLAYING:
		return

	_cambiar_tiempo(-delta * time_multiplier)


func restar_tiempo(seconds: float) -> void:
	if state != GameState.PLAYING:
		return

	_cambiar_tiempo(-seconds)


func sumar_tiempo(seconds: float) -> void:
	if state != GameState.PLAYING:
		return

	_cambiar_tiempo(seconds)


func _cambiar_tiempo(amount: float) -> void:
	time_left = clampf(time_left + amount, 0.0, max_time)
	tiempo_cambiado.emit(time_left, max_time)

	if time_left <= 0.0:
		# Primero el estado, así quien escuche tiempo_agotado ya lo ve como perdida.
		establecer_estado(GameState.LOST)
		tiempo_agotado.emit()


# --- Estado de la partida ---

func establecer_estado(new_state: GameState) -> void:
	if new_state == state:
		return

	state = new_state
	print("Estado de la partida: ", GameState.keys()[state]) # TEMPORAL: para depurar
	estado_cambiado.emit(state)


# --- Regalos ---

# Registra una recompensa conseguida.
func registrar_regalo() -> void:
	if gifts_collected >= gifts_total:
		return

	gifts_collected += 1

	cantidad_de_regalos_cambiada.emit(gifts_collected, gifts_total)

	if gifts_total > 0 and gifts_collected >= gifts_total:
		todos_los_regalos_recogidos.emit()


# Devuelve cuántos regalos faltan.
func regalos_restantes() -> int:
	return maxi(gifts_total - gifts_collected, 0)
