extends Node2D

# para las partículas que viajan del regalo abierto fallido a la nueva ubicación
signal contenido_reubicado(
	source: Regalo,
	destination: Regalo
)

## Susto que aparece al fallar un minijuego de regalo.
@export var gift_scare: DatosSusto

@onready var jugador: Jugador = $YSort/Jugador
@onready var gift_minigame: MinijuegoRegalo = $HUD/MinijuegoRegalo
@onready var scare_effect: Susto = $HUD/Susto
@onready var regalos_del_mapa: Array[Node] = get_tree().get_nodes_in_group(Regalo.GROUP)

var _pending_failed_gift: Regalo = null
var _gift_failure_waiting_for_scare := false

var _scare_player: Jugador = null
var _scare_data: DatosSusto = null

const GIFT_RELOCATION_EFFECT := preload(
	"res://scenes/efecto_de_reubicado.tscn"
)

func _ready() -> void:
	var gifts := get_tree().get_nodes_in_group(Regalo.GROUP)
	Partida.iniciar_si_hace_falta(gifts.size())
	_connect_gifts(gifts)
	_connect_minigame_and_scare()


func _connect_gifts(gifts: Array[Node]) -> void:
	for node in gifts:
		var gift := node as Regalo

		if gift == null:
			continue

		gift.carga_cambiada.connect(_on_gift_charge_progress_changed)
		gift.desafio_solicitado.connect(_on_gift_challenge_requested)


func _connect_minigame_and_scare() -> void:
	gift_minigame.reto_ganado.connect(_cuando_reto_ganado)
	gift_minigame.reto_fallido.connect(_cuando_reto_fallido)
	gift_minigame.pieza_ganada.connect(Partida.registrar_pieza)
	scare_effect.terminado.connect(_on_scare_effect_finished)


func _on_gift_charge_progress_changed(
	gift: Regalo,
	progress: float
) -> void:
	gift_minigame.actualizar_vista_previa(gift, progress)


func _on_gift_challenge_requested(
	gift: Regalo,
	player: Jugador
) -> void:
	gift_minigame.iniciar_desafio(gift, player)


func _cuando_reto_ganado(
	gift: Regalo,
	player: Jugador
) -> void:
	if not is_instance_valid(gift):
		return

	if not is_instance_valid(player):
		return

	gift.abrir_vacio()
	Partida.registrar_regalo()
	player.terminar_desafio_regalo()


func _cuando_reto_fallido(
	gift: Regalo,
	player: Jugador
) -> void:
	_pending_failed_gift = gift
	_gift_failure_waiting_for_scare = true

	if is_instance_valid(gift):
		gift.abrir_vacio()

	provocar_susto(player, gift_scare)


# --- Susto ---

# Comienza un susto: el jugador queda quieto mientras se muestra el screamer
# y, al terminar, entra en estado de susto (ver _on_scare_effect_finished).
func provocar_susto(player: Jugador, datos: DatosSusto) -> void:
	if not is_instance_valid(player) or not player.comenzar_susto():
		return

	# Se guardan antes de mostrar, por si el screamer termina de inmediato.
	_scare_player = player
	_scare_data = datos

	scare_effect.mostrar_susto(datos)


func _on_scare_effect_finished() -> void:
	if _gift_failure_waiting_for_scare:
		_terminar_fallo_de_regalo()

	if is_instance_valid(_scare_player):
		_scare_player.asustarse(_scare_data)

	_scare_player = null
	_scare_data = null


# Cierra el minijuego fallido y muda el contenido del regalo a otra caja vacía.
func _terminar_fallo_de_regalo() -> void:
	_gift_failure_waiting_for_scare = false

	gift_minigame.terminar_susto_de_fallo()

	if is_instance_valid(_pending_failed_gift):
		var source := _pending_failed_gift
		var destination := _choose_open_empty_gift(source)

		if not is_instance_valid(destination):
			push_warning("No se halló otra caja vacía; se usará la misma")
			destination = source

		destination.rellenar_con_contenido()

		# Efecto visual del contenido mudándose al nuevo regalo.
		# Solo si hubo mudanza real (el fallback usa source == destination).
		if source != destination:
			var effect := GIFT_RELOCATION_EFFECT.instantiate()
			add_child(effect)
			effect.play(source.global_position, destination.global_position)

		contenido_reubicado.emit(source, destination)

	_pending_failed_gift = null


func _choose_open_empty_gift(excluded: Regalo) -> Regalo:
	var candidates: Array[Regalo] = []

	for node in regalos_del_mapa:
		var gift := node as Regalo

		if gift == null or gift == excluded:
			continue

		if gift.esta_abierto_vacio():
			candidates.append(gift)

	if candidates.is_empty():
		return null

	return candidates.pick_random()


# TEMPORAL: la tecla J provoca un susto sin pasar por un minijuego.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J:
		provocar_susto(jugador, gift_scare)
