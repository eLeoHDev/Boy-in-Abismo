extends CharacterBody2D
class_name Jugador
## Personaje controlable: se mueve, flota, se esconde en los pozos
## y queda inmóvil durante un minijuego de regalo o un susto.


# --- Señales ---

signal estado_cambiado(new_state: PlayerState)


# --- Constantes ---

# Animaciones del sprite.
const QUIETO := &"quieto"
const ANDANDO := &"andando"
const FRENTE := &"frente"
const ASUSTADO := &"asustado"

const MOVE_ACTIONS: Array[StringName] = [
	&"mov_izq", &"mov_der", &"mov_arr", &"mov_aba"
]


# --- Estados ---

enum PlayerState {
	FREE,
	ENTERING_HIDE,
	HIDDEN,
	EXITING_HIDE,
	GIFT_CHALLENGE,
	JUMPSCARE,
	SCARED
}


# --- Parámetros ---

@export var sprite_jugador: AnimatedSprite2D
@export var speed := 116.0
@export var acceleration := 1700.0
@export var deceleration := 950.0
@export var float_height := 1.0
@export var float_speed := 6.0

@export_group("Sombra")
@export var sombra: Sprite2D
@export var shadow_base_scale := 1.0 ## escala base
@export_range(0.0, 1.0, 0.05) var shadow_min_scale := 0.6 ## achicamiento al estar arriba del todo.
@export_range(0.0, 1.0, 0.05) var shadow_base_alpha := 1.0 ## opacidad base
@export_range(0.0, 1.0, 0.05) var shadow_min_alpha := 0.5 ## desvanecimiento al estar arriba del todo.


# --- Nodos ---

@onready var luz: PointLight2D = $Luz


# --- Variables de estado ---

var state := PlayerState.FREE

var _current_hide: Escondite = null

var _float_time := 0.0
var _sprite_start_position := Vector2.ZERO

var _facing_right := false
var _is_turning := false

## Segundos que le quedan al estado de susto.
var _scared_time_left := 0.0


func _ready() -> void:
	_sprite_start_position = sprite_jugador.position
	sprite_jugador.animation_finished.connect(_al_terminar_animacion)

	if not sprite_jugador.sprite_frames.has_animation(ASUSTADO):
		push_warning("Falta la animación «asustado» en el sprite del jugador.")


func _physics_process(delta: float) -> void:
	match state:
		PlayerState.FREE:
			_procesar_libre(delta)
		PlayerState.HIDDEN:
			_procesar_escondido()
		PlayerState.SCARED:
			_procesar_asustado(delta)
		_:
			# Entrando o saliendo del pozo, en un minijuego o durante el screamer:
			# sin movimiento.
			velocity = Vector2.ZERO


# --- Estado ---

# Único punto de cambio de estado: aquí se engancharán sonidos, el susto, etc.
func _cambiar_estado(new_state: PlayerState) -> void:
	if new_state == state:
		return

	state = new_state
	estado_cambiado.emit(state)


# --- Movimiento ---

func _procesar_libre(delta: float) -> void:
	var direction := Input.get_vector(
		"mov_izq", "mov_der", "mov_arr", "mov_aba"
	)

	_aplicar_movimiento(direction, delta)

	# Una colisión puede haber iniciado el escondite durante move_and_slide().
	if state != PlayerState.FREE:
		return

	_iniciar_giro_si_hace_falta(direction)
	_actualizar_animacion(direction)
	_actualizar_flotacion(delta)


func _aplicar_movimiento(direction: Vector2, delta: float) -> void:
	var target := direction * speed
	var rate := acceleration if direction != Vector2.ZERO else deceleration

	velocity = velocity.move_toward(target, rate * delta)
	move_and_slide()


# --- Giro y animación ---

func _iniciar_giro_si_hace_falta(direction: Vector2) -> void:
	if _is_turning or direction.x == 0.0:
		return

	var wants_right := direction.x > 0.0

	if wants_right != _facing_right:
		_facing_right = wants_right
		_is_turning = true
		sprite_jugador.play(FRENTE)


func _actualizar_animacion(direction: Vector2) -> void:
	if _is_turning:
		return

	if direction != Vector2.ZERO:
		sprite_jugador.play(ANDANDO)
	else:
		sprite_jugador.play(QUIETO)


# Al terminar el cuadro de frente se completa el giro.
func _al_terminar_animacion() -> void:
	if not _is_turning or sprite_jugador.animation != FRENTE:
		return

	sprite_jugador.flip_h = _facing_right
	_is_turning = false


# Cancela un giro en curso dejando al personaje mirando hacia donde iba.
func _cancelar_giro() -> void:
	if not _is_turning:
		return

	sprite_jugador.flip_h = _facing_right
	_is_turning = false


# --- Flotación y sombra ---

func _actualizar_flotacion(delta: float) -> void:
	_float_time += delta * float_speed
	var wave := sin(_float_time) # -1 (arriba) a +1 (abajo)

	sprite_jugador.position.y = _sprite_start_position.y + wave * float_height
	_actualizar_sombra(wave)


func _actualizar_sombra(wave: float) -> void:
	# Normalizamos: 0 = arriba del todo, 1 = abajo del todo.
	var t := (wave + 1.0) * 0.5

	var scale_factor := lerpf(shadow_min_scale, 1.0, t)
	var alpha_factor := lerpf(shadow_min_alpha, 1.0, t)

	sombra.scale = Vector2.ONE * shadow_base_scale * scale_factor
	sombra.modulate.a = shadow_base_alpha * alpha_factor


# Para estados donde NO flota (quieto, escondido, etc.).
func _poner_sombra_en_reposo() -> void:
	sombra.scale = Vector2.ONE * shadow_base_scale
	sombra.modulate.a = shadow_base_alpha


# --- Reposo y visibilidad ---

# Deja al personaje quieto, sin giro pendiente, sin flotar y con la sombra en reposo.
func _poner_en_reposo() -> void:
	velocity = Vector2.ZERO
	_cancelar_giro()

	sprite_jugador.position = _sprite_start_position
	sprite_jugador.play(QUIETO)
	_poner_sombra_en_reposo()


# Muestra u oculta el personaje completo (sprite, luz y sombra).
func _mostrar_personaje(show_character: bool) -> void:
	sprite_jugador.visible = show_character
	luz.visible = show_character
	sombra.visible = show_character


# --- Escondite ---

func intentar_esconderse(hide_spot: Escondite) -> void:
	if state != PlayerState.FREE:
		return

	_current_hide = hide_spot

	# Alinear el personaje con el punto de origen del pozo.
	global_position = hide_spot.global_position

	_poner_en_reposo()
	_mostrar_personaje(false)

	_cambiar_estado(PlayerState.ENTERING_HIDE)
	hide_spot.animar_entrada(self)


# Se llama al terminar la animación de entrada.
func terminar_entrada(hide_spot: Escondite) -> void:
	if state != PlayerState.ENTERING_HIDE or _current_hide != hide_spot:
		return

	_cambiar_estado(PlayerState.HIDDEN)


func _procesar_escondido() -> void:
	velocity = Vector2.ZERO

	if _alguna_flecha_recien_pulsada():
		_comenzar_salida()


# Comprueba si se acaba de pulsar alguna flecha.
func _alguna_flecha_recien_pulsada() -> bool:
	for action in MOVE_ACTIONS:
		if Input.is_action_just_pressed(action):
			return true

	return false


# Comienza la animación de salida.
func _comenzar_salida() -> void:
	if state != PlayerState.HIDDEN or _current_hide == null:
		return

	velocity = Vector2.ZERO
	_cambiar_estado(PlayerState.EXITING_HIDE)
	_current_hide.animar_salida()


# Se llama al terminar la animación de salida.
func terminar_salida(hide_spot: Escondite) -> void:
	if state != PlayerState.EXITING_HIDE or _current_hide != hide_spot:
		return

	_current_hide = null

	_poner_en_reposo()
	_mostrar_personaje(true)

	_cambiar_estado(PlayerState.FREE)


# --- Minijuego de regalos ---

# Comienza el minijuego de un regalo.
func comenzar_desafio_regalo() -> bool:
	if state != PlayerState.FREE:
		return false

	_poner_en_reposo()
	# Fija el cuadro quieto mientras dura el minijuego.
	sprite_jugador.stop()

	_cambiar_estado(PlayerState.GIFT_CHALLENGE)
	return true


# Recupera el control cuando termina el minijuego.
func terminar_desafio_regalo() -> void:
	if state != PlayerState.GIFT_CHALLENGE:
		return

	_poner_en_reposo()
	_cambiar_estado(PlayerState.FREE)


# --- Susto ---

# El screamer aparece en pantalla: el personaje queda quieto y sin animación.
# Devuelve false si no puede asustarse (por ejemplo, si está escondido).
func comenzar_susto() -> bool:
	if state != PlayerState.FREE and state != PlayerState.GIFT_CHALLENGE:
		return false

	_poner_en_reposo()
	sprite_jugador.stop()

	_cambiar_estado(PlayerState.JUMPSCARE)
	return true


# Termina el screamer: el personaje queda paralizado y asustado un tiempo,
# y el tiempo de la partida corre más rápido.
func asustarse(datos: DatosSusto) -> void:
	if state != PlayerState.JUMPSCARE:
		return

	if datos == null:
		push_warning("asustarse() sin datos de susto: se libera al jugador.")
		_poner_en_reposo()
		_cambiar_estado(PlayerState.FREE)
		return

	_scared_time_left = datos.scared_duration
	Partida.establecer_multiplicador_de_tiempo(datos.time_multiplier)

	# Si todavía no existe la animación, queda el cuadro quieto.
	if sprite_jugador.sprite_frames.has_animation(ASUSTADO):
		sprite_jugador.play(ASUSTADO)

	_cambiar_estado(PlayerState.SCARED)


func _procesar_asustado(delta: float) -> void:
	velocity = Vector2.ZERO
	_scared_time_left -= delta

	if _scared_time_left <= 0.0:
		_terminar_asustado()


func _terminar_asustado() -> void:
	Partida.restablecer_multiplicador_de_tiempo()

	_poner_en_reposo()
	_cambiar_estado(PlayerState.FREE)
