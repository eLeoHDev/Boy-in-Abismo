extends Area2D
class_name Hongo
## Hongo que se enciende o se apaga al tocarlo.
## Lleva la cuenta de los hongos encendidos en «Partida».


# --- Parámetros ---

@export var starts_lit := false
## Segundos mínimos entre dos cambios, para evitar parpadeos si el jugador roza el borde.
@export_range(0.0, 2.0, 0.05) var toggle_cooldown := 0.4


# --- Nodos ---

@onready var apagado: Sprite2D = $Apagado
@onready var encendido: Sprite2D = $Encendido
@onready var luz: PointLight2D = $Luz
@onready var particulas: GPUParticles2D = $Particulas


# --- Variables de estado ---

var is_lit := false

var _last_toggle_msec := -100000


func _ready() -> void:
	body_entered.connect(_al_entrar_cuerpo)

	Partida.registrar_hongo()
	_actualizar_visual()

	if starts_lit:
		establecer_encendido(true)


func _exit_tree() -> void:
	Partida.eliminar_hongo(is_lit)


# --- Interacción ---

func _al_entrar_cuerpo(body: Node2D) -> void:
	if not body is Jugador:
		return

	var now := Time.get_ticks_msec()

	if now - _last_toggle_msec < int(toggle_cooldown * 1000.0):
		return

	_last_toggle_msec = now
	alternar()


func alternar() -> void:
	establecer_encendido(not is_lit)


func establecer_encendido(lit: bool) -> void:
	if lit == is_lit:
		return

	is_lit = lit
	_actualizar_visual()
	Partida.registrar_cambio_de_hongo(is_lit)


# --- Aspecto ---

# Los efectos solo existen mientras el hongo está encendido,
# así los apagados (la mayoría) no cuestan nada.
func _actualizar_visual() -> void:
	apagado.visible = not is_lit
	encendido.visible = is_lit
	luz.enabled = is_lit
	particulas.emitting = is_lit
