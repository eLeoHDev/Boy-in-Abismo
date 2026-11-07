extends Node
## Atajos de teclado globales, pensados para el desarrollo.
## Se registra como autoload con el nombre «Atajos».
## Las acciones se definen en Proyecto > Configuración del proyecto > Mapa de entrada:
##   atajo_pantalla_completa (tecla F)
##   atajo_salir (tecla Escape)


func _ready() -> void:
	# Tiene que seguir funcionando con el juego en pausa (p. ej. en la pantalla final).
	process_mode = Node.PROCESS_MODE_ALWAYS


# _input recibe la tecla antes que cualquier escena o control del juego.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"atajo_pantalla_completa"):
		_alternar_pantalla_completa()
	elif event.is_action_pressed(&"atajo_salir"):
		get_tree().quit()


func _alternar_pantalla_completa() -> void:
	var ventana := get_window()

	if ventana.mode == Window.MODE_FULLSCREEN:
		ventana.mode = Window.MODE_WINDOWED
	else:
		ventana.mode = Window.MODE_FULLSCREEN
