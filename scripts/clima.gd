extends Node
class_name Clima
## Clima del mapa: rayos aleatorios (destello de la pantalla y trueno).
## La lluvia suena con su propio AudioStreamPlayer (autoplay) en el bus «Ambiente».


# --- Parámetros ---

## CanvasModulate que oscurece el mapa. Su color se lleva hacia el destello y vuelve.
@export var oscuridad: CanvasModulate

@export_group("Rayos")
## Segundos mínimos y máximos entre un rayo y el siguiente.
@export_range(1.0, 120.0, 0.5) var min_interval := 12.0
@export_range(1.0, 120.0, 0.5) var max_interval := 35.0
@export var flash_color := Color.WHITE
## Cuánto se acerca el color del mapa al del destello en el pico (1 = por completo).
@export_range(0.0, 1.0, 0.05) var flash_strength := 1.0
## Segundos que tarda el destello en apagarse del todo.
@export_range(0.1, 2.0, 0.05) var flash_fade_duration := 0.55

@export_group("Trueno")
## El trueno llega un rato después del destello, como si el rayo cayera lejos.
@export_range(0.0, 5.0, 0.1) var thunder_delay_min := 0.4
@export_range(0.0, 5.0, 0.1) var thunder_delay_max := 1.8
## Cada trueno suena entre 0 y esta cantidad de decibelios más bajo que el volumen base.
@export_range(0.0, 12.0, 0.5) var thunder_volume_variation := 4.0


# --- Nodos ---

@onready var sonido_trueno: AudioStreamPlayer = $SonidoTrueno


# --- Variables de estado ---

var _base_thunder_volume := 0.0
var _base_color := Color.WHITE
var _is_flashing := false
var _flash_tween: Tween


func _ready() -> void:
	if oscuridad == null:
		push_warning("Clima: falta asignar el CanvasModulate «Oscuridad»; no habrá rayos.")
		return

	_base_thunder_volume = sonido_trueno.volume_db
	_programar_proximo_rayo()


# --- Rayos ---

func _programar_proximo_rayo() -> void:
	var wait_time := randf_range(min_interval, maxf(max_interval, min_interval))

	# process_always = false: el temporizador respeta la pausa (p. ej. la pantalla final).
	get_tree().create_timer(wait_time, false).timeout.connect(_caer_rayo, CONNECT_ONE_SHOT)


func _caer_rayo() -> void:
	_destellar()
	_sonar_trueno()
	_programar_proximo_rayo()


# Destello doble: sube de golpe, baja un poco, vuelve a subir y se apaga despacio.
func _destellar() -> void:
	if _is_flashing or not is_instance_valid(oscuridad):
		return

	_is_flashing = true
	_base_color = oscuridad.color

	_flash_tween = create_tween()
	_flash_tween.tween_method(_aplicar_destello, 0.0, 1.0, 0.05)
	_flash_tween.tween_method(_aplicar_destello, 1.0, 0.2, 0.10)
	_flash_tween.tween_method(_aplicar_destello, 0.2, 0.85, 0.05)
	_flash_tween.tween_method(
		_aplicar_destello, 0.85, 0.0, flash_fade_duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_callback(_terminar_destello)


# amount: 0 = color normal del mapa, 1 = color del destello (a la fuerza configurada).
func _aplicar_destello(amount: float) -> void:
	if is_instance_valid(oscuridad):
		oscuridad.color = _base_color.lerp(flash_color, amount * flash_strength)


func _terminar_destello() -> void:
	if is_instance_valid(oscuridad):
		oscuridad.color = _base_color

	_is_flashing = false


# --- Trueno ---

func _sonar_trueno() -> void:
	var delay := randf_range(thunder_delay_min, maxf(thunder_delay_max, thunder_delay_min))
	await get_tree().create_timer(delay, false).timeout

	sonido_trueno.volume_db = _base_thunder_volume - randf_range(0.0, thunder_volume_variation)
	sonido_trueno.play()
