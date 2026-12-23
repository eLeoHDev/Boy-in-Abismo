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
signal multiplicador_de_tiempo_cambiado(multiplier: float)
signal cantidad_de_hongos_cambiada(lit: int, total: int)
signal todos_los_hongos_encendidos
signal cantidad_de_piezas_cambiada(pieces: int, needed: int)


# --- Estados ---

enum GameState { PLAYING, LOST, IN_HOUSE, WON }


# --- Variables de la partida ---

var state := GameState.PLAYING
var initialized := false

var max_time := 130.0 # provisional 130
## Tiempo con el que empieza cada partida. Un valor negativo = empezar con max_time.
## Sirve para pruebas (p. ej. max_time 80 y start_time 40).
var start_time := -1.0
var time_left := 80.0
## 1.0 = velocidad normal. Los sustos lo subirán para que el tiempo corra más rápido.
var time_multiplier := 1.0

var gifts_collected := 0
var gifts_total := 0

## Piezas del rompecabezas que lleva el jugador y cuántas hacen falta para completarlo.
var pieces_collected := 0
var pieces_needed := 4

# Los hongos se registran solos al entrar en el árbol (ver registrar_hongo()).
var mushrooms_lit := 0
var mushrooms_total := 0


# --- Inicio de partida ---

# Comienza una partida desde cero (tiempo, estado y regalos).
func iniciar_partida(total: int) -> void:
	state = GameState.PLAYING
	time_left = max_time if start_time < 0.0 else minf(start_time, max_time)
	restablecer_multiplicador_de_tiempo()

	gifts_collected = 0
	gifts_total = maxi(total, 0)
	pieces_collected = 0
	initialized = true

	tiempo_cambiado.emit(time_left, max_time)
	estado_cambiado.emit(state)
	cantidad_de_regalos_cambiada.emit(gifts_collected, gifts_total)
	cantidad_de_piezas_cambiada.emit(pieces_collected, pieces_needed)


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


# El multiplicador solo afecta al paso normal del tiempo, no a restar_tiempo().
func establecer_multiplicador_de_tiempo(multiplier: float) -> void:
	time_multiplier = maxf(multiplier, 0.0)
	multiplicador_de_tiempo_cambiado.emit(time_multiplier)


func restablecer_multiplicador_de_tiempo() -> void:
	time_multiplier = 1.0
	multiplicador_de_tiempo_cambiado.emit(time_multiplier)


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



# --- Rompecabezas ---

# Suma una pieza. Al llegar a las necesarias se emite la cuenta completa
# (pieces == needed) y el contador vuelve a empezar de cero.
func registrar_pieza() -> void:
	pieces_collected += 1
	cantidad_de_piezas_cambiada.emit(pieces_collected, pieces_needed)

	if pieces_collected >= pieces_needed:
		pieces_collected = 0


# --- Hongos ---

# Cada hongo se registra al entrar en el árbol y se quita al salir. Así la cuenta
# no depende del orden de carga ni de cómo se coloquen (a mano o como teselas),
# y se corrige sola al recargar el mapa.
func registrar_hongo() -> void:
	mushrooms_total += 1
	cantidad_de_hongos_cambiada.emit(mushrooms_lit, mushrooms_total)


func eliminar_hongo(was_lit: bool) -> void:
	mushrooms_total = maxi(mushrooms_total - 1, 0)

	if was_lit:
		mushrooms_lit = maxi(mushrooms_lit - 1, 0)

	cantidad_de_hongos_cambiada.emit(mushrooms_lit, mushrooms_total)


# Un hongo se acaba de encender (true) o de apagar (false).
func registrar_cambio_de_hongo(is_lit: bool) -> void:
	mushrooms_lit = clampi(
		mushrooms_lit + (1 if is_lit else -1), 0, mushrooms_total
	)

	cantidad_de_hongos_cambiada.emit(mushrooms_lit, mushrooms_total)

	if is_lit and mushrooms_total > 0 and mushrooms_lit >= mushrooms_total:
		todos_los_hongos_encendidos.emit()
