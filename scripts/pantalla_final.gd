extends CanvasLayer
## Pantalla provisional de final de partida (perdida o ganada).
## Pausa el juego y espera una tecla para volver a empezar.
## Se registra como autoload con el nombre «PantallaFinal», después de «Partida».


# --- Textos provisionales ---

const LOST_TEXT := "Se acabó el tiempo"
const WON_TEXT := "Lo lograste"


# --- Nodos ---

@onready var titulo: Label = $Centro/Textos/Titulo

var _is_active := false


func _ready() -> void:
	visible = false
	Partida.estado_cambiado.connect(_al_cambiar_estado)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_active:
		return

	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_reiniciar()


# --- Mostrar y reiniciar ---

func _al_cambiar_estado(new_state: int) -> void:
	if new_state == Partida.GameState.LOST:
		_mostrar(LOST_TEXT)
	elif new_state == Partida.GameState.WON:
		_mostrar(WON_TEXT)


func _mostrar(text: String) -> void:
	titulo.text = text
	visible = true
	_is_active = true

	# Congela todo el juego; este nodo sigue funcionando por ser PROCESS_MODE_ALWAYS.
	get_tree().paused = true


func _reiniciar() -> void:
	_is_active = false
	visible = false

	Partida.iniciar_partida(Partida.gifts_total)

	get_tree().paused = false
	get_tree().reload_current_scene()
