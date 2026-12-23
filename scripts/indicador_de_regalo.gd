extends Sprite2D
class_name IndicadorDeRegalo
## Ícono de regalo que aparece en el borde de la pantalla, sobre un recorrido de esquinas
## redondeadas que esquiva las esquinas del HUD, apuntando al regalo disponible más cercano.
## Depende de la zona y no del jugador: marca hacia dónde queda el regalo respecto del
## centro de la zona que muestra la cámara. Cuando el regalo entra en cámara (misma zona),
## el ícono se acerca a él y desaparece.
## No marca un regalo concreto: cada pocos instantes vuelve a elegir el más cercano.
 
 
# --- Constantes ---
 
const PLAYER_GROUP := &"player"
 
 
# --- Modos ---
 
enum Mode {
	OFF,
	## Antes del primer regalo: no desaparece por tiempo.
	TUTORIAL,
	## Tras completar el rompecabezas: dura unos segundos o hasta que el regalo entra en cámara.
	TIMED
}
 
 
# --- Parámetros ---
 
@export_group("Duración")
## Segundos que dura una activación normal (0 = no desaparece por tiempo).
@export_range(0.0, 60.0, 0.5) var active_duration := 12.0
 
@export_group("Posición")
## Separación mínima a los bordes de la pantalla, en píxeles del HUD.
@export var margin_side := 12.0
@export var margin_top := 12.0
@export var margin_bottom := 16.0
## Radio de las esquinas del recorrido, para esquivar las esquinas del HUD.
@export var corner_radius := 28.0
## Qué tan rápido gira alrededor del recorrido. Más alto = más rápido.
@export_range(1.0, 30.0, 0.5) var smoothing := 12.0
 
@export_group("Aspecto")
@export_range(0.05, 1.0, 0.05) var fade_duration := 0.25
## Cada cuántos segundos se vuelve a elegir el regalo más cercano.
@export_range(0.05, 1.0, 0.05) var retarget_interval := 0.25
## Segundos que tarda el ícono en llegar al regalo cuando este entra en cámara.
@export_range(0.1, 2.0, 0.05) var approach_duration := 0.5
 
 
# --- Variables de estado ---
 
## Nodos que, mientras estén visibles, ocultan el indicador (minijuego, susto).
var pantallas_bloqueantes: Array[CanvasItem] = []
 
var _mode := Mode.OFF
var _time_left := 0.0
var _retarget_timer := 0.0
 
var _player: Jugador = null
var _camera: Vista = null
var _target: Regalo = null
 
var _angle := 0.0
var _has_angle := false
 
## Opacidad a la que apunta el ícono (-1 = indefinida, p. ej. a mitad de un acercamiento).
var _alpha_goal := 0.0
var _is_approaching := false
var _tween: Tween
var _approach_tween: Tween
 
 
func _ready() -> void:
	modulate.a = 0.0
	visible = false
 
	Partida.cantidad_de_regalos_cambiada.connect(_al_cambiar_cantidad_de_regalos)
 
	# Sin una activación en curso no hay nada que procesar.
	set_process(false)
 
 
func _process(delta: float) -> void:
	if Partida.state != Partida.GameState.PLAYING:
		_cancelar_acercamiento()
		_mostrar(false)
		return
 
	if not _buscar_referencias():
		return
 
	if _mode == Mode.TIMED and active_duration > 0.0:
		_time_left -= delta
		if _time_left <= 0.0:
			desactivar()
			return
 
	_actualizar_objetivo(delta)
 
	if _target == null:
		_cancelar_acercamiento()
		_mostrar(false)
		return
 
	# El regalo está en cámara: el ícono se acerca a él y desaparece.
	if _camera.obtener_zona(_target.global_position) == _camera.current_zone:
		_empezar_acercamiento()
		return
 
	_cancelar_acercamiento()
	_mostrar(not _hay_pantalla_bloqueante())
	_apuntar(_direccion_hacia_el_regalo().angle(), delta)
 
 
func _buscar_referencias() -> bool:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Jugador
 
	if not is_instance_valid(_camera):
		_camera = get_viewport().get_camera_2d() as Vista
 
	return _player != null and _camera != null
 
 
# --- Activación ---
 
# Guía al jugador hacia su primer regalo, sin desaparecer por tiempo.
func iniciar_tutorial() -> void:
	_empezar(Mode.TUTORIAL)
 
 
# Activación normal, al completar el rompecabezas.
func activar() -> void:
	# Mientras dura el tutorial el indicador ya está activo.
	if _mode == Mode.TUTORIAL:
		return
 
	_empezar(Mode.TIMED)
 
 
func desactivar() -> void:
	_mode = Mode.OFF
	_target = null
	set_process(false)
	_cancelar_acercamiento()
	_mostrar(false)
 
 
func _empezar(mode: Mode) -> void:
	_mode = mode
	_time_left = active_duration
	_target = null
	_retarget_timer = 0.0
	_has_angle = false
	_cancelar_acercamiento()
	set_process(true)
 
 
# El tutorial termina al agarrar el primer regalo.
func _al_cambiar_cantidad_de_regalos(collected: int, _total: int) -> void:
	if _mode == Mode.TUTORIAL and collected > 0:
		desactivar()
 
 
# --- Objetivo ---
 
func _actualizar_objetivo(delta: float) -> void:
	_retarget_timer -= delta
 
	# Si el regalo elegido ya no está disponible se elige otro enseguida.
	var needs_new_target := (
		_retarget_timer <= 0.0
		or _target == null
		or not is_instance_valid(_target)
		or not _target.esta_disponible()
	)
 
	if not needs_new_target:
		return
 
	_retarget_timer = retarget_interval
	_target = _buscar_regalo_cercano()
 
 
func _buscar_regalo_cercano() -> Regalo:
	var nearest: Regalo = null
	var nearest_distance := INF
 
	for node in get_tree().get_nodes_in_group(Regalo.GROUP):
		var gift := node as Regalo
 
		if gift == null or not gift.esta_disponible():
			continue
 
		var distance := _player.global_position.distance_squared_to(gift.global_position)
 
		if distance < nearest_distance:
			nearest = gift
			nearest_distance = distance
 
	return nearest
 
 
# Dirección del regalo respecto del centro de la zona que muestra la cámara.
# No depende de dónde esté el jugador dentro de esa zona.
func _direccion_hacia_el_regalo() -> Vector2:
	var zone_center := (Vector2(_camera.current_zone) + Vector2(0.5, 0.5)) * _camera.zone_size
	return _target.global_position - zone_center
 
 
# --- Posición ---
 
# Suaviza el ángulo hacia el regalo y coloca el ícono en el recorrido.
func _apuntar(target_angle: float, delta: float) -> void:
	if not _has_angle:
		_angle = target_angle
		_has_angle = true
	else:
		_angle = lerp_angle(_angle, target_angle, 1.0 - exp(-smoothing * delta))
 
	position = _posicion_en_recorrido(_angle)
 
 
# Punto donde una línea que sale del centro del recorrido en ese ángulo cruza el borde.
# En píxeles enteros, para que no se vea movido a medio píxel.
func _posicion_en_recorrido(angle: float) -> Vector2:
	var area := _area_segura()
	var radius := minf(corner_radius, minf(area.size.x, area.size.y) / 2.0)
 
	return _punto_en_borde(
		area.get_center(), Vector2.from_angle(angle), area, radius
	).round()
 
 
# Zona del HUD por donde puede moverse el ícono (la pantalla menos los márgenes).
func _area_segura() -> Rect2:
	var hud_size := get_viewport_rect().size / get_canvas_transform().get_scale()
 
	return Rect2(
		margin_side,
		margin_top,
		hud_size.x - margin_side * 2.0,
		hud_size.y - margin_top - margin_bottom
	)
 
 
# Distancia con signo al rectángulo redondeado: negativa dentro, cero en el borde.
func _distancia_con_signo(point: Vector2, area: Rect2, radius: float) -> float:
	var q := (point - area.get_center()).abs() - (area.size / 2.0 - Vector2.ONE * radius)
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - radius
 
 
# Punto donde una línea que sale de «origin» (dentro del recorrido) en la dirección
# indicada cruza el borde. Al ser una figura convexa, hay un solo cruce y se halla
# por bisección.
func _punto_en_borde(
	origin: Vector2,
	direction: Vector2,
	area: Rect2,
	radius: float
) -> Vector2:
	var low := 0.0
	var high := area.size.length()
 
	for _step in 16:
		var middle := (low + high) / 2.0
		if _distancia_con_signo(origin + direction * middle, area, radius) < 0.0:
			low = middle
		else:
			high = middle
 
	return origin + direction * low
 
 
# Posición del regalo en coordenadas del HUD (que tiene su propia escala).
func _posicion_del_regalo_en_hud() -> Vector2:
	var viewport_position := get_viewport().get_canvas_transform() * _target.global_position
	return get_canvas_transform().affine_inverse() * viewport_position
 
 
# --- Acercamiento al regalo ---
 
# El regalo entró en cámara: el ícono viaja hasta él mientras se desvanece.
func _empezar_acercamiento() -> void:
	if _is_approaching:
		return
 
	_is_approaching = true
	_alpha_goal = -1.0
 
	if is_instance_valid(_tween):
		_tween.kill()
 
	# Si estaba oculto, aparece desde el borde, en la dirección del regalo.
	var start_alpha := modulate.a if visible else 0.0
	if not visible:
		position = _posicion_en_recorrido(_direccion_hacia_el_regalo().angle())
		visible = true
 
	_approach_tween = create_tween()
	_approach_tween.tween_method(
		_animar_acercamiento.bind(position, start_alpha), 0.0, 1.0, approach_duration
	)
	_approach_tween.tween_callback(_terminar_acercamiento)
 
 
# Se lee la posición del regalo en cada paso, porque la cámara todavía se está moviendo.
func _animar_acercamiento(progress: float, start_position: Vector2, start_alpha: float) -> void:
	var destination := start_position
 
	if is_instance_valid(_target):
		destination = _posicion_del_regalo_en_hud()
 
	var eased := 1.0 - pow(1.0 - progress, 3.0)
	position = start_position.lerp(destination, eased).round()
 
	var fade_in := minf(progress * 4.0, 1.0)
	var fade_out := 1.0 - smoothstep(0.5, 1.0, progress)
	modulate.a = lerpf(start_alpha, 1.0, fade_in) * fade_out
 
 
func _terminar_acercamiento() -> void:
	visible = false
	modulate.a = 0.0
	_alpha_goal = 0.0
 
	# La activación normal se consume; la del tutorial vuelve si el jugador cambia de zona.
	if _mode == Mode.TIMED:
		desactivar()
 
 
# El regalo salió de cámara (o dejó de ser el objetivo): se vuelve a señalar desde el borde.
func _cancelar_acercamiento() -> void:
	if not _is_approaching:
		return
 
	_is_approaching = false
	_has_angle = false
	_alpha_goal = -1.0
 
	if is_instance_valid(_approach_tween):
		_approach_tween.kill()
 
 
# --- Visibilidad ---
 
func _hay_pantalla_bloqueante() -> bool:
	for screen in pantallas_bloqueantes:
		if is_instance_valid(screen) and screen.visible:
			return true
 
	return false
 
 
func _mostrar(show_icon: bool) -> void:
	var goal := 1.0 if show_icon else 0.0
 
	if is_equal_approx(goal, _alpha_goal):
		return
 
	_alpha_goal = goal
 
	if is_instance_valid(_tween):
		_tween.kill()
 
	if show_icon:
		visible = true
 
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", goal, fade_duration)
 
	if not show_icon:
		_tween.tween_callback(hide)
 
